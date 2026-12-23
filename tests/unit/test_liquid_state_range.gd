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
## hand in its test's comment (exact T1). The suite also holds the range
## rows of the settling design's amendment 1 (2026-12-14, 6.2; exact T3)
## for the words S21, S22, S24 and S25 add to the state's derived fields
## and to stages 3c, 8 and 9: N10 (rest_liquid), N11 (p_air), N13 (a
## pressing side in the sweep and in the loss), N14 (the weights of stage
## 8's divisor) and N15 (the slabs of a cell's liquid). Each bound is a
## named static predicate asserted where its value is formed; its row
## calls the predicate at the edge and one past, drives the stage at the
## edge, and reads the asserting line from the source, since no run can
## pass the edge without stopping on it.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const POS_ONE := FixedMath.POS_ONE
const LIQUID := LiquidConstants.KIND_LIQUID
const FLUID := LiquidConstants.TYPE_FLUID
const DENSITY_SOURCE := "res://src/liquids/twin/stage_density.gd"
const MASS_SOURCE := "res://src/liquids/twin/stage_mass.gd"
const P2G_SOURCE := "res://src/liquids/twin/stage_p2g.gd"
const JACOBI_SOURCE := "res://src/liquids/twin/stage_jacobi.gd"
const GRADIENT_SOURCE := "res://src/liquids/twin/stage_gradient.gd"
const MATH_SOURCE := "res://src/liquids/liquid_math.gd"
## Water's inv_rho and mercury's (TestLiquidPressure's), and the largest
## inv_rho of a FLUID cell, 2^36 / 129 = 532_709_121 (LiqDensity's
## header: a FLUID cell's rho is at least 129).
const WATER_INV := 65_536
const MERCURY_INV := 4854
const LIGHT_INV := 532_709_121
const SCALE := 1 << LiquidConstants.INV_RHO_SHIFT


static func run_tests() -> Array:
	return [
		_test_in_range_no_fault(),
		_test_fault_per_word(),
		_test_spigot_words_when_on(),
		_test_pattern_state_out_of_range(),
		_test_range_n10_rest_liquid(),
		_test_range_n11_air_pressure(),
		_test_range_n13_pressing_side(),
		_test_range_n14_vertical_weights(),
		_test_range_n15_slabs(),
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
	## And the order of the slabs (the settling plan's Task 16b): every word
	## of slab_order is an id of the table, 0 to sub_cap - 1 = 8, since
	## stage 3c (liq_normalise part 1) indexes cell_slab_amount and
	## substance_density by it. The pool's table gives it [8, 6, 2, 7, 4,
	## 3, 1, 5, 0] (the ids by density falling: mercury 14_155_776, iron
	## 8_252_293, sand 2_621_440, gravel 2_306_867, water 1_048_576, ash
	## 524_288, air 1258, steam 629, the empty id 0), in range. Its place
	## 0 at -1 reads "slab_order[0] is -1, no id of the table's 9" and its
	## place 8 at 9, the table's size, "slab_order[8] is 9, no id of the
	## table's 9"; place 0 at 0 ([0, 6, 2, 7, 4, 3, 1, 5, 0]: the low end,
	## twice) and place 8 at 8 ([8, 6, 2, 7, 4, 3, 1, 5, 8]: the high end,
	## twice) read no fault, the check being of the range and not of each
	## id once (a repeated id gives a wrong sum and no stray read). The order is
	## looked for after the flag and before the particles: a flag of 2
	## with slab_order[0] at -1 reads the flag's, and slab_order[8] at 9
	## with particle 0 outside the grid reads the order's. Break: leave the
	## order unchecked (the two rows read ""), compare with <= sub_cap (9
	## is taken), or check it after the particles.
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
	var order_low := _pool()
	order_low.slab_order[0] = -1
	var order_high := _pool()
	order_high.slab_order[8] = 9
	var order_low_end := _pool()
	order_low_end.slab_order[0] = 0
	var order_high_end := _pool()
	order_high_end.slab_order[8] = 8
	var flag_and_order := _pool()
	flag_and_order.flag = 2
	flag_and_order.slab_order[0] = -1
	var order_and_particle := _with_word(0, LiquidConstants.W_POS_X, out_x)
	order_and_particle.slab_order[8] = 9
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
		[order_low, "slab_order[0] is -1, no id of the table's 9"],
		[order_high, "slab_order[8] is 9, no id of the table's 9"],
		[order_low_end, ""],
		[order_high_end, ""],
		[flag_and_order, "the flag is 2, neither 0 nor 1"],
		[order_and_particle, "slab_order[8] is 9, no id of the table's 9"],
	]
	var wrong := PackedStringArray()
	for row in cases:
		var s: LiquidState = row[0]
		var expected: String = row[1]
		var got := LiquidStateRange.fault(s)
		if got != expected:
			wrong.append("expected `%s`, got `%s`" % [expected, got])
	var ok := (wrong.is_empty() and cases.size() == 26 and LiquidState.MERGE_KINDS == 3 and empty_below.particles[LiquidConstants.W_AMOUNT] == -1
		and _pool().slab_order == PackedInt32Array([8, 6, 2, 7, 4, 3, 1, 5, 0]))
	var msg := "expected the 26 cases as written (the flag at 2 and -1; particle 0 one quantum past the grid and at -1 on each axis, its substance at 9 and -1, and at 0 while it holds an amount, above 0 and at -1, with no fault for a dead particle of the empty id, its kind at 3 and -1; the last particle's four; a dead particle outside the grid; the first of two faults; slab_order at -1 in place 0 and at 9 in place 8, no fault with 0 in places 0 and 8 or 8 in both, and the flag before the order and the order before the particles) and the pool's order [8, 6, 2, 7, 4, 3, 1, 5, 0]; got %d wrong: %s, the pool's order %s" % [
		wrong.size(), "; ".join(wrong), str(_pool().slab_order)]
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


static func _lines(source: String, head: String, pattern: String) -> int:
	## The number of code lines of the function `head` of a source file
	## that match the pattern, read with the static guards' scanner
	## (comments and messages left out).
	var text := FileAccess.get_file_as_string(source)
	var patterns: PackedStringArray = [pattern]
	return TestStaticGuards.findings(L.body_of(text, "static func " + head + "("), patterns, head).size()


static func _test_range_n10_rest_liquid() -> Dictionary:
	## The range row of N10 (settling amendment 1, 6.2): rest_liquid is at
	## most the cell's liquid fill, a word, and in an AIR cell, the only
	## place it is read, it is under FLUID_FILL_Q = 524_288, since an AIR
	## cell's whole fill is. LiqDensity.rest_fits is the predicate, 0 to
	## 524_287, asserted in air_pressure once the cell is known to be AIR
	## and before the product is formed; the sum itself is stored through
	## LiquidState.store in stage 2, which asserts the word. Driven through
	## stages 1 to 3c on a 3x4 state, water at rest in (1, 2) = 7 on the
	## floor: 262_144 and 262_143 (524_287): rest_liquid 524_287, the
	## whole liquid fill, the cell AIR, p_air 524_287 * 3276 / 8 / 65_536 =
	## 3275; 262_144 twice (524_288), one quantum past: the cell is FLUID,
	## so the 524_288 its rest_liquid holds is not read and p_air is 0. As
	## built the predicate is a stub that takes nothing and no line asserts
	## it. Break: let rest_fits take 524_288 (a weight past N11's
	## 214_695_526), assert it before the type is read (the FLUID cell
	## stops the stage), or store the sum with no guard.
	var fits: Array[bool] = [LiqDensity.rest_fits(0), LiqDensity.rest_fits(524_287), LiqDensity.rest_fits(524_288), LiqDensity.rest_fits(-1)]
	var got: Array = []
	for last: int in [262_143, 262_144]:
		var s := L.state(3, 4)
		L.lay(s, 7, H.WATER, LIQUID, [262_144, last])
		L.settle_fields(s)
		got.append([s.rest_liquid[7], s.fill_liquid[7], s.type[7], s.p_air[7]])
	var expected: Array = [[524_287, 524_287, LiquidConstants.TYPE_AIR, 3275], [524_288, 524_288, FLUID, 0]]
	var asserted: Array[int] = [_lines(DENSITY_SOURCE, "air_pressure", "\\bassert\\(.*\\brest_fits\\("),
		_lines(P2G_SOURCE, "run", "\\bLiquidState\\.store\\(s\\.rest_liquid\\b")]
	var ok := fits == [true, true, false, false] and got == expected and asserted == [1, 1] and LiquidConstants.FLUID_FILL_Q == 524_288
	var msg := "expected rest_fits of [0, 524_287, 524_288, -1] = [true, true, false, false], [rest_liquid, fill_liquid, type, p_air] at 524_287 and at 524_288 = %s, and one line of air_pressure asserting rest_fits and one of stage 2 storing the sum through the guard; got %s, %s, lines %s" % [
		str(expected), str(fits), str(got), str(asserted)]
	return H.result("range_n10_rest_liquid", ok, msg)


static func _test_range_n11_air_pressure() -> Dictionary:
	## The range row of N11 (settling amendment 1, 6.2): the pressing
	## cell's pressure. rest_liquid * GRAVITY_SUBSTEP_Q is at most 524_287
	## * 3276 = 1_717_564_212, a positive word (2^31 is 2_147_483_648);
	## shifted up by 16 and divided by 2^19 it is at most 214_695_526
	## (LiqDensity.rest_weight; air_pressure_two_roads_equal holds the two
	## roads); divided by inv_rho, which is at least 2^36 / 67_108_863 =
	## 1024 (no rho is above the table's densest, LiquidTableRange), p_a is
	## at most 214_695_526 / 1024 = 209_663 (.6), under 2^18 = 262_144.
	## LiqDensity.air_pressure_fits is the predicate, 0 to 209_663,
	## asserted in air_pressure where the quotient is formed. Driven on a
	## cell typed by hand, the AIR cell (1, 2) = 7 of a 3x4 state on the
	## ring's floor with 524_287 at rest: at inv_rho 1024 it reads 209_663,
	## the edge; at 1025, 214_695_526 / 1025 = 209_459; at water's 65_536,
	## 3275. One past the edge is an inv_rho of 1023 (209_868), which no
	## table gives and the assert stops. As built the function reads 0 and
	## the predicate is a stub. Break: let air_pressure_fits take 209_664,
	## or form the quotient with no guard (a rho past the table's densest
	## passes in silence to the device's word).
	var fits: Array[bool] = [LiqDensity.air_pressure_fits(0), LiqDensity.air_pressure_fits(209_663),
		LiqDensity.air_pressure_fits(209_664), LiqDensity.air_pressure_fits(-1)]
	var got: Array[int] = [LiqDensity.rest_weight(524_287)]
	for inv: int in [1024, 1025, WATER_INV]:
		var s := L.typed_state(3, 4)
		s.rest_liquid[7] = 524_287
		s.inv_rho[7] = inv
		got.append(LiqDensity.air_pressure(s, 7))
	var expected: Array[int] = [214_695_526, 209_663, 209_459, 3275]
	var by_hand := (524_287 * 3276 == 1_717_564_212 and LiquidMath.fits_i32(1_717_564_212) and 214_695_526 / 1024 == 209_663
		and 209_663 < 1 << 18 and (1 << 36) / 67_108_863 == 1024 and 214_695_526 / 1023 == 209_868)
	var asserted := _lines(DENSITY_SOURCE, "air_pressure", "\\bassert\\(.*\\bair_pressure_fits\\(")
	var ok := fits == [true, true, false, false] and got == expected and by_hand and asserted == 1
	var msg := "expected air_pressure_fits of [0, 209_663, 209_664, -1] = [true, true, false, false], [the weight of 524_287, p_a at inv_rho 1024, at 1025, at 65_536] = %s, and one line of air_pressure asserting it; got %s, %s, by hand %s, lines %d" % [
		str(expected), str(fits), str(got), str(by_hand), asserted]
	return H.result("range_n11_air_pressure", ok, msg)


static func _test_range_n13_pressing_side() -> Dictionary:
	## The range row of N13 (settling amendment 1, 6.2): stages 8 and 9
	## beside a pressing cell. Stage 8: a pressing side's product is the
	## FLUID cell's weight, under 2^29, by p_a, under 2^18, so under 2^47,
	## and four of them with the divergence's term stay inside the chain's
	## 2^62 as in force. LiqJacobi.pressing_fits(weight, p_a) is the
	## predicate, the weight 0 to 2^29 - 1 and p_a 0 to 2^18 - 1, asserted
	## in terms where the product is formed. Driven at the widest state
	## the bounds leave: the FLUID cell (2, 2) = 12 of a 5x5 state at the
	## largest inv_rho, 532_709_121, its four neighbours AIR cells laid by
	## hand at N11's edge, p_air 209_663: terms [4, 4 * 532_709_121 =
	## 2_130_836_484, 4 * 532_709_121 * 209_663 = 4 * 111_689_392_436_223 =
	## 446_757_569_744_892], each product under 2^47 = 140_737_488_355_328,
	## and with no divergence the sweep writes 209_663 exactly.
	## Stage 9: the difference of a pressure word and p_a is formed where
	## the difference of a pressure word and 0 was, and the bound in force
	## covers it: with p_a at most 209_663 it is at most 2^31 + 209_663 =
	## 2_147_693_311 in magnitude, inside the 2^32 - 1 by which two pressure
	## words may differ (LiquidEdgeStates' pressure_difference: no word
	## holds it, the twin forms the product natively and the device as two
	## signed products), and what the twin asserts is the fit in force,
	## the quotient a signed word (LiquidMath.fits_i32 in div_oriented_i64,
	## which the loss calls) and the face a word (LiquidState.store).
	## Driven on a 3x4 state, an AIR cell (1, 1) = 4 laid at p_air 209_663
	## over the FLUID cell 7: (a) the widest difference, the cell of
	## mercury (weight 4854) at p = -2^31: the difference is -2_147_693_311,
	## past a word, the product -10_424_903_331_594, the face loses
	## -159_071_400 (61_194 over) and reads 159_071_400. (b) The quotient
	## at the word's end, the cell of water (weight 65_536) at p = -2^31 +
	## 209_663 = -2_147_273_985 with the face at -1: the difference is
	## -2^31, the face loses -2^31 exactly, the least word, and reads -1 +
	## 2^31 = 2_147_483_647, the largest: both asserts at their ends. One
	## quantum of pressure lower and the quotient is -2^31 - 1, which the
	## assert stops (fits_i32 refuses it) and the device would wrap; B4's
	## bound keeps a pool far inside. As built the stage 8 predicate is a
	## stub, the sweep reads 0 for the four sides, and the loss reads the
	## AIR side at 0: (a) reads 2^31 * 4854 / 2^16 = 159_055_872 and (b)
	## -1 + 2_147_273_985 = 2_147_273_984. Break: let pressing_fits take a
	## weight of 2^29 (four of them pass stage 8's signed divisor) or a p_a
	## of 2^18, form the product with no guard, or hold the loss's
	## difference to a signed word ((a) stops, and so does the difference
	## of two pressure words the stage takes today).
	var two_29 := 1 << 29
	var two_18 := 1 << 18
	var two_31 := 1 << 31
	var products: Array[bool] = [LiqJacobi.pressing_fits(two_29 - 1, two_18 - 1), LiqJacobi.pressing_fits(two_29, 0),
		LiqJacobi.pressing_fits(0, two_18), LiqJacobi.pressing_fits(0, 0), LiqJacobi.pressing_fits(-1, 0),
		LiqJacobi.pressing_fits(1, -1), LiqJacobi.pressing_fits(LIGHT_INV, 209_663)]
	var products_expected: Array[bool] = [true, false, false, true, false, false, true]
	var quotients: Array[bool] = [LiquidMath.fits_i32(two_31 - 1), LiquidMath.fits_i32(two_31),
		LiquidMath.fits_i32(-two_31), LiquidMath.fits_i32(-two_31 - 1)]
	var quotients_expected: Array[bool] = [true, false, true, false]
	var s := L.typed_state(5, 5)
	s.type[12] = FLUID
	s.inv_rho[12] = LIGHT_INV
	for c: int in [7, 11, 13, 17]:
		s.p_air[c] = 209_663
	var terms := LiqJacobi.terms(s, s.p, 2, 2)
	LiqJacobi.run(s, 1)
	var widest := L.typed_state(3, 4)
	widest.type[7] = FLUID
	widest.inv_rho[7] = MERCURY_INV
	widest.p_air[4] = 209_663
	widest.p[7] = -two_31
	LiqGradient.run(widest)
	var ends := L.typed_state(3, 4)
	ends.type[7] = FLUID
	ends.inv_rho[7] = WATER_INV
	ends.p_air[4] = 209_663
	ends.p[7] = -2_147_273_985
	ends.v[7] = -1
	LiqGradient.run(ends)
	var by_hand := (LIGHT_INV * 209_663 == 111_689_392_436_223 and 111_689_392_436_223 < 1 << 47 and LIGHT_INV < two_29
		and 209_663 < two_18 and -two_31 - 209_663 == -2_147_693_311 and 2_147_693_311 * 4854 == 10_424_903_331_594
		and 159_071_400 * SCALE + 61_194 == 10_424_903_331_594 and -2_147_273_985 - 209_663 == -two_31
		and 2_147_693_311 < LiquidMath.MASK32)
	var asserted: Array[int] = [_lines(JACOBI_SOURCE, "terms", "\\bassert\\(.*\\bpressing_fits\\("),
		_lines(GRADIENT_SOURCE, "_loss", "\\bLiquidMath\\.div_oriented_i64\\("),
		_lines(MATH_SOURCE, "div_oriented_i64", "\\bassert\\(fits_i32\\(result\\)"),
		_lines(GRADIENT_SOURCE, "run", "\\bLiquidState\\.store\\(s\\.[uv], f, s\\.[uv]\\[f\\] - _loss\\(")]
	var ok := (products == products_expected and quotients == quotients_expected
		and terms == PackedInt64Array([4, 2_130_836_484, 446_757_569_744_892]) and s.p == L.sparse(25, {12: 209_663})
		and widest.v == L.sparse(15, {7: 159_071_400}) and ends.v == L.sparse(15, {7: 2_147_483_647}) and by_hand
		and asserted == [1, 1, 1, 2])
	var msg := "expected pressing_fits of [(2^29 - 1, 2^18 - 1), (2^29, 0), (0, 2^18), (0, 0), (-1, 0), (1, -1), (532_709_121, 209_663)] = %s, fits_i32 of [2^31 - 1, 2^31, -2^31, -2^31 - 1] = %s, the widest cell's terms [4, 2_130_836_484, 446_757_569_744_892] and its p 209_663 after a sweep, v 7 = 159_071_400 at the widest difference and 2_147_483_647 at the quotient's end, and the lines [terms asserting pressing_fits, the loss dividing through div_oriented_i64, its assert of the quotient, the two stores of run] = [1, 1, 1, 2]; got %s, %s, terms %s, p %s, v %s and %s, by hand %s, lines %s" % [
		str(products_expected), str(quotients_expected), str(products), str(quotients), str(terms), str(s.p), str(widest.v), str(ends.v),
		str(by_hand), str(asserted)]
	return H.result("range_n13_pressing_side", ok, msg)


static func _test_range_n14_vertical_weights() -> Dictionary:
	## The range row of N14 (settling amendment 1, 6.2): a vertical face's
	## weight is the inv_rho of a FLUID cell where the mean of two such
	## was, at most 532_709_121 by stage 3c's bound (rho at least 129), so
	## four weights sum to at most 4 * 532_709_121 = 2_130_836_484 and
	## stage 8's divisor is a positive signed word as in force (at rho 128
	## four would be 4 * 2^29 = 2^31). LiqJacobi.weight_sum_fits is the
	## predicate, 0 to 2^31 - 1, asserted in terms where the sum is formed.
	## Driven: (a) the FLUID cell (2, 2) = 12 of a 5x5 state and its four
	## neighbours, all FLUID at 532_709_121, the neighbours' p 1 above
	## (cell 7), 2 below (17), 3 left (11) and 4 right (13): the weights
	## are the cell's own (the lower cell of the face above it), the cell
	## below's, and two means, each 532_709_121: terms [4, 2_130_836_484,
	## 532_709_121 * 10 = 5_327_091_210]. (b) The case S24 moves, a face
	## over the lightest cell: water at (1, 1) = 4 over a cell at
	## 532_709_121 at (1, 2) = 7 with p 1, on a 3x4 state: the face weighs
	## the lower cell's whole 532_709_121 where the mean weighed
	## (65_536 + 532_709_121) / 2 = 266_387_328, terms [1, 532_709_121,
	## 532_709_121]: the bound is the same one. As built (a) reads the
	## same sum and (b) the mean; the predicate is a stub and no line
	## asserts it. Break: let weight_sum_fits take 2^31 (the divisor is no
	## signed word), or weigh a vertical face by the sum of the two.
	var two_31 := 1 << 31
	var fits: Array[bool] = [LiqJacobi.weight_sum_fits(0), LiqJacobi.weight_sum_fits(2_130_836_484),
		LiqJacobi.weight_sum_fits(two_31 - 1), LiqJacobi.weight_sum_fits(two_31), LiqJacobi.weight_sum_fits(-1)]
	var fits_expected: Array[bool] = [true, true, true, false, false]
	var a := L.typed_state(5, 5)
	var p_of := {12: 0, 7: 1, 17: 2, 11: 3, 13: 4}
	for c: int in p_of:
		var value: int = p_of[c]
		a.type[c] = FLUID
		a.inv_rho[c] = LIGHT_INV
		a.p[c] = value
	var a_terms := LiqJacobi.terms(a, a.p, 2, 2)
	var b := L.typed_state(3, 4)
	b.type[4] = FLUID
	b.type[7] = FLUID
	b.inv_rho[4] = WATER_INV
	b.inv_rho[7] = LIGHT_INV
	b.p[7] = 1
	var b_terms := LiqJacobi.terms(b, b.p, 1, 1)
	var by_hand := 4 * LIGHT_INV == 2_130_836_484 and 4 * (1 << 29) == two_31 and (1 << 36) / 129 == LIGHT_INV and (1 << 36) / 128 == 1 << 29
	var asserted := _lines(JACOBI_SOURCE, "terms", "\\bassert\\(.*\\bweight_sum_fits\\(")
	var ok := (fits == fits_expected and a_terms == PackedInt64Array([4, 2_130_836_484, 5_327_091_210])
		and b_terms == PackedInt64Array([1, 532_709_121, 532_709_121]) and by_hand and asserted == 1)
	var msg := "expected weight_sum_fits of [0, 2_130_836_484, 2^31 - 1, 2^31, -1] = %s, the terms [4, 2_130_836_484, 5_327_091_210] of a cell among four at the largest inv_rho and [1, 532_709_121, 532_709_121] of water over the lightest cell, and one line of terms asserting it; got %s, %s, %s, by hand %s, lines %d" % [
		str(fits_expected), str(fits), str(a_terms), str(b_terms), str(by_hand), asserted]
	return H.result("range_n14_vertical_weights", ok, msg)


static func _test_range_n15_slabs() -> Dictionary:
	## The range row of N15 (settling amendment 1, 6.2): the words of
	## S25's slabs, each a named predicate of LiqDensity asserted in
	## rho_liquid where its value is formed. A slab's amount is above 0
	## and the total a positive word (slab_total_fits, 1 to 2^31 - 1; in
	## a cell it is fill_liquid, which stage 3c asserts of the slabs it
	## gathers, and each entry of the bank is stored through
	## LiquidState.store in stage 3b). A slab's bottom and top over the
	## total, shifted up by 20, are at most 2^20 (slab_height_fits, 0 to
	## 1_048_576), so the square of a top is at most 2^40, one product in
	## two words, (256, 0); floored down by 20 it is at most 2^20 and the
	## weight, a difference of two such, is 0 to 2^20 (slab_weight_fits).
	## A slab's density is at most the densest a table may hold,
	## 67_108_863 = 2^26 - 1 (slab_density_fits, 0 to 67_108_863;
	## LiquidTableRange: 32 * density_q under 2^31), so density_q * w is
	## at most 67_108_863 * 2^20 = 70_368_743_129_088, under 2^46 =
	## 70_368_744_177_664; and the sum over the slabs is at most the
	## cell's densest slab's density times 2^20, the weights summing to
	## 2^20 (slab_sum_fits(sum, densest)): at the table's densest that
	## same 70_368_743_129_088, the two words (16_383, 4_293_918_720), the
	## low one past 2^31. The density is the sum floored down by 20 and
	## lies between the lightest and the densest slab's (rho_liquid_fits).
	## Driven at the edge. One slab of the densest, 2^20 q: its top 2^20,
	## the square 2^40, the weight 2^20, the product and the sum at their
	## edge: 67_108_863. Two slabs of the densest, 1 q each: the tops
	## 524_288 and 2^20, the weights 262_144 and 786_432, the sum the same
	## edge: 67_108_863. The largest total, 2^31 - 1, as 2^31 - 2 q of the
	## densest under 1 q of the lightest a table may hold, 131: the lower
	## top is ((2^31 - 2) << 20) / (2^31 - 1) = 1_048_575 (2^20 less a
	## two-thousandth), its square 2^40 - 2^21 + 1, floored 1_048_574; the
	## weights 1_048_574 and 2; the sum 67_108_863 * 1_048_574 + 131 * 2 =
	## 70_368_608_911_362 + 262 = 70_368_608_911_624, the density that >>
	## 20 = 67_108_735 (.0003), between 131 and 67_108_863. Through stages
	## 1 to 3c, a 4x4 state whose table gives mercury's id the densest
	## density, the cells (1, 2) = 9 and (2, 2) = 10 on the ring's floor
	## under empty cells. Cell 9, eight eighths of it: the mass sum 2^20 *
	## 67_108_863, the words (16_383, 4_293_918_720), the low one reading
	## back as -1_048_576; mass and rho 67_108_863, inv_rho 2^36 /
	## 67_108_863 = 1024, the least a cell reads (N11's INV_RHO_MIN). Cell
	## 10, seven eighths of it under an eighth of water afloat: the
	## weights 802_816 and 245_760, the sum 67_108_863 * 802_816 +
	## 1_048_576 * 245_760 = 53_876_068_958_208 + 257_698_037_760 =
	## 54_133_766_995_968, the density 51_625_983 (.2); the mass sum 2^20
	## times that, the words (12_603, 4_293_918_720), the low one reading
	## back as -1_048_576; mass and rho 51_625_983, inv_rho 2^36 /
	## 51_625_983 = 1331. One past an edge no table and no cell gives, and
	## the assert stops it; the lines are read from the source. As built
	## the predicates are stubs that take nothing, rho_liquid reads 0 and
	## asserts nothing, and R24 weighs cell 10's water as mercury
	## (67_108_863). Break: let a predicate take one more (a top past the
	## total, a weight past 2^20: a sum past the two words the device
	## forms it in); form a value with no guard; or bound the sum by 2^46
	## flat (a cell lighter than the table's edge could then pass its own
	## densest slab unseen).
	var densest := 67_108_863
	var edge := densest << 20
	var fits: Array[bool] = [
		LiqDensity.slab_total_fits(1), LiqDensity.slab_total_fits(2_147_483_647), LiqDensity.slab_total_fits(0),
		LiqDensity.slab_total_fits(2_147_483_648),
		LiqDensity.slab_height_fits(0), LiqDensity.slab_height_fits(1_048_576), LiqDensity.slab_height_fits(1_048_577),
		LiqDensity.slab_height_fits(-1),
		LiqDensity.slab_weight_fits(0), LiqDensity.slab_weight_fits(1_048_576), LiqDensity.slab_weight_fits(1_048_577),
		LiqDensity.slab_weight_fits(-1),
		LiqDensity.slab_density_fits(0), LiqDensity.slab_density_fits(densest), LiqDensity.slab_density_fits(densest + 1),
		LiqDensity.slab_density_fits(-1),
		LiqDensity.slab_sum_fits(0, densest), LiqDensity.slab_sum_fits(edge, densest), LiqDensity.slab_sum_fits(edge + 1, densest),
		LiqDensity.slab_sum_fits(-1, densest), LiqDensity.slab_sum_fits(132 << 20, 132), LiqDensity.slab_sum_fits((132 << 20) + 1, 132),
		LiqDensity.rho_liquid_fits(131, 131, 132), LiqDensity.rho_liquid_fits(132, 131, 132), LiqDensity.rho_liquid_fits(130, 131, 132),
		LiqDensity.rho_liquid_fits(133, 131, 132),
	]
	var want_fits: Array[bool] = [
		true, true, false, false,
		true, true, false, false,
		true, true, false, false,
		true, true, false, false,
		true, true, false, false, true, false,
		true, true, false, false,
	]
	var direct: Array[int] = [
		LiqDensity.rho_liquid(PackedInt32Array([1_048_576]), PackedInt32Array([densest])),
		LiqDensity.rho_liquid(PackedInt32Array([1, 1]), PackedInt32Array([densest, densest])),
		LiqDensity.rho_liquid(PackedInt32Array([2_147_483_646, 1]), PackedInt32Array([densest, 131])),
	]
	var want_direct: Array[int] = [67_108_863, 67_108_863, 67_108_735]
	var props := L.props()
	props.density_q[H.MERCURY] = densest
	var s := LiquidState.new(4, 4, props.size())
	s.set_substance_table(props)
	s.obstacle = L.state(4, 4).obstacle
	L.lay(s, 9, H.MERCURY, LIQUID, L._eighths(8))
	L.lay(s, 10, H.WATER, LIQUID, L._eighths(1))
	L.lay(s, 10, H.MERCURY, LIQUID, L._eighths(7))
	L.settle_fields(s)
	var got: Array[int] = []
	for c: int in [9, 10]:
		got.append_array([s.cell_slab_amount[c * 9 + H.MERCURY], s.cell_slab_amount[c * 9 + H.WATER], s.cell_mass_hi[c], s.cell_mass_lo[c],
			s.mass[c], s.rho[c], s.inv_rho[c]])
	var expected: Array[int] = [
		1_048_576, 0, 16_383, -1_048_576, 67_108_863, 67_108_863, 1024,
		917_504, 131_072, 12_603, -1_048_576, 51_625_983, 51_625_983, 1331,
	]
	var by_hand := (edge == 70_368_743_129_088 and edge < 1 << 46 and edge == 16_383 * (1 << 32) + 4_293_918_720
		and 1_048_576 * 1_048_576 == 1 << 40 and (2_147_483_646 << 20) / 2_147_483_647 == 1_048_575
		and (1_048_575 * 1_048_575) >> 20 == 1_048_574 and (densest * 1_048_574 + 262) >> 20 == 67_108_735
		and (densest * 802_816 + 1_048_576 * 245_760) >> 20 == 51_625_983 and (1 << 36) / densest == LiqDensity.INV_RHO_MIN
		and densest == LiqDensity.DENSITY_MAX_Q and 32 * densest < 1 << 31 and 32 * (densest + 1) == 1 << 31)
	var asserted: Array[int] = [
		_lines(DENSITY_SOURCE, "rho_liquid", "\\bassert\\(.*\\bslab_total_fits\\("),
		_lines(DENSITY_SOURCE, "rho_liquid", "\\bassert\\(.*\\bslab_height_fits\\("),
		_lines(DENSITY_SOURCE, "rho_liquid", "\\bassert\\(.*\\bslab_weight_fits\\("),
		_lines(DENSITY_SOURCE, "rho_liquid", "\\bassert\\(.*\\bslab_density_fits\\("),
		_lines(DENSITY_SOURCE, "rho_liquid", "\\bassert\\(.*\\bslab_sum_fits\\("),
		_lines(DENSITY_SOURCE, "rho_liquid", "\\bassert\\(.*\\brho_liquid_fits\\("),
		_lines(DENSITY_SOURCE, "slabs_density", "\\bassert\\(.*== s\\.fill_liquid\\[c\\]"),
		_lines(MASS_SOURCE, "run", "\\bLiquidState\\.store\\(s\\.cell_slab_amount\\b"),
	]
	var ok := (fits == want_fits and direct == want_direct and got == expected and by_hand
		and asserted == [1, 1, 1, 1, 1, 1, 1, 1])
	var msg := "expected the six predicates at their edges and one past = %s; rho_liquid of one slab of the densest, of two of it and of 2^31 - 2 q of it under 1 q of 131 = %s; each cell's [densest slab, water slab, mass words, mass, rho, inv_rho] = %s; one asserting line for each of total, height, weight, density, sum and rho in rho_liquid, one of slabs_density holding the slabs to fill_liquid and one of stage 3b storing the bank through the guard; got %s, %s, %s, by hand %s, lines %s" % [
		str(want_fits), str(want_direct), str(expected), str(fits), str(direct), str(got), str(by_hand), str(asserted)]
	return H.result("range_n15_slabs", ok, msg)
