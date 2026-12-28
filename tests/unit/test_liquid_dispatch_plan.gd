class_name TestLiquidDispatchPlan
extends RefCounted
## Unit tests for the GPU solver's dispatch plan (liquids design
## 2026-11-02, sections 3, 6.1, 6.3, 6.4, 6.7, 7.3 and 13; exact S1 and
## S2; plan Tasks 18 to 21b): LiquidDispatchPlan, which stages a substep
## runs, the dispatches each is made of, the uniform set each runs on, the
## dispatches of a whole substep, of the boundary's readback and of its
## apply, and the workgroups a dispatch covers. Static, with no device.
## The suite was part of test_liquid_gpu_frame.gd until the plan left the
## solver's file for its own (Task 18's fix round 1, 2026-11-11). Every
## expected value is an integer or a string, compared by equality and
## derived by hand in its test's comment (exact T1).

const H := preload("res://tests/unit/cell_test_helpers.gd")


static func run_tests() -> Array:
	return [
		_test_dispatches_and_groups(),
		_test_jacobi_rows(),
		_test_substep_rows(),
		_test_apply_rows(),
		_test_settle_dispatches(),
		_test_layer_rows(),
	]


static func _test_dispatches_and_groups() -> Dictionary:
	## The stages as dispatches (plan Tasks 18 to 20; exact S1; the
	## settling plan's Task 20). The stages of a substep,
	## LiquidDispatchPlan.SUBSTEP_STAGES, are the twin's twenty classes in
	## the driver's order (LiquidTwinSolver._run_substep): clear, the cell
	## lists, particle to grid, normalise, mass (3b), density (3c), wall
	## zero, save, gravity, divergence, then the pressure solve, the
	## gradient, the extrapolation, the viscosity and the wall zero again
	## (stage 12 is stage 4's pass and carries its name), then grid to
	## particle, the buoyancy (13b), the advection, the settle stage (14b,
	## LiqSettle, between the advection and the conversion: the flat law's
	## stage whole, liq_settle_flat, since settling amendment 3's Task F9)
	## and the free-surface conversion.
	## dispatches_of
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
	## liq_viscosity, the copy and the update; stage 13 is part 0 of
	## liq_g2p and stage 13b its part 1 (the class ruling R20 added shares
	## the file of the stage it follows, as the mass shares liq_p2g), the
	## advection and the conversion a file each, all four over the
	## particles; the driver's three steps, which are no stage of
	## SUBSTEP_STAGES, are one group each: the spigot's stage (SPIGOT, the
	## file liq_spigot), the opening check of a call (OPEN, part 0 of the
	## file liq_turn) and the substep's turn (TURN, its part 1); a name
	## that is no stage has no dispatch. The boundary's readback (plan
	## Task 21a) is no stage of a substep and has its own list,
	## readback_rows, eight dispatches in the twin's order of
	## LiqMerge.run: the four parts of liq_merge_scatter (the scratch
	## cleared over the cells, which a stage reaches as the entries of
	## cell_start; the two solute claims and the scatter over the
	## particles), liq_merge_compact and liq_velocity_field over the
	## cells, and the two parts of liq_merge_escaped over the grid's rows
	## (a row's entries counted, then written); those four files are
	## READBACK_FILES, and with the apply's five (plan_apply_rows) they are
	## BOUNDARY_FILES. Every dispatch but the solve's runs on the set its
	## file declares. And one dispatch is the frame's own, of no substep
	## and no boundary (ruling R154 (1) of 2026-11-15): seal_row, the stamp
	## of a plain read, part 0 of liq_seal (SEAL_FILE) over one group; no
	## name of dispatches_of gives it (a stage run alone by a name is
	## never the stamp), so dispatches_of("liq_seal") is empty. Every stage
	## file is dispatched and nothing else is,
	## every part is one the solver has a push block for (under PARTS),
	## and only a file of EXCHANGED is dispatched on an exchanged set.
	## groups_of: the nodes of a 16x12 grid are 17 by 13, two groups of 16
	## by one; of 96x72, 97 by 73, seven by five; of 15x15, 16 by 16, one
	## group; 61 particles are one group of 64, 64 one, 65 two and none
	## still one (the device refuses a dispatch of no group); the 193
	## entries of a 16x12 grid's cell_start are four groups, the 64 of a
	## 9x7 grid one and the 65 of an 8x8 grid two; a serial walk is one
	## group; the 12 rows of a 16x12 grid are one group of 64, the 72 of
	## the sandbox's two, 64 rows one and 65 two; and a list of 61 items
	## the CPU handed is one group, of 65 two and of none still one. Break:
	## run the density before the mass, dispatch the sort before the
	## scatter, run the viscosity's update before its copy, leave the
	## settle stage out of the substep or put it after the conversion, give the
	## extrapolation one pass, cover the cells instead of the nodes (the
	## last row of v faces is never written), or round a group count down.
	var expected_stages := PackedStringArray(["liq_clear", "liq_cell_lists", "liq_p2g", "liq_normalise", "liq_mass", "liq_density",
		"liq_wall_zero", "liq_save_vel", "liq_gravity", "liq_divergence", "liq_jacobi", "liq_gradient", "liq_extrapolate", "liq_viscosity",
		"liq_wall_zero", "liq_g2p", "liq_buoyancy", "liq_advect", "liq_settle_flat", "liq_surface"])
	var nodes := LiquidDispatchPlan.OVER_NODES
	var particles := LiquidDispatchPlan.OVER_PARTICLES
	var entries := LiquidDispatchPlan.OVER_ENTRIES
	var one := LiquidDispatchPlan.OVER_ONE
	var by_rows := LiquidDispatchPlan.OVER_ROWS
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
		"liq_g2p": [["liq_g2p", 0, particles, declared]], "liq_buoyancy": [["liq_g2p", 1, particles, declared]],
		"liq_advect": [["liq_advect", 0, particles, declared]], "liq_surface": [["liq_surface", 0, particles, declared]],
		"liq_spigot": [["liq_spigot", 0, one, declared]], "liq_open": [["liq_turn", 0, one, declared]],
		"liq_turn": [["liq_turn", 1, one, declared]],
		"liq_no_such_stage": [], "": [], "liq_seal": [],
	}
	# The settle stage's names (the flat law's thirteen of amendment 3's Task F8, and the first law's five, which name no dispatch since
	# Task F9): their rows are written out by hand in plan_settle_dispatches, and the same hand rows stand here so that the files
	# liq_settle_plan and liq_settle_apply count among the files dispatched and the first law's file among none.
	for stage_name: String in settle_rows_by_hand():
		expected_rows[stage_name] = settle_rows_by_hand()[stage_name]
	# The apply's four stages: no row is held here (the expected rows are the plan's own, a thing compared with itself; plan_apply_rows
	# holds them by hand). The loop below takes their files for the list of the files dispatched and checks their parts.
	for stage_name: String in [LiquidDispatchPlan.APPLY, LiquidDispatchPlan.COMPACT, LiquidDispatchPlan.SPAWN, LiquidDispatchPlan.MERGE_SPLIT]:
		expected_rows[stage_name] = LiquidDispatchPlan.dispatches_of(stage_name)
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
	var readback := LiquidDispatchPlan.readback_rows()
	var expected_readback := [["liq_merge_scatter", 0, entries, declared], ["liq_merge_scatter", 1, particles, declared],
		["liq_merge_scatter", 2, particles, declared], ["liq_merge_scatter", 3, particles, declared],
		["liq_merge_compact", 0, entries, declared], ["liq_velocity_field", 0, entries, declared],
		["liq_merge_escaped", 0, by_rows, declared], ["liq_merge_escaped", 1, by_rows, declared]]
	if readback != expected_readback:
		wrong.append("the readback: %s" % str(readback))
	var boundary := {}
	for row in readback:
		files[row[0]] = true
		boundary[row[0]] = true
		var part: int = row[1]
		if part < 0 or part >= LiquidDispatchPlan.PARTS:
			wrong.append("the readback: part %d is not one of the solver's %d push blocks" % [part, LiquidDispatchPlan.PARTS])
	var seal := LiquidDispatchPlan.seal_row()
	if seal != ["liq_seal", 0, one, declared] or LiquidDispatchPlan.SEAL_FILE != "liq_seal":
		wrong.append("the stamp's row: %s of the file %s" % [str(seal), LiquidDispatchPlan.SEAL_FILE])
	files[seal[0]] = true
	# The layer's rows (plan Task 23b; plan_layer_rows holds them): liq_layer is dispatched there alone.
	for row in LiquidDispatchPlan.layer_rows():
		files[row[0]] = true
	var boundary_files := PackedStringArray(boundary.keys())
	boundary_files.sort()
	var listed_boundary := PackedStringArray(LiquidDispatchPlan.READBACK_FILES)
	listed_boundary.sort()
	if boundary_files != listed_boundary:
		wrong.append("the readback's files %s are not the files the readback dispatches, %s" % [str(listed_boundary), str(boundary_files)])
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
		LiquidDispatchPlan.groups_of(by_rows, 16, 12, 61), LiquidDispatchPlan.groups_of(by_rows, 96, 72, 0),
		LiquidDispatchPlan.groups_of(by_rows, 3, 64, 0), LiquidDispatchPlan.groups_of(by_rows, 3, 65, 0),
		LiquidDispatchPlan.groups_of(LiquidDispatchPlan.OVER_ITEMS, 16, 12, 61), LiquidDispatchPlan.groups_of(LiquidDispatchPlan.OVER_ITEMS, 16, 12, 65),
		LiquidDispatchPlan.groups_of(LiquidDispatchPlan.OVER_ITEMS, 16, 12, 0),
	]
	var expected_groups: Array = [PackedInt32Array([2, 1]), PackedInt32Array([7, 5]), PackedInt32Array([1, 1]),
		PackedInt32Array([1, 1]), PackedInt32Array([1, 1]), PackedInt32Array([2, 1]), PackedInt32Array([1, 1]),
		PackedInt32Array([4, 1]), PackedInt32Array([1, 1]), PackedInt32Array([2, 1]), PackedInt32Array([1, 1]),
		PackedInt32Array([1, 1]), PackedInt32Array([2, 1]), PackedInt32Array([1, 1]), PackedInt32Array([2, 1]),
		PackedInt32Array([1, 1]), PackedInt32Array([2, 1]), PackedInt32Array([1, 1])]
	var passes := LiquidDispatchPlan.dispatches_of("liq_extrapolate").size()
	var ok := (LiquidDispatchPlan.SUBSTEP_STAGES == expected_stages and wrong.is_empty() and dispatched == listed and listed.size() > 0
		and groups == expected_groups and passes == LiqExtrapolate.PASSES and LiqExtrapolate.PASSES == 2
		and [LiquidDispatchPlan.SPIGOT, LiquidDispatchPlan.OPEN, LiquidDispatchPlan.TURN] == ["liq_spigot", "liq_open", "liq_turn"])
	var msg := "expected the substep's stages %s, the dispatches of the names as written (the flat law's thirteen settle names among them, and none for the first law's five) (the driver's three named liq_spigot, liq_open and liq_turn; none for liq_seal), the files of the apply's four stages among the files dispatched (their rows are plan_apply_rows' to hold), the readback's eight dispatches over its four files, the stamp's one row [liq_seal, 0, one group, the declared set], every stage file dispatched and no other, the layer's rows counted (%s), as many dispatches of the extrapolation as the twin's PASSES = 2, and the groups %s; got the stages %s, wrong %s, dispatched %s, %d passes for the twin's %d, groups %s" % [
		str(expected_stages), str(listed), str(expected_groups), str(LiquidDispatchPlan.SUBSTEP_STAGES), str(wrong), str(dispatched), passes,
		LiqExtrapolate.PASSES, str(groups)]
	return H.result("plan_dispatches_and_groups", ok, msg)


static func _test_jacobi_rows() -> Dictionary:
	## The pressure solve's dispatches and its two buffers (design 6.1
	## stage 8, 6.3 and 6.4; exact S2; plan Task 19; the settling plan's
	## Task 16c, remedy A). The twin's LiqJacobi.run(s, n) makes n sweeps,
	## each reading one pressure buffer and writing the other, src and dst
	## changing places after every sweep from src = p, and after an odd
	## count copies p_next into p, so that p holds the result; its changed
	## flag is judged over the whole solve: sweep 0 compares nothing, a
	## sweep k >= 1 compares each store with the word it overwrites, and
	## the last sweep of an odd count compares each store with the word it
	## read. jacobi_rows(n) is that as dispatches of liq_jacobi over the
	## nodes, the part saying which comparison a dispatch makes: sweep 0
	## is part 0 on the declared set (p read, p_next written, nothing
	## compared); a sweep k >= 1 is part 2 (its store compared with the
	## word it overwrites) on the declared set for an even k and on the
	## exchanged set (the two bound to each other's names: p_next read, p
	## written) for an odd k; after an odd count one more dispatch, part 1
	## on the declared set, the copy, which compares p_next with p (the
	## last sweep of an odd count has an even index, so it read p and
	## wrote p_next: the twin's comparison of the store with the word
	## read). By hand: no row for 0 sweeps (and none for -1); one sweep is
	## [part 0 declared] and the copy; two are [part 0 declared, part 2
	## exchanged], the second writing p; three are [part 0 declared, part 2
	## exchanged, part 2 declared] and the copy. The file's exchanged set
	## swaps p and p_next and no other file has one. At the count in
	## force, JACOBI_ITERATIONS = 40: sweep 0 part 0 on the declared set,
	## sweeps 1 to 39 part 2 on the sets alternating from the exchanged
	## one, 40 rows, the last a sweep on the exchanged set; one count more,
	## 41: sweeps 0 to 40 as before, the last on the declared set, then
	## the copy, 42 rows; so the two parities are both read, and the
	## verdict's pin JACOBI_ITERATIONS == 40 holds the constant to the
	## count this hand derivation of 40 and 41 sweeps is written for.
	## Break: start on the exchanged set (the first sweep reads p_next,
	## which holds no pressure), run every sweep on one set
	## (each sweep reads the pressure of two sweeps before), leave the copy
	## out (after an odd count p holds the sweep before the last), copy
	## after an even count too, run sweep 0 as part 2 (it compares the
	## scratch an earlier substep left in p_next and sets the flag where
	## the twin's does not), or a later sweep as part 0 (an alternation
	## that ends on its other field leaves the flag clear).
	var nodes := LiquidDispatchPlan.OVER_NODES
	var declared := LiquidDispatchPlan.SET_DECLARED
	var exchanged := LiquidDispatchPlan.SET_EXCHANGED
	var first := ["liq_jacobi", 0, nodes, declared]
	var later_a := ["liq_jacobi", 2, nodes, declared]
	var later_b := ["liq_jacobi", 2, nodes, exchanged]
	var copy := ["liq_jacobi", 1, nodes, declared]
	var cases: Array[Array] = [
		[-1, []], [0, []], [1, [first, copy]], [2, [first, later_b]], [3, [first, later_b, later_a, copy]],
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
			var want: Array = first if k == 0 else (later_a if k % 2 == 0 else later_b)
			if rows[k] != want:
				wrong.append("%d sweeps: sweep %d is %s" % [n, k, str(rows[k])])
		if rows[rows.size() - 1] != (copy if odd else later_b):
			wrong.append("%d sweeps: the last dispatch is %s" % [n, str(rows[rows.size() - 1])])
	var pairs := LiquidDispatchPlan.EXCHANGED
	var pair: Array = pairs.get("liq_jacobi", [])
	var ok := (wrong.is_empty() and declared != exchanged and pairs.size() == 1 and pair == ["p", "p_next"]
		and LiquidConstants.JACOBI_ITERATIONS == 40 and LiquidDispatchPlan.PARTS > 2
		and LiquidDispatchPlan.dispatches_of("liq_jacobi") == LiquidDispatchPlan.jacobi_rows(LiquidConstants.JACOBI_ITERATIONS))
	var msg := "expected the rows of -1, 0, 1, 2 and 3 sweeps as written, those of JACOBI_ITERATIONS = 40 and of one more as part 0 on the declared set, then part 2 on the sets alternating from the exchanged one, with the copy (part 1, declared) after an odd count alone, the stage's dispatches to be the rows of the count in force, a part 2 within PARTS, and liq_jacobi the one file with an exchanged set, of p and p_next; got JACOBI_ITERATIONS %d, PARTS %d, wrong %s, exchanged %s" % [
		LiquidConstants.JACOBI_ITERATIONS, LiquidDispatchPlan.PARTS, str(wrong), str(pairs)]
	return H.result("plan_jacobi_rows", ok, msg)


static func _test_substep_rows() -> Dictionary:
	## The dispatches of a whole substep (design 6.1, 6.4 and 6.7; plan Task
	## 20; the settling plan's Task 20; amendment 3's Task F9), the twin's
	## _run_substep as the solver records it: substep_rows(false) is the
	## dispatches of the twenty stages in order and then the turn, and
	## substep_rows(true), with the spigot on, the same behind the spigot's
	## stage. By hand the stages are 14 dispatches for stages 1 to 7 (clear
	## 1, the cell lists 5, particle to grid 1, normalise 1, mass 1, density
	## 1, wall zero 1, save 1, gravity 1, divergence 1), JACOBI_ITERATIONS =
	## 40 sweeps, the gradient 1, the extrapolation 2, the viscosity 2, the
	## second wall zero 1: 60 for stages 1 to 12; then 3 for stages 13, 13b
	## and 14; the settle stage, 14b, the flat law's 28 (LiqSettle.PHASES =
	## 4 phases, each the five dispatches of the cell lists, the plan and
	## the apply: plan_settle_dispatches); and stage 15, 1: 60 + 3 + 28 + 1
	## = 92; with the turn 93, with the spigot 94. The first dispatch with
	## the spigot off is stage 1's, liq_clear part 0 over the nodes; with it
	## on it is the spigot's, one group, and stage 1's comes second; the
	## last is the turn, part 1 of liq_turn, in both; the two before it are
	## the last phase's apply (liq_settle_apply part 3 over the particles)
	## and stage 15 (liq_surface over the particles); the 28 behind stage
	## 14 (liq_advect over the particles, which follows stage 13 and 13b,
	## liq_g2p parts 0 and 1) are the settle stage's rows as
	## dispatches_of("liq_settle_flat") gives them; and the call's opening
	## check, part 0 of liq_turn, is in neither: it is recorded once a
	## call, not once a substep. The rows with the spigot on are the
	## spigot's row and then the rows with it off. Break: record the
	## spigot's stage after stage 1 (the particles it appends are not in
	## this substep's lists), leave the turn out (the flag never turns),
	## turn before stage 15, leave the settle stage out, or run it before
	## the advection or after the conversion.
	var nodes := LiquidDispatchPlan.OVER_NODES
	var particles := LiquidDispatchPlan.OVER_PARTICLES
	var one := LiquidDispatchPlan.OVER_ONE
	var declared := LiquidDispatchPlan.SET_DECLARED
	var off := LiquidDispatchPlan.substep_rows(false)
	var on := LiquidDispatchPlan.substep_rows(true)
	var sizes: Array[int] = [off.size(), on.size()]
	var tail := off.slice(off.size() - 33)
	var expected_tail := [["liq_g2p", 0, particles, declared], ["liq_g2p", 1, particles, declared], ["liq_advect", 0, particles, declared]]
	var settle: Array = settle_rows_by_hand()["liq_settle_flat"]
	expected_tail.append_array(settle)
	expected_tail.append_array([["liq_surface", 0, particles, declared], ["liq_turn", 1, one, declared]])
	var opening := ["liq_turn", 0, one, declared]
	var ok := (sizes == [93, 94] and LiquidConstants.JACOBI_ITERATIONS == 40 and settle.size() == 28 and off[0] == ["liq_clear", 0, nodes, declared]
		and on[0] == ["liq_spigot", 0, one, declared] and on.slice(1) == off and tail == expected_tail
		and not off.has(opening) and not on.has(opening) and LiquidDispatchPlan.dispatches_of(LiquidDispatchPlan.OPEN) == [opening])
	var msg := "expected 93 dispatches a substep with the spigot off and 94 with it on, the first liq_clear's or the spigot's, the rows with it on the spigot's row and then those with it off, the last 33 %s (stages 13, 13b and 14, the flat settle stage's 28, stage 15, the turn), and the opening check in neither; got %s, first %s and %s, the same behind the spigot %s, the last 33 %s" % [
		str(expected_tail), str(sizes), str(off[0] if not off.is_empty() else []), str(on[0] if not on.is_empty() else []),
		str(on.slice(1) == off), str(tail)]
	return H.result("plan_substep_rows", ok, msg)


static func _test_apply_rows() -> Dictionary:
	## The boundary's apply as dispatches (design 3 step 4, 7.3; rulings
	## R113 and R120; plan Task 21b), the twin's LiquidTwinSolver.apply as
	## the solver records it. Its stages by name, each the twin's class it
	## must equal:
	##   liq_apply        LiqApply: one dispatch of the file liq_apply over
	##                    the items of a batch of edits, an edited cell an
	##                    invocation;
	##   liq_compact      LiqCompact: the three parts of liq_compact_scan
	##                    (the blocks' counts zeroed, over the entries,
	##                    which outnumber the blocks; the survivors counted
	##                    over the particles; the serial walk, one group)
	##                    and the two of liq_compact_scatter over the
	##                    particles (gathered, copied back): five;
	##   liq_spawn        LiqSpawn: the serial step, one group, then the
	##                    entries, over the items handed: two;
	##   liq_merge_split  LiqMergeSplit: a cell an invocation (over the
	##                    entries), the serial sum of the splits (one
	##                    group), a cell an invocation again: three.
	## An apply after its opening check is APPLY_EDITS when it carries an
	## edit (the cell lists the edits walk, then the edits) and then
	## APPLY_STAGES, the twin's order: the compaction, the spawns, the cell
	## lists, the merge and split, the compaction. By hand an apply with no
	## edit records 1 + 5 + 2 + 5 + 3 + 5 = 21 dispatches, and one with a
	## batch of edits 5 + 1 = 6 more, 27. The five files are APPLY_FILES;
	## with the readback's four they are BOUNDARY_FILES, nine, and no file
	## is in both lists. A serial part stands in a file with parallel
	## parts in three of them (part 2 of liq_compact_scan, part 0 of
	## liq_spawn, part 1 of liq_merge_split): the text guard holds each to
	## the first-invocation test (shaders_stage_texts_agree). Break: spawn
	## before the compaction (a dead slot stays in use, and an entry the
	## twin takes is refused), merge before the cell lists are rebuilt
	## (the spawned particles are in no list), or leave the last
	## compaction out (the merged particles' dead slots reach the
	## substeps).
	var particles := LiquidDispatchPlan.OVER_PARTICLES
	var entries := LiquidDispatchPlan.OVER_ENTRIES
	var one := LiquidDispatchPlan.OVER_ONE
	var items := LiquidDispatchPlan.OVER_ITEMS
	var declared := LiquidDispatchPlan.SET_DECLARED
	var expected_rows := {
		"liq_apply": [["liq_apply", 0, items, declared]],
		"liq_compact": [["liq_compact_scan", 0, entries, declared], ["liq_compact_scan", 1, particles, declared],
			["liq_compact_scan", 2, one, declared], ["liq_compact_scatter", 0, particles, declared],
			["liq_compact_scatter", 1, particles, declared]],
		"liq_spawn": [["liq_spawn", 0, one, declared], ["liq_spawn", 1, items, declared]],
		"liq_merge_split": [["liq_merge_split", 0, entries, declared], ["liq_merge_split", 1, one, declared],
			["liq_merge_split", 2, entries, declared]],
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
	var listed := PackedStringArray(LiquidDispatchPlan.APPLY_FILES)
	listed.sort()
	var both := PackedStringArray()
	for file_name in LiquidDispatchPlan.APPLY_FILES:
		if LiquidDispatchPlan.READBACK_FILES.has(file_name):
			both.append(file_name)
	var boundary := PackedStringArray(LiquidDispatchPlan.READBACK_FILES)
	boundary.append_array(LiquidDispatchPlan.APPLY_FILES)
	var count := LiquidDispatchPlan.dispatches_of(LiquidDispatchPlan.OPEN).size()
	for stage_name in LiquidDispatchPlan.APPLY_STAGES:
		count += LiquidDispatchPlan.dispatches_of(stage_name).size()
	var with_edits := count
	for stage_name in LiquidDispatchPlan.APPLY_EDITS:
		with_edits += LiquidDispatchPlan.dispatches_of(stage_name).size()
	var ok := (wrong.is_empty() and dispatched == listed and listed.size() == 5 and both.is_empty()
		and LiquidDispatchPlan.BOUNDARY_FILES == boundary and boundary.size() == 9
		and LiquidDispatchPlan.APPLY_EDITS == PackedStringArray(["liq_cell_lists", "liq_apply"])
		and LiquidDispatchPlan.APPLY_STAGES == PackedStringArray(["liq_compact", "liq_spawn", "liq_cell_lists", "liq_merge_split", "liq_compact"])
		and [LiquidDispatchPlan.APPLY, LiquidDispatchPlan.COMPACT, LiquidDispatchPlan.SPAWN, LiquidDispatchPlan.MERGE_SPLIT] == [
			"liq_apply", "liq_compact", "liq_spawn", "liq_merge_split"]
		and [count, with_edits] == [21, 27])
	var msg := "expected the dispatches of liq_apply, liq_compact, liq_spawn and liq_merge_split as written, their files the five of APPLY_FILES and none of them a readback file, BOUNDARY_FILES the readback's four and then these five, the apply's order [liq_cell_lists, liq_apply] and then [liq_compact, liq_spawn, liq_cell_lists, liq_merge_split, liq_compact], and 21 dispatches for an apply with no edit and 27 with one batch; got wrong %s, dispatched %s, in both lists %s, the boundary's %s, the order %s then %s, %d and %d dispatches" % [
		str(wrong), str(dispatched), str(both), str(LiquidDispatchPlan.BOUNDARY_FILES), str(LiquidDispatchPlan.APPLY_EDITS),
		str(LiquidDispatchPlan.APPLY_STAGES), count, with_edits]
	return H.result("plan_apply_rows", ok, msg)


static func settle_rows_by_hand() -> Dictionary:
	## The settle stage's dispatches written out by hand, the flat law's
	## (amendment 3's Tasks F8 and F9): liq_settle_plan_<phase> the one
	## dispatch of the file liq_settle_plan with the phase for its part over
	## the nodes, liq_settle_apply_<phase> the one of liq_settle_apply over
	## the particles, liq_settle_flat_<phase> the five of the cell lists,
	## the plan and the apply (seven), and liq_settle_flat the four phases
	## whole in order (28), the twin's LiqSettle.run (it builds the lists
	## before each phase). And the first law's five names (the settling
	## plan's Task 19: liq_settle_0 to liq_settle_3 and liq_settle), which
	## name no dispatch since its file left with Task F9: no rows.
	var nodes := LiquidDispatchPlan.OVER_NODES
	var particles := LiquidDispatchPlan.OVER_PARTICLES
	var entries := LiquidDispatchPlan.OVER_ENTRIES
	var one := LiquidDispatchPlan.OVER_ONE
	var declared := LiquidDispatchPlan.SET_DECLARED
	var lists := [["liq_cell_lists", 0, entries, declared], ["liq_cell_lists", 1, particles, declared], ["liq_cell_lists", 2, one, declared],
		["liq_cell_lists", 3, particles, declared], ["liq_cell_sort", 0, nodes, declared]]
	var rows := {}
	for phase in 4:
		rows["liq_settle_%d" % phase] = []
	rows["liq_settle"] = []
	var flat: Array = []
	for phase in 4:
		var plan := ["liq_settle_plan", phase, nodes, declared]
		var apply := ["liq_settle_apply", phase, particles, declared]
		rows["liq_settle_plan_%d" % phase] = [plan]
		rows["liq_settle_apply_%d" % phase] = [apply]
		var one_phase: Array = lists.duplicate()
		one_phase.append(plan)
		one_phase.append(apply)
		rows["liq_settle_flat_%d" % phase] = one_phase
		flat.append_array(one_phase)
	rows["liq_settle_flat"] = flat
	return rows


static func _test_settle_dispatches() -> Dictionary:
	## The settle stage as dispatches (the settling plan's Tasks 19 and 20;
	## amendment 3's Tasks F8 and F9; settle_rows_by_hand): a phase's plan
	## and its apply one dispatch each, a phase whole 7 (the cell lists'
	## five, the plan, the apply), the stage whole liq_settle_flat 28
	## (LiqSettle.PHASES = 4 phases); the two files liq_settle_plan and
	## liq_settle_apply are stage files and neither a boundary file (each
	## asks idle() first); the stage whole is a stage of the substep, once,
	## between the advection and the conversion as the twin's driver runs
	## LiqSettle, and neither file name is. The first law's names and file
	## left with Task F9: liq_settle_0 to liq_settle_3 and liq_settle name
	## no dispatch, liq_settle is no stage file and no stage of the
	## substep, and SETTLE and SETTLE_FILE are no constants of the plan.
	## Break: drop the lists of a phase after the first, run the phases in
	## another order, dispatch the apply over the nodes, run the plan
	## behind the apply, leave either file out of STAGE_FILES, leave the
	## stage out of SUBSTEP_STAGES or put it after the conversion, keep the
	## first law's stage in the substep, or keep its file a stage file.
	var wrong := PackedStringArray()
	var by_hand := settle_rows_by_hand()
	for stage_name: String in by_hand:
		var rows := LiquidDispatchPlan.dispatches_of(stage_name)
		if rows != by_hand[stage_name]:
			wrong.append("%s: %s" % [stage_name, str(rows)])
	var stages := LiquidDispatchPlan.SUBSTEP_STAGES
	var flat := LiquidDispatchPlan.SETTLE_FLAT
	var at := stages.find(flat)
	var placed := (stages.count(flat) == 1 and at > 0 and at + 1 < stages.size() and stages[at - 1] == "liq_advect"
		and stages[at + 1] == "liq_surface")
	var flat_counts: Array[int] = []
	for phase in 4:
		flat_counts.append_array([LiquidDispatchPlan.dispatches_of("liq_settle_plan_%d" % phase).size(),
			LiquidDispatchPlan.dispatches_of("liq_settle_apply_%d" % phase).size(),
			LiquidDispatchPlan.dispatches_of("liq_settle_flat_%d" % phase).size()])
	flat_counts.append(LiquidDispatchPlan.dispatches_of(flat).size())
	var flat_files: Array[bool] = []
	for file_name: String in [LiquidDispatchPlan.SETTLE_PLAN_FILE, LiquidDispatchPlan.SETTLE_APPLY_FILE]:
		flat_files.append_array([LiquidDispatchPlan.STAGE_FILES.has(file_name), LiquidDispatchPlan.BOUNDARY_FILES.has(file_name),
			stages.has(file_name)])
	var constants: Dictionary = (LiquidDispatchPlan as GDScript).get_script_constant_map()
	var first_law := [LiquidDispatchPlan.STAGE_FILES.has("liq_settle"), stages.has("liq_settle"), constants.has("SETTLE"),
		constants.has("SETTLE_FILE")]
	var named := [flat, LiquidDispatchPlan.SETTLE_PLAN_FILE, LiquidDispatchPlan.SETTLE_APPLY_FILE]
	var ok := (wrong.is_empty() and LiqSettle.PHASES == 4 and placed and flat_counts == [1, 1, 7, 1, 1, 7, 1, 1, 7, 1, 1, 7, 28]
		and flat_files == [true, false, false, true, false, false] and named == ["liq_settle_flat", "liq_settle_plan", "liq_settle_apply"]
		and first_law == [false, false, false, false])
	var msg := "expected the flat law's [plan, apply, phase whole] of each phase and its stage whole [1, 1, 7] x 4 and 28 dispatches, as written by hand, its two files [a stage file, a boundary file, a substep stage] = [true, false, false] each, the names %s, the stage whole a stage of the substep once, between liq_advect and liq_surface (LiqSettle.PHASES = 4), and the first law's five names with no dispatch, [its file a stage file, its stage a substep stage, SETTLE and SETTLE_FILE constants of the plan] = [false x 4]; got wrong %s, PHASES %d, in the substep at %d (%d time(s)), the flat law's counts %s, files %s, names %s, the first law's %s" % [
		str(["liq_settle_flat", "liq_settle_plan", "liq_settle_apply"]), str(wrong), LiqSettle.PHASES, at, stages.count(flat), str(flat_counts),
		str(flat_files), str(named), str(first_law)]
	return H.result("plan_settle_dispatches", ok, msg)


static func _test_layer_rows() -> Dictionary:
	## The liquid layer's dispatches (plan Task 23b; liquids design 7.6):
	## layer_rows is the merge's scatter and compaction, the readback's
	## first five rows over the same covers, each on the file's layer set
	## (SET_LAYER), in which `layer_merge` is bound where the file declares
	## `readback` (LAYER_SETS: the two files, each [readback, layer_merge]),
	## and then part 0 of liq_layer (LAYER_FILE) over the cells on its
	## declared set: six dispatches, the count a prepare_layer() records.
	## liq_layer is a stage file, of no substep, no readback and no apply;
	## every SET_LAYER row's file has a layer set; the layer's rows end as
	## the readback's begin, which the readback's own rows do not do on
	## the layer set (so the readback buffer is written by no row of the
	## layer). Break: run the layer's merge on the declared set (it would
	## write the readback buffer a held readback is read from), leave the
	## compaction out (the slots would not be packed), or bind another
	## buffer in the layer set.
	var entries := LiquidDispatchPlan.OVER_ENTRIES
	var particles := LiquidDispatchPlan.OVER_PARTICLES
	var declared := LiquidDispatchPlan.SET_DECLARED
	var layer_set := LiquidDispatchPlan.SET_LAYER
	var rows := LiquidDispatchPlan.layer_rows()
	var want := [["liq_merge_scatter", 0, entries, layer_set], ["liq_merge_scatter", 1, particles, layer_set],
		["liq_merge_scatter", 2, particles, layer_set], ["liq_merge_scatter", 3, particles, layer_set],
		["liq_merge_compact", 0, entries, layer_set], ["liq_layer", 0, entries, declared]]
	var wrong := PackedStringArray()
	for row in rows:
		if row[3] == layer_set and not LiquidDispatchPlan.LAYER_SETS.has(row[0]):
			wrong.append("%s has no layer set" % row[0])
	var readback := LiquidDispatchPlan.readback_rows()
	var same_merge := true
	for n in range(5):
		same_merge = same_merge and rows.size() > n and readback[n][0] == rows[n][0] and readback[n][1] == rows[n][1] and readback[n][2] == rows[n][2]
	var on_layer_set := 0
	for row in readback:
		if row[3] == layer_set:
			on_layer_set += 1
	var file := LiquidDispatchPlan.LAYER_FILE
	var placed := [LiquidDispatchPlan.STAGE_FILES.has(file), LiquidDispatchPlan.READBACK_FILES.has(file),
		LiquidDispatchPlan.APPLY_FILES.has(file), LiquidDispatchPlan.BOUNDARY_FILES.has(file), LiquidDispatchPlan.SUBSTEP_STAGES.has(file)]
	var sets: Dictionary = LiquidDispatchPlan.LAYER_SETS
	var ok := (rows == want and rows.size() == 6 and wrong.is_empty() and same_merge and on_layer_set == 0 and file == "liq_layer"
		and placed == [true, false, false, false, false] and layer_set == 2 and LiquidDispatchPlan.SET_EXCHANGED == 1
		and sets == {"liq_merge_scatter": ["readback", "layer_merge"], "liq_merge_compact": ["readback", "layer_merge"]})
	var msg := "expected the layer's six rows %s, every SET_LAYER file with a layer set, its merge the readback's first five rows by file, part and cover, no readback row on the layer set, LAYER_FILE liq_layer a stage file of no other list [true, false, false, false, false], SET_LAYER 2 and the layer sets {liq_merge_scatter: [readback, layer_merge], liq_merge_compact: [readback, layer_merge]}; got %s, wrong %s, the same merge %s, %d readback rows on the layer set, %s placed %s, SET_LAYER %d, sets %s" % [
		str(want), str(rows), str(wrong), str(same_merge), on_layer_set, file, str(placed), layer_set, str(sets)]
	return H.result("plan_layer_rows", ok, msg)
