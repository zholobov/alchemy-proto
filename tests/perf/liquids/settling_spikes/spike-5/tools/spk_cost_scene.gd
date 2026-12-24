extends SceneTree
## Spike 5: the flat stage's steps on the states the Task 20 cost probe
## counted the tree's stage on (its cost_scene.gd: poured at the hash
## point of tick 57, fill at tick 52). The scene runs under the laws in
## the tree (LIQ_SPIKE unset) to the tick; the state is copied, the
## twin's stages run on the copy up to the settle stage, and then the
## flat stage's four phases run on it under the arm SPK_ARM names
## (default flat,near,xchange), each phase's steps printed.
##   SPK_ARM=flat,near,xchange timeout 900 godot --path . --headless --script <this file> -- poured 57 < /dev/null

const T := preload("res://tests/integration/liquids/test_liquid_scenarios_gpu.gd")
const C := preload("res://tests/integration/liquids/liquid_scenarios_96.gd")
var _started := false


func _process(_delta: float) -> bool:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return true
	if _started:
		return false
	_started = true
	var args := OS.get_cmdline_user_args()
	var scene_name := args[0]
	var at_tick := int(args[1])
	var row: Array = []
	for r: Array in T.SCENES:
		if r[0] == scene_name:
			row = r
	var t := T.scene(scene_name)
	var run := C.begin(t, row[2])
	var index := -1
	while index < at_tick:
		var at := C.advance(t, run)
		index = at["tick"]
	var s0 := C.state_of(t)
	var tw := LiquidParity.copy_of(s0)
	for stage: Array in LiquidParityScenes.twin_stages():
		if stage[0] == "liq_settle":
			break
		(stage[1] as Callable).call(tw)
	var per_cell := {}
	var live := 0
	for i in range(tw.live):
		if tw.particle(i, LiquidConstants.W_AMOUNT) > 0:
			live += 1
			var c := tw.cell_of_particle(i)
			per_cell[c] = int(per_cell.get(c, 0)) + 1
	var most := 0
	for c: int in per_cell:
		most = maxi(most, int(per_cell[c]))
	print("COST %s at the hash point of tick %d (the tree's laws to here): live %d, cells holding particles %d, most in one cell %d" % [scene_name,
		index, live, per_cell.size(), most])
	var arm := OS.get_environment("SPK_ARM")
	if arm.is_empty():
		arm = "flat,near,xchange"
	# The tree's stage on a copy, for its own tally beside the flat stage's.
	var by_tree := LiquidParity.copy_of(tw)
	var tree_tally := LiqSettleTally.new()
	var t0 := Time.get_ticks_usec()
	for phase in range(4):
		LiqCellLists.run(by_tree)
		LiqSettle.run_phase(by_tree, phase, 0, tree_tally)
	var tree_us := Time.get_ticks_usec() - t0
	print("COST %s the tree's stage (twin): taken %s, valuations most %d, %.1f ms (side figure)" % [scene_name, str(tree_tally.taken),
		tree_tally.valuations_most, tree_us / 1000.0])
	LiqSpike.set_arm(arm)
	var tally := LiqSettleTally.new()
	var sum := 0
	var most_thread := 0
	var flat_us := 0
	var per_most := 0
	var per_at := 0
	for phase in range(4):
		var before := tw.particles.duplicate()
		LiqCellLists.run(tw)
		LiqSpike.reset()
		t0 = Time.get_ticks_usec()
		LiqSettleFlat.run_phase(tw, phase, 0, tally)
		flat_us += Time.get_ticks_usec() - t0
		LiqSpike.end_substep()
		var changed := 0
		for w in range(tw.live * LiquidConstants.PARTICLE_WORDS):
			if before[w] != tw.particles[w]:
				changed += 1
		print("COST %s arm %s p%d: pair threads %d, steps sum %d, greatest of one thread %d (members most %d), particle threads %d, words changed %d" % [
			scene_name, arm, phase, LiqSpike.threads_total, LiqSpike.steps_total, LiqSpike.steps_most, LiqSpike.members_most, tw.live, changed])
		sum += LiqSpike.steps_total
		if LiqSpike.per_member_most > per_most:
			per_most = LiqSpike.per_member_most
			per_at = LiqSpike.per_member_at
		most_thread = maxi(most_thread, LiqSpike.steps_most)
	print("COST %s arm %s the four phases: steps sum %d, greatest of one thread %d, taken %s, twin %.1f ms (side figure)" % [scene_name, arm, sum,
		most_thread, str(tally.taken), flat_us / 1000.0])
	print("COST %s arm %s: the most steps a particle of its pair %d.%02d (a pair of %d particles)" % [scene_name, arm, per_most / 100, per_most % 100, per_at])
	quit(0)
	return false
