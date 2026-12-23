class_name TestLiquidParticleStates
extends RefCounted
## Unit tests for LiquidParticleStates, the states laid by hand for the
## particle stages of a substep, each run alone (liquids design 2026-11-02,
## 6.1 stages 13 to 15 with 13b, 6.4, 6.6, 6.7 and 6.8; plan Task 20): the
## fixture of the stage parity's clause 10 proves itself headless,
## as the edge states' does. Every branch the five stages have is met on
## the cases (the fixture's tally against its MUST_SEE), and what the
## twin's class makes of each case is derived by hand, so that the
## windowed clause compares the device with values that are known. Every
## expected value is an integer derived in its test's comment (exact T1);
## the spigot's spread draws are the hash's (FixedMath.hash32, pinned by
## test_fixed_math.gd) and are stated, each velocity derived from its draw.

const H := preload("res://tests/unit/cell_test_helpers.gd")

const P := FixedMath.POS_ONE
const HALF := FixedMath.POS_ONE / 2
const CAP := LiquidConstants.VEL_CAP_Q
const W_VEL_X := LiquidConstants.W_VEL_X
const W_VEL_Y := LiquidConstants.W_VEL_Y
const W_AMOUNT := LiquidConstants.W_AMOUNT
const W_ENERGY := LiquidConstants.W_ENERGY


static func run_tests() -> Array:
	return [
		_test_cases_meet_every_branch(),
		_test_g2p_values(),
		_test_buoyancy_values(),
		_test_advect_values(),
		_test_push_out_values(),
		_test_surface_values(),
		_test_spigot_values(),
		_test_dominant_words_held(),
	]


static func _case(case_name: String) -> Dictionary:
	## The named case; empty when there is none.
	for row in LiquidParticleStates.cases():
		if row["name"] == case_name:
			return row
	return {}


static func _after(case_name: String) -> LiquidState:
	## The state of the named case after the twin's class ran its stage on a
	## copy; null when there is no such case.
	var row := _case(case_name)
	if row.is_empty():
		return null
	var s: LiquidState = row["state"]
	var twin := LiquidParity.copy_of(s)
	var stage: String = row["stage"]
	var tick: int = row["tick"]
	var substep: int = row["substep"]
	var run_seed: int = row["seed"]
	LiquidParticleStates.run_twin(twin, stage, tick, substep, run_seed)
	return twin


static func _words(s: LiquidState, words: Array[int]) -> Array[int]:
	## The given words of every particle of s, particle by particle.
	var got: Array[int] = []
	for i in range(s.live):
		for word in words:
			got.append(s.particle(i, word))
	return got


static func _test_cases_meet_every_branch() -> Dictionary:
	## The fixture of the stage parity's clause 10: eleven cases of distinct
	## names over the five stages (stage 13 on two states, 13b, 14 on two,
	## 15 and the spigot's on five), each state in the range the stages index by
	## (LiquidStateRange: a case out of range would reach no stage of the
	## device). The tally of the branches the twin's stage meets, taken
	## over the cases, holds every entry of MUST_SEE and counts nothing that
	## is not listed there, so a branch can neither be dropped from the
	## list nor from the states in silence. And the twin's class changes
	## every case but the two whose names say there is nothing to do, a
	## spigot with nothing to spawn and one that is off, which it leaves
	## word for word: a stage that did nothing cannot compare equal on the
	## nine, and one that did something cannot on the two. The branches
	## are 110 since the settling plan's Task 16 (91 before): stage 13
	## gained the still field of S20 (a moving particle in a field at rest
	## and each of its four samples one quantum under the rest speed and
	## at it) and the fit test's bound under a particle in an AIR cell;
	## stage 13b was counted again on the stage as it stands, gas alone
	## with the support on the fit test (a liquid and a sediment minority
	## met by the skip, each side of the fit test with its bound to the
	## quantum, the afloat clause gone from the stage's reach); stage 14
	## gained the fit test's bound. Break: remove a particle a branch
	## stands on (the tally misses it), add a branch to the tally without
	## listing it, or lay a case out of range.
	var rows := LiquidParticleStates.cases()
	var names := {}
	var stages := {}
	var seen := {}
	var out_of_range := PackedStringArray()
	var wrong := PackedStringArray()
	for row in rows:
		var case_name: String = row["name"]
		var s: LiquidState = row["state"]
		var stage: String = row["stage"]
		var tick: int = row["tick"]
		var substep: int = row["substep"]
		var run_seed: int = row["seed"]
		names[case_name] = true
		stages[stage] = int(stages.get(stage, 0)) + 1
		if LiquidStateRange.fault(s) != "":
			out_of_range.append("%s: %s" % [case_name, LiquidStateRange.fault(s)])
		LiquidParticleStates.tally(s, stage, tick, substep, run_seed, seen)
		var twin := LiquidParity.copy_of(s)
		LiquidParticleStates.run_twin(twin, stage, tick, substep, run_seed)
		var changed := LiquidParity.compare(s, twin) != "equal"
		if changed == LiquidParticleStates.UNCHANGED.has(case_name):
			wrong.append("%s: %s" % [case_name, "changed" if changed else "unchanged"])
	var unseen := PackedStringArray()
	for what in LiquidParticleStates.MUST_SEE:
		if int(seen.get(what, 0)) == 0:
			unseen.append(what)
	var unlisted := PackedStringArray()
	for what: String in seen:
		if not LiquidParticleStates.MUST_SEE.has(what):
			unlisted.append(what)
	var expected_stages := {LiquidParticleStates.G2P: 2, LiquidParticleStates.BUOYANCY: 1, LiquidParticleStates.ADVECT: 2,
		LiquidParticleStates.SURFACE: 1, LiquidParticleStates.SPIGOT: 5}
	var ok := (rows.size() == 11 and names.size() == 11 and stages == expected_stages and out_of_range.is_empty() and wrong.is_empty()
		and unseen.is_empty() and unlisted.is_empty() and LiquidParticleStates.MUST_SEE.size() == 110 and seen.size() == 110)
	var msg := "expected 11 cases of distinct names over the stages %s, each in the stages' range, every one of the 110 branches met and none counted that is not listed, and every case changed by the twin's class but %s; got %d cases, %d names, stages %s, out of range %s, not met %s, not listed %s, %d branches listed and %d met, wrongly changed or unchanged %s" % [
		str(expected_stages), str(LiquidParticleStates.UNCHANGED), rows.size(), names.size(), str(stages), str(out_of_range), str(unseen), str(unlisted),
		LiquidParticleStates.MUST_SEE.size(), seen.size(), str(wrong)]
	return H.result("particle_states_meet_every_branch", ok, msg)


static func _test_g2p_values() -> Dictionary:
	## Stage 13 on g2p_rest_cap_and_blend, by hand. The blend is vel + (pic
	## - old) * 19 / 20 + (pic - vel) / 20, each quotient by orientation;
	## REST_SPEED_Q is 655 and VEL_CAP_Q 655_360. The faces are uniform by
	## region, so a sample is the region's value.
	## Region A, no field (pic = old = 0): the velocity keeps vel - vel /
	## 20 by orientation.
	##   0  (688, 688): 688 / 20 = 34, so (654, 654), both under 655: (0, 0);
	##   1  (689, 0): 689 - 34 = 655, the rest speed itself, kept: (655, 0);
	##   2  (0, -689): -689 + 34 = -655: (0, -655);
	##   3  (-688, 688): (-654, 654), at rest: (0, 0);
	##   4  (688, 689): (654, 655), under on one axis alone, kept.
	## Region B, u and u_old 655_380, v and v_old -655_380 (delta 0):
	##   5  (655_360, -655_360): the pulls are 20 / 20 = 1 and -1, so
	##      655_361 and -655_361, clamped to (655_360, -655_360);
	##   6  (655_340, -655_340): the pulls 40 / 20 = 2 and -2: (655_342,
	##      -655_342), inside the cap; it lies off the middle of its cell,
	##      its samples' weights summing to 65_534, and a uniform field
	##      samples to itself whatever the weights (R12);
	##   7  (655_359, 0): 21 / 20 = 1 gives 655_360, the cap itself; vel_y
	##      takes -655_380 / 20 = -32_769.
	## Region C, u 1000 over a saved 1007 and v -3000 over a saved -2993
	## (delta -7 on both: -7 * 19 / 20 = -133 / 20 = -6):
	##   8  (987, -2987): the pulls are 13 / 20 = 0 and -13 / 20 = 0, so
	##      (981, -2993);
	##   10 carried on the grid's floor, (2000, 0): -6 and (1000 - 2000) /
	##      20 = -50 give 1944; -6 and -3000 / 20 = -150 give -156;
	##   13 on the grid's last quantum of x, (1000, -3000): the pulls are
	##      0, so (994, -3006), the v sample taken over the two faces of
	##      column 11 alone.
	## Untouched: 9 in free flight (5, 5), 11 in the obstacle (77, -77) and
	## 12, dead, (77, -77). The stage stored a word that differs, so
	## changed[flag] is 1. Break: floor a negative quotient (particle 2
	## reads -656 and rests, 8 reads -2994), test the rest rule with <=
	## (particle 1 rests), clamp before the rest rule or not at all
	## (particle 5), divide a sample by WEIGHT_ONE (particle 6 reads its
	## field 20 quanta short, at 655_359, and keeps 655_340), or blend a
	## particle in free flight.
	## And on g2p_field_at_rest, the still field of S20 (LiqG2p.field_at_
	## rest: the four samples all under 655 in magnitude, and then the
	## saved samples read as the new ones, so the FLIP term is 0), each
	## particle at vel (3000, -3000) in row 1 but for the two in row 0:
	##   0  (654, -654, 654, -654), at rest: vel_x 3000 + (654 - 3000) /
	##      20 = 3000 - 117 (2346 / 20 = 117.3) = 2883; vel_y -3000 + (654
	##      + 3000) / 20 = -3000 + 182 (3654 / 20 = 182.7) = -2818. (With
	##      the FLIP term, 1308 * 19 / 20 = 24_852 / 20 = 1242 more on each
	##      axis: (4125, -1576).)
	##   1  (655, -654, 654, -654), not at rest: vel_x 3000 + 1309 * 19 /
	##      20 (24_871 / 20 = 1243) - 2345 / 20 (117) = 4126; vel_y -3000 +
	##      1242 + 182 = -1576;
	##   2  (654, -655, 654, -654): vel_x 3000 + 1243 - 117 = 4126, vel_y
	##      -1576;
	##   3  (654, -654, -655, -654): vel_x 3000 + 1242 - 117 = 4125; vel_y
	##      -3000 + (-1 * 19 / 20 = 0) + 2345 / 20 = -2883 (the same at
	##      rest or not: x decides);
	##   4  (654, -654, 654, 655): vel_x 4125; vel_y -3000 + 0 + 182 =
	##      -2818.
	##   5  carried in row 0 (it misses fitting the cell below by one
	##      quantum) in region 5, a field that fell by 7, vel (2000, 0): as
	##      particle 10 above, (1944, -156);
	##   6  in free flight in row 0 (it fits the cell below to the
	##      quantum): untouched, (5, 5).
	## Break: keep the FLIP term in a field at rest (0 reads (4125,
	## -1576)), compare a sample with <= (1 to 4 read at rest: vel_x
	## 2883), or carry a particle over a cell it fits (6 is blended).
	var field := _after("g2p_field_at_rest")
	var field_expected: Array[int] = [2883, -2818, 4126, -1576, 4126, -1576, 4125, -2883, 4125, -2818, 1944, -156, 5, 5]
	var field_got: Array[int] = []
	var field_flag := -1
	if field != null:
		field_got = _words(field, [W_VEL_X, W_VEL_Y])
		field_flag = field.changed[field.flag]
	var after := _after("g2p_rest_cap_and_blend")
	var expected: Array[int] = [
		0, 0, 655, 0, 0, -655, 0, 0, 654, 655,
		CAP, -CAP, 655_342, -655_342, CAP, -32_769,
		981, -2993, 5, 5, 1944, -156, 77, -77, 77, -77, 994, -3006,
	]
	var got: Array[int] = []
	var flag := -1
	if after != null:
		got = _words(after, [W_VEL_X, W_VEL_Y])
		flag = after.changed[after.flag]
	var ok := after != null and got == expected and flag == 1 and field != null and field_got == field_expected and field_flag == 1
	var msg := "expected the velocities (vel_x, vel_y) of the 14 particles after stage 13 = %s and of the 7 of the still field %s, the changed flag 1 in both; got %s and %s, the flags %d and %d" % [
		str(expected), str(field_expected), str(got), str(field_got), flag, field_flag]
	return H.result("particle_states_g2p_values", ok, msg)


static func _test_buoyancy_values() -> Dictionary:
	## Stage 13b on buoyancy_support_and_cap, by hand, as LiqBuoyancy.run
	## stands since the settling plan's Task 14 (settling design 6.1):
	## the stage pushes gas alone, skipping every particle that is not
	## KIND_GAS before it reads its cell, so the fourteen liquid and
	## sediment particles keep their vel_y whatever their branch of the
	## support rule. A live gas particle in a FLUID cell that rests_in_
	## medium does not hold (not of its cell's dominant substance, and
	## not supported: its push is upward, so dest is the cell above, and
	## a gas particle is never afloat; it is supported only by an
	## obstacle or the grid's edge above, or by a dest it does not fit,
	## fill_all[dest] > FRAC_ONE - 131_072 = 917_504, whose dominant is
	## not heavier) takes the term div_oriented_i64(GRAVITY_SUBSTEP_Q *
	## (rho_self - rho_amb), max(rho_self, rho_amb)) and the cap.
	## Steam in water (GRAVITY_SUBSTEP_Q 3276; the fixture's water
	## 1_048_576, steam 629): -(3276 * 1_047_947 / 1_048_576) =
	## -(3_433_074_372 / 1_048_576) = -3274 by orientation (3274 *
	## 1_048_576 = 3_433_037_824, 36_548 left). vel_y after, particle by
	## particle:
	##   0 to 3  mercury, 100: liquid, untouched, 100;
	##   4  steam under (4, 1), FLUID at 700_000, which it fits: -100 -
	##      3274 = -3374;
	##   5  steam under (5, 1), AIR at 100, which it fits (a bubble is
	##      never afloat): -3374;
	##   6, 7  ash, -100: sediment, untouched, -100;
	##   8 to 10  water, -100: untouched, -100; 11 water, 50: 50;
	##   12 mercury at 655_000: untouched and not capped, 655_000;
	##   13 steam at -655_000 under (13, 1), FLUID at 700_000: -658_274,
	##      clamped to -655_360;
	##   14 mercury, 100, and 15, dead: 100 each;
	##   16 mercury in the bottom row: untouched, 100;
	##   17 steam in the top row, (4, 0): dest is off the grid, so it is
	##      supported: -100.
	## The gas particles laid for the fit test (settling plan Task 16),
	## the air ones sinking in steam by 3276 * (1258 - 629) / 1258 =
	## 2_060_604 / 1258 = 1638 exactly:
	##   18 air, 100, over (16, 3) at 917_504 = FRAC_ONE - 131_072: it
	##      fits, nothing carries it: 100 + 1638 = 1738;
	##   19 air over (17, 3) at 917_505, steam: it does not fit, but steam
	##      (629) is lighter than air (1258): 1738;
	##   20 air over (18, 3) at 917_505, water (not lighter): carried, 100;
	##   21 air over the obstacle (19, 3): carried, 100;
	##   22 air in the bottom row: the grid's edge carries it, 100;
	##   23 air at 655_000 over the empty (21, 3): 656_638, clamped to
	##      655_360;
	##   24 steam, -100, under (22, 1) at 917_504, water: it fits: -3374;
	##   25 steam under (23, 1) at 917_505, water, heavier than steam:
	##      -3374;
	##   26 steam under (24, 1) at 917_505, steam (629 <= 629): held, -100;
	##   27 steam under the obstacle (25, 1): held, -100;
	##   28 steam in a cell of steam, the majority: -100;
	##   29 steam in a cell typed AIR: -100.
	## (Before Task 14 the liquids and the ash took their terms too:
	## 3133, 3133, -1738, -3133 for 0, 2, 7, 9 and 655_360 for 12.)
	## vel_x is 0 throughout and stays. Break: push a liquid or a
	## sediment particle (0 reads 3133, 12 reads 655_360), hold a bubble
	## afloat under an AIR cell (5 reads -100), measure against the
	## cell's mean density, floor the steam's quotient (-3375), push a
	## gas particle at the grid's edge (17 reads -3374), drop the cap
	## (13 reads -658_274), read the support's full test for the fit test
	## (20 and 26 are pushed under fill >= FRAC_ONE: 1738 and -3374), or
	## take a particle that fits to the quantum for one that does not (18
	## is carried at 917_504: 100).
	var after := _after("buoyancy_support_and_cap")
	var expected: Array[int] = [100, 100, 100, 100, -3374, -3374, -100, -100, -100, -100, -100, 50, 655_000, -CAP, 100, 100, 100, -100,
		1738, 1738, 100, 100, 100, CAP, -3374, -3374, -100, -100, -100, -100]
	var got: Array[int] = []
	var still := false
	if after != null:
		got = _words(after, [W_VEL_Y])
		still = _words(after, [W_VEL_X]).count(0) == after.live
	var ok := after != null and got == expected and still
	var msg := "expected vel_y of the 30 particles after stage 13b = %s with every vel_x 0; got %s, vel_x all 0 %s" % [str(expected), str(got), str(still)]
	return H.result("particle_states_buoyancy_values", ok, msg)


static func _six(s: LiquidState) -> Array[int]:
	## Position, velocity and carries of every particle of s.
	return _words(s, [LiquidConstants.W_POS_X, LiquidConstants.W_POS_Y, W_VEL_X, W_VEL_Y, LiquidConstants.W_CARRY_X, LiquidConstants.W_CARRY_Y])


static func _test_advect_values() -> Dictionary:
	## Stage 14 on advect_steps_and_walls, by hand (POS_ONE = P = 65_536,
	## twelve substeps a tick; a step is (vel + carry) / 12 by orientation
	## and the carry what is left). [pos_x, pos_y, vel_x, vel_y, carry_x,
	## carry_y] after, particle by particle:
	##   0  free flight from rest: vel_y 3276, a step of 273;
	##   1  carried by the obstacle under it: nothing moves;
	##   2  FLUID, vel_y 120: a step of 10, no gravity;
	##   3  free flight at 655_000: 658_276 capped to 655_360, a step of
	##      54_613 (655_356) and a carry of 4: y = P + P/2 + 54_613 =
	##      152_917;
	##   4  200_000 / 12 = 16_666 from 4P + 60_000 lands in the obstacle (5,
	##      1): x = 5P - 1, velocity and carry 0;
	##   5  -16_666 from 6P + 5536 lands in it from the right: x = 6P;
	##   6  down into the obstacle (7, 2): y = 2P - 1;
	##   7  up into the obstacle (8, 0): y = P;
	##   8  off the right edge: x = 12P - 1;  9  off the left: x = 0;
	##   10 off the bottom: y = 6P - 1;  11 off the top: y = 0;
	##   12 vel (5, -5) with carries (3, -3): totals 8 and -8, steps 0, the
	##      carries 8 and -8;
	##   13 vel (-100, 100): steps -8 and 8, carries -100 + 96 = -4 and 4;
	##   14 108 / 12 = 9 from 5P - 10 lands on 5P - 1, the last quantum
	##      before the obstacle (5, 3): taken, the velocity kept;
	##   15 120 / 12 = 10 lands on 5P, the obstacle's first: blocked, x =
	##      5P - 1 with velocity and carry 0;
	##   16 from (2P - 10_000, 4P - 10_000) at (200_000, 200_000): x takes
	##      16_666 into column 2 (carry 8), and y is then blocked by the
	##      obstacle (2, 4): y = 4P - 1, vel_y and carry_y 0;
	##   17 dead: untouched;
	##   18 AIR over a cell at 917_504, which it fits to the quantum: free
	##      flight from rest, vel_y 3276, a step of 273;
	##   19 AIR over a cell at 917_505 of water, which it misses by one
	##      quantum: carried, no gravity, vel_x 120 a step of 10.
	## Break: floor a negative step (13 steps -9), test the wall for a
	## zero step, clamp to the wall's edge and not the cell's, test y in
	## the old column (16 moves on), give a FLUID cell's particle
	## gravity, or read the support's full test (19 falls: vel_y 3276).
	var after := _after("advect_steps_and_walls")
	var row := P + HALF
	var expected: Array[int] = [
		HALF, row + 273, 0, 3276, 0, 0,
		P + HALF, row, 0, 0, 0, 0,
		2 * P + HALF, row + 10, 0, 120, 0, 0,
		3 * P + HALF, 152_917, 0, CAP, 0, 4,
		5 * P - 1, row, 0, 0, 0, 0,
		6 * P, row, 0, 0, 0, 0,
		7 * P + HALF, 2 * P - 1, 0, 0, 0, 0,
		8 * P + HALF, P, 0, 0, 0, 0,
		12 * P - 1, 3 * P + HALF, 0, 0, 0, 0,
		0, 3 * P + HALF, 0, 0, 0, 0,
		9 * P + HALF, 6 * P - 1, 0, 0, 0, 0,
		9 * P + HALF, 0, 0, 0, 0, 0,
		10 * P + HALF, row, 5, -5, 8, -8,
		10 * P + HALF - 8, 3 * P + HALF + 8, -100, 100, -4, 4,
		5 * P - 1, 3 * P + HALF, 108, 0, 0, 0,
		5 * P - 1, 3 * P + HALF, 0, 0, 0, 0,
		2 * P - 10_000 + 16_666, 4 * P - 1, 200_000, 0, 8, 0,
		2 * P + HALF, row, 300, 300, 0, 0,
		6 * P + HALF, 4 * P + HALF + 273, 0, 3276, 0, 0,
		3 * P + HALF + 10, 4 * P + HALF, 120, 0, 0, 0,
	]
	var got: Array[int] = []
	if after != null:
		got = _six(after)
	var ok := after != null and got == expected
	var msg := "expected [pos_x, pos_y, vel_x, vel_y, carry_x, carry_y] of the 20 particles after stage 14 = %s; got %s" % [str(expected), str(got)]
	return H.result("particle_states_advect_values", ok, msg)


static func _test_push_out_values() -> Dictionary:
	## Stage 14 on advect_push_out, by hand (design 6.8; ruling R16). The
	## seven particles a quarter of a cell into an obstacle cell with an
	## open neighbour carry vel (7, -7) and carries (2, 2): totals 9 and
	## -5, steps 0, so no wall test runs, and each is moved to the middle
	## of its first open 4-neighbour in the order up, down, left, right
	## with velocity and carries 0:
	##   0  in (1, 2), up: (P + P/2, P + P/2);
	##   1  in (3, 2), down: (3P + P/2, 3P + P/2);
	##   2  in (5, 2), left: (4P + P/2, 2P + P/2);
	##   3  in (7, 2), right: (8P + P/2, 2P + P/2);
	##   4  in the corner (0, 0), above it off the grid, down: (P/2, P +
	##      P/2);
	##   5  in the corner (8, 4), above an obstacle and below off the grid,
	##      left: (7P + P/2, 4P + P/2);
	##   6  sealed in (6, 2), vel (5, -5) with carries (3, -3): steps 0,
	##      nothing tests a wall, no neighbour is open: it stays at (6P +
	##      P/4, 2P + P/4) with its velocity and the totals 8 and -8 as its
	##      carries (R16);
	##   7  sealed, vel_x 200_000: the step of 16_666 lands in its own
	##      cell, an obstacle, so x is clamped to 7P - 1 with velocity and
	##      carry 0, and it stays there;
	##   8  in (2, 4) of the bottom row, above it an obstacle, below it off
	##      the grid, the left and the right both open: left, (P + P/2, 4P
	##      + P/2).
	## Break: search the neighbours in another order (0 goes down, 8 goes
	## right), take an off-grid neighbour for open, zero a sealed
	## particle's velocity or carry (6), or push to the neighbour's corner.
	var after := _after("advect_push_out")
	var quarter := P / 4
	var expected: Array[int] = [
		P + HALF, P + HALF, 0, 0, 0, 0,
		3 * P + HALF, 3 * P + HALF, 0, 0, 0, 0,
		4 * P + HALF, 2 * P + HALF, 0, 0, 0, 0,
		8 * P + HALF, 2 * P + HALF, 0, 0, 0, 0,
		HALF, P + HALF, 0, 0, 0, 0,
		7 * P + HALF, 4 * P + HALF, 0, 0, 0, 0,
		6 * P + quarter, 2 * P + quarter, 5, -5, 8, -8,
		7 * P - 1, 2 * P + HALF, 0, 0, 0, 0,
		P + HALF, 4 * P + HALF, 0, 0, 0, 0,
	]
	var got: Array[int] = []
	if after != null:
		got = _six(after)
	var ok := after != null and got == expected
	var msg := "expected [pos_x, pos_y, vel_x, vel_y, carry_x, carry_y] of the 9 particles after stage 14 = %s; got %s" % [str(expected), str(got)]
	return H.result("particle_states_push_out_values", ok, msg)


static func _test_surface_values() -> Dictionary:
	## Stage 15 on surface_thresholds_and_sums, by hand (LIQ_MIN_Q 131_072,
	## FLUID_FILL_Q 524_288, sub_cap 9, steam id 5, air id 1; an entry is
	## cell * 9 + substance). A converted bubble's amount and energy go to
	## its entry and both words become 0:
	##   0  top row, fill_liquid 131_071: converts into entry 0 * 9 + 5;
	##   1  top row, fill_liquid 131_072: stays (1000, 40);
	##   2  under an open cell of 131_071: converts into (2 * 10 + 2) * 9 +
	##      5 = 203;
	##   3  under an open cell of 131_072: stays;
	##   4  under an obstacle, fill_all 524_287: converts into (2 * 10 + 4)
	##      * 9 + 5 = 221;
	##   5  under an obstacle, fill_all 524_288: stays;
	##   6  water, no gas: stays (1000, 40);  7  dead: stays (0, 40);
	##   8, 9, 10  into 7 * 9 + 5 = 68: 1000 + 2000 + 3000 = 6000 and (2^31
	##      - 1) + (2^31 - 1) + 5 = 2^32 + 3, the words (1, 3);
	##   11 into 8 * 9 + 5 = 77: (111, 7);  12 air into 8 * 9 + 1 = 73:
	##      (222, 9);
	##   13 into 9 * 9 + 5 = 86, which held 1000 and (2, 2^32 - 16): 1050
	##      and (3, 16).
	## Seven entries hold gas and no other: the amounts sum to 1000 + 6000
	## + 222 + 111 + 1050 + 1000 + 1000 = 10_383. Break: compare with <=
	## at a threshold, read fill_all for fill_liquid, drop the carry into
	## the high word (entry 68 reads (0, 3)), key the entry by the cell
	## alone, or convert a dead bubble.
	var after := _after("surface_thresholds_and_sums")
	var expected_particles: Array[int] = [0, 0, 1000, 40, 0, 0, 1000, 40, 0, 0, 1000, 40, 1000, 40, 0, 40, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	# entry -> [amount, energy hi, energy lo]
	var expected_entries := {5: [1000, 0, 40], 68: [6000, 1, 3], 73: [222, 0, 9], 77: [111, 0, 7], 86: [1050, 3, 16], 203: [1000, 0, 40],
		221: [1000, 0, 40]}
	var got_particles: Array[int] = []
	var got_entries := {}
	var total := 0
	if after != null:
		got_particles = _words(after, [W_AMOUNT, W_ENERGY])
		for at in range(after.escaped_amount.size()):
			total += after.escaped_amount[at]
			if after.escaped_amount[at] != 0 or after.escaped_energy_hi[at] != 0 or after.escaped_energy_lo[at] != 0:
				got_entries[at] = [after.escaped_amount[at], after.escaped_energy_hi[at], after.escaped_energy_lo[at]]
	var ok := after != null and got_particles == expected_particles and got_entries == expected_entries and total == 10_383
	var msg := "expected [amount, energy] of the 14 particles after stage 15 = %s, the escaped entries {entry: [amount, energy hi, energy lo]} = %s and 10_383 escaped in all; got %s, %s and %d" % [
		str(expected_particles), str(expected_entries), str(got_particles), str(got_entries), total]
	return H.result("particle_states_surface_values", ok, msg)


static func _spawned(s: LiquidState, from: int) -> Array[int]:
	## [vel_x, vel_y, substance, amount, energy] of the particles of s from
	## index `from` on.
	var got: Array[int] = []
	for i in range(from, s.live):
		got.append_array([s.particle(i, W_VEL_X), s.particle(i, W_VEL_Y), s.particle(i, LiquidConstants.W_SUBSTANCE), s.particle(i, W_AMOUNT),
			s.particle(i, W_ENERGY)])
	return got


static func _draws(case_name: String, count: int) -> Array[int]:
	## The spread draws of the first `count` particles the named case
	## spawns: (hash32(seed, tick, substep, k) % (2 * SPREAD + 1)) - SPREAD.
	var row := _case(case_name)
	var draws: Array[int] = []
	if row.is_empty():
		return draws
	var tick: int = row["tick"]
	var substep: int = row["substep"]
	var run_seed: int = row["seed"]
	for k in range(count):
		draws.append((FixedMath.hash32(run_seed, tick, substep, k) % (2 * LiquidConstants.SPIGOT_SPREAD_Q + 1)) - LiquidConstants.SPIGOT_SPREAD_Q)
	return draws


static func _test_spigot_values() -> Dictionary:
	## The spigot's stage on its five cases, by hand. Each state holds
	## three particles and the sums 500 and 600; a spawn is appended from
	## slot 3 at the nozzle, (2P + P/2, P + P/2), with vel = aim +
	## perpendicular * f / FRAC_ONE by orientation, f the hash's draw (the
	## draws stated are FixedMath.hash32's, read here from the hash itself
	## and compared with the figures the velocities are derived from).
	## spigot_remainder (water, 524_288 a tick, carry 0, aim (0, 65_536),
	## tick 7, substep 5, seed 42): 524_288 / 12 = 43_690 and a carry of
	## 8; under SPAWN_AMOUNT_Q, so one remainder particle. f = -29_259:
	## vel_x = 65_536 * 29_259 / 2^20 = 29_259 / 16 = 1828, vel_y = 65_536.
	## Its ambient energy: water's full cell holds (2^20 * 293 * 2^16) >>
	## 22 = 4_800_512, and 43_690 of it 4_800_512 * 43_690 / 2^20 =
	## 200_018. Sums 44_190 and 200_618.
	## spigot_full_and_rest (mercury, 3 * 2^20 + 4 a tick, carry 11, aim
	## (30_000, -40_000), tick 3 * 2^32 + 7, substep 11, seed 5 * 2^32 +
	## 42): 3_145_743 / 12 = 262_145 and a carry of 3: two particles of
	## 131_072 and one of 1. f = 44_537, -17_198, 82_887: vel_x = 30_000 +
	## 40_000 f / 2^20 = 30_000 + 1698, - 656, + 3161; vel_y = -40_000 +
	## 30_000 f / 2^20 = -40_000 + 1274, - 492, + 2371. Mercury's full cell
	## holds ((14_155_776 * 34_603) >> 20 = 467_140) * 293 / 64 =
	## 2_138_625; an eighth of a cell 267_328, and one quantum 2_138_625 *
	## 456 / 478_351_872 = 2. Sums 500 + 262_145 and 600 + 534_658.
	## spigot_full_at_the_cap (water, 72 * 131_072 a tick, aim (-655_360,
	## 655_360), tick 0, substep 0, seed 42): six particles of 131_072 and
	## no remainder, carry 0. f = 45_797, -34_154, -94_384, -72_729,
	## 50_790, -12_922; the perpendicular share is -655_360 f / 2^20 = -5
	## f / 8 on both axes, by orientation -28_623, 21_346, 58_990, 45_455,
	## -31_743, 8076: vel_x = -655_360 plus it, clamped to -655_360 for
	## the first and the fifth; vel_y = 655_360 plus it, clamped to 655_360
	## for the other four. 600_064 of energy each. Sums 786_932 and
	## 3_600_984.
	## spigot_nothing (rate 0, carry 7): 7 / 12 = 0, nothing is appended
	## and the carry stays 7. spigot_off: nothing, the carry stays 3.
	## A spawn sets no changed flag. Break: floor a negative share (the
	## second mercury particle reads 29_343), drop the remainder particle,
	## lose the carry, key the draw by the low words alone, or skip the cap.
	var one := _after("spigot_remainder")
	var two := _after("spigot_full_and_rest")
	var six := _after("spigot_full_at_the_cap")
	var none := _after("spigot_nothing")
	var off := _after("spigot_off")
	var found := one != null and two != null and six != null and none != null and off != null
	var water := H.WATER
	var mercury := H.MERCURY
	var expected_draws: Array[int] = [-29_259, 44_537, -17_198, 82_887, 45_797, -34_154, -94_384, -72_729, 50_790, -12_922]
	var expected_spawned: Array[int] = [
		1828, 65_536, water, 43_690, 200_018,
		31_698, -38_726, mercury, 131_072, 267_328,
		29_344, -40_492, mercury, 131_072, 267_328,
		33_161, -37_629, mercury, 1, 2,
		-CAP, 626_737, water, 131_072, 600_064,
		-634_014, CAP, water, 131_072, 600_064,
		-596_370, CAP, water, 131_072, 600_064,
		-609_905, CAP, water, 131_072, 600_064,
		-CAP, 623_617, water, 131_072, 600_064,
		-647_284, CAP, water, 131_072, 600_064,
	]
	# [live, carry, spigot_amount, spigot_energy, changed[0] + changed[1]] of the five cases
	var expected_scalars: Array[int] = [
		4, 8, 44_190, 200_618, 0,
		6, 3, 262_645, 535_258, 0,
		9, 0, 786_932, 3_600_984, 0,
		3, 7, 500, 600, 0,
		3, 3, 500, 600, 0,
	]
	var got_draws: Array[int] = _draws("spigot_remainder", 1) + _draws("spigot_full_and_rest", 3) + _draws("spigot_full_at_the_cap", 6)
	var got_spawned: Array[int] = []
	var got_scalars: Array[int] = []
	var placed := true
	if found:
		for s: LiquidState in [one, two, six, none, off]:
			got_spawned.append_array(_spawned(s, 3))
			var carry: int = s.spigot["carry"]
			got_scalars.append_array([s.live, carry, s.spigot_amount, s.spigot_energy, s.changed[0] + s.changed[1]])
			for i in range(3, s.live):
				placed = (placed and s.particle(i, LiquidConstants.W_POS_X) == 2 * P + HALF and s.particle(i, LiquidConstants.W_POS_Y) == P + HALF
					and s.particle(i, LiquidConstants.W_KIND) == LiquidConstants.KIND_LIQUID)
	var ok := found and got_draws == expected_draws and got_spawned == expected_spawned and got_scalars == expected_scalars and placed
	var msg := "expected the draws %s, the spawned particles [vel_x, vel_y, substance, amount, energy] = %s, each a liquid at the nozzle, and [live, carry, spigot_amount, spigot_energy, the changed words' sum] of the five cases = %s; got every case %s, %s, %s, at the nozzle %s, %s" % [
		str(expected_draws), str(expected_spawned), str(expected_scalars), str(found), str(got_draws), str(got_spawned), str(placed),
		str(got_scalars)]
	return H.result("particle_states_spigot_values", ok, msg)


static func _dominant_after(stage: String, low: int, high: int) -> LiquidState:
	## The dominant state after the twin's class of `stage` ran on it with
	## its `dominant` words held to low .. high.
	var held := LiquidParticleStates.dominant_held(LiquidParticleStates.dominant_state(), low, high)
	LiquidParticleStates.run_twin(held, stage, 0, 0, 1)
	return held


static func _test_dominant_words_held() -> Dictionary:
	## The dominant state (Task 20's fix round 1, the source review's M2;
	## re-derived whole by Task A5's fix round 1 for S25, the settling
	## design's amendment 1, 5.5, and for the gas-alone push of stage 13b,
	## the settling plan's Task 14): a cell's dominant substance is read
	## through a helper that holds the word to the table's ids, 0 to
	## sub_cap - 1 = 8, and this is what the twin's classes make of the
	## state with its words so held, by hand (the stage parity's clause 11
	## compares the device's stages, run on the full words, with it).
	## Eight particles of 131_072 at velocity (10, -10): 0 iron (a liquid
	## of iron's density) in cell 1 (AIR), 1 water in cell 3, 2 mercury and
	## 3 water in cell 4, 4 a steam bubble in cell 5 (AIR), 5 water in cell
	## 10, 6 a steam bubble in cell 10, 7 an air bubble in cell 3. Held:
	## cells 3, 4 and 5 to 8 (mercury, 14_155_776), cells 1, 7, 8 and 10 to
	## 0 (no density), every other cell to 8.
	## Stage 3b (S25: a liquid or sediment particle lays its amount in the
	## slab bank, cell_slab_amount[c * 9 + key], keyed by its own substance
	## where rests_in_medium holds it and by its cell's dominant where not;
	## a gas particle adds amount * density_q to the mass words, of its
	## cell's dominant where the predicate holds it and its own where not).
	## The iron is carried by cell 4 (it does not fit, 2^20 > 2^20 -
	## 131_072, and mercury is not lighter than iron's 8_252_293): its own
	## slab, entry (1, 6). The water of cell 3 rises and fits cell 0
	## (600_000 <= 917_504), so nothing holds it: its cell's dominant's
	## slab, (3, 8). In cell 4 the mercury is the majority, (4, 8), and the
	## water is afloat under the AIR cell 1 (131_072 under FLUID_FILL_Q),
	## (4, 4). The water of cell 10 is carried by the grid's edge, (10, 4).
	## Each entry 131_072 and every other entry 0. The bubble of cell 5
	## rises and fits cell 2 (empty): its own density, 131_072 * 629 =
	## 82_444_288, the words (0, 82_444_288). The steam of cell 10 sinks in
	## a medium of density 0 and the grid's edge carries it: the medium's
	## density, 0, the words (0, 0). The air of cell 3 rises and fits cell
	## 0: its own density, 131_072 * 1258 = 164_888_576, the words (0,
	## 164_888_576). The words of cells 1 and 4 stay (0, 0): no gas there.
	## (Under R24, before S25, the water of cell 3 loaded its cell at its
	## own density, (32, 0), and cell 4 at mercury's, (864, 0).)
	## Stage 13 (no field: a blended velocity is under the rest speed and
	## rests): every particle but the bubble of cell 5 is blended, the iron
	## because cell 4 carries it, the rest in FLUID cells: (0, 0); the
	## bubble of cell 5, over cell 8 whose medium has no density, is in
	## free flight and keeps (10, -10).
	## Stage 13b pushes gas alone: of the three bubbles, the one of cell 5
	## is in an AIR cell and the one of cell 10 is held; the air of cell 3
	## is pushed by div_oriented(3276 * (1258 - 14_155_776), 14_155_776) =
	## -(46_370_200_968 / 14_155_776) = -3275 (3275.71 floored by
	## orientation): vel_y -3285. Every other vel_y stays -10 (the water of
	## cell 3 took -3033 while the stage pushed every kind).
	## Stage 14: the bubble of cell 5 alone takes gravity, -10 + 3276 =
	## 3266, a step of 272 with a carry of 2, to y = 98_304 + 272 =
	## 98_576; the iron particle, carried, takes none and keeps its carries
	## (10, -10); so do the two bubbles laid in FLUID cells, at y = 229_376
	## (cell 10) and 98_304 (cell 3).
	## Each end of the clamp decides each stage, by these particles:
	##   held to 0 .. 7 (gravel, 2_306_867, for the words above the table):
	##     stage 3b, the iron in slab (1, 0) for (1, 6), cell 4 no longer
	##       carrying it (and the mercury and cell 3's water in slab 7);
	##     stage 13, the iron unblended, keeping (10, -10);
	##     stage 13b, the air of cell 3 pushed by 3276 * 2_305_609 /
	##       2_306_867 = 3274.21, -3274: vel_y -3284;
	##     stage 14, the iron taking gravity;
	##   held to 1 .. 8 (air, 1258, for the words under it):
	##     stage 3b, the steam of cell 10, lighter than air, rises and cell
	##       7 (full, air by its word) does not hold it: its own density,
	##       the words of cell 10 (0, 82_444_288);
	##     stage 13, the bubble of cell 5 carried by cell 8 (full, air not
	##       lighter than steam) and blended to (0, 0);
	##     stage 13b, the steam of cell 10 pushed by 3276 * 629 / 1258 =
	##       1638 exactly: vel_y -1648;
	##     stage 14, the bubble of cell 5 carried, taking no gravity.
	## Break: read the word unheld (the twin stops on the index), or hold it
	## to another range; a liquid nothing holds in its own slab (cell 3's
	## water in (3, 4)); a held gas particle at its own density (cell 10's
	## words (0, 82_444_288)).
	var mass := _dominant_after(LiquidParticleStates.MASS, 0, 8)
	var g2p := _dominant_after(LiquidParticleStates.G2P, 0, 8)
	var buoyancy := _dominant_after(LiquidParticleStates.BUOYANCY, 0, 8)
	var advect := _dominant_after(LiquidParticleStates.ADVECT, 0, 8)
	var got: Array[int] = []
	for c: int in [1, 3, 4, 5, 10]:
		got.append_array([mass.cell_mass_hi[c], mass.cell_mass_lo[c]])
	var entries: Array[int] = []
	for at in range(mass.cell_slab_amount.size()):
		if mass.cell_slab_amount[at] != 0:
			entries.append_array([at / mass.sub_cap, at % mass.sub_cap, mass.cell_slab_amount[at]])
	for i in range(8):
		got.append_array([g2p.particle(i, W_VEL_X), g2p.particle(i, W_VEL_Y)])
	for i in range(8):
		got.append(buoyancy.particle(i, W_VEL_Y))
	got.append_array([advect.particle(4, W_VEL_Y), advect.particle(4, LiquidConstants.W_POS_Y), advect.particle(4, LiquidConstants.W_CARRY_Y)])
	for i: int in [0, 6, 7]:
		got.append_array([advect.particle(i, W_VEL_Y), advect.particle(i, LiquidConstants.W_POS_Y), advect.particle(i, LiquidConstants.W_CARRY_X),
			advect.particle(i, LiquidConstants.W_CARRY_Y)])
	var spawn := LiquidConstants.SPAWN_AMOUNT_Q
	var expected: Array[int] = [
		0, 0, 0, 164_888_576, 0, 0, 0, 82_444_288, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0, 10, -10, 0, 0, 0, 0, 0, 0,
		-10, -10, -10, -10, -10, -10, -10, -3285,
		3266, 98_576, 2, -10, HALF, 10, -10, -10, 3 * P + HALF, 10, -10, -10, P + HALF, 10, -10,
	]
	var expected_entries: Array[int] = [1, H.IRON, spawn, 3, H.MERCURY, spawn, 4, H.WATER, spawn, 4, H.MERCURY, spawn, 10, H.WATER, spawn]
	var decides: Array[bool] = []
	for bounds: Array in [[0, 7], [1, 8]]:
		for stage in LiquidParticleStates.DOMINANT_STAGES:
			var low: int = bounds[0]
			var high: int = bounds[1]
			var held := _dominant_after(stage, 0, 8)
			var other := _dominant_after(stage, low, high)
			other.dominant = held.dominant.duplicate()
			decides.append(LiquidParity.compare(held, other) != "equal")
	var raw := LiquidParticleStates.dominant_state()
	var out_of_table := 0
	for c in range(raw.cell_count):
		if raw.dominant[c] < 0 or raw.dominant[c] >= raw.sub_cap:
			out_of_table += 1
	var ok := (got == expected and entries == expected_entries and decides == [true, true, true, true, true, true, true, true]
		and out_of_table == raw.cell_count and raw.live == 8 and LiquidParticleStates.DOMINANT_STAGES.size() == 4
		and LiquidStateRange.fault(raw) == "")
	var msg := ("expected [the mass words of cells 1, 3, 4, 5 and 10 after stage 3b; the eight particles' velocities after stage 13; their "
		+ "vel_y after stage 13b; the bubble of cell 5's vel_y, pos_y and carry_y, then the vel_y, pos_y and carries of the iron particle "
		+ "and of the bubbles of cells 10 and 3 after stage 14] = %s, the slab bank's entries above 0 after stage 3b as [cell, id, "
		+ "amount] = %s, each of stages 3b, 13, 13b and 14 to give another state with the words held to 0 .. 7 and with them held to "
		+ "1 .. 8, eight particles, every word of the state's dominant out of the table and no fault of the range check; got %s, the "
		+ "entries %s, decides %s, %d particles, %d of %d words out of the table") % [str(expected), str(expected_entries), str(got),
		str(entries), str(decides), raw.live, out_of_table, raw.cell_count]
	return H.result("particle_states_dominant_words_held", ok, msg)
