class_name TestLiquidTableRefused
extends RefCounted
## A substance table a liquid solver's arithmetic cannot carry is refused
## where the solver takes it, loudly, and a solver that refused its table
## runs nothing (liquids design 2026-11-02, section 4; exact arithmetic
## design 2026-10-20, 4.3 and 4.5; rulings R65, R109, R135 and R137 of the
## plan's ledger). The check itself, LiquidTableRange, is a pure question
## and is held silently in the unit suite (test_liquid_table_range.gd);
## here stand the loud paths, which the unit suite does not walk because
## it prints no error: both solvers' setup on a table out of range, and
## every method of a twin that was not set up. The test needs no device
## and no window, so it runs headless as it runs windowed (no SKIP): a
## refused GPU solver never makes a device, and the one set up on a table
## in range is cleaned up at once, with or without one.
##
## The table: the unit fixture's eight substances and a ninth, Void, a
## liquid authored at 0 ppm of density (density_q 0). Its fault reads
## "Void (id 9): density_q 0 is not above 0 (a particle's buoyancy divides
## by it)". The clauses, each counted by an ErrorCounter:
##   1. LiquidTwinSolver.setup logs one error that names the method and
##      the fault; the twin holds no state, table_fault() is the fault,
##      unusable() says so in the words a tick repeats ("the solver is not
##      set up: its substance table was refused: " and the fault) and
##      lost() is "" (the twin is never lost; ruling R140 of 2026-11-12).
##   2. Each of its eight methods that reads the state (set_obstacles,
##      apply, run_substeps, readback, save, load, state_hash, live_count)
##      logs one error that names the method and the fault, changes
##      nothing and returns the neutral value (null, an empty save, 0);
##      the three counters read 0 and log nothing. No script error: the
##      twin does not dereference the state it lacks.
##   3. The same twin set up on the fixture's table logs nothing, holds a
##      state and reads "" for its fault: a refusal is not sticky.
##   4. LiquidGpuSolver.setup on the table out of range logs one error
##      that names the method and the fault; the solver is not available
##      and table_fault() is the fault; its frame was never set up (its
##      push constant block is still empty, which a frame holds from its
##      setup on whether or not the run has a device: so no device was
##      asked for and no table went up, headless or windowed). And it
##      refuses aloud, as the twin does (ruling R140: until it its methods
##      were the silent no-ops of a solver without a device, its hash a
##      silent 0): each of the eight methods of clause 2 and of the seven
##      the harness alone calls (upload_state, download_state, run_stage,
##      run_jacobi, run_boundary_stage, driver_words, read_verdict) logs
##      one error that names the method and the fault, does nothing and
##      returns the neutral value; nothing is recorded and nothing read;
##      its counters read 0 and log nothing; unusable() is the twin's
##      words and lost() is "".
##   5. A GPU solver set up on the fixture's table logs nothing, reads ""
##      for its fault and holds its push constant block, whether or not
##      this run has a device.
##   6. A solver that was set up and is set up again on the table out of
##      range is refused as a fresh one is: the twin of clause 3 logs the
##      setup's error and holds its state no longer (its live_count is
##      the refusal's error and 0), and the GPU solver of clause 5 logs
##      the one error, reads the fault and is not available (with a
##      device, the setup gave it back before it asked the table). Neither
##      runs on with the table it took before.
##   7. A twin that was never set up (no state, no fault) refuses the
##      same way without a fault to name: its live_count and its readback
##      each log "the solver is not set up; nothing is run" and return 0
##      and null, with no script error.
##   8. The interface's own table_fault, lost and unusable (LiquidSolver,
##      the base no solver is) each log that they are not implemented and
##      return "".
##   9. The edges of rulings R148 and R152, each refused by the twin's
##      setup with one error that names the fault, no state built and no
##      script error, where the twin stopped on an assert before: a liquid
##      at 124 ppm of density (density_q 130, one under the check's edge;
##      its inverse density and the pressure solve's weights), a liquid
##      authored at a viscosity of -1 ppm (stage 11's sum), a solid
##      whose density_q is 2^31 (the store of the table itself), and, by
##      ruling R152, a liquid authored at a viscosity of 3_000_001 ppm
##      (viscosity_q 3_145_729, one past the stability edge of stage 11's
##      explicit scheme, whose own quotient passes a word in a pool with a
##      steam pocket from 100 FRAC_ONE on).
##  10. A tick whose solver refused its table does not run (ruling R140;
##      CellTick.run_tick): the 8x8 cauldron with a sand paint queued for
##      tick 0, its solver a twin, and then a GPU solver, set up on the
##      table with Void. Three ticks are asked for, each with its
##      substeps: the world's hash, tick_index (0) and the queued event
##      are as they were, messages holds the one line "tick 0 did not
##      run: the solver is not set up: its substance table was refused: "
##      and the fault, and the tick itself logs nothing: the only errors
##      are the solver's own, one for each call of the substeps, naming
##      run_substeps and the fault. No script error: the tick takes no
##      readback from such a solver and builds nothing.
##  11. The GPU solver at the viscosity's edge (ruling R155; the safety
##      item's part 3: until it the edge was held on the twin alone,
##      clause 9, both solvers asking the one check). A GPU solver set up
##      on a table whose ninth substance is a liquid authored at
##      3_000_000 ppm of viscosity, viscosity_q 3_000_000 * 2^20 / 10^6 =
##      3_145_728 = LiquidTableRange.VISCOSITY_MAX_Q, the edge itself,
##      takes it silently, with a device when the run can make one
##      (LiquidParity.device_or_skip: the windowed run does, and the
##      solver must then hold it). Set up again on clause 9's table whose
##      liquid stands one quantum past the edge (3_000_001 ppm, 3_145_729)
##      it is refused by name and figure, one error that names the
##      method, and keeps no device: not available, table_fault() the
##      fault and unusable() the words a tick repeats. And a fresh GPU
##      solver on that table is refused the same way before its frame is
##      set up (no push constant block: no device was asked for).
##  12. N17 on both solvers (settling amendment 3, 6.2; its Task F9): a
##      table whose carried substances are of more distinct settle classes
##      (density_q >> SETTLE_RHO_SHIFT) than SETTLE_CLASSES = 24, the
##      classes a pair's thread of the device's liq_settle_plan holds.
##      The table is the unit test's (table_range_classes_over_cap_
##      refused): the fixture's seven carried classes and seventeen more
##      at the classes 100_000 to 100_016 make 24, the cap itself, which
##      both solvers take silently (the GPU solver with a device exactly
##      when the run can make one, and that device takes a call of
##      twelve substeps, run or skipped, and hands its state back); Last (id 26), a liquid at
##      the class 100_017, makes 25. Set up on that table, each solver
##      logs one error that names its setup and the table's one line,
##      "the table: 25 distinct settle classes (density_q >> 6) among the
##      substances a solver carries, past SETTLE_CLASSES = 24 (a pair's
##      thread of the settle stage holds no more, N17)", which is the
##      twin's table_fault() word for word and the GPU solver's too; the
##      twin holds no state, the GPU solver is not available, its frame
##      was never set up (no push constant block) and its unusable() is
##      the twin's. The GPU solver that held the cap's table is refused
##      the same way when set up again on the one past it, and keeps no
##      device.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const TEST_NAME := "liquid_table_refused"
const FAULT := "Void (id 9): density_q 0 is not above 0 (a particle's buoyancy divides by it)"
const TWIN_METHODS: PackedStringArray = ["set_obstacles", "apply", "run_substeps", "readback", "save", "load", "state_hash", "live_count"]
## The methods of the GPU solver that the parity harness alone calls, in
## the order clause 4 calls them.
const HARNESS_METHODS: PackedStringArray = ["upload_state", "download_state", "run_stage", "run_jacobi", "run_boundary_stage", "driver_words",
	"read_verdict"]
## What a solver whose table held Void says of itself (LiquidSolver.
## unusable), and what a tick then says.
const UNUSABLE := "the solver is not set up: its substance table was refused: " + FAULT
const TICK_LINE := "tick 0 did not run: " + UNUSABLE
## Clause 12's line for the table of 25 distinct settle classes
## (LiquidTableRange.class_fault; the unit test's figure).
const CLASSES_FAULT := "the table: 25 distinct settle classes (density_q >> 6) among the substances a solver carries, past SETTLE_CLASSES = 24 (a pair's thread of the settle stage holds no more, N17)"


static func bad_props() -> CellProps:
	## The fixture's substances and Void, a liquid of density 0 (id 9).
	var p := L.props()
	p.add_ppm("Void", SubstanceDef.Phase.LIQUID, 0, 1_000_000, 600_000, 1_000_000, Color.WHITE, 1_000_000, 300_000)
	return p


static func classes_props(past_cap: bool) -> CellProps:
	## Clause 12's table: the fixture's seven carried classes and seventeen
	## more (ids 9 to 25: a powder, a gas and fifteen liquids at the
	## classes 100_000 to 100_016, each in range by every row term), 24
	## distinct classes; with `past_cap` Last (id 26), a liquid at the class
	## 100_017, the 25th.
	var p := L.props()
	for k in range(17):
		var phase: int = SubstanceDef.Phase.POWDER if k == 0 else (SubstanceDef.Phase.GAS if k == 1 else SubstanceDef.Phase.LIQUID)
		var id := p.add_ppm("Extra%d" % k, phase, 6_000_000, 33_000, 300_000, 1_000_000, Color.WHITE, 1_000_000,
			300_000 if phase == SubstanceDef.Phase.LIQUID else 0)
		p.density_q[id] = (100_000 + k) << LiquidConstants.SETTLE_RHO_SHIFT
	if past_cap:
		var last := p.add_ppm("Last", SubstanceDef.Phase.LIQUID, 6_000_000, 33_000, 300_000, 1_000_000, Color.WHITE, 1_000_000, 300_000)
		p.density_q[last] = 100_017 << LiquidConstants.SETTLE_RHO_SHIFT
	return p


static func run_test(_tree: SceneTree) -> Dictionary:
	var failures := PackedStringArray()
	var bad := bad_props()
	var counter := ErrorCounter.new()
	OS.add_logger(counter)

	# 1: the twin's setup.
	var twin := LiquidTwinSolver.new()
	twin.setup(4, 4, bad, 42)
	var setup_lines := counter.logged()
	if setup_lines.size() != 1 or not setup_lines[0].contains("LiquidTwinSolver.setup") or not setup_lines[0].contains(FAULT):
		failures.append("1: expected one error naming LiquidTwinSolver.setup and the fault, got %s" % str(setup_lines))
	if twin.state != null or twin.table_fault() != FAULT:
		failures.append("1: expected no state and the fault `%s`, got a state %s and `%s`" % [FAULT, str(twin.state != null), twin.table_fault()])
	if twin.unusable() != UNUSABLE or twin.lost() != "" or counter.count() != 1:
		failures.append("1: expected unusable `%s`, lost \"\" and no error for asking, got `%s`, `%s` and %d error(s) more" % [
			UNUSABLE, twin.unusable(), twin.lost(), counter.count() - 1])

	# 2: every method of the twin that was not set up.
	var mask := PackedInt32Array()
	mask.resize(16)
	var none: Array[Dictionary] = []
	var before := counter.count()
	twin.set_obstacles(mask)
	twin.apply(LiquidEdits.new(), none, CellTick.spigot_off(), 0)
	twin.run_substeps(0, 12)
	var readback := twin.readback()
	var saved := twin.save()
	twin.load({"particles": PackedInt32Array(), "live": 0, "p": mask, "spigot": {}, "tick": 0, "spawns_taken": 0})
	var hashed := twin.state_hash()
	var live := twin.live_count()
	var lines := counter.logged(before)
	if lines.size() != TWIN_METHODS.size():
		failures.append("2: expected %d errors, one a method, got %d: %s" % [TWIN_METHODS.size(), lines.size(), str(lines)])
	else:
		for k in range(TWIN_METHODS.size()):
			if not lines[k].contains("LiquidTwinSolver.%s:" % TWIN_METHODS[k]) or not lines[k].contains(FAULT):
				failures.append("2: expected the error %d to name LiquidTwinSolver.%s and the fault, got `%s`" % [k, TWIN_METHODS[k], lines[k]])
	if readback != null or not saved.is_empty() or hashed != 0 or live != 0 or twin.state != null:
		failures.append("2: expected [readback null, an empty save, hash 0, live 0, no state], got [%s, %s, %d, %d, %s]" % [
			str(readback == null), str(saved), hashed, live, str(twin.state == null)])
	var counted := counter.count()
	var counters: Array[int] = [twin.substeps_run(), twin.substeps_skipped(), twin.readbacks_run()]
	if counters != [0, 0, 0] or counter.count() != counted:
		failures.append("2: expected the counters [0, 0, 0] and no error for reading them, got %s and %d error(s)" % [str(counters), counter.count() - counted])
	if counter.script_errors() != 0:
		failures.append("2: expected no script error, got %d" % counter.script_errors())

	# 3: the same twin on a table in range.
	before = counter.count()
	twin.setup(4, 4, L.props(), 42)
	if counter.count() != before or twin.state == null or twin.table_fault() != "" or twin.live_count() != 0:
		failures.append("3: expected the twin set up on the fixture's table silently, with a state and no fault, got %d error(s), a state %s, `%s`" % [
			counter.count() - before, str(twin.state != null), twin.table_fault()])

	# 4: the GPU solver's setup.
	before = counter.count()
	var gpu := LiquidGpuSolver.new()
	gpu.setup(4, 4, bad, 42)
	lines = counter.logged(before)
	if lines.size() != 1 or not lines[0].contains("LiquidGpuSolver.setup") or not lines[0].contains(FAULT):
		failures.append("4: expected one error naming LiquidGpuSolver.setup and the fault, got %s" % str(lines))
	if gpu.available() or gpu.table_fault() != FAULT or not gpu.push_constants().is_empty():
		failures.append("4: expected the solver not available, its frame not set up (no push constant block) and the fault `%s`, got available %s, a block of %d bytes and `%s`" % [
			FAULT, str(gpu.available()), gpu.push_constants().size(), gpu.table_fault()])
	before = counter.count()
	gpu.set_obstacles(mask)
	gpu.apply(LiquidEdits.new(), none, CellTick.spigot_off(), 0)
	gpu.run_substeps(0, 12)
	var gpu_readback := gpu.readback()
	var gpu_saved := gpu.save()
	gpu.load({"particles": PackedInt32Array(), "live": 0, "p": mask, "spigot": {}, "tick": 0, "spawns_taken": 0})
	var gpu_hash := gpu.state_hash()
	var gpu_live := gpu.live_count()
	lines = counter.logged(before)
	_named(lines, "LiquidGpuSolver", TWIN_METHODS, "4", failures)
	before = counter.count()
	gpu.upload_state(LiquidState.new(4, 4, bad.size()))
	var gpu_state := gpu.download_state()
	gpu.run_stage("liq_clear")
	gpu.run_jacobi(3)
	gpu.run_boundary_stage(LiquidDispatchPlan.COMPACT, LiquidEdits.new(), none)
	var gpu_words := gpu.driver_words()
	var gpu_verdict := gpu.read_verdict()
	_named(counter.logged(before), "LiquidGpuSolver", HARNESS_METHODS, "4, the harness's methods", failures)
	before = counter.count()
	var quiet: Array = [gpu_readback == null, gpu_saved.is_empty(), gpu_hash, gpu_live, gpu_state == null, gpu_words.size(), gpu_verdict,
		gpu.dispatches_recorded(), gpu.device_reads(), gpu.substeps_run(), gpu.substeps_skipped(), gpu.readbacks_run()]
	if quiet != [true, true, 0, 0, true, 0, false, 0, 0, 0, 0, 0] or counter.count() != before:
		failures.append("4: expected the refused solver's methods to return [no readback, an empty save, hash 0, live 0, no state, no word, verdict false], nothing recorded, nothing read and the three counters 0 with no error for the counts, got %s and %d error(s)" % [
			str(quiet), counter.count() - before])
	if gpu.unusable() != UNUSABLE or gpu.lost() != "" or counter.count() != before:
		failures.append("4: expected unusable `%s`, lost \"\" and no error for asking, got `%s`, `%s` and %d error(s)" % [
			UNUSABLE, gpu.unusable(), gpu.lost(), counter.count() - before])

	# 5: a GPU solver on a table in range.
	before = counter.count()
	var good := LiquidGpuSolver.new()
	good.setup(4, 4, L.props(), 42)
	var good_fault := good.table_fault()
	var good_block := good.push_constants().size()
	if counter.count() != before or good_fault != "" or good_block == 0:
		failures.append("5: expected a GPU solver set up on the fixture's table silently, without a fault and with its push constant block, got %d error(s), `%s` and a block of %d bytes" % [
			counter.count() - before, good_fault, good_block])

	# 6: the two that were set up, set up again on the table out of range.
	before = counter.count()
	twin.setup(4, 4, bad, 42)
	var live_after := twin.live_count()
	lines = counter.logged(before)
	if (lines.size() != 2 or not lines[0].contains("LiquidTwinSolver.setup") or not lines[0].contains(FAULT)
			or not lines[1].contains("LiquidTwinSolver.live_count:") or twin.state != null or twin.table_fault() != FAULT or live_after != 0):
		failures.append("6: expected the set-up twin to hold no state after a setup on the table out of range (the setup's error and live_count's, the fault, 0 live), got %s, a state %s, `%s` and %d" % [
			str(lines), str(twin.state != null), twin.table_fault(), live_after])
	before = counter.count()
	good.setup(4, 4, bad, 42)
	lines = counter.logged(before)
	if lines.size() != 1 or not lines[0].contains("LiquidGpuSolver.setup") or not lines[0].contains(FAULT) or good.available() or good.table_fault() != FAULT:
		failures.append("6: expected the set-up GPU solver to be refused by a setup on the table out of range (one error, not available, the fault), got %s, available %s and `%s`" % [
			str(lines), str(good.available()), good.table_fault()])
	good.cleanup()

	# 7: a twin that was never set up.
	before = counter.count()
	var bare := LiquidTwinSolver.new()
	var bare_live := bare.live_count()
	var bare_readback := bare.readback()
	lines = counter.logged(before)
	if (lines.size() != 2 or not lines[0].begins_with("LiquidTwinSolver.live_count: the solver is not set up; nothing is run (")
			or not lines[1].begins_with("LiquidTwinSolver.readback: the solver is not set up; nothing is run (")
			or bare_live != 0 or bare_readback != null or bare.table_fault() != ""):
		failures.append("7: expected a twin never set up to refuse live_count and readback without a fault to name (two errors, 0, null, no fault), got %s, %d, %s, `%s`" % [
			str(lines), bare_live, str(bare_readback == null), bare.table_fault()])

	# 8: the interface's own table_fault, lost and unusable.
	before = counter.count()
	var base := LiquidSolver.new()
	var base_said := PackedStringArray([base.table_fault(), base.lost(), base.unusable()])
	lines = counter.logged(before)
	if (lines.size() != 3 or not lines[0].contains("LiquidSolver.table_fault: not implemented") or not lines[1].contains("LiquidSolver.lost: not implemented")
			or not lines[2].contains("LiquidSolver.unusable: not implemented") or base_said != PackedStringArray(["", "", ""])):
		failures.append("8: expected the base's table_fault, lost and unusable each to log that it is not implemented and return \"\", got %s and %s" % [
			str(lines), str(base_said)])

	# 9: the edges of rulings R148 and R152 at the twin's setup.
	var thin := L.props()
	thin.add_ppm("Thin", SubstanceDef.Phase.LIQUID, 124, 1_000_000, 600_000, 1_000_000, Color.WHITE, 1_000_000, 300_000)
	var sour := L.props()
	sour.add_ppm("Sour", SubstanceDef.Phase.LIQUID, 1_000_000, 1_000_000, 600_000, 1_000_000, Color.WHITE, 1_000_000, -1)
	var slab := L.props()
	slab.add_ppm("Slab", SubstanceDef.Phase.SOLID, 1_000_000, 1_000_000, 600_000, 1_000_000, Color.WHITE, 1_000_000)
	slab.density_q[9] = 1 << 31
	var thick := L.props()
	thick.add_ppm("Thick", SubstanceDef.Phase.LIQUID, 1_000_000, 1_000_000, 600_000, 1_000_000, Color.WHITE, 1_000_000, 3_000_001)
	var edges: Array = [
		[thin, "Thin (id 9): density_q 130 is under 131 (a cell's inverse density and the pressure solve's weights)"],
		[sour, "Sour (id 9): viscosity_q -1 is negative (a liquid's viscosity sum)"],
		[slab, "Slab (id 9): density_q 2147483648 does not fit a signed word"],
		[thick, "Thick (id 9): viscosity_q 3145729 is past 3145728 (the stability edge of the explicit viscosity, 3 * FRAC_ONE)"],
	]
	for edge: Array in edges:
		before = counter.count()
		var refused := LiquidTwinSolver.new()
		refused.setup(4, 4, edge[0], 42)
		lines = counter.logged(before)
		if lines.size() != 1 or not lines[0].contains("LiquidTwinSolver.setup") or not lines[0].contains(String(edge[1])) or refused.state != null or refused.table_fault() != String(edge[1]):
			failures.append("9: expected the twin's setup to refuse `%s` with one error and no state, got %s, a state %s, `%s`" % [
				String(edge[1]), str(lines), str(refused.state != null), refused.table_fault()])
	if counter.script_errors() != 0:
		failures.append("7 to 9: expected no script error, got %d" % counter.script_errors())

	# 10: a tick whose solver refused its table does not run.
	for solver: LiquidSolver in [LiquidTwinSolver.new(), LiquidGpuSolver.new()]:
		var solver_name := "LiquidTwinSolver" if solver is LiquidTwinSolver else "LiquidGpuSolver"
		var t := L.cauldron(8, 8)
		solver.setup(8, 8, bad, 42)
		t.solver = solver
		t.apply_inputs([{"tick": 0, "type": "paint", "cell": 2 * 8 + 3, "substance": H.SAND, "amount": FixedMath.FRAC_ONE / 4, "owner": CellWorld.OWNER_POWDER}])
		var world_before := t.world.state_hash()
		before = counter.count()
		var said := PackedStringArray()
		for _k in range(3):
			t.run_tick()
			said.append_array(t.messages)
			t.run_substeps()
		lines = counter.logged(before)
		var stood: Array[int] = [1 if t.world.state_hash() == world_before else 0, t.tick_index, t.pending.size(), t.inputs.size()]
		if stood != [1, 0, 1, 0] or said != PackedStringArray([TICK_LINE, TICK_LINE, TICK_LINE]):
			failures.append("10, %s: expected [the world's hash unmoved, tick_index, events queued, events logged] = [1, 0, 1, 0] over three ticks and the line `%s` at each, got %s and %s" % [
				solver_name, TICK_LINE, str(stood), str(said)])
		_named(lines, solver_name, PackedStringArray(["run_substeps", "run_substeps", "run_substeps"]), "10, %s" % solver_name, failures)
	if counter.script_errors() != 0:
		failures.append("10: expected no script error, got %d" % counter.script_errors())

	# 11: the GPU solver at the viscosity's edge, with a device where the run can make one.
	var can_make := LiquidParity.device_or_skip().is_empty()
	var at_edge := L.props()
	at_edge.add_ppm("Thickest", SubstanceDef.Phase.LIQUID, 1_000_000, 1_000_000, 600_000, 1_000_000, Color.WHITE, 1_000_000, 3_000_000)
	var past: String = edges[3][1]
	before = counter.count()
	var edged := LiquidGpuSolver.new()
	edged.setup(4, 4, at_edge, 42)
	var held := edged.available()
	if (counter.count() != before or edged.table_fault() != "" or held != can_make or at_edge.viscosity_q[9] != LiquidTableRange.VISCOSITY_MAX_Q
			or thick.viscosity_q[9] != LiquidTableRange.VISCOSITY_MAX_Q + 1):
		failures.append("11: expected a GPU solver to take a liquid at the viscosity's edge (viscosity_q %d) silently, with a device exactly when the run can make one (%s), and the refused table's liquid to stand one quantum past it; got %d error(s), `%s`, a device %s, viscosity_q %d and %d" % [
			LiquidTableRange.VISCOSITY_MAX_Q, str(can_make), counter.count() - before, edged.table_fault(), str(held), at_edge.viscosity_q[9],
			thick.viscosity_q[9]])
	before = counter.count()
	edged.setup(4, 4, thick, 42)
	lines = counter.logged(before)
	if (lines.size() != 1 or not lines[0].contains("LiquidGpuSolver.setup") or not lines[0].contains(past) or edged.available()
			or edged.table_fault() != past or edged.unusable() != "the solver is not set up: its substance table was refused: " + past):
		failures.append("11: expected the GPU solver that held the edge's table to be refused one quantum past it by one error naming LiquidGpuSolver.setup and `%s`, and to keep no device; got %s, available %s, `%s`, `%s`" % [
			past, str(lines), str(edged.available()), edged.table_fault(), edged.unusable()])
	edged.cleanup()
	before = counter.count()
	var unmade := LiquidGpuSolver.new()
	unmade.setup(4, 4, thick, 42)
	lines = counter.logged(before)
	if (lines.size() != 1 or not lines[0].contains("LiquidGpuSolver.setup") or not lines[0].contains(past) or unmade.available()
			or unmade.table_fault() != past or not unmade.push_constants().is_empty()):
		failures.append("11: expected a fresh GPU solver to be refused one quantum past the viscosity's edge by one error naming LiquidGpuSolver.setup and `%s`, with no frame set up; got %s, available %s, `%s`, a block of %d bytes" % [
			past, str(lines), str(unmade.available()), unmade.table_fault(), unmade.push_constants().size()])
	if counter.script_errors() != 0:
		failures.append("11: expected no script error, got %d" % counter.script_errors())

	# 12: N17, a table of more distinct settle classes than a pair's thread holds, on both solvers.
	var at_cap_props := classes_props(false)
	var past_cap_props := classes_props(true)
	var class_counts: Array[int] = [LiquidTableRange.classes(at_cap_props).size(), LiquidTableRange.classes(past_cap_props).size()]
	before = counter.count()
	var twin_cap := LiquidTwinSolver.new()
	twin_cap.setup(4, 4, at_cap_props, 42)
	var gpu_cap := LiquidGpuSolver.new()
	gpu_cap.setup(4, 4, at_cap_props, 42)
	var cap_ran := -1
	if gpu_cap.available():
		gpu_cap.run_substeps(0, LiquidConstants.SUBSTEPS_PER_TICK)
		var cap_state := gpu_cap.download_state()
		cap_ran = gpu_cap.substeps_run() + gpu_cap.substeps_skipped() if cap_state != null else -2
	var cap_taken: Array = [counter.count() - before, twin_cap.table_fault(), twin_cap.state != null, gpu_cap.table_fault(), gpu_cap.available(),
		gpu_cap.push_constants().is_empty()]
	if cap_taken != [0, "", true, "", can_make, false] or (can_make and cap_ran != LiquidConstants.SUBSTEPS_PER_TICK) or class_counts != [24, 25]:
		failures.append("12: expected both solvers to take the table of 24 distinct settle classes silently ([errors, the twin's fault, a state, the GPU solver's fault, a device, no block] = [0, \"\", true, \"\", %s, false]) and a device to take a call of %d substeps on it (run or skipped) and hand its state back, the tables of %s classes; got %s, %d substeps run, classes %s" % [
			str(can_make), LiquidConstants.SUBSTEPS_PER_TICK, str([24, 25]), str(cap_taken), cap_ran, str(class_counts)])
	before = counter.count()
	var twin_past := LiquidTwinSolver.new()
	twin_past.setup(4, 4, past_cap_props, 42)
	var twin_lines := counter.logged(before)
	before = counter.count()
	var gpu_past := LiquidGpuSolver.new()
	gpu_past.setup(4, 4, past_cap_props, 42)
	var gpu_lines := counter.logged(before)
	var class_line := twin_past.table_fault()
	if (class_line != CLASSES_FAULT or twin_lines.size() != 1 or not twin_lines[0].contains("LiquidTwinSolver.setup") or not twin_lines[0].contains(class_line)
			or twin_past.state != null or twin_past.unusable() != "the solver is not set up: its substance table was refused: " + class_line):
		failures.append("12: expected the twin's setup on 25 distinct settle classes to log one error naming LiquidTwinSolver.setup and `%s`, to hold no state and to say so; got the fault `%s`, %s, a state %s, `%s`" % [
			CLASSES_FAULT, class_line, str(twin_lines), str(twin_past.state != null), twin_past.unusable()])
	if (gpu_past.table_fault() != class_line or gpu_lines.size() != 1 or not gpu_lines[0].contains("LiquidGpuSolver.setup") or not gpu_lines[0].contains(class_line)
			or gpu_past.available() or not gpu_past.push_constants().is_empty() or gpu_past.unusable() != twin_past.unusable()):
		failures.append("12: expected the GPU solver's setup on 25 distinct settle classes to log one error naming LiquidGpuSolver.setup and the twin's line `%s` word for word, keep no device and no frame, and say what the twin says; got the fault `%s`, %s, available %s, a block of %d bytes, `%s`" % [
			class_line, gpu_past.table_fault(), str(gpu_lines), str(gpu_past.available()), gpu_past.push_constants().size(), gpu_past.unusable()])
	before = counter.count()
	gpu_cap.setup(4, 4, past_cap_props, 42)
	var again := counter.logged(before)
	if again.size() != 1 or not again[0].contains("LiquidGpuSolver.setup") or not again[0].contains(class_line) or gpu_cap.available() or gpu_cap.table_fault() != class_line:
		failures.append("12: expected the GPU solver that held the cap's table to be refused on the one past it by one error naming LiquidGpuSolver.setup and the line, keeping no device; got %s, available %s, `%s`" % [
			str(again), str(gpu_cap.available()), gpu_cap.table_fault()])
	gpu_cap.cleanup()
	gpu_past.cleanup()
	if counter.script_errors() != 0:
		failures.append("12: expected no script error, got %d" % counter.script_errors())

	OS.remove_logger(counter)
	var ok := failures.is_empty()
	var msg := "expected both solvers to refuse the table with Void loudly (`%s`), the methods of both to refuse aloud after it, both to take the fixture's table silently, both to be refused again at a later setup on the table with Void, a twin never set up and the base's table_fault, lost and unusable to say so, the twin's setup to refuse a density of 130, a negative viscosity, a solid past a word and a viscosity past the stability edge, a tick with either refused solver not to run, the GPU solver to take a liquid at the viscosity's edge and to be refused one quantum past it, keeping no device, and both solvers to take a table of 24 distinct settle classes and to refuse one of 25 by the twin's line (N17) (this run can make a device: %s); %d failure(s): %s" % [
		FAULT, str(can_make), failures.size(), "; ".join(failures)]
	return {"name": TEST_NAME, "pass": ok, "msg": msg, "differences": failures}


static func _named(lines: PackedStringArray, solver_name: String, methods: PackedStringArray, clause: String, failures: PackedStringArray) -> void:
	## Holds the lines to one error a method, in the methods' order, each
	## naming the solver's method and the fault; a difference is appended
	## under the clause's name.
	if lines.size() != methods.size():
		failures.append("%s: expected %d errors, one a method, got %d: %s" % [clause, methods.size(), lines.size(), str(lines)])
		return
	for k in range(methods.size()):
		if not lines[k].contains("%s.%s:" % [solver_name, methods[k]]) or not lines[k].contains(FAULT):
			failures.append("%s: expected the error %d to name %s.%s and the fault, got `%s`" % [clause, k, solver_name, methods[k], lines[k]])
