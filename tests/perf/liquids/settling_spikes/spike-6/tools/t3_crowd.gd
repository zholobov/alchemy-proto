extends SceneTree
## Spike 6, T3: one cell of n slivers (task-20/scratch/crowd_scale.gd.txt's draw:
## the readback's crowded cell, the first n particles), after the twin's stages 1
## to 14, the cell lists rebuilt on the CPU and uploaded (crowd_scale's way); then
## phase 0 on the device: the flat stage's plan and apply as two dispatches, and
## the phase whole on the uploaded state again (liq_flat_0: the lists, the plan,
## the apply); and the tree's liq_settle_0 for the counts named with `tree:`.
## Three takes each, alternating; the device's flat phase 0 against the twin's.
##   -- <n> ... [tree:<n>,<n>...] [scaled] [treetakes:<k>]
## `scaled` lays spike 5's over-full form (tools/spk_crowd.gd's `scaled`: each
## sliver's amount times 1 200 / n, so every count holds the 1 200-sliver cell's
## amount); `treetakes` sets the tree's takes (default 3).

const POS_ONE := FixedMath.POS_ONE
const F9 := "flat,change,both,paceup,paydue"
const TAKES := 3
var _started := false
var _scaled := false
var _tree_takes := TAKES


func _process(_delta: float) -> bool:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return true
	if _started:
		return false
	_started = true
	LiqSpike.set_arm(F9)
	var tree_counts: Array[int] = []
	var counts: Array[int] = []
	for arg in OS.get_cmdline_user_args():
		if arg == "scaled":
			_scaled = true
			continue
		if arg.begins_with("treetakes:"):
			_tree_takes = int(arg.substr(10))
			continue
		if arg.begins_with("tree:"):
			for part in arg.substr(5).split(","):
				tree_counts.append(int(part))
		else:
			counts.append(int(arg))
	for count in counts:
		_one(count, tree_counts.has(count))
	quit(0)
	return false


func _crowd(count: int) -> LiquidState:
	var s := LiquidReadbackStates.blank(16, 16)
	var cell := 8 * 16 + 8
	var keys := LiquidReadbackStates.CROWD_KEYS
	for n in range(count):
		var key: Array = keys[n % keys.size()]
		var amount := 0 if n % 50 == 49 else ((1000 + n % 7) * 1200 / count if _scaled else 1000 + n % 7)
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


func _timed(gpu: LiquidGpuSolver, stage: String) -> float:
	var t0 := Time.get_ticks_usec()
	gpu.run_stage(stage)
	return (Time.get_ticks_usec() - t0) / 1000.0


func _one(count: int, with_tree: bool) -> void:
	var s := _crowd(count)
	for stage: Array in LiquidParityScenes.twin_stages():
		if stage[0] == "liq_settle":
			break
		(stage[1] as Callable).call(s)
	var up := LiquidParity.copy_of(s)
	LiqCellLists.run(up)
	var twin := LiquidParity.copy_of(up)
	LiqSettleFlat.run_phase(twin, 0, 0, null)
	var gpu := LiquidGpuSolver.new()
	gpu.setup(s.width, s.height, LiquidTestHelpers.props(), LiquidParityScenes.HAND_SEED)
	if not gpu.available():
		print("T3 crowd %d: no device" % count)
		return
	var plans: Array[float] = []
	var applies: Array[float] = []
	var wholes: Array[float] = []
	var trees: Array[float] = []
	var equal := ""
	for take in range(TAKES):
		gpu.upload_state(LiquidParity.copy_of(up))
		plans.append(_timed(gpu, "liq_flat_plan_0"))
		applies.append(_timed(gpu, "liq_flat_apply_0"))
		if take == 0:
			equal = LiquidParity.compare(twin, gpu.download_state())
		gpu.upload_state(LiquidParity.copy_of(up))
		wholes.append(_timed(gpu, "liq_flat_0"))
		if with_tree and take < _tree_takes:
			gpu.upload_state(LiquidParity.copy_of(up))
			trees.append(_timed(gpu, "liq_settle_0"))
	var live := 0
	for i in range(up.live):
		if up.particle(i, LiquidConstants.W_AMOUNT) > 0:
			live += 1
	var sums := PackedStringArray()
	var all := {"flat plan": plans, "flat apply": applies, "flat phase 0 with its lists": wholes, "tree liq_settle_0": trees}
	for what: String in all:
		var v: Array = all[what]
		if v.is_empty():
			continue
		v.sort()
		sums.append("%s least %.2f middle %.2f" % [what, v[0], v[v.size() / 2]])
	var both := []
	for k in range(plans.size()):
		both.append(plans[k] + applies[k])
	both.sort()
	var fill := 0
	for i in range(up.live):
		fill += up.particle(i, LiquidConstants.W_AMOUNT)
	print("T3 crowd %s%d (%d live slivers, %d q in the cell), phase 0 over %d takes: %s; flat plan + apply least %.2f middle %.2f; the flat phase against the twin's: %s; load %s" % [
		"scaled " if _scaled else "", count, live, fill, TAKES, "; ".join(sums), both[0], both[both.size() / 2], equal, TestLiquidParityTick.load_average()])
	gpu.cleanup()
