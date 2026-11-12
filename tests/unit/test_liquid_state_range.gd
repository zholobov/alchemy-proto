class_name TestLiquidStateRange
extends RefCounted
## Unit tests for LiquidStateRange, the range check of the words a GPU
## stage indexes a buffer by or bounds a loop by (liquids design
## 2026-11-02, section 4's ranges and B1; plan Task 20, the review of Task
## 18's M1 and ruling R100): a state in range has no fault, each word out
## of range has its own, the first one found is the one named, and the
## harness's round-trip fixture, whose words are hash draws, is a state no
## stage may run on. What the solver does with a fault (it takes the
## upload and refuses every stage, and refuses to load such a save) needs
## a device: tests/integration/liquids/test_liquid_gpu_smoke.gd, windowed.
## Every expected value is a string compared by equality and derived by
## hand in its test's comment (exact T1).

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const POS_ONE := FixedMath.POS_ONE
const LIQUID := LiquidConstants.KIND_LIQUID


static func run_tests() -> Array:
	return [
		_test_in_range_no_fault(),
		_test_fault_per_word(),
		_test_spigot_words_when_on(),
		_test_pattern_state_out_of_range(),
	]


static func _pool() -> LiquidState:
	## A 4x3 state of the fixture's nine ids with three particles: water at
	## the middle of cell (1, 1), mercury in the grid's last cell at its
	## last quantum, and a steam bubble at the grid's origin.
	var s := LiquidState.new(4, 3, L.props().size())
	s.set_substance_table(L.props())
	L.add(s, POS_ONE + POS_ONE / 2, POS_ONE + POS_ONE / 2, 100, -100, H.WATER, LIQUID, 131_072, 600_064)
	L.add(s, 4 * POS_ONE - 1, 3 * POS_ONE - 1, 0, 0, H.MERCURY, LIQUID, 131_072, 267_328)
	L.add(s, 0, 0, 0, 0, H.STEAM, LiquidConstants.KIND_GAS, 1000, 1)
	return s


static func _with_word(i: int, word: int, value: int) -> LiquidState:
	## The pool with one word of particle i set, behind set_particle's back
	## (a word the twin's asserts would not let a stage store).
	var s := _pool()
	s.particles[i * LiquidConstants.PARTICLE_WORDS + word] = value
	return s


static func _test_in_range_no_fault() -> Dictionary:
	## A state whose words are all in range has no fault (LiquidStateRange.
	## fault returns ""): the pool of three particles, among them one on
	## the grid's last quantum, (4 * 65_536 - 1, 3 * 65_536 - 1) = (262_143,
	## 196_607), and one at the origin; a state with no particle; the pool
	## with its flag at 1; the pool with a particle of the table's last id,
	## 8, and of the last kind, KIND_SEDIMENT = 2; the pool with a dead
	## particle (amount 0) inside the grid; and the pool with every other
	## word at an extreme, a velocity of -2^31, an amount of 2^31 - 1, an
	## energy of -1 and a carry of 2^31 - 1: the check reads the words a
	## stage indexes by and nothing else (the ranges of the other words are
	## the twin's asserts where a stage stores them). The spigot's words do
	## not matter while it is off: the default spigot (substance 0, the
	## nozzle at 0) and one with a substance of 99, a nozzle outside the
	## grid, a negative rate and a carry of 50, all off. The slots the
	## check reads are those under `live` that the buffer holds, the
	## smaller of the live count and the particles the buffer has words
	## for (Task 20's fix round 1, the tests review's M10): a state whose
	## live count, 5, is above its three particles is read over three slots
	## and raises nothing (its size is upload_refusal's fault), and a state
	## of live 1 whose third particle lies outside the grid has no fault,
	## the slots past live being no state. And a spigot that lacks a key
	## reads as off (the missing key is upload_refusal's too): on, with a
	## substance of 99 and no rate, it names no fault. The engine logs
	## nothing while the ten are asked (ErrorCounter): a read of a word
	## that is not there is an error the run goes on after, and the answer
	## it leaves is the empty text all the same, so the count of the
	## engine's lines is what tells it from no fault. Break: refuse the
	## last quantum of the grid (a state stage 14 leaves is refused), refuse
	## the substance sub_cap - 1, read the spigot's words when it is off
	## (a fresh state is refused), read `live` slots whatever the buffer
	## holds (the short state raises on a word that is not there: a line
	## logged), read every slot the buffer holds (the slot past live is
	## named), or read a spigot's words before its keys are known to be
	## there.
	var flagged := _pool()
	flagged.flag = 1
	var last_id := _with_word(0, LiquidConstants.W_SUBSTANCE, 8)
	last_id.particles[LiquidConstants.W_KIND] = LiquidConstants.KIND_SEDIMENT
	var dead := _with_word(1, LiquidConstants.W_AMOUNT, 0)
	var wild := _with_word(0, LiquidConstants.W_VEL_X, -(1 << 31))
	wild.particles[LiquidConstants.W_AMOUNT] = (1 << 31) - 1
	wild.particles[LiquidConstants.W_ENERGY] = -1
	wild.particles[LiquidConstants.W_CARRY_Y] = (1 << 31) - 1
	var off := _pool()
	off.spigot = {"on": false, "x_q": -5, "y_q": 99 * POS_ONE, "vel_x_q": 0, "vel_y_q": 0, "substance": 99, "rate_q": -1, "carry": 50}
	var short := _pool()
	short.live = 5
	var past_live := _with_word(2, LiquidConstants.W_POS_X, 4 * POS_ONE)
	past_live.live = 1
	var keyless := _pool()
	keyless.spigot = {"on": true, "x_q": -5, "y_q": 99 * POS_ONE, "vel_x_q": 0, "vel_y_q": 0, "substance": 99, "carry": 50}
	var states: Array[LiquidState] = [_pool(), LiquidState.new(4, 3, 9), flagged, last_id, dead, wild, off, short, past_live, keyless]
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	var got := PackedStringArray()
	for s in states:
		got.append(LiquidStateRange.fault(s))
	OS.remove_logger(counter)
	var expected := PackedStringArray(["", "", "", "", "", "", "", "", "", ""])
	var ok := (got == expected and counter.count() == 0 and _pool().live == 3 and LiquidConstants.KIND_SEDIMENT == 2 and L.props().size() == 9
		and short.particles.size() == 3 * LiquidConstants.PARTICLE_WORDS and past_live.particles.size() == 3 * LiquidConstants.PARTICLE_WORDS)
	var msg := "expected no fault in the pool, an empty state, the pool at flag 1, with the last id and kind, with a dead particle, with every other word at an extreme, with the words of a spigot that is off out of range, with a live count of 5 over three particles, with a particle past its live count outside the grid and with a spigot that is on and lacks its rate, %s, and no line logged while they are asked; got %s, %d line(s) logged %s" % [
		str(expected), str(got), counter.count(), str(counter.logged())]
	return H.result("state_range_in_range_no_fault", ok, msg)


static func _test_fault_per_word() -> Dictionary:
	## Each word a stage indexes by, out of range, is a fault of its own (plan
	## Task 20, the review's M1: the flag in liq_clear and liq_jacobi, a
	## particle's cell in the cell lists and every cell sum, its substance in
	## the per-substance sums and the table, and its kind in the boundary's
	## merge scratch, (cell * sub_cap + substance) * MERGE_KINDS + kind). On
	## the 4x3 pool of nine ids: the flag at 2 and at -1 (changed has two
	## words); particle 0 at x = 4 * 65_536 = 262_144, one quantum past the
	## grid's 4 columns, and at x = -1; at y = 3 * 65_536 = 196_608 and at y =
	## -1; its substance at 9, the table's size, and at -1, and at 0, the
	## empty id, while it holds an amount (Task 21a's fix round 1: the twin's
	## merge stops on a live particle of the empty id, and the device's would
	## scatter it where no slot reports it), an amount above 0 and an amount
	## of -1 alike (the closing minors' A3: the merge takes any amount but 0
	## as live, and an uploaded amount is any word), which a dead particle may
	## hold (no fault: a slot zeroed whole is one); its kind at 3 and at -1
	## (the kinds are 0 to MERGE_KINDS - 1 = 2); the same faults on the last
	## particle, index 2, the empty id among them, are named with its index; a
	## dead particle outside the grid is a fault too, since the cell lists
	## list every slot under live by its cell. The words are checked in the
	## order flag, then particle by particle the position, the substance and
	## the kind, so of two faults the first is named: a flag of 2 with a
	## particle outside the grid reads the flag's, and particle 0's substance
	## with particle 1's position reads particle 0's. Break: check the live
	## particles alone (the dead one outside the grid lists into a cell that
	## is not there), compare the position with <= (the first quantum past the
	## grid is taken), leave a word out (its fault reads ""), or refuse the
	## empty id for an amount above 0 alone (the row with -1 reads "").
	var out_x := 4 * POS_ONE
	var out_y := 3 * POS_ONE
	var where := "particle %d lies at (%d, %d), outside the grid's 4 by 3 cells"
	var mid := POS_ONE + POS_ONE / 2
	var dead_out := _with_word(2, LiquidConstants.W_AMOUNT, 0)
	dead_out.particles[2 * LiquidConstants.PARTICLE_WORDS + LiquidConstants.W_POS_Y] = out_y
	var flag_and_particle := _with_word(0, LiquidConstants.W_POS_X, out_x)
	flag_and_particle.flag = 2
	var two_particles := _with_word(0, LiquidConstants.W_SUBSTANCE, 9)
	two_particles.particles[LiquidConstants.PARTICLE_WORDS + LiquidConstants.W_POS_X] = -1
	var flag_high := _pool()
	flag_high.flag = 2
	var flag_low := _pool()
	flag_low.flag = -1
	var dead_empty := _with_word(2, LiquidConstants.W_AMOUNT, 0)
	dead_empty.particles[2 * LiquidConstants.PARTICLE_WORDS + LiquidConstants.W_SUBSTANCE] = 0
	var empty_below := _with_word(0, LiquidConstants.W_SUBSTANCE, 0)
	empty_below.particles[LiquidConstants.W_AMOUNT] = -1
	var cases: Array[Array] = [
		[flag_high, "the flag is 2, neither 0 nor 1"],
		[flag_low, "the flag is -1, neither 0 nor 1"],
		[_with_word(0, LiquidConstants.W_POS_X, out_x), where % [0, out_x, mid]],
		[_with_word(0, LiquidConstants.W_POS_X, -1), where % [0, -1, mid]],
		[_with_word(0, LiquidConstants.W_POS_Y, out_y), where % [0, mid, out_y]],
		[_with_word(0, LiquidConstants.W_POS_Y, -1), where % [0, mid, -1]],
		[_with_word(0, LiquidConstants.W_SUBSTANCE, 9), "particle 0's substance is 9, no id of the table's 9"],
		[_with_word(0, LiquidConstants.W_SUBSTANCE, -1), "particle 0's substance is -1, no id of the table's 9"],
		[_with_word(0, LiquidConstants.W_SUBSTANCE, 0), "particle 0 is live with the substance 0, the empty id"],
		[empty_below, "particle 0 is live with the substance 0, the empty id"],
		[dead_empty, ""],
		[_with_word(0, LiquidConstants.W_KIND, 3), "particle 0's kind is 3, none of the 3 kinds"],
		[_with_word(0, LiquidConstants.W_KIND, -1), "particle 0's kind is -1, none of the 3 kinds"],
		[_with_word(2, LiquidConstants.W_POS_X, out_x), where % [2, out_x, 0]],
		[_with_word(2, LiquidConstants.W_SUBSTANCE, 9), "particle 2's substance is 9, no id of the table's 9"],
		[_with_word(2, LiquidConstants.W_SUBSTANCE, 0), "particle 2 is live with the substance 0, the empty id"],
		[_with_word(2, LiquidConstants.W_KIND, 3), "particle 2's kind is 3, none of the 3 kinds"],
		[dead_out, where % [2, 0, out_y]],
		[flag_and_particle, "the flag is 2, neither 0 nor 1"],
		[two_particles, "particle 0's substance is 9, no id of the table's 9"],
	]
	var wrong := PackedStringArray()
	for row in cases:
		var s: LiquidState = row[0]
		var expected: String = row[1]
		var got := LiquidStateRange.fault(s)
		if got != expected:
			wrong.append("expected `%s`, got `%s`" % [expected, got])
	var ok := wrong.is_empty() and cases.size() == 20 and LiquidState.MERGE_KINDS == 3 and empty_below.particles[LiquidConstants.W_AMOUNT] == -1
	var msg := "expected the 20 cases as written (the flag at 2 and -1; particle 0 one quantum past the grid and at -1 on each axis, its substance at 9 and -1, and at 0 while it holds an amount, above 0 and at -1, with no fault for a dead particle of the empty id, its kind at 3 and -1; the last particle's four; a dead particle outside the grid; and the first of two faults); got %d wrong: %s" % [
		wrong.size(), "; ".join(wrong)]
	return H.result("state_range_fault_per_word", ok, msg)


static func _spigot(key: String, value: int) -> LiquidState:
	## The pool with its spigot on in range (water from the middle of cell
	## (1, 1), half a cell a tick, a carry of 11) and one of its words set.
	var s := _pool()
	s.spigot = {"on": true, "x_q": POS_ONE + POS_ONE / 2, "y_q": POS_ONE + POS_ONE / 2, "vel_x_q": 0, "vel_y_q": POS_ONE,
		"substance": H.WATER, "rate_q": FixedMath.FRAC_ONE / 2, "carry": 11}
	if key != "":
		s.spigot[key] = value
	return s


static func _test_spigot_words_when_on() -> Dictionary:
	## The spigot's words are the stage's when the spigot is on, and the
	## check holds them to the ranges the twin's stage asserts before it
	## spawns (LiqSpigot.run and _spawn): the substance an id of the table
	## above 0 (it indexes the density and the heat capacity), the nozzle
	## inside the grid (a spawned particle lies there, and its cell is an
	## index), the rate not negative and the carry 0 to SUBSTEPS_PER_TICK -
	## 1 = 11 (the two give the count of particles a substep appends, the
	## stage's loop). On the 4x3 pool with a spigot that is on: in range (a
	## carry of 11, the nozzle on the grid's last quantum, the last id 8, a
	## rate of 0) there is no fault; the substance at 0 and at 9; the
	## nozzle's x at 262_144 and at -1, its y at 196_608 and at -1; a rate
	## of -1; a carry of 12 and of -1; each is named. Of a particle out of
	## range and a spigot out of range the particle is named, the spigot's
	## words being checked last. Break: take the substance 0 (the spawn
	## reads the empty id's density), check the carry against 12 with <=,
	## or check the spigot before the particles.
	var last := _spigot("x_q", 4 * POS_ONE - 1)
	last.spigot["y_q"] = 3 * POS_ONE - 1
	last.spigot["substance"] = 8
	last.spigot["rate_q"] = 0
	var both := _spigot("substance", 0)
	both.particles[LiquidConstants.W_KIND] = 3
	var nozzle := "the spigot is on with its nozzle at (%d, %d), outside the grid's 4 by 3 cells"
	var mid := POS_ONE + POS_ONE / 2
	var cases: Array[Array] = [
		[_spigot("", 0), ""],
		[last, ""],
		[_spigot("substance", 0), "the spigot is on with the substance 0, no substance of the table's 9"],
		[_spigot("substance", 9), "the spigot is on with the substance 9, no substance of the table's 9"],
		[_spigot("x_q", 4 * POS_ONE), nozzle % [4 * POS_ONE, mid]],
		[_spigot("x_q", -1), nozzle % [-1, mid]],
		[_spigot("y_q", 3 * POS_ONE), nozzle % [mid, 3 * POS_ONE]],
		[_spigot("y_q", -1), nozzle % [mid, -1]],
		[_spigot("rate_q", -1), "the spigot is on with the rate -1, a negative rate"],
		[_spigot("carry", 12), "the spigot is on with the carry 12, outside 0 to 11"],
		[_spigot("carry", -1), "the spigot is on with the carry -1, outside 0 to 11"],
		[both, "particle 0's kind is 3, none of the 3 kinds"],
	]
	var wrong := PackedStringArray()
	for row in cases:
		var s: LiquidState = row[0]
		var expected: String = row[1]
		var got := LiquidStateRange.fault(s)
		if got != expected:
			wrong.append("expected `%s`, got `%s`" % [expected, got])
	var ok := wrong.is_empty() and cases.size() == 12 and LiquidConstants.SUBSTEPS_PER_TICK == 12
	var msg := "expected the 12 cases as written (a spigot on and in range, at its ranges' ends, then its substance at 0 and 9, its nozzle past the grid and at -1 on each axis, a rate of -1, a carry of 12 and of -1, and a particle's fault before the spigot's); got %d wrong: %s" % [
		wrong.size(), "; ".join(wrong)]
	return H.result("state_range_spigot_words_when_on", ok, msg)


static func _test_pattern_state_out_of_range() -> Dictionary:
	## The harness's round-trip fixture is a state no stage may run on (the
	## review's M1: "nothing makes such a state today except the harness's
	## own pattern_state", which the smoke test uploads): every word of
	## LiquidParity.pattern_state is a hash draw, so its particles lie
	## outside any grid and the check names a fault, while upload_refusal,
	## which reads sizes and the scalars' fit alone, takes the state: the
	## frame carries it up and back, and the stages are refused (the smoke
	## test holds that on a device). For the 5x3 fixture of the smoke test
	## (37 particles, a list of 41, seed 3) and the 3x2 one of the frame's
	## tests (5 particles, 7 listed, seed 11): upload_refusal reads "" on a
	## solver of that shape and the range check does not. The first word
	## the check reads is the flag, which the fixture sets to 1, in range,
	## so the fault it names is a particle's. Break: fold the range check
	## into upload_refusal (the round trip's upload is refused and the
	## smoke test's clause 3 fails), or have the check pass a state whose
	## size checks pass.
	var wrong := PackedStringArray()
	for row: Array in [[5, 3, 37, 41, 3], [3, 2, 5, 7, 11]]:
		var width: int = row[0]
		var height: int = row[1]
		var live: int = row[2]
		var listed: int = row[3]
		var pattern_seed: int = row[4]
		var s := LiquidParity.pattern_state(width, height, L.props().size(), live, listed, pattern_seed)
		var g := LiquidGpuSolver.new()
		g.setup(width, height, L.props(), 1)
		var sized := g.upload_refusal(s)
		g.cleanup()
		var fault := LiquidStateRange.fault(s)
		if sized != "" or not fault.begins_with("particle "):
			wrong.append("%dx%d: upload_refusal `%s`, the range check `%s`" % [width, height, sized, fault])
	var ok := wrong.is_empty()
	var msg := "expected the two pattern states to pass upload_refusal and to have a particle's fault in the range check; got %s" % str(wrong)
	return H.result("state_range_pattern_state_out_of_range", ok, msg)
