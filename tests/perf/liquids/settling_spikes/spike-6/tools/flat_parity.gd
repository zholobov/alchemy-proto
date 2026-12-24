extends SceneTree
## Spike 6: the flat settle stage's device form (liq_flat_plan, liq_flat_apply)
## against the twin's LiqSettleFlat, phase by phase and the stage whole, on one
## uploaded state, compared word for word (the count of differing words over
## every array of the state, the scalars and the changed flag). Windowed (needs a
## device). Run from the worktree through tests/godot_safe.sh:
##   -- [loudx] [states] [poured] [fill] [crowd] [repeat]
## poured: poured on the device (the tree's law) to the hash point of tick 57,
## the twin's stages to the settle stage on a copy; fill: the same at tick 52;
## crowd: one cell of 64 and of 256 slivers (crowd_scale's form); states: every
## state of LiquidSettleStates.cases(). Without `loudx` the arm is F9, with it
## F9 + loudx. `repeat` runs each device check twice and compares the two.

const T := preload("res://tests/integration/liquids/test_liquid_scenarios_gpu.gd")
const C := preload("res://tests/integration/liquids/liquid_scenarios_96.gd")
const F9 := "flat,change,both,paceup,paydue"
const POS_ONE := FixedMath.POS_ONE
var _started := false
var _flat := "liq_flat"
var _repeat := false
var _total_runs := 0
var _total_diff := 0
var _repeat_diff := 0
var _moved_total := 0
var _tree_course := false
var _arm := ""
var _moved_runs := 0


func _process(_delta: float) -> bool:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return true
	if _started:
		return false
	_started = true
	var args := OS.get_cmdline_user_args()
	var arm := F9
	if args.has("loudx"):
		arm += ",loudx"
		_flat = "liq_flatx"
	_repeat = args.has("repeat")
	_tree_course = args.has("tree_course")
	_arm = arm
	LiqSpike.set_arm(arm)
	print("FLAT arm %s, stage names %s_<phase> and %s" % [arm, _flat, _flat])
	var began := Time.get_ticks_msec()
	if args.has("poured"):
		_scene("poured", 57)
	if args.has("fill"):
		_scene("fill", 52)
	if args.has("crowd"):
		for count in [64, 256]:
			_crowd_case(count)
	if args.has("states"):
		_states()
	print("FLAT TOTAL runs %d (in %d of them the twin changed particle words, %d words in all), differing words %d, repeat differences %d, %d ms (load %s)" % [_total_runs, _moved_runs, _moved_total, _total_diff, _repeat_diff,
		Time.get_ticks_msec() - began, TestLiquidParityTick.load_average()])
	quit(0)
	return false


static func diff_count(a: LiquidState, b: LiquidState) -> Array:
	## [the count of differing words, the first few "array[index]: twin x, gpu y"].
	if a == null or b == null:
		return [-1, ["a state is missing"]]
	var n := 0
	var first: Array[String] = []
	for key in LiquidGpuFrame.SCALARS:
		if a.get(key) != b.get(key):
			n += 1
			if first.size() < 6:
				first.append("%s: twin %s, gpu %s" % [key, str(a.get(key)), str(b.get(key))])
	var rows := LiquidGpuFrame.buffer_rows(a.width, a.height, a.sub_cap, LiquidGpuFrame.capacity_of(a.width, a.height))
	for row: Array in rows:
		var name: String = row[0]
		var x: Variant = a.get(name)
		var y: Variant = b.get(name)
		if x == null or y == null:
			continue
		if x == y:
			continue
		var size := mini(x.size(), y.size())
		if name == LiquidGpuFrame.PARTICLES:
			size = mini(size, a.live * LiquidConstants.PARTICLE_WORDS)
		elif name == LiquidGpuFrame.CELL_PARTICLES:
			size = mini(size, a.cell_start[a.cell_count])
		for w in range(size):
			if x[w] != y[w]:
				n += 1
				if first.size() < 6:
					if name == LiquidGpuFrame.PARTICLES:
						first.append("particle %d word %d: twin %d, gpu %d" % [w / LiquidConstants.PARTICLE_WORDS, w % LiquidConstants.PARTICLE_WORDS, x[w], y[w]])
					else:
						first.append("%s[%d]: twin %d, gpu %d" % [name, w, x[w], y[w]])
	return [n, first]


func _check(gpu: LiquidGpuSolver, s: LiquidState, label: String) -> void:
	## Each phase alone (the lists, the plan, the apply) and the stage whole,
	## the device against the twin on copies of s.
	var names: Array[String] = []
	for phase in range(LiqSettle.PHASES):
		names.append("%s_%d" % [_flat, phase])
	names.append(_flat)
	var line := PackedStringArray()
	var case_diff := 0
	for stage in names:
		var twin := LiquidParity.copy_of(s)
		if stage == _flat:
			LiqSettleFlat.run(twin)
		else:
			LiqCellLists.run(twin)
			LiqSettleFlat.run_phase(twin, int(stage.substr(stage.length() - 1)), 0, null)
		gpu.upload_state(LiquidParity.copy_of(s))
		var t0 := Time.get_ticks_usec()
		gpu.run_stage(stage)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		var got := gpu.download_state()
		var d := diff_count(twin, got)
		_total_runs += 1
		_total_diff += maxi(0, int(d[0]))
		case_diff += maxi(0, int(d[0]))
		var moved := 0
		for w in range(mini(s.live, twin.live) * LiquidConstants.PARTICLE_WORDS):
			if s.particles[w] != twin.particles[w]:
				moved += 1
		_moved_total += moved
		if moved > 0:
			_moved_runs += 1
		line.append("%s %d (the twin changed %d particle words; %.1f ms)" % [stage, d[0], moved, ms])
		if int(d[0]) != 0:
			print("FLAT_DIFF %s %s: %s" % [label, stage, str(d[1])])
		if _repeat:
			gpu.upload_state(LiquidParity.copy_of(s))
			gpu.run_stage(stage)
			var again := diff_count(got, gpu.download_state())
			_repeat_diff += maxi(0, int(again[0]))
			line.append("repeat %d" % again[0])
	print("FLAT %s: differing words %d | %s" % [label, case_diff, " | ".join(line)])


func _scene(scene_name: String, at_tick: int) -> void:
	var row: Array = []
	for r: Array in T.SCENES:
		if r[0] == scene_name:
			row = r
	# The device's substep rows are formed at setup from LiqSpike's arm: under
	# `tree_course` the scene runs to the tick under the tree's law, else under
	# the arm's flat stage.
	var course := "the tree's law" if _tree_course else "the arm's flat stage"
	if _tree_course:
		LiqSpike.set_arm("")
	var t := T.scene(scene_name)
	var run := C.begin(t, row[2])
	var gpu := TestLiquidParityBoundary.on_device(t)
	LiqSpike.set_arm(_arm)
	if not gpu.available():
		print("FLAT %s: no device" % scene_name)
		return
	var index := -1
	var t0 := Time.get_ticks_msec()
	while index < at_tick:
		var at := C.advance(t, run)
		index = at["tick"]
	var s0 := gpu.download_state()
	var tw := LiquidParity.copy_of(s0)
	for stage: Array in LiquidParityScenes.twin_stages():
		if stage[0] == "liq_settle":
			break
		(stage[1] as Callable).call(tw)
	var live := 0
	for i in range(tw.live):
		if tw.particle(i, LiquidConstants.W_AMOUNT) > 0:
			live += 1
	print("FLAT %s at the hash point of tick %d after %d ms (%s on the device); slots %d, live particles %d" % [scene_name, index,
		Time.get_ticks_msec() - t0, course, tw.live, live])
	_check(gpu, tw, "%s tick %d" % [scene_name, index])
	gpu.cleanup()


func _crowd(count: int) -> LiquidState:
	var s := LiquidReadbackStates.blank(16, 16)
	var cell := 8 * 16 + 8
	var keys := LiquidReadbackStates.CROWD_KEYS
	for n in range(count):
		var key: Array = keys[n % keys.size()]
		var amount := 0 if n % 50 == 49 else 1000 + n % 7
		var i := LiquidReadbackStates.put(s, cell, key[0], key[1], amount, (1 << 20) + n)
		var base := i * LiquidConstants.PARTICLE_WORDS
		s.particles[base + LiquidConstants.W_POS_X] = 8 * POS_ONE + LiquidParityScenes.draw(21, n, POS_ONE)
		s.particles[base + LiquidConstants.W_POS_Y] = 8 * POS_ONE + LiquidParityScenes.draw(22, n, POS_ONE)
		if n % 3 == 0:
			s.particles[base + LiquidConstants.W_SOLUTE_A] = 5
			s.particles[base + LiquidConstants.W_SOLUTE_AMT_A] = 10 + n % 11
		if n % 4 == 0:
			s.particles[base + LiquidConstants.W_SOLUTE_B] = 7
			s.particles[base + LiquidConstants.W_SOLUTE_AMT_B] = 20 + n % 13
	return s


func _crowd_case(count: int) -> void:
	var s := _crowd(count)
	for stage: Array in LiquidParityScenes.twin_stages():
		if stage[0] == "liq_settle":
			break
		(stage[1] as Callable).call(s)
	var gpu := LiquidGpuSolver.new()
	gpu.setup(s.width, s.height, LiquidTestHelpers.props(), LiquidParityScenes.HAND_SEED)
	if not gpu.available():
		print("FLAT crowd %d: no device" % count)
		return
	_check(gpu, s, "crowd %d" % count)
	gpu.cleanup()


func _states() -> void:
	var solvers := {}
	var cases := LiquidSettleStates.cases()
	var bad := 0
	for row: Dictionary in cases:
		var s: LiquidState = row["state"]
		var props: CellProps = row["props"]
		if props.density_q.size() > 24:
			print("FLAT state %s: sub_cap %d is past the plan's FLAT_CLASSES 24" % [row["name"], props.density_q.size()])
		var key := TestLiquidParityStages.settle_key(s, props)
		if not solvers.has(key):
			var made := LiquidGpuSolver.new()
			made.setup(s.width, s.height, props, 0)
			solvers[key] = made
		var gpu: LiquidGpuSolver = solvers[key]
		if not gpu.available():
			print("FLAT state %s: no device" % row["name"])
			bad += 1
			continue
		_check(gpu, s, "state %s" % row["name"])
	print("FLAT states: %d cases on %d solvers, %d without a device" % [cases.size(), solvers.size(), bad])
	for key: String in solvers:
		(solvers[key] as LiquidGpuSolver).cleanup()
