class_name TestLiquidEdgeStates
extends RefCounted
## Unit tests for LiquidEdgeStates, the states at the edge of what the
## twin's classes of stages 8 to 11 and 13 to 15 and of the spigot's stage
## take (liquids design 2026-11-02, section 4's B1, B4 and B5; Task 19's
## fix round 1 of 2026-11-11, the review's M2; Task 20's fix round 1, the
## reviews' M1, M5 and M7 and ruling R111): the fixture of the stage
## parity's edge clause proves itself headless, as the parity harness
## does. Every case stands at the edge its name says, the twin's class
## takes it without stopping and changes it, and what the twin makes of it
## is derived by hand, so that the windowed clause compares the device
## with a value that is known. Every expected value is an integer derived
## by hand in its test's comment (exact T1).

const H := preload("res://tests/unit/cell_test_helpers.gd")

const I32_MAX := 2_147_483_647
const I32_MIN := -2_147_483_648


static func run_tests() -> Array:
	return [
		_test_cases_stand_at_their_edges(),
		_test_twin_values_at_the_edges(),
		_test_twin_values_at_the_particle_edges(),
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
	## The edge clause's fixture (the review's M2; Task 20's fix round 1):
	## twenty-two cases, fifteen on twelve kinds of state for stages 8 to
	## 11 and seven for the particle stages, each one piece of a shader
	## that no scene reaches. Each case names the step it runs, one of the
	## solve at 1 or 2 sweeps, the solve as the stage runs it, the
	## gradient, the extrapolation, the viscosity, stages 13, 13b, 14 and
	## 15, the spigot's stage and a whole substep after a load; each stands
	## at its edge, which the fixture computes from the state by the twin's
	## own arithmetic in 64 bits (`holds`: the stopping rule's gap is 2^32
	## - 1, the difference of two pressures 2^32 - 1, a sum of two inv_rho
	## past 2^31, the weight sums 2^32 - 2 and 2^31, a Laplacian of -100
	## whose partial sums pass a word, the sums of four faces past a word,
	## weights of 2^31 - 1, a gradient step of 2^31 - 1, an AIR side whose
	## pressure word is not 0; a velocity within the gravity quantum, or
	## within stage 13b's push, of an end of a word, a blended velocity at
	## each end, a blend's product past a signed word with the blend inside
	## the cap, escaped sums at their ends, a spigot's total past a signed
	## word); the names are distinct; and the twin's class changes the
	## state of every case, so that a stage that did nothing cannot compare
	## equal. The stages each have a case, the solve three counts. Break:
	## lay a state one quantum inside its edge (its `holds` reads false),
	## drop a case, or give two cases one name.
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
		LiquidEdgeStates.EXTRAPOLATE, LiquidEdgeStates.VISCOSITY, LiquidEdgeStates.G2P, LiquidEdgeStates.BUOYANCY, LiquidEdgeStates.ADVECT,
		LiquidEdgeStates.SURFACE, LiquidEdgeStates.SPIGOT, LiquidEdgeStates.SUBSTEP]
	var stepped := true
	for step: String in expected_steps:
		stepped = stepped and steps.has(step)
	var ok := rows.size() == 22 and names.size() == 22 and off_edge.is_empty() and unchanged.is_empty() and stepped and steps.size() == 12
	var msg := "expected 22 cases of distinct names over the twelve steps %s, each standing at its edge and each changed by the twin's class; got %d cases, %d names, steps %s, off their edge %s, unchanged %s" % [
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


static func _six(s: LiquidState, i: int) -> Array[int]:
	## Position, velocity and carries of particle i.
	return [s.particle(i, LiquidConstants.W_POS_X), s.particle(i, LiquidConstants.W_POS_Y), s.particle(i, LiquidConstants.W_VEL_X),
		s.particle(i, LiquidConstants.W_VEL_Y), s.particle(i, LiquidConstants.W_CARRY_X), s.particle(i, LiquidConstants.W_CARRY_Y)]


static func _test_twin_values_at_the_particle_edges() -> Dictionary:
	## What the twin's classes make of the particle stages' edge states, by
	## hand (Task 20's fix round 1; ruling R111): each a value a sum formed
	## in one word, or a total formed signed, would miss.
	## Gravity (stage 14 alone, 5x7, every cell AIR and nothing carried;
	## GRAVITY_SUBSTEP_Q 3276, the cap 655_360). Particles 0, 1 and 2, at
	## (32_768, 98_304), (98_304, 98_304) and (163_840, 98_304) with vel_y
	## 2^31 - 1, 2^31 - 3276 and 2^31 - 3277: each sum is at or above 2^31 -
	## 1, the clamp gives the cap, 655_360 / 12 = 54_613 with a carry of 4,
	## and the particle lands at y = 98_304 + 54_613 = 152_917 (a sum formed
	## in one word wraps for the first two and reads -655_360: they would
	## rise). Particle 3, at (229_376, 98_304) with vel_y -2^31: -2^31 +
	## 3276 clamps to -655_360, the step by orientation is -54_613 with a
	## carry of -4, y = 43_691. Particle 4, at (294_912, 98_304) with vel_x
	## 2^31 - 1: the total is the velocity, its step 2_147_483_647 / 12 =
	## 178_956_970 leaves the grid, so x is held to the cell's last quantum,
	## 5 * 65_536 - 1 = 327_679, with velocity and carry 0; gravity gives
	## vel_y 3276, a step of 273 and no carry, y = 98_577. Particle 5, at
	## (163_840, 229_376) with vel_x -2^31: the step -178_956_970 leaves the
	## grid on the left, x is held to its cell's first quantum, 131_072; y
	## = 229_376 + 273 = 229_649.
	## Buoyancy (stage 13b alone, which pushes gas alone since the settling
	## plan's Task 14: a particle that is not KIND_GAS is skipped before
	## its cell is read). The three mercury particles, at vel_y 2^31 -
	## 101, 2^31 - 3033 and 2^31 - 3034, and the three waters, at -2^31 +
	## 100, -2^31 + 3032 and -2^31 + 3033, keep those words: 2_147_483_547,
	## 2_147_480_615, 2_147_480_614, -2_147_483_548, -2_147_480_616 and
	## -2_147_480_615 (before Task 14 they took 3033 and -3033 and ended at
	## the caps). The three air particles in the cell whose medium is
	## steam, not carried (the cell below is empty and an eighth fits it),
	## take 3276 * 629 / 1258 = 1638 on vel_y 2^31 - 101, 2^31 - 1638 and
	## 2^31 - 1639: the sums 2^31 + 1537, 2^31 and 2^31 - 1, each at or
	## above the cap, end at 655_360; the three steam particles in the
	## cell whose medium is mercury, under a cell they fit (600_000 <=
	## 917_504) and so not supported, take -(46_372_261_572 / 14_155_776)
	## = -3275 on -2^31 + 100, -2^31 + 3274 and -2^31 + 3275: the sums
	## -2^31 - 3175, -2^31 - 1 and -2^31 end at -655_360 (a sum in one word
	## wraps for the first two of each and reads the other cap).
	## The blend (stage 13 alone; FLIP 19 / 20, PIC 1 / 20; the field 2^31
	## - 1 on x and -2^31 on y over a saved field of 0). Particle 0, vel (1,
	## -1): x is 1 + (2^31 - 1) * 19 / 20 + (2^31 - 2) / 20 = 1 +
	## 2_040_109_464 + 107_374_182 = 2_147_483_647 and y is -1 - 2^31 * 19 /
	## 20 - (2^31 - 1) / 20 = -1 - 2_040_109_465 - 107_374_182 =
	## -2_147_483_648, the two ends of a word; particle 1, vel (0, 0):
	## 2_147_483_646 and -2_147_483_647; all four are stored at the cap,
	## 655_360 and -655_360.
	## The blend's product (stage 13 alone; the new fields 0 over saved
	## fields of -113_025_456 on x and 113_025_456 on y; vel (-112_925_456,
	## 112_925_456)). On x the difference is 113_025_456 and its product
	## with 19 is 2_147_483_664, 17 past a signed word; over 20 it is
	## 107_374_183 (4 left). The pull is 0 - -112_925_456 = 112_925_456,
	## over 20 it is 5_646_272 (16 left). The blend is -112_925_456 +
	## 107_374_183 + 5_646_272 = 94_999, inside the cap and above the rest
	## speed, and y is its mirror, -94_999 (a product formed in one word
	## reads -2_147_483_632, over 20 by orientation -107_374_181, and the
	## blend -214_653_365 is stored at -655_360).
	## The surface (stage 15 alone): both bubbles convert and die. Entry 5
	## (cell 0, steam) held 2^31 - 1 - 131_072 and takes 131_072: 2^31 - 1;
	## its energy (2^31 - 2, 2^32 - 1) takes 1: the low word wraps to 0 and
	## the high word reads 2^31 - 1. Entry 14 (cell 1, steam) takes 131_072
	## and, on a low word of 2^31 + 1, an energy of 2^31 - 1: the low word
	## wraps to 0 and the high word reads 1.
	## The spigot (alone, at tick 0 and substep 0): the total 2^31 - 1 + 11
	## = 2_147_483_658 over 12 is 178_956_971 and a carry of 6; 178_956_971
	## = 1365 * 131_072 + 43_691, so 1365 full particles and one of 43_691,
	## live 1366; the amount sum is 178_956_971; a full particle of water
	## enters at 4_800_512 / 8 = 600_064 and the last at 4_800_512 * 43_691
	## / 2^20 = 200_022 (209_739_169_792 over 1_048_576, 901_120 left), so
	## the energy sum is 1365 * 600_064 + 200_022 = 819_287_382 (a total
	## formed signed is negative and spawns nothing of this).
	## The substep after a load (7x7, the particle at (229_376, 163_840)
	## with vel_y 2^31 - 1 in an AIR cell nothing carries): stage 13 leaves
	## it, stage 14's gravity clamps to 655_360, the step is 54_613 with a
	## carry of 4: y = 218_453.
	## Break: form a sum in one word, divide the spigot's total signed, or
	## drop the carry of a low word that wraps.
	var gravity := _after("gravity_at_a_words_ends")
	var buoyancy := _after("buoyancy_at_a_words_ends")
	var blend := _after("blend_at_a_words_ends")
	var product := _after("blend_products_past_a_word")
	var surface := _after("surface_sums_at_a_words_end")
	var spigot := _after("spigot_unsigned_total")
	var loaded := _after("gravity_after_a_load")
	var found := (gravity != null and buoyancy != null and blend != null and product != null and surface != null and spigot != null
		and loaded != null)
	var got: Array[int] = []
	if found:
		for i in range(6):
			got.append_array(_six(gravity, i))
		for i in range(12):
			got.append(buoyancy.particle(i, LiquidConstants.W_VEL_Y))
		got.append_array([blend.particle(0, LiquidConstants.W_VEL_X), blend.particle(0, LiquidConstants.W_VEL_Y),
			blend.particle(1, LiquidConstants.W_VEL_X), blend.particle(1, LiquidConstants.W_VEL_Y),
			LiqG2p._blend(1, I32_MAX, 0), LiqG2p._blend(-1, I32_MIN, 0), LiqG2p._blend(0, I32_MAX, 0), LiqG2p._blend(0, I32_MIN, 0)])
		got.append_array([product.particle(0, LiquidConstants.W_VEL_X), product.particle(0, LiquidConstants.W_VEL_Y)])
		got.append_array([surface.escaped_amount[5], surface.escaped_energy_hi[5], surface.escaped_energy_lo[5], surface.escaped_amount[14],
			surface.escaped_energy_hi[14], surface.escaped_energy_lo[14], surface.particle(0, LiquidConstants.W_AMOUNT),
			surface.particle(1, LiquidConstants.W_AMOUNT), surface.particle(0, LiquidConstants.W_ENERGY), surface.particle(1, LiquidConstants.W_ENERGY)])
		var carry: int = spigot.spigot["carry"]
		got.append_array([spigot.live, carry, spigot.spigot_amount, spigot.spigot_energy, spigot.particle(0, LiquidConstants.W_AMOUNT),
			spigot.particle(1365, LiquidConstants.W_AMOUNT), spigot.particle(0, LiquidConstants.W_ENERGY),
			spigot.particle(1365, LiquidConstants.W_ENERGY)])
		got.append_array(_six(loaded, 0))
	var cap := 655_360
	var expected: Array[int] = [
		32_768, 152_917, 0, cap, 0, 4,
		98_304, 152_917, 0, cap, 0, 4,
		163_840, 152_917, 0, cap, 0, 4,
		229_376, 43_691, 0, -cap, 0, -4,
		327_679, 98_577, 0, 3276, 0, 0,
		131_072, 229_649, 0, 3276, 0, 0,
		2_147_483_547, 2_147_480_615, 2_147_480_614, -2_147_483_548, -2_147_480_616, -2_147_480_615,
		cap, cap, cap, -cap, -cap, -cap,
		cap, -cap, cap, -cap, I32_MAX, I32_MIN, 2_147_483_646, -2_147_483_647,
		94_999, -94_999,
		I32_MAX, I32_MAX, 0, 131_072, 1, 0, 0, 0, 0, 0,
		1366, 6, 178_956_971, 819_287_382, 131_072, 43_691, 600_064, 200_022,
		229_376, 218_453, 0, cap, 0, 4,
	]
	var ok := found and got == expected
	var msg := "expected [the six words of the gravity state's six particles; the buoyancy state's twelve vel_y, the six liquids' and the six gases'; the blend's four stored velocities and its four sums before the cap; the velocity the blend whose products pass a word stores; the surface's amount, high and low words of entries 5 and 14 and the two bubbles' amounts and energies; the spigot's live, carry, amount sum, energy sum and the amounts and energies of its first and last particles; the six words of the loaded particle after its substep] = %s; got every case %s, %s" % [
		str(expected), str(found), str(got)]
	return H.result("edge_states_twin_values_particles", ok, msg)
