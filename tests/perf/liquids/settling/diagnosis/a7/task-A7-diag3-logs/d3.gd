extends SceneTree
## Diagnosis 3 driver (scratch copy, instrumented tree): runs a width box,
## or a variant, as settling_probe.gd runs a FORM_TWIN scene (a bare twin,
## a substep at a time, run_substeps(n % 12, 1), skip on, a tally handed
## in), and prints:
##   every --every ticks a T line: the hash at the tick's end, the state's
##     measures, the tick's substeps run, the stores of the tick by
##     stage/word (motion words that differ), the Jacobi flips and largest;
##   REP lines when a substep's end hash was seen before (exact cycle);
##   with --trace_from/--trace_to the substeps of those ticks in detail.
## Scenes: width:<w>:<liquid> (the probe's), box:<w>:<liquid>:<eighths>.
## --load=<file> --start=<tick> restores a save; --save_at=<tick>
## --save=<file> writes one at that tick's end.

const SUB := LiquidConstants.SUBSTEPS_PER_TICK
const KN := ["NONE", "MOVE_AB", "MOVE_BA", "SWAP", "EXCHANGE", "SHARE", "XSHARE", "CHANGE"]


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return
	var o := {}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			o[arg.substr(2, arg.find("=") - 2)] = arg.substr(arg.find("=") + 1)
	var scene := str(o.get("scene", "width:16:Oil"))
	var ticks := int(o.get("ticks", "100"))
	var every := int(o.get("every", "25"))
	var trace_from := int(o.get("trace_from", "-1"))
	var trace_to := int(o.get("trace_to", "-1"))
	var after_sleep := int(o.get("after_sleep", "3"))
	var save_at := int(o.get("save_at", "-1"))
	var start := int(o.get("start", "0"))
	var p := scene.split(":")
	var solver: LiquidTwinSolver
	if p[0] == "box":
		solver = SettlingScenes._width_box(int(p[1]), p[2], int(p[3]))
	else:
		solver = SettlingScenes.build_twin(scene)
	if o.has("load"):
		var f := FileAccess.open(str(o["load"]), FileAccess.READ)
		solver.load(f.get_var())
		f.close()
	var s := solver.state
	var tally := LiqSettleTally.new()
	solver.settle_tally = tally
	solver.settle_flags = 0
	print("=== d3 %s ticks %d from %d, %dx%d live %d hash %d ===" % [scene, ticks, start, s.width, s.height, s.live, solver.state_hash()])
	var seen := {}
	var tick_seen := {}
	var reps := 0
	var first_sleep := -1
	var asleep_run := 0
	var tick_counts := {}
	var tick_jac := 0
	var tick_jac_max := 0
	var tick_ran := 0
	var t0 := Time.get_ticks_msec()
	for n in range(start * SUB, (start + ticks) * SUB):
		var tick := n / SUB
		var tracing := tick >= trace_from and tick < trace_to
		s.dbg_trace_on = tracing
		s.dbg_trace = []
		s.dbg_jac_cells = {}
		s.dbg_counts = {}
		s.dbg_jac = 0
		s.dbg_jac_max = 0
		var ran0 := solver.substeps_run()
		var h0 := solver.state_hash() if tracing else 0
		solver.run_substeps(n % SUB, 1)
		var ran := solver.substeps_run() - ran0
		tick_ran += ran
		for k in s.dbg_counts:
			tick_counts[k] = int(tick_counts.get(k, 0)) + int(s.dbg_counts[k])
		tick_jac += s.dbg_jac
		tick_jac_max = maxi(tick_jac_max, s.dbg_jac_max)
		if ran > 0:
			var h := solver.state_hash()
			if seen.has(h):
				reps += 1
				if reps <= 20 or reps % 500 == 0:
					print("REP substep %d (tick %d sub %d) hash %d seen at substep %d: period %d substeps" % [n + 1, tick, n % SUB, h, seen[h], n + 1 - int(seen[h])])
			seen[h] = n + 1
			if tracing:
				_trace(s, n, h0, h)
		if (n + 1) % SUB == 0:
			var t := tick + 1
			var h := solver.state_hash()
			if ran == 0 and tick_ran == 0:
				asleep_run += 1
				if first_sleep < 0:
					first_sleep = t
			else:
				asleep_run = 0
			var m := SettlingMeasure.measure_state(s)
			var line := "T %d hash %d live %d above_max %d largest %d spread %d reached %d/%d moving %d nonzero %d | ran %d | jac %d max %d | %s | %d s" % [
				t, h, m["live"], m["above_max"], m["largest_q"], m["spread_q"], m["top_reached"], m["pool_columns"], m["moving"], m["nonzero"],
				tick_ran, tick_jac, tick_jac_max, _fmt(tick_counts), (Time.get_ticks_msec() - t0) / 1000]
			if o.has("watch"):
				var wi := int(o["watch"])
				line += " | W p%d cell %d pos %d %d vel %d %d carry %d %d amt %d" % [wi, s.cell_of_particle(wi), s.particle(wi, 0), s.particle(wi, 1),
					s.particle(wi, 2), s.particle(wi, 3), s.particle(wi, 12), s.particle(wi, 13), s.particle(wi, 6)]
			if tick_seen.has(h):
				line += " | TICKREP of tick %d" % tick_seen[h]
			tick_seen[h] = t
			if t % every == 0 or t <= 3 or (t >= trace_from and t <= trace_to) or (first_sleep == t):
				print(line)
				print(_prof(s, t))
			if o.has("save") and t == save_at:
				var f := FileAccess.open(str(o["save"]), FileAccess.WRITE)
				f.store_var(solver.save())
				f.close()
				print("SAVED tick %d to %s" % [t, o["save"]])
			tick_counts = {}
			tick_jac = 0
			tick_jac_max = 0
			tick_ran = 0
			if first_sleep >= 0 and asleep_run >= after_sleep:
				print(line)
				break
	print("END first_sleep %d taken %s reps %d hash %d" % [first_sleep, str(Array(tally.taken)), reps, solver.state_hash()])
	quit(0)


func _fmt(counts: Dictionary) -> String:
	var keys := counts.keys()
	keys.sort()
	var parts := PackedStringArray()
	for k in keys:
		parts.append("%s=%d" % [k, counts[k]])
	return " ".join(parts) if parts.size() > 0 else "-"


func _trace(s: LiquidState, n: int, h0: int, h: int) -> void:
	print("SUBSTEP %d (tick %d sub %d) hash %d -> %d jac %d max %d cells %s | %s" % [n + 1, n / SUB, n % SUB, h0, h, s.dbg_jac, s.dbg_jac_max,
		str(s.dbg_jac_cells.keys().slice(0, 12)), _fmt(s.dbg_counts)])
	for e: Array in s.dbg_trace:
		if e[0] == "cand":
			var a: int = e[2]
			var b: int = e[3]
			print("  cand %s a(%d,%d) b(%d,%d) i %d j %d giver %d recv %d gb %d rb %d amount %d dcomp %d dgrav %d" % [KN[e[1]], a % s.width, a / s.width,
				b % s.width, b / s.width, e[4], e[5], e[6], e[7], e[8], e[9], e[10], e[11], e[12]])
		else:
			var i: int = e[2]
			print("  sp %s p%d w%d %d -> %d cell %d sub %d" % [e[1], i, e[3], e[4], e[5], s.cell_of_particle(i), s.particle(i, LiquidConstants.W_SUBSTANCE)])


func _prof(s: LiquidState, t: int) -> String:
	## The row over the floor (y = height - 3) and the floor row (height -
	## 2): each column's amount in q / 1024; the over-floor row's least,
	## most, sum of |neighbour differences| (q) and the columns holding
	## any.
	var rows := []
	for y in [s.height - 3, s.height - 2]:
		var col := PackedInt64Array()
		col.resize(s.width - 2)
		for i in range(s.live):
			var a := s.particle(i, LiquidConstants.W_AMOUNT)
			var c := s.cell_of_particle(i)
			if a > 0 and c / s.width == y:
				col[c % s.width - 1] += a
		rows.append(col)
	var top: PackedInt64Array = rows[0]
	var lo := 1 << 40
	var hi := 0
	var tv := 0
	var held := 0
	var sq := 0
	var total := 0
	for x in range(top.size()):
		sq += top[x] * top[x] + rows[1][x] * rows[1][x]
		total += top[x]
		lo = mini(lo, top[x])
		hi = maxi(hi, top[x])
		if top[x] > 0:
			held += 1
		if x > 0:
			tv += absi(top[x] - top[x - 1])
	var parts := PackedStringArray()
	for x in range(top.size()):
		parts.append(str(top[x] / 1024))
	var fl := PackedStringArray()
	for x in range(top.size()):
		fl.append(str(rows[1][x] / 1024))
	return "PROF %d least %d most %d tv %d held %d total %d sq %d | top %s | floor %s" % [t, lo, hi, tv, held, total, sq, " ".join(parts), " ".join(fl)]
