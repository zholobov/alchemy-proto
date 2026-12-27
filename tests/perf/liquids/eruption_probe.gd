extends SceneTree
## Headless probe of the eruption (liquids design 2026-11-02, 6.1 stages
## 3, 3b, 3c, 8 and 9, and 6.6; rulings R22 to R24, R133 and R136; plan
## Task 22a's fix round 1): the smallest scene on the twin in which a gas
## becomes the medium of a FLUID cell and one substep throws the liquid
## around it at the speed cap. It was first seen at 96x72, at tick 87 of
## the scaled laid layer (tests/perf/liquids/REPORT.md, "The eruption of
## the scaled laid layer"); this is the reproduction the review of Task
## 22a built and its controller homed here, for the settling design
## (2026-11-23), whose amendment 1 cured it by S19 (2026-12-14, 5.1: in a
## cell that holds liquid the medium is the liquid), so that the settling
## probe's gate H7 holds on the scene's two rows
## (tests/perf/liquids/REPORT.md, fact 44's entry and its update of
## 2026-12-20). No law and no line of src/ is changed by it; it is no
## unit test and in no runner.
## Usage (under two seconds, no window):
##   godot --path . --headless --script tests/perf/liquids/eruption_probe.gd
##
## The scene. A vessel of 5 by 6 cells, walls in columns 0 and 4 and in
## row 5, the floor, the top open. Six cells of one liquid, rows 3 and 4
## of the three open columns, laid full (eight particles of an eighth a
## cell) and run for REST_TICKS ticks, which the twin sleeps through
## after three substeps: the pressure is then the pool's own hydrostatic
## field, found by the solver and not set by hand. In the floor row's
## middle cell, (2, 4), six of the eight particles are then taken out
## (amount 0, as a consumed particle: R10) and one gas particle of air is
## put in at the cell's centre; then one substep, by the twin's own
## run_substeps with the skip off. Four rows: water and mercury, each
## with a quarter of a cell of air (a tie, which the lower id wins: air is
## id 1) and, before it, with an eighth. The row with the eighth is a
## control of the swap and not of the ranking alone: the liquid's quarter
## is the larger sum there, and the cell's fill, three eighths, is under
## FLUID_FILL_Q, so stage 3 types the cell AIR where the quarter's half
## cell is FLUID. Two things differ between such a row and its case, the
## ranking and the cell's type. A row prints the cell's type and fill, its
## dominant substance, rho and inv_rho as that substep's stages 3 to 3c
## left them, the largest speed of a live particle on an axis after the
## substep and the particles at the cap, VEL_CAP_Q, on an axis.
##
## What it shows (integers; any change of them is a change of a law).
## Under the laws in force (the settling design's stage 14b and its
## amendment 1, 2026-12-14; printed twice alike in the settling plan's
## amendment Task A7) the eruption is cured: S19 (amendment 1, 5.1)
## names a cell that holds any liquid led by its liquid, so the quarter
## of air no longer leads the cell. The pool sleeps through 477 of its
## 480 substeps of rest. With the eighth of air the cell is typed AIR
## (fill 393_216), led by its liquid (water, id 4: rho 699_469, inv_rho
## 98_245; mercury, id 8: rho 9_437_602, inv_rho 7281), and the largest
## speed is 2649 in the water and 2705 in the mercury. With the quarter
## the cell is FLUID (fill 524_288) and led by its liquid all the same
## (water: rho 524_916, inv_rho 130_915; mercury: rho 7_078_516, inv_rho
## 9708), and the largest speed is 3272 in the water and 3275 in the
## mercury: no particle of the 43 live stands at the cap.
## Before S19 (the rows this header recorded until then, under the laws
## of the liquids plan's Task 22a): with the eighth of air nothing
## happened, 3180 quanta at the most in the water, 3246 in the mercury;
## with the quarter the cell's dominant substance was air, its rho air's
## 1258 and its inv_rho 54_625_975, and the largest speed was 264_397 in
## the water and the cap, 655_360, in the mercury, where 17 of the 43
## live particles stood at the cap. The eighth's rows moved too (3180 to
## 2649, 3246 to 2705) with the laws stacked on them since (the settle
## stage and the amendment's), not with S19, which leaves an AIR cell's
## leader the liquid it already was.
##
## What follows, the chain and its controls, is history: what the laws
## before S19 did, kept as the diagnosis that S19 answers.
## The chain, each link a law in force before S19 (R23's ranking is the
## link S19 amends):
##   1. Stage 3 ranks the cell's substances by amount, the lower id on a
##      tie (R23), over sums to which stage 2 adds every particle's
##      amount whatever its kind: a bubble's amount competes with the
##      liquids', and air, the lowest id, wins every tie.
##   2. Stage 3b loads a particle that rests in its medium at the
##      medium's density (R24, by R22's support rule). With a gas as the
##      medium every liquid of the cell is heavier than its medium, so
##      the rule asks LiqBuoyancy.carried_below, which holds over an
##      obstacle, off the grid, and over a full cell whose majority is
##      not lighter: the cell's liquid then weighs as the gas.
##   3. Stage 3c: rho is the gas's and inv_rho 2^36 / rho, 834 times
##      water's 65_536 and 11_000 times mercury's 4854.
##   4. Stages 8 and 9 weigh a face between two FLUID cells by the mean
##      of their inv_rho, 27.3 million here. In the solve the cell takes
##      its ring's weighted mean and each ring cell, bound to it by that
##      weight, takes the cell's old value: a two-cycle that the forty
##      sweeps hand back nearly as they found it. Whatever pressure
##      difference stood between the cell and its ring still stands when
##      stage 9 multiplies it by 27.3 million / 65_536 = 417.
## Stage 7's pull on an under-full cell (R26) has no part in it, and
## neither a full cell below nor a second liquid is needed: one liquid on
## the floor does it.
##
## The controls and the counterfactuals behind those sentences are the
## review's (eruption_smallest.gd and its log, kept with the plan's
## ledger, not in the tree: the twin's stage list run by hand with one
## word replaced between two stages, a diagnosis and not a proposal).
## Water on the floor, a quarter of water and a quarter of air: the
## cell's faces after stage 9 are -434_788, 434_788 and -441_526; with
## stage 7's pull taken out of the cell's divergence they are -434_788,
## 434_788 and -441_943 (the pull is not it); with the cell's mass
## summed at each particle's own density (R24's medium density not
## used), or with the medium named by the liquids alone (R23's ranking
## without the gas), they are 4282, -4282 and 7754 (either law alone
## removes it). The control that changes the ranking alone is the review's
## too, three eighths of water beside the quarter of air: the cell FLUID
## as in the case (fill 655_360) and water its dominant substance, the
## faces 3269, -3269 and 5714 and the largest speed 4951; and a quarter of
## water with no bubble, typed AIR, gives the eighth's 3180. The pressure
## of [the cell, left, right, above] before and after the forty sweeps:
## [6545, 6545, 6545, 3270] and [6181, 5139, 5139, 5115]; in the mercury
## [88_451, 88_451, 88_451, 44_223] and [88_068, 73_394, 73_394, 73_369],
## the faces -6_116_125, 6_116_125 and -6_123_269. The trace's own cell (a
## quarter of air, a quarter of water and an eighth of mercury over a full
## mercury cell): dominant air, rho 1257, the faces 295_239, -295_239,
## 286_405 and -294_973, the largest speed 179_796. What was not found is
## a way to it by the tick's own path with one liquid: under a rising
## bubble the cell it has just left is not full and carries nothing.

## The scene is built by EruptionScene (tests/perf/liquids/eruption_scene.gd),
## which the settling probe's set `eruption` shares (settling plan Task
## 12); this file prints its rows, and its output is what it was.

const L := preload("res://tests/unit/liquid_test_helpers.gd")
const H := preload("res://tests/unit/cell_test_helpers.gd")

## A cell's type as stage 3 writes it (LiquidConstants.TYPE_AIR,
## TYPE_FLUID, TYPE_WALL), by name.
const TYPE_NAMES: PackedStringArray = ["AIR", "FLUID", "WALL"]


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh (CLAUDE.md, Key Commands): under a debugger (-d) a script error with no terminal aborts the engine.")
		quit(2)
		return
	var pr := L.props()
	print("=== liquids eruption probe: eruption_probe ===")
	print("density_q: air %d, water %d, mercury %d; VEL_CAP_Q %d; JACOBI_ITERATIONS %d" % [pr.density_q[H.AIR], pr.density_q[H.WATER],
		pr.density_q[H.MERCURY], EruptionScene.CAP, LiquidConstants.JACOBI_ITERATIONS])
	_row("water", H.WATER, 1)
	_row("water", H.WATER, 2)
	_row("mercury", H.MERCURY, 1)
	_row("mercury", H.MERCURY, 2)
	print("=== done ===")
	quit(0)


func _row(liquid_name: String, liquid: int, air_eighths: int) -> void:
	## One row (EruptionScene.row) and its line, with the cell's type and
	## fill as that substep's stage 3 wrote them.
	var r := EruptionScene.row(liquid, air_eighths)
	print("%s on the floor (the pool slept through %d of its %d substeps of rest), %d quanta of it and %d of air in (2, 4): the cell's type %s (fill %d, FLUID from %d), dominant %d, rho %d, inv_rho %d; after one substep the largest speed %d (the cap is %d), particles at the cap %d of %d" % [
		liquid_name, r["slept"], r["rest_substeps"], r["kept_q"], r["air_q"], TYPE_NAMES[r["type"]], r["fill"],
		LiquidConstants.FLUID_FILL_Q, r["dominant"], r["rho"], r["inv_rho"], r["fastest"], EruptionScene.CAP, r["capped"], r["alive"]])
