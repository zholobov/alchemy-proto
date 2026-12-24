extends SceneTree
## Spike 5, part 2, question 2: hand-built fixtures that aim at the
## conditions under which the flat stage's exchange delivers nothing (no
## particle small enough to cross by the prefix rule, no particle of the
## key in the other cell to take a share, no crossing with change), run
## on a bare twin (no world, as the probe's FORM_TWIN scenes) under the
## arm of the environment's LIQ_SPIKE, to a held rest or to 300 ticks.
##   [LIQ_SPIKE=...] timeout 900 godot --path . --headless --script <this file> -- [name ...] < /dev/null
## With no name every fixture runs. SPK_BOUNDARY=1 takes the tick boundary
## (the size rule's walk) after every twelfth substep, as the probe's
## bounded twin scenes do; without it no particle is mended or divided.
## SPK_TICKS=<n> runs to n ticks in place of 300. SPK_DBG_CELL=<cell
## index> turns the flat stage's debug print on for that cell's pairs in
## the run's last tick.
## A line a fixture (FIXT), then its end state cell by cell (CELL).
##
## A box is its interior, `w` columns by `h` rows, inside a ring of wall
## (the top row of the ring is a ceiling, so every box is closed; "open"
## below means rows of air above the liquid). Rows count from the top of
## the interior, row 1; row h is the floor row.

const L := preload("res://tests/unit/liquid_test_helpers.gd")
const ONE := FixedMath.FRAC_ONE
const POS := FixedMath.POS_ONE
const EIGHTH := ONE / 8
const TICKS := 300
const SUBSTEPS := LiquidConstants.SUBSTEPS_PER_TICK

var _started := false
var _props: CellProps
var _next_key := 0


func _process(_delta: float) -> bool:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return true
	if _started:
		return false
	_started = true
	_props = SettlingScenes._registry()
	var wanted := OS.get_cmdline_user_args()
	for name: String in _names():
		if wanted.is_empty() or name in wanted:
			_run(name)
	quit(0)
	return false


func _names() -> PackedStringArray:
	var out := PackedStringArray()
	for size: int in [500, 5000, 20000]:
		out.append("a:w1:%d" % size)
		out.append("a:w3:%d" % size)
		out.append("b:w1:%d" % size)
		out.append("b:w3:%d" % size)
		out.append("g1:in:%d" % size)
		out.append("g1:sealed:%d" % size)
	out.append_array(PackedStringArray(["c:prefix", "c:small", "c:w2", "d:ceil", "d:one", "d:one_two", "e:step", "e:step_one_key", "e:layer",
		"e:layer_uneven", "e:layer_sealed", "e:well_keys", "e:well_keys_open", "f:three", "f:three_w2", "f:three_uneven", "f:three_keys", "h:bead", "h:bead_w3", "h:bead_even", "h:bead_ledge", "h:keys_pair", "h:lone_on_other", "g2:big_over", "g3:over_800", "g4:lone_big", "g5:keys_sliver"]))
	return out


func _box(w: int, h: int, walls: Array = []) -> LiquidTwinSolver:
	## walls: more cells of wall inside the ring, as [x, y] pairs.
	var mask := SettlingScenes._ring(w + 2, h + 2)
	for cell: Array in walls:
		mask[int(cell[1]) * (w + 2) + int(cell[0])] = 1
	return SettlingScenes._twin(w + 2, h + 2, _props, mask)


func _lay(solver: LiquidTwinSolver, x: int, y: int, sub_name: String, amounts: Array, own_keys: bool = false) -> void:
	## The amounts as particles of the substance at rest in the cell, on
	## the sink's eight sub-cell slots (a ninth and later beside them), at
	## the ambient energy. own_keys: each particle a key of its own (a
	## solute pair no other particle of the fixture has, 1 000 q of each).
	var s := solver.state
	var sub := _props.id_of(sub_name)
	var cell := y * s.width + x
	var at := 0
	for i in range(s.live):
		if s.particle(i, LiquidConstants.W_AMOUNT) > 0 and s.cell_of_particle(i) == cell:
			at += 1
	for amount: int in amounts:
		var slot := at % 8
		var px := x * POS + SettlingScenes.SINK_SUB_X[slot % 2] + (at / 8) * 2048
		var py := y * POS + SettlingScenes.SINK_SUB_Y[slot / 2]
		var energy := CellWorld.new(1, 1).ambient_energy_of(amount, sub, _props)
		var i := L.add(s, px, py, 0, 0, sub, LiquidConstants.KIND_LIQUID, amount, energy)
		if own_keys:
			_next_key += 1
			s.set_particle(i, LiquidConstants.W_SOLUTE_A, 1 + _next_key % 12)
			s.set_particle(i, LiquidConstants.W_SOLUTE_AMT_A, 1000)
			s.set_particle(i, LiquidConstants.W_SOLUTE_B, 1 + (_next_key / 12) % 12)
			s.set_particle(i, LiquidConstants.W_SOLUTE_AMT_B, 1000)
		at += 1


func _full(count: int = 8) -> Array:
	## A full cell as `count` particles, the remainder in the last.
	var out := []
	for k in range(count):
		out.append(ONE / count)
	out[count - 1] += ONE - (ONE / count) * count
	return out


func _build(name: String) -> LiquidTwinSolver:
	_next_key = 0
	var p := name.split(":")
	var size := int(p[2]) if p.size() > 2 and p[2].is_valid_int() else 0
	match p[0] + ":" + p[1]:
		"a:w1":
			## a. A sliver of the denser alone at the surface above a full
			## cell of the lighter, one cell wide, air above.
			var b := _box(1, 3)
			_lay(b, 1, 3, "Water", _full())
			_lay(b, 1, 2, "Mercury", [size])
			return b
		"a:w3":
			var b := _box(3, 3)
			for x in range(1, 4):
				_lay(b, x, 3, "Water", _full())
			_lay(b, 2, 2, "Mercury", [size])
			return b
		"b:w1":
			## b. A sliver of the lighter alone at the floor under a full
			## cell of the denser.
			var b := _box(1, 3)
			_lay(b, 1, 3, "Water", [size])
			_lay(b, 1, 2, "Mercury", _full())
			return b
		"b:w3":
			var b := _box(3, 3)
			_lay(b, 2, 3, "Water", [size])
			_lay(b, 1, 3, "Mercury", _full())
			_lay(b, 3, 3, "Mercury", _full())
			for x in range(1, 4):
				_lay(b, x, 2, "Mercury", _full())
			return b
		"g1:in", "g1:sealed":
			## g1. A sliver of the lighter inside a full cell of the denser
			## at the floor, a full cell of the denser over it and a full
			## cell of the lighter on top (part 1's F8 failure shape); "in"
			## with a row of air above, "sealed" with none.
			var b := _box(1, 4 if p[1] == "in" else 3)
			var top := 2 if p[1] == "in" else 1
			var floor_cell := _full()
			floor_cell[7] -= size
			_lay(b, 1, top + 2, "Mercury", floor_cell)
			_lay(b, 1, top + 2, "Water", [size])
			_lay(b, 1, top + 1, "Mercury", _full())
			_lay(b, 1, top, "Water", _full())
			return b
	match name:
		"c:prefix":
			## c. Two liquids in full cells in the wrong order in a sealed
			## well one cell wide: no prefix of the one equals a prefix of
			## the other short of the whole cell.
			var b := _box(1, 2)
			_lay(b, 1, 1, "Mercury", [200000, 210000, 215000, 205000, 218576])
			_lay(b, 1, 2, "Water", [170000, 175000, 180000, 172000, 176000, 175576])
			return b
		"c:small":
			## c. The same, the amounts chosen so that every remainder of a
			## mercury particle against the water's prefixes is under
			## SIZE_MIN_Q (no crossing with change of the water).
			var b := _box(1, 2)
			_lay(b, 1, 1, "Mercury", [200000, 200000, 200000, 200000, 200000, 48576])
			_lay(b, 1, 2, "Water", [190000, 190000, 190000, 190000, 190000, 98576])
			return b
		"c:w2":
			var b := _box(2, 2)
			_lay(b, 1, 1, "Mercury", [200000, 210000, 215000, 205000, 218576])
			_lay(b, 2, 1, "Mercury", [250000, 150000, 260000, 140000, 248576])
			_lay(b, 1, 2, "Water", [170000, 175000, 180000, 172000, 176000, 175576])
			_lay(b, 2, 2, "Water", [120000, 220000, 130000, 230000, 110000, 238576])
			return b
		"d:ceil":
			## d. As c, every particle at the ceiling of a share or within
			## the dead band of it, so that no receiver has room.
			var b := _box(1, 2)
			_lay(b, 1, 1, "Mercury", [ONE - 500, 500])
			_lay(b, 1, 2, "Water", [ONE - 700, 700])
			return b
		"d:one":
			var b := _box(1, 2)
			_lay(b, 1, 1, "Mercury", [ONE])
			_lay(b, 1, 2, "Water", [ONE])
			return b
		"d:one_two":
			var b := _box(1, 2)
			_lay(b, 1, 1, "Mercury", [ONE])
			_lay(b, 1, 2, "Water", [ONE / 2 + 3000, ONE / 2 - 3000])
			return b
		"e:step":
			## e. One substance, every particle a key of its own, laid as a
			## step in an open box: two columns two cells deep beside two
			## columns one cell deep.
			var b := _box(4, 3)
			for x in range(1, 5):
				_lay(b, x, 3, "Water", _full(), true)
			for x in range(1, 3):
				_lay(b, x, 2, "Water", _full(), true)
			return b
		"e:step_one_key":
			## The control of e:step: the same step, one key.
			var b := _box(4, 3)
			for x in range(1, 5):
				_lay(b, x, 3, "Water", _full())
			for x in range(1, 3):
				_lay(b, x, 2, "Water", _full())
			return b
		"e:layer":
			## e. A layer of the denser over a layer of the lighter, every
			## particle a key of its own, air above; equal eighths.
			var b := _box(2, 3)
			for x in range(1, 3):
				_lay(b, x, 3, "Water", _full(), true)
				_lay(b, x, 2, "Mercury", _full(), true)
			return b
		"e:layer_uneven":
			## The same with amounts of no common measure (sevenths over
			## fifths and sixths).
			var b := _box(2, 3)
			_lay(b, 1, 3, "Water", _full(5), true)
			_lay(b, 2, 3, "Water", _full(6), true)
			for x in range(1, 3):
				_lay(b, x, 2, "Mercury", _full(7), true)
			return b
		"e:layer_sealed":
			var b := _box(2, 2)
			_lay(b, 1, 2, "Water", _full(5), true)
			_lay(b, 2, 2, "Water", _full(6), true)
			for x in range(1, 3):
				_lay(b, x, 1, "Mercury", _full(7), true)
			return b
		"e:well_keys":
			## e. The sealed well of c with every particle a key of its own
			## and amounts of no common measure: no share has a receiver, so
			## only whole particles cross, and no prefix of the one equals a
			## prefix of the other short of the whole cell.
			var b := _box(1, 2)
			_lay(b, 1, 1, "Mercury", _full(7), true)
			_lay(b, 1, 2, "Water", _full(5), true)
			return b
		"e:well_keys_open":
			var b := _box(1, 3)
			_lay(b, 1, 2, "Mercury", _full(7), true)
			_lay(b, 1, 3, "Water", _full(5), true)
			return b
		"f:three_keys":
			var b := _box(1, 3)
			_lay(b, 1, 1, "Mercury", _full(7), true)
			_lay(b, 1, 2, "Water", _full(5), true)
			_lay(b, 1, 3, "Oil", _full(6), true)
			return b
		"h:bead":
			## h. Single transfers that can deliver nothing: no whole
			## particle at or under the optimum, and no particle of the key
			## in the other cell to take a share. A bead of two liquids, one
			## particle each (the water's the larger), on a floor two cells
			## wide beside an empty cell.
			var b := _box(2, 2)
			_lay(b, 1, 2, "Mercury", [100000])
			_lay(b, 1, 2, "Water", [200000])
			return b
		"h:bead_w3":
			var b := _box(3, 2)
			_lay(b, 2, 2, "Mercury", [100000])
			_lay(b, 2, 2, "Water", [200000])
			return b
		"h:bead_even":
			## The same with the water's particle the smaller (it is under
			## the optimum and crosses whole: the control).
			var b := _box(2, 2)
			_lay(b, 1, 2, "Mercury", [200000])
			_lay(b, 1, 2, "Water", [100000])
			return b
		"h:bead_ledge":
			## The bead on a ledge two cells wide, a drop of two rows beside
			## it and a floor three cells wide below.
			var b := _box(3, 3, [[1, 2], [2, 2], [1, 3], [2, 3]])
			_lay(b, 1, 1, "Mercury", [100000])
			_lay(b, 1, 1, "Water", [200000])
			return b
		"h:keys_pair":
			## One liquid, three particles each a key of its own: two in a
			## cell (200 000 and 150 000 q), one in the next (100 000 q).
			## The optimum is 125 000 q: no whole particle is under it and
			## no share has a receiver; the tree moves the 150 000.
			var b := _box(2, 2)
			_lay(b, 1, 2, "Water", [200000, 150000], true)
			_lay(b, 2, 2, "Water", [100000], true)
			return b
		"h:lone_on_other":
			## A lone particle of water beside a cell that holds mercury
			## only and stands lower: the water's optimum is half the
			## difference of the levels, under its one particle.
			var b := _box(2, 2)
			_lay(b, 1, 2, "Water", [250000])
			_lay(b, 2, 2, "Mercury", [60000])
			return b
		"f:three":
			## f. Three liquids stacked in the wrong order in a sealed well
			## of full cells.
			var b := _box(1, 3)
			_lay(b, 1, 1, "Mercury", _full())
			_lay(b, 1, 2, "Water", _full())
			_lay(b, 1, 3, "Oil", _full())
			return b
		"f:three_w2":
			var b := _box(2, 3)
			for x in range(1, 3):
				_lay(b, x, 1, "Mercury", _full())
				_lay(b, x, 2, "Water", _full())
				_lay(b, x, 3, "Oil", _full())
			return b
		"f:three_uneven":
			var b := _box(1, 3)
			_lay(b, 1, 1, "Mercury", _full(7))
			_lay(b, 1, 2, "Water", _full(5))
			_lay(b, 1, 3, "Oil", _full(6))
			return b
		"g2:big_over":
			## g2. One particle of the denser at the size rule's ceiling
			## alone above a full cell of the lighter in eighths: the
			## water's prefix can match it (two eighths), a control.
			var b := _box(1, 3)
			_lay(b, 1, 3, "Water", _full())
			_lay(b, 1, 2, "Mercury", [LiquidConstants.SIZE_MAX_Q])
			return b
		"g3:over_800":
			## g3. A cell over a cell by 800 q beside a cell that is not
			## full, one liquid: the relief is a share under the dead band
			## (the shape of the pit of pour:Water).
			var b := _box(2, 2)
			var over := _full()
			over[0] += 800
			_lay(b, 1, 2, "Water", over)
			_lay(b, 2, 2, "Water", [EIGHTH, EIGHTH, EIGHTH, EIGHTH])
			return b
		"g4:lone_big":
			## g4. One large particle of the denser above a full cell of
			## the lighter whose particles are all larger than it: no
			## prefix of the water is under the mercury's amount.
			var b := _box(1, 3)
			_lay(b, 1, 3, "Water", [ONE / 4, ONE / 4, ONE / 4, ONE / 4])
			_lay(b, 1, 2, "Mercury", [150000])
			return b
		"g5:keys_sliver":
			## g5. a's sliver with the lighter liquid in keys of their own:
			## a share of the water has no receiver anywhere.
			var b := _box(1, 3)
			_lay(b, 1, 3, "Water", _full(), true)
			_lay(b, 1, 2, "Mercury", [5000], true)
			return b
	assert(false, "spk_fixtures: no fixture named %s" % name)
	return null


func _run(name: String) -> void:
	var solver := _build(name)
	var s := solver.state
	LiqSpike.count_reset()
	LiqSettleFlat.counts_reset()
	var tally := LiqSettleTally.new()
	solver.settle_tally = tally
	var bounded := OS.get_environment("SPK_BOUNDARY") == "1"
	var start := L.amounts_by_substance(s)
	var live_start := solver.live_count()
	var asleep: Array[bool] = [false]
	var first_sleep := -1
	var unsorted := PackedInt64Array([SettlingMeasure.measure_state(s)["unsorted_q"]])
	var no_spawns: Array[Dictionary] = []
	var ran := 0
	var ticks := int(OS.get_environment("SPK_TICKS")) if OS.has_environment("SPK_TICKS") else TICKS
	for tick in range(1, ticks + 1):
		var skip0 := solver.substeps_skipped()
		if tick == ticks and OS.has_environment("SPK_DBG_CELL"):
			LiqSettleFlat.dbg_cell = int(OS.get_environment("SPK_DBG_CELL"))
		for k in range(SUBSTEPS):
			solver.run_substeps(k, 1)
		var slept := solver.substeps_skipped() - skip0 == SUBSTEPS
		if slept and first_sleep < 0:
			first_sleep = tick
		asleep.append(slept)
		unsorted.append(SettlingMeasure.measure_state(s)["unsorted_q"])
		if bounded:
			solver.apply(LiquidEdits.new(), no_spawns, s.spigot.duplicate(), tick)
		ran = tick
		if SettlingMeasure.rest_tick(asleep) >= 0:
			break
	LiqSettleFlat.dbg_cell = -1
	var rest := SettlingMeasure.rest_tick(asleep)
	var m := SettlingMeasure.measure_state(s)
	var end := L.amounts_by_substance(s)
	var fixed := (1 if SettlingMeasure.fixed_point_of(solver) else 0) if rest >= 0 else -1
	print("FIXT %s | arm %s%s | at rest %d | first asleep %d | ticks run %d | sorted from %d | unsorted %d q in %d columns | spread %d q | over %d holes %d short %d | live %d (laid %d) | moving %d nonzero %d | amounts by substance equal to the start %s | stage books bad %d | fixed point %d | taken %s | hash %d" % [
		name, "R0" if LiqSpike.arm().is_empty() else LiqSpike.arm(), ", the boundary each tick" if bounded else "", rest, first_sleep, ran,
		SettlingMeasure.sorted_from(unsorted), m["unsorted_q"], m["unsorted_columns"], m["spread_q"], m["over"], m["holes"], m["short"], m["live"],
		live_start, m["moving"], m["nonzero"], str(end == start), tally.books_bad, fixed, str(tally.taken), solver.state_hash()])
	## The pairs of two classes run and the loud ones among them (both
	## stages count them), and the flat stage's exchange counts (0 under
	## the tree's stage).
	print("FIXC %s | pairs of two classes run %d, loud %d | flat stage's exchanges: wanted %d (in a paced pair %d), made %d, nothing deliverable on a side %d, under the dead band %d, unequal after the rounds %d | whole particles past the optimum %d" % [
		name, LiqSpike.mixed, LiqSpike.mixed_loud, LiqSettleFlat.x_wanted, LiqSettleFlat.x_wanted_paced, LiqSettleFlat.x_made, LiqSettleFlat.x_nothing,
		LiqSettleFlat.x_dead, LiqSettleFlat.x_uneven, LiqSettleFlat.x_over])
	var by_cell := {}
	for i in range(s.live):
		var amount := s.particle(i, LiquidConstants.W_AMOUNT)
		if amount <= 0:
			continue
		var cell := s.cell_of_particle(i)
		if not by_cell.has(cell):
			by_cell[cell] = []
		by_cell[cell].append("%s:%d" % [_props.names[s.particle(i, LiquidConstants.W_SUBSTANCE)].substr(0, 1), amount])
	for y in range(s.height):
		for x in range(s.width):
			var cell := y * s.width + x
			if by_cell.has(cell):
				var fill := 0
				for e: String in by_cell[cell]:
					fill += int(e.split(":")[1])
				print("CELL %s (%d, %d) fill %d | %s" % [name, x, y, fill, " ".join(by_cell[cell])])
