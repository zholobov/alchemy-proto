class_name TwinProbeSolver
extends LiquidTwinSolver
## The twin probe's solver (tests/perf/liquids/twin_probe.gd; liquids design
## 2026-11-02, section 10 probes 1 and 2 and section 13; plan Task 9):
## LiquidTwinSolver with its substep overridden to run the same twenty
## stages in the same order (stages 3b, 3c and 13b, LiqMass, LiqDensity
## and LiqBuoyancy, among them since plan Task 9b, and stage 14b,
## LiqSettle, since the settling plan's Task 14), two of the builder's
## constants the probe pins (JACOBI_ITERATIONS, REST_SPEED_Q) read from
## fields instead of LiquidConstants so that one run of the probe sweeps
## their candidates, and the readings the probe prints taken between the
## stages. A third knob, the stiffness of stage 7's density correction
## (DENSITY_STIFFNESS_Q), was retired by the settling plan's Task 13, so
## that this file still loads when Task 14 removes the correction: its
## sweep's record stands in tests/perf/liquids/REPORT.md.
## The fields start at the constants in force, and at those values the
## substep is the base's bit for bit: the probe's first GATE runs both over
## the same scene and compares their hashes and arrays. Nothing in
## src/liquids changes for this. The Jacobi count is the stage's own
## parameter (LiqJacobi.run(s, n)); stage 13 is the stage's law restated with the rest speed as a
## parameter (LiqG2p.sample, HALF and PIC_NUM are the stage's; the blend is
## its three lines), the one duplication here, which that GATE guards. Not
## a unit test and not part of the solver: the runner discovers test_*.gd
## under tests/unit/ only, and the game never loads this file.

const FLUID := LiquidConstants.TYPE_FLUID
const CAP := LiquidConstants.VEL_CAP_Q

## The knobs, at the constants in force until the probe sets them.
var jacobi_iterations := LiquidConstants.JACOBI_ITERATIONS
var rest_speed_q := LiquidConstants.REST_SPEED_Q

## Readings of the last substep run: the max |p| after stage 8, the residual
## of the solve after stage 9 (the divergence the solve did not remove:
## fluid_residual_max over the source stage 7 left, _source), and the max |face| after stage 12 (the field the
## particles sample, so for a pool whose particles are at rest the velocity
## the rest rule has to absorb).
var max_abs_p := 0
var residual_div := 0
var max_abs_face := 0
## Per cell, what stage 7 stored beyond the faces' outflow (the
## correction's term while the stage has one, 0 once it has none), read
## after the stage and before the solve.
var _source := PackedInt32Array()

## Particles the probe follows through stage 13: tracked holds their indices
## and tracked_vy, per index, the blended vy before the rest rule in the
## last substep (the particle's stored vy where the stage skipped it: a
## particle in an AIR or WALL cell, or a dead one).
var tracked: Array[int] = []
var tracked_vy: Array[int] = []


func _run_substep(index: int) -> void:
	## The base's substep (LiquidTwinSolver._run_substep) with the knobs in
	## place of the two constants and the readings taken between stages.
	var s := state
	var on: bool = s.spigot["on"]
	if on:
		LiqSpigot.run(s, _tick, index, _run_seed)
	LiqClear.run(s)
	LiqCellLists.run(s)
	LiqP2g.run(s)
	LiqNormalise.run(s)
	LiqMass.run(s)
	LiqDensity.run(s)
	LiqWallZero.run(s)
	LiqSaveVel.run(s)
	LiqGravity.run(s)
	LiqDivergence.run(s)
	_source = source_of(s)
	LiqJacobi.run(s, jacobi_iterations)
	max_abs_p = max_abs(s.p)
	LiqGradient.run(s)
	residual_div = fluid_residual_max(s, _source)
	LiqExtrapolate.run(s)
	LiqViscosity.run(s)
	LiqWallZero.run(s)
	max_abs_face = maxi(max_abs(s.u), max_abs(s.v))
	_g2p(s)
	LiqBuoyancy.run(s)
	LiqAdvect.run(s)
	LiqSettle.run(s, settle_flags, settle_tally)
	LiqSurface.run(s)
	_asleep = s.changed[s.flag] == 0
	_woken = false
	s.flag = 1 - s.flag
	_substeps_run += 1


static func max_abs(a: PackedInt32Array) -> int:
	## The largest magnitude in an array.
	var m := 0
	for v in a:
		m = maxi(m, absi(v))
	return m


static func outflow(s: LiquidState, x: int, y: int) -> int:
	## The outflow of cell (x, y) over the current faces, u[x + 1, y] -
	## u[x, y] + v[x, y + 1] - v[x, y].
	return (s.u[s.u_index(x + 1, y)] - s.u[s.u_index(x, y)]
		+ s.v[s.v_index(x, y + 1)] - s.v[s.v_index(x, y)])


static func source_of(s: LiquidState) -> PackedInt32Array:
	## Per cell, the divergence stage 7 stored less the faces' outflow, read
	## right after the stage (TYPE_FLUID cells; 0 elsewhere): the term the
	## stage adds beyond the outflow, read from its result and not
	## recomputed, so the reading needs no knowledge of the stage's law.
	var source := PackedInt32Array()
	source.resize(s.cell_count)
	for y in range(s.height):
		for x in range(s.width):
			var c := y * s.width + x
			if s.type[c] == FLUID:
				source[c] = s.div[c] - outflow(s, x, y)
	return source


static func fluid_residual_max(s: LiquidState, source: PackedInt32Array) -> int:
	## The largest |outflow + source| over the TYPE_FLUID cells of the
	## current faces, source what stage 7 stored beyond the outflow
	## (source_of). The solve makes outflow + source 0 in every FLUID cell,
	## so after the gradient this is the divergence it did not remove, the
	## stopping rule's quanta for a converged solve.
	var m := 0
	for y in range(s.height):
		for x in range(s.width):
			var c := y * s.width + x
			if s.type[c] != FLUID:
				continue
			m = maxi(m, absi(outflow(s, x, y) + source[c]))
	return m


func _g2p(s: LiquidState) -> void:
	## Stage 13's law (LiqG2p.run) with rest_speed_q for REST_SPEED_Q: every
	## live particle the stage blends (LiqG2p.blends: in a TYPE_FLUID cell,
	## or in an AIR cell the layer below carries, ruling R25) samples the
	## new and the saved faces through LiqG2p.sample, reads the new sample
	## for the saved one where the field is at rest (LiqG2p.field_at_rest,
	## S20, at the constant in force whatever rest_speed_q), blends per axis,
	## rests when under rest_speed_q in both axes and is capped; a tracked
	## particle's blended vy is recorded before the rest rule.
	var w := s.width
	var h := s.height
	for k in range(tracked.size()):
		tracked_vy[k] = s.particle(tracked[k], LiquidConstants.W_VEL_Y)
	for i in range(s.live):
		if s.particle(i, LiquidConstants.W_AMOUNT) == 0 or not LiqG2p.blends(s, i):
			continue
		var px := s.particle(i, LiquidConstants.W_POS_X)
		var py := s.particle(i, LiquidConstants.W_POS_Y)
		var pic_x := LiqG2p.sample(s.u, px, py - LiqG2p.HALF, w, h - 1, w + 1)
		var old_x := LiqG2p.sample(s.u_old, px, py - LiqG2p.HALF, w, h - 1, w + 1)
		var pic_y := LiqG2p.sample(s.v, px - LiqG2p.HALF, py, w - 1, h, w)
		var old_y := LiqG2p.sample(s.v_old, px - LiqG2p.HALF, py, w - 1, h, w)
		if LiqG2p.field_at_rest(pic_x, old_x, pic_y, old_y):
			old_x = pic_x
			old_y = pic_y
		var vx := _blend(s.particle(i, LiquidConstants.W_VEL_X), pic_x, old_x)
		var vy := _blend(s.particle(i, LiquidConstants.W_VEL_Y), pic_y, old_y)
		var at := tracked.find(i)
		if at >= 0:
			tracked_vy[at] = vy
		if absi(vx) < rest_speed_q and absi(vy) < rest_speed_q:
			vx = 0
			vy = 0
		s.set_particle(i, LiquidConstants.W_VEL_X, clampi(vx, -CAP, CAP))
		s.set_particle(i, LiquidConstants.W_VEL_Y, clampi(vy, -CAP, CAP))


static func _blend(vel: int, pic: int, old: int) -> int:
	## The stage's blend: vel + (pic - old) * FLIP_NUM / FLIP_DEN + (pic -
	## vel) * PIC_NUM / FLIP_DEN, each quotient by orientation.
	return (vel + LiquidMath.div_oriented_i64((pic - old) * LiquidConstants.FLIP_NUM, LiquidConstants.FLIP_DEN)
		+ LiquidMath.div_oriented_i64((pic - vel) * LiqG2p.PIC_NUM, LiquidConstants.FLIP_DEN))
