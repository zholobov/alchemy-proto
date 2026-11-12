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
##      the fault; the twin holds no state and table_fault() is the fault.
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
##      asked for and no table went up, headless or windowed); its
##      methods are the unavailable solver's silent no-ops.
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
##   8. The interface's own table_fault (LiquidSolver, the base no solver
##      is) logs that it is not implemented and returns "".
##   9. The edges of ruling R148, each refused by the twin's setup with
##      one error that names the fault, no state built and no script
##      error, where the twin stopped on an assert before: a liquid at 124
##      ppm of density (density_q 130, one under the stages' edge; its
##      inverse density and the pressure solve's weights), a liquid
##      authored at a viscosity of -1 ppm (stage 11's sum), and a solid
##      whose density_q is 2^31 (the store of the table itself).

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const TEST_NAME := "liquid_table_refused"
const FAULT := "Void (id 9): density_q 0 is not above 0 (a particle's buoyancy divides by it)"
const TWIN_METHODS: PackedStringArray = ["set_obstacles", "apply", "run_substeps", "readback", "save", "load", "state_hash", "live_count"]


static func bad_props() -> CellProps:
	## The fixture's substances and Void, a liquid of density 0 (id 9).
	var p := L.props()
	p.add_ppm("Void", SubstanceDef.Phase.LIQUID, 0, 1_000_000, 600_000, 1_000_000, Color.WHITE, 1_000_000, 300_000)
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
	var quiet: Array = [gpu.readback() == null, gpu.save().is_empty(), gpu.state_hash(), gpu.live_count(), gpu.dispatches_recorded(), gpu.device_reads()]
	if quiet != [true, true, 0, 0, 0, 0] or counter.count() != before:
		failures.append("4: expected the refused solver's methods to be the unavailable solver's no-ops, [true, true, 0, 0, 0, 0] and no error, got %s and %d error(s)" % [
			str(quiet), counter.count() - before])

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

	# 8: the interface's own table_fault.
	before = counter.count()
	var base_fault := LiquidSolver.new().table_fault()
	lines = counter.logged(before)
	if lines.size() != 1 or not lines[0].contains("LiquidSolver.table_fault: not implemented") or base_fault != "":
		failures.append("8: expected the base's table_fault to log that it is not implemented and return \"\", got %s and `%s`" % [str(lines), base_fault])

	# 9: the edges of ruling R148 at the twin's setup.
	var thin := L.props()
	thin.add_ppm("Thin", SubstanceDef.Phase.LIQUID, 124, 1_000_000, 600_000, 1_000_000, Color.WHITE, 1_000_000, 300_000)
	var sour := L.props()
	sour.add_ppm("Sour", SubstanceDef.Phase.LIQUID, 1_000_000, 1_000_000, 600_000, 1_000_000, Color.WHITE, 1_000_000, -1)
	var slab := L.props()
	slab.add_ppm("Slab", SubstanceDef.Phase.SOLID, 1_000_000, 1_000_000, 600_000, 1_000_000, Color.WHITE, 1_000_000)
	slab.density_q[9] = 1 << 31
	var edges: Array = [
		[thin, "Thin (id 9): density_q 130 is under 131 (a cell's inverse density and the pressure solve's weights)"],
		[sour, "Sour (id 9): viscosity_q -1 is negative (a liquid's viscosity sum)"],
		[slab, "Slab (id 9): density_q 2147483648 does not fit a signed word"],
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

	OS.remove_logger(counter)
	var ok := failures.is_empty()
	var msg := "expected both solvers to refuse the table with Void loudly (`%s`), the twin's eight methods to refuse after it, both to take the fixture's table silently, both to be refused again at a later setup on the table with Void, a twin never set up and the base's table_fault to say so, and the twin's setup to refuse a density of 130, a negative viscosity and a solid past a word; %d failure(s): %s" % [
		FAULT, failures.size(), "; ".join(failures)]
	return {"name": TEST_NAME, "pass": ok, "msg": msg}
