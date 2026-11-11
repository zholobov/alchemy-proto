class_name TestLiquidDispatchPlan
extends RefCounted
## Unit tests for the GPU solver's dispatch plan (liquids design
## 2026-11-02, sections 6.1, 6.3 and 13; exact S1 and S2; plan Tasks 18
## and 19): LiquidDispatchPlan, which stages a substep runs, the
## dispatches each is made of, the uniform set each runs on and the
## workgroups a dispatch covers. Static, with no device.
## The suite was part of test_liquid_gpu_frame.gd until the plan left the
## solver's file for its own (Task 18's fix round 1, 2026-11-11). Every
## expected value is an integer or a string, compared by equality and
## derived by hand in its test's comment (exact T1).

const H := preload("res://tests/unit/cell_test_helpers.gd")


static func run_tests() -> Array:
	return [
		_test_dispatches_and_groups(),
		_test_jacobi_rows(),
	]


static func _test_dispatches_and_groups() -> Dictionary:
	## The stages as dispatches (plan Tasks 18 and 19; exact S1). The stages
	## of a substep that are built, LiquidDispatchPlan.SUBSTEP_STAGES, are
	## the twin's first fifteen classes in the driver's order: clear, the
	## cell lists, particle to grid, normalise, mass (3b), density (3c),
	## wall zero, save, gravity, divergence, then the pressure solve, the
	## gradient, the extrapolation, the viscosity and the wall zero again
	## (stage 12 is stage 4's pass and carries its name). dispatches_of
	## gives each its dispatches as [stage file, part, what the dispatch
	## covers, which uniform set]: the cell lists are five, the file
	## liq_cell_lists' four parts (the entries of cell_start zeroed, the
	## particles counted, the prefix sum by one group, the particles
	## scattered) and liq_cell_sort over the nodes; the mass is part 1 of
	## liq_p2g over the particles and the density part 1 of liq_normalise
	## over the nodes, the two classes ruling R24 split off sharing the
	## files they came from; the scatter and the sort are stages of their
	## own for the parity harness; the pressure solve is jacobi_rows at
	## JACOBI_ITERATIONS (plan_jacobi_rows holds its rows); the gradient is
	## one dispatch over the nodes; the extrapolation is parts 0 and 1 of
	## liq_extrapolate, a dispatch a pass, as many as the twin's
	## LiqExtrapolate.PASSES = 2; the viscosity is parts 0 and 1 of
	## liq_viscosity, the copy and the update; a name that is no stage has
	## no dispatch. Every dispatch but the solve's runs on the set its
	## file declares. Every stage file is dispatched and nothing else is,
	## every part is one the solver has a push block for (under PARTS),
	## and only a file of EXCHANGED is dispatched on an exchanged set.
	## groups_of: the nodes of a 16x12 grid are 17 by 13, two groups of 16
	## by one; of 96x72, 97 by 73, seven by five; of 15x15, 16 by 16, one
	## group; 61 particles are one group of 64, 64 one, 65 two and none
	## still one (the device refuses a dispatch of no group); the 193
	## entries of a 16x12 grid's cell_start are four groups, the 64 of a
	## 9x7 grid one and the 65 of an 8x8 grid two; a serial walk is one
	## group. Break: run the density before the mass, dispatch the sort
	## before the scatter, run the viscosity's update before its copy,
	## give the extrapolation one pass, cover the cells instead of the
	## nodes (the last row of v faces is never written), or round a group
	## count down.
	var expected_stages := PackedStringArray(["liq_clear", "liq_cell_lists", "liq_p2g", "liq_normalise", "liq_mass", "liq_density",
		"liq_wall_zero", "liq_save_vel", "liq_gravity", "liq_divergence", "liq_jacobi", "liq_gradient", "liq_extrapolate", "liq_viscosity",
		"liq_wall_zero"])
	var nodes := LiquidDispatchPlan.OVER_NODES
	var particles := LiquidDispatchPlan.OVER_PARTICLES
	var entries := LiquidDispatchPlan.OVER_ENTRIES
	var one := LiquidDispatchPlan.OVER_ONE
	var declared := LiquidDispatchPlan.SET_DECLARED
	var scatter := [["liq_cell_lists", 0, entries, declared], ["liq_cell_lists", 1, particles, declared], ["liq_cell_lists", 2, one, declared],
		["liq_cell_lists", 3, particles, declared]]
	var expected_rows := {
		"liq_clear": [["liq_clear", 0, nodes, declared]], "liq_cell_scatter": scatter, "liq_cell_sort": [["liq_cell_sort", 0, nodes, declared]],
		"liq_cell_lists": scatter + [["liq_cell_sort", 0, nodes, declared]], "liq_p2g": [["liq_p2g", 0, particles, declared]],
		"liq_normalise": [["liq_normalise", 0, nodes, declared]], "liq_mass": [["liq_p2g", 1, particles, declared]],
		"liq_density": [["liq_normalise", 1, nodes, declared]], "liq_wall_zero": [["liq_wall_zero", 0, nodes, declared]],
		"liq_save_vel": [["liq_save_vel", 0, nodes, declared]], "liq_gravity": [["liq_gravity", 0, nodes, declared]],
		"liq_divergence": [["liq_divergence", 0, nodes, declared]],
		"liq_jacobi": LiquidDispatchPlan.jacobi_rows(LiquidConstants.JACOBI_ITERATIONS),
		"liq_gradient": [["liq_gradient", 0, nodes, declared]],
		"liq_extrapolate": [["liq_extrapolate", 0, nodes, declared], ["liq_extrapolate", 1, nodes, declared]],
		"liq_viscosity": [["liq_viscosity", 0, nodes, declared], ["liq_viscosity", 1, nodes, declared]],
		"liq_no_such_stage": [], "": [],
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
			if row[3] != declared and not LiquidDispatchPlan.EXCHANGED.has(row[0]):
				wrong.append("%s: %s is dispatched on an exchanged set it does not have" % [stage_name, row[0]])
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
	var passes := LiquidDispatchPlan.dispatches_of("liq_extrapolate").size()
	var ok := (LiquidDispatchPlan.SUBSTEP_STAGES == expected_stages and wrong.is_empty() and dispatched == listed and listed.size() > 0
		and groups == expected_groups and passes == LiqExtrapolate.PASSES and LiqExtrapolate.PASSES == 2)
	var msg := "expected the substep's stages %s, the dispatches of the eighteen names as written, every stage file dispatched and no other (%s), as many dispatches of the extrapolation as the twin's PASSES = 2, and the groups %s; got the stages %s, wrong %s, dispatched %s, %d passes for the twin's %d, groups %s" % [
		str(expected_stages), str(listed), str(expected_groups), str(LiquidDispatchPlan.SUBSTEP_STAGES), str(wrong), str(dispatched), passes,
		LiqExtrapolate.PASSES, str(groups)]
	return H.result("plan_dispatches_and_groups", ok, msg)


static func _test_jacobi_rows() -> Dictionary:
	## The pressure solve's dispatches and its two buffers (design 6.1
	## stage 8 and 6.3; exact S2; plan Task 19). The twin's
	## LiqJacobi.run(s, n) makes n sweeps, each reading one pressure buffer
	## and writing the other, src and dst changing places after every
	## sweep from src = p, and after an odd count copies p_next into p, so
	## that p holds the result. jacobi_rows(n) is that as dispatches: sweep
	## k is part 0 of liq_jacobi over the nodes, on the declared set (p
	## read, p_next written) for an even k and on the exchanged set (the
	## two bound to each other's names: p_next read, p written) for an odd
	## k; after an odd count one more dispatch, part 1 on the declared set,
	## the copy. By hand: no row for 0 sweeps (and none for -1); one sweep
	## is [declared] and the copy; two are [declared, exchanged], the
	## second writing p; three are [declared, exchanged, declared] and the
	## copy. The file's exchanged set swaps p and p_next and no other file
	## has one. At the count in force, JACOBI_ITERATIONS: as many sweeps,
	## the sets alternating from the declared one, and the dispatch that
	## leaves the result in the buffer p is the last: a sweep on the
	## exchanged set after an even count, the copy after an odd one; one
	## count more has one row more of each kind, so the two parities are
	## both read whatever the constant is. Break: start on the exchanged
	## set (the first sweep reads p_next, which holds no pressure), run
	## every sweep on one set (each sweep reads the pressure of two sweeps
	## before), leave the copy out (after an odd count p holds the sweep
	## before the last), or copy after an even count too.
	var nodes := LiquidDispatchPlan.OVER_NODES
	var declared := LiquidDispatchPlan.SET_DECLARED
	var exchanged := LiquidDispatchPlan.SET_EXCHANGED
	var sweep_a := ["liq_jacobi", 0, nodes, declared]
	var sweep_b := ["liq_jacobi", 0, nodes, exchanged]
	var copy := ["liq_jacobi", 1, nodes, declared]
	var cases: Array[Array] = [
		[-1, []], [0, []], [1, [sweep_a, copy]], [2, [sweep_a, sweep_b]], [3, [sweep_a, sweep_b, sweep_a, copy]],
	]
	var wrong := PackedStringArray()
	for row in cases:
		var n: int = row[0]
		var rows := LiquidDispatchPlan.jacobi_rows(n)
		if rows != row[1]:
			wrong.append("%d sweeps: %s" % [n, str(rows)])
	for n: int in [LiquidConstants.JACOBI_ITERATIONS, LiquidConstants.JACOBI_ITERATIONS + 1]:
		var rows := LiquidDispatchPlan.jacobi_rows(n)
		var odd := n % 2 == 1
		if rows.size() != n + (1 if odd else 0):
			wrong.append("%d sweeps: %d rows" % [n, rows.size()])
			continue
		for k in range(n):
			if rows[k] != (sweep_a if k % 2 == 0 else sweep_b):
				wrong.append("%d sweeps: sweep %d is %s" % [n, k, str(rows[k])])
		if rows[rows.size() - 1] != (copy if odd else sweep_b):
			wrong.append("%d sweeps: the last dispatch is %s" % [n, str(rows[rows.size() - 1])])
	var pairs := LiquidDispatchPlan.EXCHANGED
	var pair: Array = pairs.get("liq_jacobi", [])
	var ok := (wrong.is_empty() and declared != exchanged and pairs.size() == 1 and pair == ["p", "p_next"]
		and LiquidConstants.JACOBI_ITERATIONS > 0
		and LiquidDispatchPlan.dispatches_of("liq_jacobi") == LiquidDispatchPlan.jacobi_rows(LiquidConstants.JACOBI_ITERATIONS))
	var msg := "expected the rows of -1, 0, 1, 2 and 3 sweeps as written, those of JACOBI_ITERATIONS = %d and of one more as sweeps alternating from the declared set with the copy after an odd count alone, the stage's dispatches to be the rows of the count in force, and liq_jacobi the one file with an exchanged set, of p and p_next; got wrong %s, exchanged %s" % [
		LiquidConstants.JACOBI_ITERATIONS, str(wrong), str(pairs)]
	return H.result("plan_jacobi_rows", ok, msg)
