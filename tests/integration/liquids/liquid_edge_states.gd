class_name LiquidEdgeStates
extends RefCounted
## States at the edge of what the twin's classes of stages 8 to 11 and 13
## to 15 and of the spigot's stage take (liquids design 2026-11-02,
## section 4's B1, B4 and B5; plan Task 19 and its fix round 1 of
## 2026-11-11, the review's M2 and ruling R99; plan Task 20's fix round 1,
## the source review's M1 and M7, the tests review's M5 and ruling R111),
## for the clause of the stage parity that runs each of those stages alone
## on them, the twin's class against the device. No scene and no state a
## substep produces stands there: a pool's pressures are thousands of
## quanta, not 2^31. They are where a shader's road and the twin's 64 bits
## could part, and each case holds one piece of a shader that no other
## state reaches:
##   - the stopping rule's gap formed unsigned (a gap of 2^32 - 1 reads -1
##     as a signed difference and would be held);
##   - the gradient's product as two products (a difference of two
##     pressures of 2^32 - 1 is no signed word);
##   - the mean of two inv_rho formed unsigned (a sum past 2^31);
##   - the viscosity's weight sum as an unsigned divisor (2^32 - 2, 2^31);
##   - a Laplacian whose partial sums wrap while the final sum fits a word
##     (the language keeps the low 32 bits of a signed sum, and the final
##     sum is the twin's);
##   - the extrapolation's mean of four words at the ends of the range (a
##     sum past a word, in two words);
##   - weights of 2^31 - 1 with pressures at both ends, and the gradient's
##     quotient at 2^31 - 1 (the two-word sums and the quotient at their
##     ends);
##   - and stage 9's rule that an AIR side stands at its p_air (0 where
##     it does not press, S22), whatever its p word holds, on a hand-set
##     word (in a substep stage 8 has zeroed it).
## And the particle stages (Task 20's fix round 1). A velocity a stage
## stored is capped, but an uploaded or loaded one is any word, and the
## twin forms its sums in 64 bits:
##   - stage 14's gravity and stage 13b's push, each a sum with a velocity
##     within the term of an end of a word (ruling R111: the stage compares
##     before it adds, so that the stored word is the twin's clamp), the
##     first also through a whole substep after a load;
##   - stage 14's totals at the ends of a word (a velocity of 2^31 - 1 and
##     of -2^31 with no carry: the step and the carry by orientation);
##   - stage 13's blend at each end of a word (a field of 2^31 - 1 and of
##     -2^31 over a saved field of 0: the two differences and the sum of
##     three at the ends of what the twin asserts), and its product of a
##     difference and FLIP_NUM past a signed word with the blend inside
##     the cap (the cap stores the first case's four velocities whatever
##     the product was formed in; here a product formed in one word shows);
##   - stage 15's sums at the end of a word (an amount sum of 2^31 - 1, an
##     energy sum whose low word wraps into a high word of 2^31 - 1);
##   - the spigot's total formed unsigned (the largest rate a word holds
##     with the largest carry passes a signed word: 1366 particles in one
##     substep).
## Not a test: no test_ prefix. cases() builds them, each with the stage
## to run (run_twin runs the twin's class), what it stands at, and whether
## the state does stand there (`holds`, computed from the state by the
## twin's own arithmetic in 64 bits); tests/unit/test_liquid_edge_states.gd
## holds headless that every case stands at its edge, that the twin's
## class changes it and what the twin makes of it by hand.
##
## Three kinds of state are left out on purpose, each one the twin and the
## device answer differently (the review's M1): cell sums no stage 2
## writes that give a face viscosity past a signed word now stop the twin
## on its assert (LiqViscosity.viscosity_fits, ruling R103), so they are
## no state it takes; a FLUID cell with a negative inv_rho is outside what
## stage 3c writes (0 or 2^36 / rho), and the unsigned mean is the twin's
## value only for a sum that is not negative; and a changed word that is
## neither 0 nor 1 when the solve begins is outside what stage 1 leaves
## (it clears the word, and the stages OR 1 into it where the twin
## assigns 1).

const L := preload("res://tests/unit/liquid_test_helpers.gd")

const FLUID := LiquidConstants.TYPE_FLUID
const AIR := LiquidConstants.TYPE_AIR
const WALL := LiquidConstants.TYPE_WALL
const I32_MAX := LiquidMath.I32_MAX
const I32_MIN := LiquidMath.I32_MIN
## inv_rho of a cell of water, 2^36 / 2^20, and of mercury, 2^36 /
## 14_155_776 (LiquidConstants.INV_RHO_SHIFT's comment).
const WATER_INV := 65_536
const MERCURY_INV := 4854
## viscosity_q of the fixture's water and mercury.
const WATER_VISC := 314_572
const MERCURY_VISC := 157_286
## The steps a case runs: the pressure solve at a count of sweeps, or a
## stage by the name the solver gives it.
const SWEEP_1 := "jacobi:1"
const SWEEP_2 := "jacobi:2"
const JACOBI := "stage:liq_jacobi"
const GRADIENT := "stage:liq_gradient"
const EXTRAPOLATE := "stage:liq_extrapolate"
const VISCOSITY := "stage:liq_viscosity"
const G2P := "stage:liq_g2p"
const BUOYANCY := "stage:liq_buoyancy"
const ADVECT := "stage:liq_advect"
const SURFACE := "stage:liq_surface"
const SPIGOT := "stage:liq_spigot"
const SWEEPS_PREFIX := "jacobi:"
const STAGE_PREFIX := "stage:"
## A whole substep by the solver's driver, after a load: the state is
## taken by a twin solver and the device is put where it stands.
const SUBSTEP := "substep"
## The run seed the edge clause's solvers are set up at and the twin's
## spigot and substep run with, at tick 0 and substep 0.
const SEED := LiquidParityScenes.HAND_SEED
const POS_ONE := FixedMath.POS_ONE
const HALF := FixedMath.POS_ONE / 2
const SPAWN := LiquidConstants.SPAWN_AMOUNT_Q
const GRAVITY := LiquidConstants.GRAVITY_SUBSTEP_Q
const LIQUID := LiquidConstants.KIND_LIQUID
const W_VEL_X := LiquidConstants.W_VEL_X
const W_VEL_Y := LiquidConstants.W_VEL_Y
## The 13b term of mercury in a cell whose medium is water, by hand:
## 3276 * (14_155_776 - 1_048_576) / 14_155_776 = 42_939_187_200 /
## 14_155_776 = 3033 (and 4_718_592 over: 3033 * 14_155_776 =
## 42_934_468_608); water in mercury is its negative.
const PUSH := 3033
## The 13b terms of gas (the stage pushes gas alone since the settling
## plan's Task 14), by hand: air (density_q 1258) in a cell whose medium
## is steam (629) sinks, 3276 * (1258 - 629) / 1258 = 2_060_604 / 1258 =
## 1638 exactly; steam in mercury rises, -(3276 * (14_155_776 - 629) /
## 14_155_776) = -(46_372_261_572 / 14_155_776) = -3275 by orientation
## (3275 * 14_155_776 = 46_360_166_400, 12_095_172 left).
const GAS_PUSH_DOWN := 1638
const GAS_PUSH_UP := 3275
## The lowest difference pic - old whose product with FLIP_NUM, 19, passes
## a signed word: 19 * 113_025_456 = 2_147_483_664, 17 past 2^31 - 1, and
## 19 * 113_025_455 = 2_147_483_645 fits.
const BLEND_DIFFERENCE := 113_025_456


static func cases() -> Array[Dictionary]:
	## The cases, {name, state, step, edge, holds} each: the state laid by
	## hand on a typed grid (LiquidTestHelpers.typed_state: a wall ring,
	## AIR inside), the step to run on it, the edge it stands at in words
	## and whether it stands there.
	var rows: Array[Dictionary] = []
	rows.append_array(_gap_cases())
	rows.append(_pressure_difference())
	rows.append_array(_inv_rho_sum())
	rows.append_array(_weight_sums())
	rows.append(_laplacian_wraps())
	rows.append_array(_means_at_the_ends())
	rows.append(_weights_at_the_end())
	rows.append(_quotient_at_the_end())
	rows.append(_air_side_word())
	rows.append(_gravity_at_a_words_ends())
	rows.append(_buoyancy_at_a_words_ends())
	rows.append(_blend_at_a_words_ends())
	rows.append(_blend_products_past_a_word())
	rows.append(_surface_sums_at_a_words_end())
	rows.append(_spigot_unsigned_total())
	rows.append(_gravity_after_a_load())
	return rows


static func run_twin(s: LiquidState, step: String) -> void:
	## Runs the twin's class of a case's step on s: LiqJacobi at the step's
	## count of sweeps, or the class of the stage it names.
	if step.begins_with(SWEEPS_PREFIX):
		LiqJacobi.run(s, int(step.trim_prefix(SWEEPS_PREFIX)))
	elif step == JACOBI:
		LiqJacobi.run(s, LiquidConstants.JACOBI_ITERATIONS)
	elif step == GRADIENT:
		LiqGradient.run(s)
	elif step == EXTRAPOLATE:
		LiqExtrapolate.run(s)
	elif step == VISCOSITY:
		LiqViscosity.run(s)
	elif step == G2P:
		LiqG2p.run(s)
	elif step == BUOYANCY:
		LiqBuoyancy.run(s)
	elif step == ADVECT:
		LiqAdvect.run(s)
	elif step == SURFACE:
		LiqSurface.run(s)
	elif step == SPIGOT:
		LiqSpigot.run(s, 0, 0, SEED)
	elif step == SUBSTEP:
		LiquidParity.twin_over(s, L.props(), SEED, 0).run_substeps(0, 1)


static func _case(case_name: String, s: LiquidState, step: String, edge: String, holds: bool) -> Dictionary:
	return {"name": case_name, "state": s, "step": step, "edge": edge, "holds": holds}


static func _fluid(s: LiquidState, x: int, y: int, inv: int, pressure: int) -> void:
	## Types cell (x, y) FLUID with the given inv_rho and pressure.
	var c := y * s.width + x
	s.type[c] = FLUID
	s.inv_rho[c] = inv
	s.p[c] = pressure


static func _walls(s: LiquidState, cells: Array[Vector2i]) -> void:
	## Types the given cells WALL.
	for cell in cells:
		s.type[cell.y * s.width + cell.x] = WALL


static func _liquid(s: LiquidState, c: int, visc_q: int, amount: int) -> void:
	## Gives cell c the viscosity sums of `amount` of a liquid of visc_q,
	## as stage 2 would: V = amount * visc_q in two words, W = amount.
	var words := LiquidMath.from_i64(amount * visc_q)
	s.cell_visc_hi[c] = words[0]
	s.cell_visc_lo[c] = words[1]
	s.cell_visc_w[c] = amount


static func _gap_state() -> LiquidState:
	## 5x5: the centre cell (2, 2) = 12 FLUID at p = -2^31 and its four
	## neighbours FLUID at p = 2^31 - 1, all of water's inv_rho; the cells
	## diagonal to the centre are AIR. The centre's four weights are 65_536
	## each and its new pressure the neighbours' own, 2^31 - 1: a gap of
	## 2^32 - 1 from the pressure it holds.
	var s := L.typed_state(5, 5)
	_fluid(s, 2, 2, WATER_INV, I32_MIN)
	for cell: Vector2i in [Vector2i(1, 2), Vector2i(3, 2), Vector2i(2, 1), Vector2i(2, 3)]:
		_fluid(s, cell.x, cell.y, WATER_INV, I32_MAX)
	return s


static func _gap_cases() -> Array[Dictionary]:
	## The stopping rule's gap of 2^32 - 1, after one sweep, after two and
	## after the stage's JACOBI_ITERATIONS: the rule holds a pressure
	## within P_SETTLE_Q of its new value, and a gap read as a signed
	## difference, -1, would hold this one.
	var s := _gap_state()
	var t := LiqJacobi.terms(s, s.p, 2, 2)
	var p_new := LiquidMath.div_oriented_i64(t[2] - s.div[12] * LiqJacobi.SCALE, t[1])
	var holds := p_new - s.p[12] == LiquidMath.MASK32
	var edge := "a new pressure 2^32 - 1 from the current one"
	return [
		_case("gap_one_sweep", s, SWEEP_1, edge, holds),
		_case("gap_two_sweeps", _gap_state(), SWEEP_2, edge, holds),
		_case("gap_the_stage", _gap_state(), JACOBI, edge, holds),
	]


static func _pressure_difference() -> Dictionary:
	## 6x5: two cells of mercury side by side, (2, 2) = 14 at p = -2^31 and
	## (3, 2) = 15 at p = 2^31 - 1. The face between them, u(3, 2) = 17,
	## loses ((2^31 - 1) - (-2^31)) * 4854 / 2^16: the difference, 2^32 -
	## 1, is no signed word.
	var s := L.typed_state(6, 5)
	_fluid(s, 2, 2, MERCURY_INV, I32_MIN)
	_fluid(s, 3, 2, MERCURY_INV, I32_MAX)
	return _case("pressure_difference", s, GRADIENT, "a difference of two pressures of 2^32 - 1", s.p[15] - s.p[14] == LiquidMath.MASK32)


static func _inv_rho_state() -> LiquidState:
	## 6x5: two FLUID cells side by side, (2, 2) = 14 and (3, 2) = 15, each
	## with an inv_rho of 2_000_000_000 (a density of 34 quanta: lighter
	## than any substance of the table, and a word stage 3c could store),
	## boxed by WALL cells so that each has the other as its one neighbour
	## in the solve; pressures 1000 and -3000, divergences 7 and -5.
	var s := L.typed_state(6, 5)
	_fluid(s, 2, 2, 2_000_000_000, 1000)
	_fluid(s, 3, 2, 2_000_000_000, -3000)
	_walls(s, [Vector2i(1, 2), Vector2i(4, 2), Vector2i(2, 1), Vector2i(3, 1), Vector2i(2, 3), Vector2i(3, 3)])
	s.div[14] = 7
	s.div[15] = -5
	return s


static func _inv_rho_sum() -> Array[Dictionary]:
	## A sum of two inv_rho past 2^31, 4_000_000_000, in the solve's weight
	## and in the gradient's: the mean is 2_000_000_000, and a signed sum
	## would have wrapped before it was halved.
	var s := _inv_rho_state()
	var holds := s.inv_rho[14] + s.inv_rho[15] > I32_MAX
	var edge := "two inv_rho whose sum passes 2^31"
	return [_case("inv_rho_sum_solve", s, SWEEP_1, edge, holds), _case("inv_rho_sum_gradient", _inv_rho_state(), GRADIENT, edge, holds)]


static func _weight_sums() -> Array[Dictionary]:
	## 4x3: the two inner cells (1, 1) = 5 and (2, 1) = 6 FLUID, the face
	## between them, u(2, 1) = 7, at 1000 with its neighbours 0. (a) Both
	## hold 2^31 - 1 of water: the weight sum is 2^32 - 2, the largest two
	## weights stage 2 stores can give. (b) 2^31 - 1 of water and 1 of
	## mercury: the sum is 2^31, the pattern of the most negative signed
	## word (viscosity_weight_sum_range derives both).
	var a := L.typed_state(4, 3)
	a.type[5] = FLUID
	a.type[6] = FLUID
	_liquid(a, 5, WATER_VISC, I32_MAX)
	_liquid(a, 6, WATER_VISC, I32_MAX)
	a.u[7] = 1000
	var b := L.typed_state(4, 3)
	b.type[5] = FLUID
	b.type[6] = FLUID
	_liquid(b, 5, WATER_VISC, I32_MAX)
	_liquid(b, 6, MERCURY_VISC, 1)
	b.u[7] = 1000
	return [
		_case("weight_sum_largest", a, VISCOSITY, "a weight sum of 2^32 - 2", a.cell_visc_w[5] + a.cell_visc_w[6] == LiquidMath.MASK32 - 1),
		_case("weight_sum_2_31", b, VISCOSITY, "a weight sum of 2^31", b.cell_visc_w[5] + b.cell_visc_w[6] == I32_MAX + 1),
	]


static func _laplacian_wraps() -> Dictionary:
	## 5x5: the centre cell (2, 2) = 12 FLUID with a cell of water's
	## viscosity sums, its two u faces kept: u(2, 2) = 14 at 2^30 and u(3,
	## 2) = 15 at 2^30 - 25, their lattice neighbours at 2^30 - 25 (u(1,
	## 2), u(2, 1), u(2, 3)) and 2^30 - 40 (u(4, 2), u(3, 1), u(3, 3)). The
	## Laplacian of face 14 is 4 * (2^30 - 25) - 4 * 2^30 = -100, a word,
	## while -4 * 2^30 = -2^32 and the sum of the four neighbours, 2^32 -
	## 100, are not: a stage that forms the sum in one word wraps on the
	## way and lands on the twin's value.
	var big := 1 << 30
	var s := L.typed_state(5, 5)
	s.type[12] = FLUID
	_liquid(s, 12, WATER_VISC, FixedMath.FRAC_ONE)
	s.u[14] = big
	for f: int in [15, 13, 8, 20]:
		s.u[f] = big - 25
	for f: int in [16, 9, 21]:
		s.u[f] = big - 40
	var lap := s.u[13] + s.u[15] + s.u[8] + s.u[20] - 4 * s.u[14]
	return _case("laplacian_partial_sums", s, VISCOSITY, "a Laplacian of -100 whose partial sums pass a word",
		lap == -100 and 4 * s.u[14] > I32_MAX and s.u[13] + s.u[15] + s.u[8] + s.u[20] > I32_MAX)


static func _mean_state(values: Array[int]) -> LiquidState:
	## 6x5: the inner cells FLUID but for (2, 2) and (3, 2), two AIR cells
	## side by side. The u face between them, u(3, 2) = 17, is a candidate
	## with four kept neighbours in its lattice, u(2, 2) = 16, u(4, 2) =
	## 18, u(3, 1) = 10 and u(3, 3) = 24, which hold the four values: the
	## first pass writes their mean.
	var s := L.typed_state(6, 5)
	for y in range(1, 4):
		for x in range(1, 5):
			s.type[y * 6 + x] = FLUID
	s.type[2 * 6 + 2] = AIR
	s.type[2 * 6 + 3] = AIR
	s.u[16] = values[0]
	s.u[18] = values[1]
	s.u[10] = values[2]
	s.u[24] = values[3]
	return s


static func _means_at_the_ends() -> Array[Dictionary]:
	## The extrapolation's mean of four words whose sum passes a word:
	## three of -2^31 and one of 2^31 - 1 (the sum -2^32 - 1, the mean by
	## orientation -(4_294_967_297 / 4) = -1_073_741_824), four of -2^31
	## (the sum -2^33, the mean -2^31) and four of 2^31 - 1 (the sum 2^33
	## - 4, the mean 2^31 - 1).
	var rows: Array[Dictionary] = []
	var sets: Array[Array] = [["mean_mixed_ends", [I32_MIN, I32_MIN, I32_MIN, I32_MAX]], ["mean_of_lowest", [I32_MIN, I32_MIN, I32_MIN, I32_MIN]],
		["mean_of_highest", [I32_MAX, I32_MAX, I32_MAX, I32_MAX]]]
	for row in sets:
		var case_name: String = row[0]
		var values: Array[int] = []
		values.assign(row[1])
		var total := values[0] + values[1] + values[2] + values[3]
		rows.append(_case(case_name, _mean_state(values), EXTRAPOLATE, "a mean of four faces whose sum passes a word",
			total > I32_MAX or total < I32_MIN))
	return rows


static func _weights_at_the_end() -> Dictionary:
	## 6x5: two FLUID cells side by side, boxed by WALL cells, each with an
	## inv_rho of 2^31 - 1, at p = -2^31 and p = 2^31 - 1, with divergences
	## -5 and 5: the one weight of each is 2^31 - 1, the weighted pressure
	## -(2^31 - 1) * 2^31 or (2^31 - 1)^2, the ends of a product of two
	## words, and the new pressures 2^31 - 1 and -2^31, the ends of the
	## quotient.
	var s := L.typed_state(6, 5)
	_fluid(s, 2, 2, I32_MAX, I32_MIN)
	_fluid(s, 3, 2, I32_MAX, I32_MAX)
	_walls(s, [Vector2i(1, 2), Vector2i(4, 2), Vector2i(2, 1), Vector2i(3, 1), Vector2i(2, 3), Vector2i(3, 3)])
	s.div[14] = -5
	s.div[15] = 5
	var t := LiqJacobi.terms(s, s.p, 2, 2)
	return _case("weights_at_the_end", s, SWEEP_1, "weights of 2^31 - 1 with pressures at both ends",
		t[1] == I32_MAX and t[2] == I32_MAX * I32_MAX)


static func _quotient_at_the_end() -> Dictionary:
	## 5x5: the centre cell (2, 2) = 12 FLUID of water at p = -(2^31 - 1)
	## among AIR cells. Each of its four faces loses or gains (2^31 - 1) *
	## 65_536 / 2^16 = 2^31 - 1: the gradient's quotient at the end of a
	## signed word.
	var s := L.typed_state(5, 5)
	_fluid(s, 2, 2, WATER_INV, -I32_MAX)
	return _case("gradient_quotient_at_the_end", s, GRADIENT, "a gradient step of 2^31 - 1",
		(-s.p[12] * s.inv_rho[12]) / LiqGradient.SCALE == I32_MAX)


static func _air_side_word() -> Dictionary:
	## 5x5: the centre cell (2, 2) = 12 FLUID of water at p = 1000 among
	## AIR cells whose pressure words are not 0 (-555, 777, 333 and -111
	## left, right, above and below) and whose inv_rho is 9999. An AIR
	## side stands at its p_air whatever its p word holds (S22; stage 9
	## reads p_air for it on both sides since the settling plan's Task
	## 16c), 0 here: the state is typed by hand with every p_air word 0,
	## the word stage 3c writes for an AIR cell that holds no liquid at
	## rest, so none presses. The face's weight is the FLUID side's
	## inv_rho, so each face moves by 1000 * 65_536 / 2^16 = 1000. In a
	## substep stage 8 has written 0 into the p word of every cell that is
	## not FLUID before stage 9 reads one, which is why no state of a
	## substep holds an AIR p word other than 0, the half of the rule this
	## case shows (a pressing cell shows the other half, p_air against
	## that 0).
	var s := L.typed_state(5, 5)
	_fluid(s, 2, 2, WATER_INV, 1000)
	var words := {11: -555, 13: 777, 7: 333, 17: -111}
	for c: int in words:
		var word: int = words[c]
		s.p[c] = word
		s.inv_rho[c] = 9999
	return _case("air_side_word", s, GRADIENT, "an AIR side of a kept face whose pressure word is not 0",
		s.type[13] == AIR and s.p[13] != 0 and LiqWallZero.u_kept(s, 3, 2))


static func _blank(width: int, height: int) -> LiquidState:
	## A width by height state with the fixture's substance table and
	## nothing else: no ring, every cell AIR and empty.
	var s := LiquidState.new(width, height, L.props().size())
	s.set_substance_table(L.props())
	return s


static func _water(s: LiquidState, cell_x: int, cell_y: int, vx: int, vy: int) -> int:
	## A water particle of SPAWN_AMOUNT_Q at the middle of cell (cell_x,
	## cell_y) with the given velocity.
	return L.add(s, cell_x * POS_ONE + HALF, cell_y * POS_ONE + HALF, vx, vy, CellTestHelpers.WATER, LIQUID, SPAWN, 0)


static func _gravity_at_a_words_ends() -> Dictionary:
	## Stage 14 alone, 5x7 with no obstacle: every cell AIR and empty, so
	## no particle is carried and each takes gravity, vel_y + 3276 clamped
	## to the cap (ruling R111). Row 1, a particle a column, then one in
	## row 3:
	##   0  (0, 1), vel_y 2^31 - 1: the sum passes a word by 3276;
	##   1  (1, 1), vel_y 2^31 - 3276 = 2_147_480_372: the lowest word whose
	##      sum passes, 2^31 itself;
	##   2  (2, 1), vel_y 2^31 - 3277: the last whose sum is a word, 2^31 -
	##      1;
	##   3  (3, 1), vel_y -2^31: the sum, -2^31 + 3276, is a word and the
	##      clamp gives -cap;
	##   4  (4, 1), vel_x 2^31 - 1: the x total at the top of a word, a step
	##      of 178_956_970 off the grid's right edge;
	##   5  (2, 3), vel_x -2^31: the total at the bottom, a step of
	##      -178_956_970 off the left edge.
	var s := _blank(5, 7)
	_water(s, 0, 1, 0, I32_MAX)
	_water(s, 1, 1, 0, I32_MAX - GRAVITY + 1)
	_water(s, 2, 1, 0, I32_MAX - GRAVITY)
	_water(s, 3, 1, 0, I32_MIN)
	_water(s, 4, 1, I32_MAX, 0)
	_water(s, 2, 3, I32_MIN, 0)
	var holds := (s.particle(0, W_VEL_Y) + GRAVITY > I32_MAX and s.particle(1, W_VEL_Y) + GRAVITY == I32_MAX + 1
		and s.particle(2, W_VEL_Y) + GRAVITY == I32_MAX and s.particle(3, W_VEL_Y) == I32_MIN and s.particle(4, W_VEL_X) == I32_MAX
		and s.particle(5, W_VEL_X) == I32_MIN)
	return _case("gravity_at_a_words_ends", s, ADVECT, "a velocity within the gravity quantum of an end of a word, and a total at each end", holds)


static func _buoyancy_at_a_words_ends() -> Dictionary:
	## Stage 13b alone, 5x6 with the wall ring. Cell (1, 2) = 11 is FLUID
	## and full, its medium water, over an empty cell: its three mercury
	## particles are not carried and take the push of 3033 downward, at
	## vel_y 2^31 - 101 (the sum passes a word), 2^31 - 3033 (the lowest
	## that passes) and 2^31 - 3034 (the last whose sum is a word). Cell
	## (3, 3) = 18 is FLUID and full, its medium mercury, under a FLUID cell
	## that is not full ((3, 2) = 13 holds 600_000: no AIR cell to float
	## against and no full layer to hold them): its three water particles
	## take -3033, at vel_y -2^31 + 100, -2^31 + 3032 (the highest whose
	## sum passes the bottom of a word) and -2^31 + 3033 (the first whose
	## sum is a word, -2^31). Those six were laid for the push on liquid,
	## which the twin's stage 13b dropped at the settling plan's Task 14
	## and the device's at its Task 16: the stage pushes gas alone and
	## leaves them as they are. So six gas particles follow them (the six
	## before them and the cells' words are as laid for the push on
	## liquid), at the two ends of a word with the push of gas:
	## cell (2, 3) = 17 is FLUID and full, its medium steam, over the empty
	## cell (2, 4) = 22, which an eighth fits: its three air particles
	## (particles 6 to 8) are not carried and take GAS_PUSH_DOWN = 1638
	## downward, at vel_y 2^31 - 101 (the sum passes a word), 2^31 - 1638
	## (the lowest that passes) and 2^31 - 1639 (the last whose sum is a
	## word); and three steam particles (9 to 11) in cell 18, whose medium
	## is mercury, under cell 13, which an eighth fits (600_000 <= 917_504),
	## take -GAS_PUSH_UP = -3275, at vel_y -2^31 + 100, -2^31 + 3274 (the
	## highest whose sum passes the bottom of a word) and -2^31 + 3275 (the
	## first whose sum is a word).
	var s := L.typed_state(5, 6)
	var water := CellTestHelpers.WATER
	var mercury := CellTestHelpers.MERCURY
	var air := CellTestHelpers.AIR
	var steam := CellTestHelpers.STEAM
	var sinking := 2 * 5 + 1
	var rising := 3 * 5 + 3
	var gas_sinking := 3 * 5 + 2
	s.type[sinking] = FLUID
	s.dominant[sinking] = water
	s.fill_all[sinking] = FixedMath.FRAC_ONE
	s.type[rising] = FLUID
	s.dominant[rising] = mercury
	s.fill_all[rising] = FixedMath.FRAC_ONE
	s.fill_all[rising - 5] = 600_000
	for vy: int in [I32_MAX - 100, I32_MAX - PUSH + 1, I32_MAX - PUSH]:
		L.add(s, POS_ONE + HALF, 2 * POS_ONE + HALF, 0, vy, mercury, LIQUID, SPAWN, 0)
	for vy: int in [I32_MIN + 100, I32_MIN + PUSH - 1, I32_MIN + PUSH]:
		L.add(s, 3 * POS_ONE + HALF, 3 * POS_ONE + HALF, 0, vy, water, LIQUID, SPAWN, 0)
	s.type[gas_sinking] = FLUID
	s.dominant[gas_sinking] = steam
	s.fill_all[gas_sinking] = FixedMath.FRAC_ONE
	for vy: int in [I32_MAX - 100, I32_MAX - GAS_PUSH_DOWN + 1, I32_MAX - GAS_PUSH_DOWN]:
		L.add(s, 2 * POS_ONE + HALF, 3 * POS_ONE + HALF, 0, vy, air, LiquidConstants.KIND_GAS, SPAWN, 0)
	for vy: int in [I32_MIN + 100, I32_MIN + GAS_PUSH_UP - 1, I32_MIN + GAS_PUSH_UP]:
		L.add(s, 3 * POS_ONE + HALF, 3 * POS_ONE + HALF, 0, vy, steam, LiquidConstants.KIND_GAS, SPAWN, 0)
	var term := LiqBuoyancy._quantum(s.substance_density[mercury], s.substance_density[water])
	var down := LiqBuoyancy._quantum(s.substance_density[air], s.substance_density[steam])
	var up := LiqBuoyancy._quantum(s.substance_density[steam], s.substance_density[mercury])
	var holds := (term == PUSH and LiqBuoyancy._quantum(s.substance_density[water], s.substance_density[mercury]) == -PUSH
		and s.particle(0, W_VEL_Y) + term > I32_MAX and s.particle(1, W_VEL_Y) + term == I32_MAX + 1 and s.particle(2, W_VEL_Y) + term == I32_MAX
		and s.particle(3, W_VEL_Y) - term < I32_MIN and s.particle(4, W_VEL_Y) - term == I32_MIN - 1 and s.particle(5, W_VEL_Y) - term == I32_MIN
		and not LiqBuoyancy.rests_in_medium(s, 0) and not LiqBuoyancy.rests_in_medium(s, 3)
		and down == GAS_PUSH_DOWN and up == -GAS_PUSH_UP
		and s.particle(6, W_VEL_Y) + down > I32_MAX and s.particle(7, W_VEL_Y) + down == I32_MAX + 1 and s.particle(8, W_VEL_Y) + down == I32_MAX
		and s.particle(9, W_VEL_Y) + up < I32_MIN and s.particle(10, W_VEL_Y) + up == I32_MIN - 1 and s.particle(11, W_VEL_Y) + up == I32_MIN
		and not LiqBuoyancy.rests_in_medium(s, 6) and not LiqBuoyancy.rests_in_medium(s, 9))
	return _case("buoyancy_at_a_words_ends", s, BUOYANCY, "a velocity within the push of an end of a word, the push toward that end", holds)


static func _blend_at_a_words_ends() -> Dictionary:
	## Stage 13 alone, 3x3 with no obstacle: the centre cell (1, 1) FLUID,
	## every u face at 2^31 - 1 and every v face at -2^31 over saved fields
	## of 0, so a sample is the field's value whatever the weights. Two
	## particles at the centre cell's middle:
	##   0  vel (1, -1): the differences are 2^31 - 1 and 2^31 - 2 on x and
	##      -2^31 and -2^31 + 1 on y, and the blended velocities 2^31 - 1
	##      and -2^31, the ends of a word (one quantum more of velocity and
	##      the twin's assert on the sum would stop it);
	##   1  vel (0, 0): 2^31 - 2 and -2^31 + 1.
	var s := _blank(3, 3)
	s.type[4] = FLUID
	s.u.fill(I32_MAX)
	s.v.fill(I32_MIN)
	_water(s, 1, 1, 1, -1)
	_water(s, 1, 1, 0, 0)
	var at := POS_ONE + HALF
	var holds := (LiqG2p.sample(s.u, at, at - HALF, 3, 2, 4) == I32_MAX and LiqG2p.sample(s.v, at - HALF, at, 2, 3, 3) == I32_MIN
		and LiqG2p._blend(1, I32_MAX, 0) == I32_MAX and LiqG2p._blend(-1, I32_MIN, 0) == I32_MIN)
	return _case("blend_at_a_words_ends", s, G2P, "a blended velocity at each end of a word", holds)


static func _blend_products_past_a_word() -> Dictionary:
	## Stage 13 alone, 3x3 with no obstacle: the centre cell (1, 1) FLUID,
	## the new fields 0 and the saved ones -113_025_456 on u and
	## 113_025_456 on v, so the difference pic - old is BLEND_DIFFERENCE
	## on x and its negative on y: the lowest magnitude whose product with
	## FLIP_NUM passes a signed word, at the top on x and at the bottom on
	## y. One particle at the cell's middle with vel (-112_925_456,
	## 112_925_456), a hundred thousand inside the saved fields, so that
	## the blend lies inside the cap: the first blend case stores the cap
	## whatever its products were formed in, and here a product formed in
	## one word (it reads -2_147_483_632 on x) sends the particle to the
	## other cap.
	var s := _blank(3, 3)
	s.type[4] = FLUID
	s.u_old.fill(-BLEND_DIFFERENCE)
	s.v_old.fill(BLEND_DIFFERENCE)
	var inside := BLEND_DIFFERENCE - 100_000
	_water(s, 1, 1, -inside, inside)
	var at := POS_ONE + HALF
	var holds := (LiqG2p.sample(s.u_old, at, at - HALF, 3, 2, 4) == -BLEND_DIFFERENCE and LiqG2p.sample(s.v_old, at - HALF, at, 2, 3, 3) == BLEND_DIFFERENCE
		and LiqG2p.sample(s.u, at, at - HALF, 3, 2, 4) == 0 and LiqG2p.sample(s.v, at - HALF, at, 2, 3, 3) == 0
		and BLEND_DIFFERENCE * LiquidConstants.FLIP_NUM > I32_MAX and (BLEND_DIFFERENCE - 1) * LiquidConstants.FLIP_NUM <= I32_MAX
		and absi(LiqG2p._blend(-inside, 0, -BLEND_DIFFERENCE)) < LiquidConstants.VEL_CAP_Q
		and absi(LiqG2p._blend(inside, 0, BLEND_DIFFERENCE)) < LiquidConstants.VEL_CAP_Q)
	return _case("blend_products_past_a_word", s, G2P, "a difference whose product with FLIP_NUM passes a signed word, the blend inside the cap", holds)


static func _surface_sums_at_a_words_end() -> Dictionary:
	## Stage 15 alone, 3x3 with no obstacle and no liquid: a steam bubble
	## of SPAWN_AMOUNT_Q in each of the top row's cells 0 and 1, where the
	## sky is open, so both convert. Cell 0's entry already holds an amount
	## of 2^31 - 1 - 131_072 and an energy of (2^31 - 2) * 2^32 + (2^32 -
	## 1), and its bubble carries an energy of 1: the amount sum is 2^31 -
	## 1 and the energy's low word wraps into a high word of 2^31 - 1, the
	## ends of both. Cell 1's entry holds a low word of 2^31 + 1 and its
	## bubble an energy of 2^31 - 1, the largest a word holds: the low word
	## wraps to 0 with a carry.
	var s := _blank(3, 3)
	var steam := CellTestHelpers.STEAM
	var gas := LiquidConstants.KIND_GAS
	L.add(s, HALF, HALF, 0, 0, steam, gas, SPAWN, 1)
	L.add(s, POS_ONE + HALF, HALF, 0, 0, steam, gas, SPAWN, I32_MAX)
	var first := 0 * s.sub_cap + steam
	var second := 1 * s.sub_cap + steam
	s.escaped_amount[first] = I32_MAX - SPAWN
	s.escaped_energy_hi[first] = I32_MAX - 1
	s.escaped_energy_lo[first] = -1
	s.escaped_energy_lo[second] = I32_MIN + 1
	var holds := (s.escaped_amount[first] + SPAWN == I32_MAX
		and LiquidMath.to_i64(s.escaped_energy_hi[first], s.escaped_energy_lo[first]) + 1 == I32_MAX * LiquidMath.TWO32
		and LiquidMath.to_i64(0, s.escaped_energy_lo[second]) + I32_MAX == LiquidMath.TWO32)
	return _case("surface_sums_at_a_words_end", s, SURFACE, "an escaped amount sum of 2^31 - 1 and energy sums whose low words wrap", holds)


static func _spigot_unsigned_total() -> Dictionary:
	## The spigot's stage alone, 10x9 with no obstacle (1440 particle
	## slots): the spigot on at the middle of cell (5, 4), aimed down at a
	## cell a tick, water, at the largest rate a word holds, 2^31 - 1, with
	## the largest carry, 11. The total, 2_147_483_658, passes a signed
	## word; over twelve it is 178_956_971 with a carry of 6: 1365
	## particles of 131_072 and one of 43_691, 1366 in the one substep.
	var s := _blank(10, 9)
	s.spigot = {"on": true, "x_q": 5 * POS_ONE + HALF, "y_q": 4 * POS_ONE + HALF, "vel_x_q": 0, "vel_y_q": POS_ONE,
		"substance": CellTestHelpers.WATER, "rate_q": I32_MAX, "carry": 11}
	var rate: int = s.spigot["rate_q"]
	var carry: int = s.spigot["carry"]
	return _case("spigot_unsigned_total", s, SPIGOT, "a rate and a carry whose sum passes a signed word", rate + carry > I32_MAX and s.free_slots() >= 1366)


static func _gravity_after_a_load() -> Dictionary:
	## A whole substep after a load, 7x7 with the wall ring: one water
	## particle of SPAWN_AMOUNT_Q at the middle of cell (3, 2) with vel_y
	## 2^31 - 1, a velocity no stage stores and a save may hold (the range
	## check has no word for a velocity). Its cell holds an eighth of a
	## cell, AIR, over an empty cell: stage 13 leaves it and stage 14 gives
	## it gravity, the sum passing a word.
	var s := L.state(7, 7)
	_water(s, 3, 2, 0, I32_MAX)
	return _case("gravity_after_a_load", s, SUBSTEP, "a loaded velocity of 2^31 - 1 through a whole substep", s.particle(0, W_VEL_Y) + GRAVITY > I32_MAX)
