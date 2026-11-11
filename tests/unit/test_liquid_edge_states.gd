class_name TestLiquidEdgeStates
extends RefCounted
## Unit tests for LiquidEdgeStates, the states at the edge of what the
## twin's classes of stages 8 to 11 take (liquids design 2026-11-02,
## section 4's B1, B4 and B5; Task 19's fix round 1 of 2026-11-11, the
## review's M2): the fixture of the stage parity's edge clause proves
## itself headless, as the parity harness does. Every case stands at the
## edge its name says, the twin's class takes it without stopping and
## changes it, and what the twin makes of it is derived by hand, so that
## the windowed clause compares the device with a value that is known.
## Every expected value is an integer derived by hand in its test's
## comment (exact T1).

const H := preload("res://tests/unit/cell_test_helpers.gd")

const I32_MAX := 2_147_483_647
const I32_MIN := -2_147_483_648


static func run_tests() -> Array:
	return [
		_test_cases_stand_at_their_edges(),
		_test_twin_values_at_the_edges(),
	]


static func _after(case_name: String) -> LiquidState:
	## The state of the named case after the twin's class ran its step on a
	## copy; null when there is no such case.
	for row in LiquidEdgeStates.cases():
		if row["name"] == case_name:
			var s: LiquidState = row["state"]
			var twin := LiquidParity.copy_of(s)
			var step: String = row["step"]
			LiquidEdgeStates.run_twin(twin, step)
			return twin
	return null


static func _test_cases_stand_at_their_edges() -> Dictionary:
	## The edge clause's fixture (the review's M2): fifteen cases on twelve
	## kinds of state, each one piece of a shader of stages 8 to 11 that no
	## scene reaches. Each case names the step it runs, one of the solve at
	## 1 or 2 sweeps, the solve as the stage runs it, the gradient, the
	## extrapolation and the viscosity; each stands at its edge, which the
	## fixture computes from the state by the twin's own arithmetic in 64
	## bits (`holds`: the stopping rule's gap is 2^32 - 1, the difference
	## of two pressures 2^32 - 1, a sum of two inv_rho past 2^31, the
	## weight sums 2^32 - 2 and 2^31, a Laplacian of -100 whose partial
	## sums pass a word, the sums of four faces past a word, weights of
	## 2^31 - 1, a gradient step of 2^31 - 1, an AIR side whose pressure
	## word is not 0); the names are distinct; and the twin's class changes
	## the state of every case, so that a stage that did nothing cannot
	## compare equal. The five stages each have a case, the solve three
	## counts. Break: lay a state one quantum inside its edge (its `holds`
	## reads false), drop a case, or give two cases one name.
	var rows := LiquidEdgeStates.cases()
	var names := {}
	var steps := {}
	var off_edge := PackedStringArray()
	var unchanged := PackedStringArray()
	for row in rows:
		var case_name: String = row["name"]
		var step: String = row["step"]
		var s: LiquidState = row["state"]
		names[case_name] = true
		steps[step] = true
		if not row["holds"]:
			off_edge.append(case_name)
		var twin := LiquidParity.copy_of(s)
		LiquidEdgeStates.run_twin(twin, step)
		if LiquidParity.compare(s, twin) == "equal":
			unchanged.append(case_name)
	var expected_steps := [LiquidEdgeStates.SWEEP_1, LiquidEdgeStates.SWEEP_2, LiquidEdgeStates.JACOBI, LiquidEdgeStates.GRADIENT,
		LiquidEdgeStates.EXTRAPOLATE, LiquidEdgeStates.VISCOSITY]
	var stepped := true
	for step: String in expected_steps:
		stepped = stepped and steps.has(step)
	var ok := rows.size() == 15 and names.size() == 15 and off_edge.is_empty() and unchanged.is_empty() and stepped and steps.size() == 6
	var msg := "expected 15 cases of distinct names over the six steps %s, each standing at its edge and each changed by the twin's class; got %d cases, %d names, steps %s, off their edge %s, unchanged %s" % [
		str(expected_steps), rows.size(), names.size(), str(steps.keys()), str(off_edge), str(unchanged)]
	return H.result("edge_states_stand_at_their_edges", ok, msg)


static func _test_twin_values_at_the_edges() -> Dictionary:
	## What the twin's classes make of the edge states, by hand (the
	## review's figures among them), each a value a narrower road would
	## miss.
	## The gap (5x5, the centre 12 at -2^31, its four neighbours at 2^31 -
	## 1, all water's inv_rho 65_536). One sweep: the centre's four weights
	## are 65_536 each and its new pressure the mean of four of 2^31 - 1,
	## 2_147_483_647, 2^32 - 1 from the -2^31 it holds, so it is written
	## (a signed word reads that gap as -1, within P_SETTLE_Q); the
	## neighbour (1, 2) = 11 has the centre, weighted 65_536, and two AIR
	## cells at its own 65_536 with p = 0 (the ring is skipped): -2^31 *
	## 65_536 / 196_608 = -(2_147_483_648 / 3) = -715_827_882 by
	## orientation, written over 2^31 - 1; the flag is set, and after an
	## odd count p_next holds the same. Two sweeps: the centre takes its
	## neighbours' -715_827_882 and the neighbour 2_147_483_647 / 3 =
	## 715_827_882, while p_next keeps the first sweep's 2_147_483_647 and
	## -715_827_882.
	## The pressure difference (6x5, mercury's inv_rho 4854, cells 14 and
	## 15 at -2^31 and 2^31 - 1): the face between them, u 17, loses (2^32
	## - 1) * 4854 / 65_536 = 20_847_771_249_930 / 65_536 = 318_111_743
	## (and 60_682 over); the faces toward the AIR cells take the FLUID
	## side's weight against p = 0: u 16 gains 2^31 * 4854 / 2^16 =
	## 159_055_872 and u 18 gains (2^31 - 1) * 4854 / 2^16 = 159_055_871.
	## The inv_rho sum (6x5, two boxed cells at inv_rho 2_000_000_000, p
	## 1000 and -3000, div 7 and -5): the one weight is the mean,
	## 2_000_000_000; cell 14 reads (2e9 * -3000 - 7 * 65_536) / 2e9 =
	## -(6_000_000_458_752 / 2_000_000_000) = -3000 and cell 15 (2e9 * 1000
	## + 5 * 65_536) / 2e9 = 1000; the gradient of the same state takes
	## (-3000 - 1000) * 2e9 / 65_536 = -(8e12 / 65_536) = -122_070_312 from
	## u 17, which reads 122_070_312.
	## The weight sums (4x3, u 7 at 1000): 901 for both, as
	## viscosity_weight_sum_range derives.
	## The Laplacian (5x5): face 14, at 2^30 among four neighbours at 2^30
	## - 25, has the Laplacian -100 and gains 314_572 * -100 / 12_582_912 =
	## -(31_457_200 / 12_582_912) = -2: 1_073_741_822; face 15, at 2^30 -
	## 25 with neighbours 2^30 and three of 2^30 - 40, has -20 and gains
	## -(6_291_440 / 12_582_912) = 0.
	## The means (6x5, u 17): -(4_294_967_297 / 4) = -1_073_741_824, -2^31
	## and 2^31 - 1.
	## The weights at the end (6x5, boxed, inv_rho 2^31 - 1, p -2^31 and
	## 2^31 - 1, div -5 and 5): cell 14 reads ((2^31 - 1)^2 + 327_680) /
	## (2^31 - 1) = 2^31 - 1 and cell 15 -((2^31 - 1) * 2^31 + 327_680) /
	## (2^31 - 1) = -2^31.
	## The quotient at the end (5x5, the centre at -(2^31 - 1)): the faces
	## left of and above the centre gain 2^31 - 1 (u 14, v 12) and those
	## right of and below it lose it (u 15, v 17).
	## The AIR side's word (5x5, the centre at 1000, its AIR neighbours'
	## words -555, 777, 333 and -111): each face moves by 1000 whatever the
	## words are, u 14 and v 12 to -1000, u 15 and v 17 to 1000.
	## Break: read the gap or the pressure difference as a signed word,
	## halve a signed sum of two inv_rho, read an AIR cell's pressure, or
	## saturate a partial sum of the Laplacian.
	var one := _after("gap_one_sweep")
	var two := _after("gap_two_sweeps")
	var difference := _after("pressure_difference")
	var solve := _after("inv_rho_sum_solve")
	var gradient := _after("inv_rho_sum_gradient")
	var largest := _after("weight_sum_largest")
	var half := _after("weight_sum_2_31")
	var laplacian := _after("laplacian_partial_sums")
	var mixed := _after("mean_mixed_ends")
	var lowest := _after("mean_of_lowest")
	var highest := _after("mean_of_highest")
	var weights := _after("weights_at_the_end")
	var quotient := _after("gradient_quotient_at_the_end")
	var air := _after("air_side_word")
	var found := (one != null and two != null and difference != null and solve != null and gradient != null and largest != null
		and half != null and laplacian != null and mixed != null and lowest != null and highest != null and weights != null
		and quotient != null and air != null)
	var got: Array[int] = []
	if found:
		got = [
			one.p[12], one.p[11], one.p[13], one.p[7], one.p[17], one.p_next[12], one.p_next[11], one.changed[0],
			two.p[12], two.p[11], two.p_next[12], two.p_next[11],
			difference.u[17], difference.u[16], difference.u[18],
			solve.p[14], solve.p[15], gradient.u[17],
			largest.u[7], half.u[7],
			laplacian.u[14], laplacian.u[15],
			mixed.u[17], lowest.u[17], highest.u[17],
			weights.p[14], weights.p[15],
			quotient.u[14], quotient.u[15], quotient.v[12], quotient.v[17],
			air.u[14], air.u[15], air.v[12], air.v[17],
		]
	var expected: Array[int] = [
		I32_MAX, -715_827_882, -715_827_882, -715_827_882, -715_827_882, I32_MAX, -715_827_882, 1,
		-715_827_882, 715_827_882, I32_MAX, -715_827_882,
		-318_111_743, 159_055_872, 159_055_871,
		-3000, 1000, 122_070_312,
		901, 901,
		1_073_741_822, 1_073_741_799,
		-1_073_741_824, I32_MIN, I32_MAX,
		I32_MAX, I32_MIN,
		I32_MAX, -I32_MAX, I32_MAX, -I32_MAX,
		-1000, 1000, -1000, 1000,
	]
	var ok := found and got == expected
	var msg := "expected [the gap after one sweep: p of the centre and its four neighbours, p_next of the centre and one neighbour, the flag; after two: p and p_next of the centre and one neighbour; the pressure difference's u 17, 16, 18; the inv_rho sum's p 14, 15 and its gradient's u 17; the weight sums' u 7; the Laplacian's u 14, 15; the three means' u 17; the weights' p 14, 15; the quotient's u 14, 15, v 12, 17; the AIR side's u 14, 15, v 12, 17] = %s; got every case %s, %s" % [
		str(expected), str(found), str(got)]
	return H.result("edge_states_twin_values", ok, msg)
