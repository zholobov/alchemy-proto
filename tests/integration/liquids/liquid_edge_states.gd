class_name LiquidEdgeStates
extends RefCounted
## States at the edge of what the twin's classes of stages 8 to 11 take
## (liquids design 2026-11-02, section 4's B1, B4 and B5; plan Task 19 and
## its fix round 1 of 2026-11-11, the review's M2 and ruling R99), for the
## clause of the stage parity that runs each of those stages alone on
## them, the twin's class against the device. No scene and no state a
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
##   - and stage 9's rule that an AIR side stands at p = 0 whatever its
##     word holds, on a hand-set word (in a substep stage 8 has zeroed it).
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
const SWEEPS_PREFIX := "jacobi:"
const STAGE_PREFIX := "stage:"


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
	## side stands at p = 0 whatever its word holds and the face's weight
	## is the FLUID side's inv_rho, so each face moves by 1000 * 65_536 /
	## 2^16 = 1000. In a substep stage 8 has written 0 into every cell that
	## is not FLUID before stage 9 reads one, which is why no state of a
	## substep shows the rule.
	var s := L.typed_state(5, 5)
	_fluid(s, 2, 2, WATER_INV, 1000)
	var words := {11: -555, 13: 777, 7: 333, 17: -111}
	for c: int in words:
		var word: int = words[c]
		s.p[c] = word
		s.inv_rho[c] = 9999
	return _case("air_side_word", s, GRADIENT, "an AIR side of a kept face whose pressure word is not 0",
		s.type[13] == AIR and s.p[13] != 0 and LiqWallZero.u_kept(s, 3, 2))
