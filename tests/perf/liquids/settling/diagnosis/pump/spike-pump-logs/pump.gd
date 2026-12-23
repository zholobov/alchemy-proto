extends SceneTree
## Spike (the film-front pump): d3plain.gd of diagnosis 3 extended. Lays a
## width box as SettlingScenes._width_box lays it (interior w by 4 in a
## wall ring, the floor row full, `eighths` eighths a column on the row
## above as whole cells from the left, the remainder in the next cell; each
## eighth on the sink lattice at its ambient energy; a bare twin at seed 1)
## and runs it as the probe runs FORM_TWIN (a substep a call, n % 12, skip
## on). Prints a T line every --every ticks and at the first sleep: hash,
## live, total amount, nonzero velocities, substeps run, and the PROF line
## (row 3 and the floor row in units of 1024 q, row 3's particle counts).
## --boundary=1: after every tick's twelfth substep the twin's apply with no
## edit, no spawn and the spigot off (the probe's --boundary=on form), so
## the size rule's walk runs at every tick's end.
## Over the last --window ticks of the run: the state hash after every
## substep, repeats against earlier substeps of the window (REP lines, the
## periods seen), and the particles whose words changed in the substep
## (count a substep, the cells they ended in).
## --trace_from / --trace_to (ticks): sets Engine meta "spike_trace" while
## the tick runs and "spike_sub" to the substep index (for an instrumented
## variant copy), and "spike_hdr" while --hdr_from to --hdr_to runs (the
## trace copy's pair headers). At the end: the cells of rows 3 and 4 (q, eighths, count),
## the front, the thickness, the largest step, the largest particle.

const L := preload("res://tests/unit/liquid_test_helpers.gd")
const SUB := LiquidConstants.SUBSTEPS_PER_TICK
const POS := FixedMath.POS_ONE
const EIGHTH := FixedMath.FRAC_ONE / 8
const SX: Array[int] = [FixedMath.POS_ONE / 4, 3 * FixedMath.POS_ONE / 4]
const SY: Array[int] = [FixedMath.POS_ONE / 8, 3 * FixedMath.POS_ONE / 8, 5 * FixedMath.POS_ONE / 8, 7 * FixedMath.POS_ONE / 8]
const WORDS := LiquidConstants.PARTICLE_WORDS


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return
	var o := {}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			o[arg.substr(2, arg.find("=") - 2)] = arg.substr(arg.find("=") + 1)
	var w := int(o.get("w", "33"))
	var liquid_name := str(o.get("liquid", "Oil"))
	var eighths := int(o.get("eighths", "3"))
	var ticks := int(o.get("ticks", "400"))
	var every := int(o.get("every", "25"))
	var window := int(o.get("window", "400"))
	var boundary := int(o.get("boundary", "0")) == 1
	var trace_from := int(o.get("trace_from", "-1"))
	var trace_to := int(o.get("trace_to", "-1"))
	var hdr_from := int(o.get("hdr_from", "-1"))
	var hdr_to := int(o.get("hdr_to", "-1"))
	var registry := load("res://src/substance/substance_registry.gd")
	var defs: Array = [null]
	for path: String in registry.SUBSTANCE_PATHS:
		defs.append(load(path) as SubstanceDef)
	var props := CellProps.from_substances(defs)
	var liquid := props.id_of(liquid_name)
	var solver := LiquidTwinSolver.new()
	solver.setup(w + 2, 6, props, 1)
	solver.set_obstacles(L.state(w + 2, 6).obstacle.duplicate())
	for x in range(1, w + 1):
		_lay(solver, props, x, 4, liquid, 8)
	var total := eighths * w
	for x in range(1, total / 8 + 1):
		_lay(solver, props, x, 3, liquid, 8)
	if total % 8 > 0:
		_lay(solver, props, total / 8 + 1, 3, liquid, total % 8)
	var s := solver.state
	var amount0 := _total(s)
	print("=== pump w %d %s eighths %d ticks %d boundary %d window %d: live %d amount %d hash %d ===" % [w, liquid_name, eighths, ticks,
		1 if boundary else 0, window, s.live, amount0, solver.state_hash()])
	var no_spawns: Array[Dictionary] = []
	var first_sleep := -1
	var last_wake := -1
	var asleep_run := 0
	var tick_ran := 0
	var prev_asleep := false
	var t0 := Time.get_ticks_msec()
	var win_start := maxi(0, ticks - window) * SUB
	var seen := {}
	var reps := 0
	var periods := {}
	var first_rep := ""
	var store_hist := {}
	var store_cells := {}
	var store_subs := 0
	var win_subs := 0
	var live_falls := 0
	var ended := 0
	for n in range(ticks * SUB):
		var t_now := n / SUB + 1
		var tracing := t_now >= trace_from and t_now <= trace_to
		Engine.set_meta("spike_trace", tracing)
		Engine.set_meta("spike_hdr", t_now >= hdr_from and t_now <= hdr_to)
		Engine.set_meta("spike_sub", n)
		var in_win := n >= win_start
		var before := PackedInt32Array()
		if in_win:
			before = s.particles.duplicate()
		var r0 := solver.substeps_run()
		solver.run_substeps(n % SUB, 1)
		var ran_now := solver.substeps_run() - r0
		tick_ran += ran_now
		if in_win:
			win_subs += 1
			var h := solver.state_hash()
			if seen.has(h):
				reps += 1
				var per := n + 1 - int(seen[h])
				periods[per] = int(periods.get(per, 0)) + 1
				if first_rep.is_empty():
					first_rep = "substep %d (tick %d) equals substep %d: period %d" % [n + 1, t_now, int(seen[h]), per]
			seen[h] = n + 1
			var k := 0
			if ran_now > 0 and before != s.particles:
				for i in range(s.live):
					var b := i * WORDS
					var diff := false
					for j in range(WORDS):
						if before[b + j] != s.particles[b + j]:
							diff = true
							break
					if diff:
						k += 1
						var c := s.cell_of_particle(i)
						var key := "(%d,%d)" % [c % s.width, c / s.width]
						store_cells[key] = int(store_cells.get(key, 0)) + 1
			store_hist[k] = int(store_hist.get(k, 0)) + 1
			if k > 0:
				store_subs += 1
		if (n + 1) % SUB == 0:
			var t := (n + 1) / SUB
			if tick_ran == 0:
				asleep_run += 1
				if first_sleep < 0:
					first_sleep = t
				prev_asleep = true
			else:
				if prev_asleep and first_sleep >= 0:
					last_wake = t
				asleep_run = 0
				prev_asleep = false
			if t % every == 0 or first_sleep == t:
				var nz := 0
				for i in range(s.live):
					if s.particle(i, LiquidConstants.W_AMOUNT) > 0 and (s.particle(i, LiquidConstants.W_VEL_X) != 0 or s.particle(i, LiquidConstants.W_VEL_Y) != 0):
						nz += 1
				print("T %d hash %d live %d amount %d nonzero %d ran %d | %d s" % [t, solver.state_hash(), s.live, _total(s), nz, tick_ran,
					(Time.get_ticks_msec() - t0) / 1000])
				print(_prof(s, t))
			if boundary:
				var live_before := s.live
				solver.apply(LiquidEdits.new(), no_spawns, s.spigot.duplicate(), t)
				if s.live < live_before:
					live_falls += 1
			tick_ran = 0
			ended = t
			if asleep_run >= 3:
				break
	print("WINDOW substeps %d from substep %d | reps %d | first %s | periods %s" % [win_subs, win_start + 1, reps, first_rep if not first_rep.is_empty() else "none", str(periods)])
	print("WINDOW stores: substeps with a store %d | particles storing a substep (count: substeps) %s | cells (substeps with a store there) %s" % [store_subs,
		str(store_hist), str(store_cells)])
	if boundary:
		print("BOUNDARY ticks whose apply lowered live %d" % live_falls)
	_end_cells(s)
	var amount1 := _total(s)
	print("END first_sleep %d last_wake %d ran_to %d live %d amount %d (start %d, %s) hash %d" % [first_sleep, last_wake, ended, s.live, amount1, amount0,
		"equal" if amount1 == amount0 else "DIFFERENT", solver.state_hash()])
	quit(0)


func _lay(solver: LiquidTwinSolver, props: CellProps, x: int, y: int, sub: int, count: int) -> void:
	var s := solver.state
	var energy := CellWorld.new(1, 1).ambient_energy_of(EIGHTH, sub, props)
	var slots: Array[int] = []
	for _round in range(count / 8):
		for k in range(8):
			slots.append(k)
	for k in range(count % 8):
		slots.append(8 - count % 8 + k)
	for slot in slots:
		L.add(s, x * POS + SX[slot % 2], y * POS + SY[slot / 2], 0, 0, sub, LiquidConstants.KIND_LIQUID, EIGHTH, energy)


func _total(s: LiquidState) -> int:
	var a := 0
	for i in range(s.live):
		var q := s.particle(i, LiquidConstants.W_AMOUNT)
		if q > 0:
			a += q
	return a


func _end_cells(s: LiquidState) -> void:
	## Rows 3 and 4 cell by cell: amount in q, in eighths (2 decimals), the
	## particle count; the film's front, its thickness, its largest step;
	## the largest particle.
	var largest := 0
	var largest_at := ""
	var over := 0
	for i in range(s.live):
		var q := s.particle(i, LiquidConstants.W_AMOUNT)
		if q > largest:
			largest = q
			var c := s.cell_of_particle(i)
			largest_at = "p%d (%d,%d)" % [i, c % s.width, c / s.width]
		if q > LiquidConstants.SIZE_MAX_Q:
			over += 1
	for y in [3, 4]:
		var q_row: Array[int] = []
		var n_row: Array[int] = []
		for x in range(s.width):
			q_row.append(0)
			n_row.append(0)
		for i in range(s.live):
			var q := s.particle(i, LiquidConstants.W_AMOUNT)
			if q <= 0:
				continue
			var c := s.cell_of_particle(i)
			if c / s.width == y:
				q_row[c % s.width] += q
				n_row[c % s.width] += 1
		var parts := PackedStringArray()
		for x in range(1, s.width - 1):
			parts.append("%d:%d/%.2fe/%d" % [x, q_row[x], float(q_row[x]) * 8.0 / float(FixedMath.FRAC_ONE), n_row[x]])
		print("ROW %d (x:q/eighths/count) %s" % [y, " ".join(parts)])
		var front := 0
		var lo := -1
		var hi := 0
		var step := 0
		var step_at := 0
		for x in range(1, s.width - 1):
			if q_row[x] > 0:
				front = x
		for x in range(1, front + 1):
			hi = maxi(hi, q_row[x])
			lo = q_row[x] if lo < 0 else mini(lo, q_row[x])
			if x > 1 and absi(q_row[x] - q_row[x - 1]) > step:
				step = absi(q_row[x] - q_row[x - 1])
				step_at = x
		var front_step := q_row[front] if front > 0 else 0
		print("ROWSUM %d front col %d of %d | fill min %.2fe max %.2fe | largest step inside %.2fe at %d|%d | step at the front %.2fe" % [y, front,
			s.width - 2, float(lo) * 8.0 / float(FixedMath.FRAC_ONE), float(hi) * 8.0 / float(FixedMath.FRAC_ONE),
			float(step) * 8.0 / float(FixedMath.FRAC_ONE), step_at - 1, step_at, float(front_step) * 8.0 / float(FixedMath.FRAC_ONE)])
	print("LARGEST particle %d q at %s | over SIZE_MAX_Q (%d): %d" % [largest, largest_at, LiquidConstants.SIZE_MAX_Q, over])


func _prof(s: LiquidState, t: int) -> String:
	var parts := PackedStringArray()
	var counts := PackedStringArray()
	var floor_parts := PackedStringArray()
	for x in range(1, s.width - 1):
		var a := 0
		var n := 0
		var f := 0
		for i in range(s.live):
			var q := s.particle(i, LiquidConstants.W_AMOUNT)
			if q <= 0:
				continue
			var c := s.cell_of_particle(i)
			if c == (s.height - 3) * s.width + x:
				a += q
				n += 1
			elif c == (s.height - 2) * s.width + x:
				f += q
		parts.append(str(a / 1024))
		counts.append(str(n))
		floor_parts.append(str(f / 1024))
	return "PROF %d | top %s | n %s | floor %s" % [t, " ".join(parts), " ".join(counts), " ".join(floor_parts)]
