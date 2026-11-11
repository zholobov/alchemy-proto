class_name TestLiquidDispatchPlan
extends RefCounted
## Unit tests for the GPU solver's dispatch plan (liquids design
## 2026-11-02, sections 6.1 and 13; exact S1; plan Task 18):
## LiquidDispatchPlan, which stages a substep runs, the dispatches each is
## made of and the workgroups a dispatch covers. Static, with no device.
## The suite was part of test_liquid_gpu_frame.gd until the plan left the
## solver's file for its own (Task 18's fix round 1, 2026-11-11). Every
## expected value is an integer or a string, compared by equality and
## derived by hand in its test's comment (exact T1).

const H := preload("res://tests/unit/cell_test_helpers.gd")


static func run_tests() -> Array:
	return [
		_test_dispatches_and_groups(),
	]


static func _test_dispatches_and_groups() -> Dictionary:
	## The stages as dispatches (plan Task 18; exact S1). The stages of a
	## substep that are built, LiquidDispatchPlan.SUBSTEP_STAGES, are the
	## twin's first ten classes in the driver's order: clear, the cell
	## lists, particle to grid, normalise, mass (3b), density (3c), wall
	## zero, save, gravity, divergence. dispatches_of gives each its
	## dispatches as [stage file, part, what the dispatch covers]: the cell
	## lists are five, the file liq_cell_lists' four parts (the entries of
	## cell_start zeroed, the particles counted, the prefix sum by one
	## group, the particles scattered) and liq_cell_sort over the nodes;
	## the mass is part 1 of liq_p2g over the particles and the density
	## part 1 of liq_normalise over the nodes, the two classes ruling R24
	## split off sharing the files they came from; the scatter and the
	## sort are stages of their own for the parity harness; a name that is
	## no stage has no dispatch. Every stage file is dispatched and
	## nothing else is, and every part is one the solver has a push block
	## for (under PARTS). groups_of: the nodes of a 16x12 grid are 17 by 13,
	## two groups of 16 by one; of 96x72, 97 by 73, seven by five; of
	## 15x15, 16 by 16, one group; 61 particles are one group of 64, 64 one,
	## 65 two and none still one (the device refuses a dispatch of no
	## group); the 193 entries of a 16x12 grid's cell_start are four
	## groups, the 64 of a 9x7 grid one and the 65 of an 8x8 grid two; a
	## serial walk is one group. Break: run the density before the mass,
	## dispatch the sort before the scatter, cover the cells instead of
	## the nodes (the last row of v faces is never written), or round a
	## group count down.
	var expected_stages := PackedStringArray(["liq_clear", "liq_cell_lists", "liq_p2g", "liq_normalise", "liq_mass", "liq_density",
		"liq_wall_zero", "liq_save_vel", "liq_gravity", "liq_divergence"])
	var nodes := LiquidDispatchPlan.OVER_NODES
	var particles := LiquidDispatchPlan.OVER_PARTICLES
	var entries := LiquidDispatchPlan.OVER_ENTRIES
	var one := LiquidDispatchPlan.OVER_ONE
	var scatter := [["liq_cell_lists", 0, entries], ["liq_cell_lists", 1, particles], ["liq_cell_lists", 2, one], ["liq_cell_lists", 3, particles]]
	var expected_rows := {
		"liq_clear": [["liq_clear", 0, nodes]], "liq_cell_scatter": scatter, "liq_cell_sort": [["liq_cell_sort", 0, nodes]],
		"liq_cell_lists": scatter + [["liq_cell_sort", 0, nodes]], "liq_p2g": [["liq_p2g", 0, particles]],
		"liq_normalise": [["liq_normalise", 0, nodes]], "liq_mass": [["liq_p2g", 1, particles]], "liq_density": [["liq_normalise", 1, nodes]],
		"liq_wall_zero": [["liq_wall_zero", 0, nodes]], "liq_save_vel": [["liq_save_vel", 0, nodes]], "liq_gravity": [["liq_gravity", 0, nodes]],
		"liq_divergence": [["liq_divergence", 0, nodes]], "liq_no_such_stage": [], "": [],
	}
	var wrong := PackedStringArray()
	var files := {}
	for stage_name: String in expected_rows:
		var rows := LiquidDispatchPlan.dispatches_of(stage_name)
		if rows != expected_rows[stage_name]:
			wrong.append("%s: %s" % [stage_name, str(rows)])
		for row in rows:
			files[row[0]] = true
			var part: int = row[1]
			if part < 0 or part >= LiquidDispatchPlan.PARTS:
				wrong.append("%s: part %d is not one of the solver's %d push blocks" % [stage_name, part, LiquidDispatchPlan.PARTS])
	var dispatched := PackedStringArray(files.keys())
	dispatched.sort()
	var listed := PackedStringArray(LiquidDispatchPlan.STAGE_FILES)
	listed.sort()
	var groups: Array = [
		LiquidDispatchPlan.groups_of(nodes, 16, 12, 61), LiquidDispatchPlan.groups_of(nodes, 96, 72, 0), LiquidDispatchPlan.groups_of(nodes, 15, 15, 0),
		LiquidDispatchPlan.groups_of(particles, 16, 12, 61), LiquidDispatchPlan.groups_of(particles, 16, 12, 64),
		LiquidDispatchPlan.groups_of(particles, 16, 12, 65), LiquidDispatchPlan.groups_of(particles, 16, 12, 0),
		LiquidDispatchPlan.groups_of(entries, 16, 12, 61), LiquidDispatchPlan.groups_of(entries, 9, 7, 0), LiquidDispatchPlan.groups_of(entries, 8, 8, 0),
		LiquidDispatchPlan.groups_of(one, 16, 12, 61),
	]
	var expected_groups: Array = [PackedInt32Array([2, 1]), PackedInt32Array([7, 5]), PackedInt32Array([1, 1]),
		PackedInt32Array([1, 1]), PackedInt32Array([1, 1]), PackedInt32Array([2, 1]), PackedInt32Array([1, 1]),
		PackedInt32Array([4, 1]), PackedInt32Array([1, 1]), PackedInt32Array([2, 1]), PackedInt32Array([1, 1])]
	var ok := (LiquidDispatchPlan.SUBSTEP_STAGES == expected_stages and wrong.is_empty() and dispatched == listed and listed.size() > 0
		and groups == expected_groups)
	var msg := "expected the substep's stages %s, the dispatches of the fourteen names as written, every stage file dispatched and no other (%s), and the groups %s; got the stages %s, wrong %s, dispatched %s, groups %s" % [
		str(expected_stages), str(listed), str(expected_groups), str(LiquidDispatchPlan.SUBSTEP_STAGES), str(wrong), str(dispatched), str(groups)]
	return H.result("gpu_dispatches_and_groups", ok, msg)
