extends SceneTree
## Headless gas-pass performance probe (gas design section 6, plan Task 6):
## three scenarios on the 96x72 iron vessel full of air, each printing its
## measured numbers and one GATE line, then quit(0) whatever the gates say
## (a FAIL is data for the report, not a crash). The props come from the unit
## tests' fixture, never the autoload. Not a unit test: the runner discovers
## test_*.gd under tests/unit/ only.
## Usage: godot --path . --headless --script tests/perf/gas_probe.gd

const H := preload("res://tests/unit/cell_test_helpers_f.gd")
## Ticks after the pour's rest, or after the puff has left, within which every
## chunk must be asleep (design section 6).
const WINDOW := 30
## Idle gate: every measured tick of a quiet world under this, in milliseconds.
const IDLE_MS := 1.0
## Pour and puff gates: the gas pass of every tick beyond the build tick under
## this, in milliseconds (ruling R27: the build tick wakes every chunk by
## construction, which no disturbed field produces).
const BUSY_MS := 8.0
## Ticks of the idle measurement.
const IDLE_TICKS := 100
## Ticks after which a scenario that never sleeps is cut off.
const MAX_TICKS := 2000


func _init() -> void:
	_idle()
	_pour()
	_puff()
	quit(0)


func _scene() -> CellTickF:
	## The sandbox's starting world: the 96x72 iron vessel (CellWorldF's default
	## size) with air 1.0 in every non-wall cell, the sky cells included, the
	## burner off and both cell lists of the vessel in place.
	var w := CellWorldF.new()
	var p: CellProps = H.make_props()
	var v := Vessel.build(w, H.IRON)
	for cell in range(w.cell_count):
		if w.mask[cell] != CellWorldF.MASK_WALL:
			w.add_portion(cell, H.AIR, 1.0, CellWorldF.OWNER_GAS)
	return CellTickF.new(w, p, v)


func _paint_sand_blob(t: CellTickF, cx: int, cy: int) -> void:
	## The thin pour's paint of test_cell_tick (the sandbox's 3x3 blob without
	## the flow out): every in-bounds non-wall cell within one of (cx, cy)
	## keeps R_MIN * tau / C_before of each gas portion, the pore gas a filled
	## cell holds at its pressure (ruling R23), discards the rest, takes sand
	## equal to its room and is marked.
	var w := t.world
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var x := cx + dx
			var y := cy + dy
			if not w.in_bounds(x, y):
				continue
			var cell := w.idx(x, y)
			if w.mask[cell] == CellWorldF.MASK_WALL:
				continue
			var keep := GasPassF.R_MIN * GasPassF.tau(w, cell) / GasPassF.capacity(w, cell)
			var base := cell * CellWorldF.SLOTS
			for s in range(w.count[cell]):
				if w.owner[base + s] == CellWorldF.OWNER_GAS:
					w.amount[base + s] *= keep
			w.compact(cell)
			var r := w.room(cell)
			if r > 0.0:
				w.add_portion(cell, H.SAND, r, CellWorldF.OWNER_POWDER)
			t.sleep.mark_cell(cell)


func _powder_vector(w: CellWorldF) -> PackedFloat32Array:
	## Powder amount per cell, for the rest check.
	var v := PackedFloat32Array()
	for c in range(w.cell_count):
		v.append(w.powder_amount(c))
	return v


func _gate(label: String, ok: bool) -> void:
	## The one GATE line of a scenario.
	print("GATE %s: %s" % [label, "PASS" if ok else "FAIL"])


func _idle() -> void:
	## Scenario 1: a quiet world. The first tick builds the field with every
	## chunk awake (the one-time cost of a new world) and is printed on its
	## own; the IDLE_TICKS ticks after it are the measurement: mean and max of
	## the gas pass and of the whole tick, with the most chunks any of them
	## had active (0 on a quiet world). Gate: every measured tick under
	## IDLE_MS.
	print("--- idle: the vessel full of air, %d ticks after the build tick ---" % IDLE_TICKS)
	var t := _scene()
	t.run_tick()
	print("build tick: active %d, gas %.3f ms, total %.3f ms" % [
		t.sleep.active_count(), float(t.timings_ms["gas"]), float(t.timings_ms["total"])])
	var gas_sum := 0.0
	var gas_max := 0.0
	var total_sum := 0.0
	var total_max := 0.0
	var active_max := 0
	for _i in range(IDLE_TICKS):
		t.run_tick()
		var gas_ms := float(t.timings_ms["gas"])
		var total_ms := float(t.timings_ms["total"])
		gas_sum += gas_ms
		gas_max = maxf(gas_max, gas_ms)
		total_sum += total_ms
		total_max = maxf(total_max, total_ms)
		active_max = maxi(active_max, t.sleep.active_count())
	print("gas mean %.3f ms, max %.3f ms; total mean %.3f ms, max %.3f ms; active chunks at most %d" % [
		gas_sum / float(IDLE_TICKS), gas_max, total_sum / float(IDLE_TICKS), total_max, active_max])
	_gate("idle", total_max < IDLE_MS)


func _pour() -> void:
	## Scenario 2: the thin pour of test_cell_tick, 3x3 sand blobs at the
	## centres x in 20, 23, ..., 74 and y in 60, 63, 66, painted before the
	## first tick. One line per tick until every chunk is asleep after the
	## slab's rest (the first tick after which no powder amount changed), or
	## MAX_TICKS; the build tick is printed on its own line first. Gate: the
	## gas pass of every tick beyond the build tick under BUSY_MS and asleep
	## within WINDOW ticks of rest; both maxima are printed, every tick's and
	## the gated one beyond the build tick.
	print("--- pour: 57 sand blobs, per tick until asleep ---")
	var t := _scene()
	for cx in range(20, 76, 3):
		for cy in range(60, 67, 3):
			_paint_sand_blob(t, cx, cy)
	var w := t.world
	var sand0 := H.total_amount(w, H.SAND)
	var prev := _powder_vector(w)
	var rest_tick := -1
	var asleep_tick := -1
	var gas_max := 0.0
	var gas_max_tick := -1
	var later_max := 0.0
	var later_max_tick := -1
	var tick := 0
	while asleep_tick < 0 and tick < MAX_TICKS:
		t.run_tick()
		var gas_ms := float(t.timings_ms["gas"])
		if gas_ms > gas_max:
			gas_max = gas_ms
			gas_max_tick = tick
		if tick > 0 and gas_ms > later_max:
			later_max = gas_ms
			later_max_tick = tick
		var cur := _powder_vector(w)
		if rest_tick < 0 and cur == prev:
			rest_tick = tick
		prev = cur
		if rest_tick >= 0 and t.sleep.active_count() == 0:
			asleep_tick = tick
		if tick == 0:
			print("build tick: active %d, gas %.3f ms, total %.3f ms" % [
				t.sleep.active_count(), gas_ms, float(t.timings_ms["total"])])
		else:
			print("tick %4d: active %3d, gas %7.3f ms, total %7.3f ms" % [
				tick, t.sleep.active_count(), gas_ms, float(t.timings_ms["total"])])
		tick += 1
	print("rest tick %d, asleep tick %d (%d after rest), max gas ms every tick %.3f at tick %d, max gas ms beyond the build tick %.3f at tick %d, sand %s -> %s" % [
		rest_tick, asleep_tick, asleep_tick - rest_tick, gas_max, gas_max_tick, later_max, later_max_tick,
		String.num(sand0, 6), String.num(H.total_amount(w, H.SAND), 6)])
	_gate("pour", rest_tick >= 0 and asleep_tick >= 0 and asleep_tick - rest_tick <= WINDOW and later_max < BUSY_MS)


func _puff() -> void:
	## Scenario 3: the steam puff of test_cell_tick, steam 1.0 added at
	## (48, 50) at ambient temperature. One line per tick, with the world's
	## steam total, until every chunk is asleep after the puff has left (the
	## first tick with the steam total under 1e-3), or MAX_TICKS; the build
	## tick is printed on its own line first. Gate: the gas pass of every tick
	## beyond the build tick under BUSY_MS and asleep within WINDOW ticks of
	## leaving; both maxima are printed, every tick's and the gated one beyond
	## the build tick.
	print("--- puff: steam 1.0 at (48, 50), per tick until asleep ---")
	var t := _scene()
	var w := t.world
	w.add_portion(w.idx(48, 50), H.STEAM, 1.0, CellWorldF.OWNER_GAS)
	var leave_tick := -1
	var asleep_tick := -1
	var gas_max := 0.0
	var gas_max_tick := -1
	var later_max := 0.0
	var later_max_tick := -1
	var tick := 0
	while asleep_tick < 0 and tick < MAX_TICKS:
		t.run_tick()
		var gas_ms := float(t.timings_ms["gas"])
		if gas_ms > gas_max:
			gas_max = gas_ms
			gas_max_tick = tick
		if tick > 0 and gas_ms > later_max:
			later_max = gas_ms
			later_max_tick = tick
		var steam := H.total_amount(w, H.STEAM)
		if leave_tick < 0 and steam < 1e-3:
			leave_tick = tick
		if leave_tick >= 0 and t.sleep.active_count() == 0:
			asleep_tick = tick
		if tick == 0:
			print("build tick: active %d, gas %.3f ms, total %.3f ms, steam %s" % [
				t.sleep.active_count(), gas_ms, float(t.timings_ms["total"]), String.num_scientific(steam)])
		else:
			print("tick %4d: active %3d, gas %7.3f ms, total %7.3f ms, steam %s" % [
				tick, t.sleep.active_count(), gas_ms, float(t.timings_ms["total"]), String.num_scientific(steam)])
		tick += 1
	print("leave tick %d, asleep tick %d (%d after leaving), max gas ms every tick %.3f at tick %d, max gas ms beyond the build tick %.3f at tick %d" % [
		leave_tick, asleep_tick, asleep_tick - leave_tick, gas_max, gas_max_tick, later_max, later_max_tick])
	_gate("puff", leave_tick >= 0 and asleep_tick >= 0 and asleep_tick - leave_tick <= WINDOW and later_max < BUSY_MS)
