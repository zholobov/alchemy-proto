class_name SandboxCadence
extends RefCounted
## The cells sandbox's frame cadence (liquids design 3, timing): the cell
## tick every sixth physics frame, two solver substeps a physics frame,
## twelve a tick. It owns the sandbox's frame counter and the whole
## mapping from a physics frame to what the frame does: frame f has the
## phase f mod TICK_FRAMES; a frame of phase 0 is a tick's boundary (the
## first frame included); and the frame runs SUBSTEPS_PER_FRAME substeps
## from phase * SUBSTEPS_PER_FRAME, so the six frames of a tick run the
## substeps [0, 1], [2, 3], ..., [10, 11], each of the twelve once and in
## order. The physics frames a tick are fixed, so a dropped frame changes
## nothing. A class of its own, apart from CellsSandbox (which reads the
## SubstanceRegistry autoload and cannot load in a script run), so that a
## unit test runs it (plan Task 24, fix round 1; ruling R469). Integers
## alone.

## Physics frames per cell tick: 60 Hz over 10 Hz.
const TICK_FRAMES := 6
## Substeps a physics frame: SUBSTEPS_PER_TICK over TICK_FRAMES.
const SUBSTEPS_PER_FRAME := LiquidConstants.SUBSTEPS_PER_TICK / TICK_FRAMES

## The physics frames run since the last reset.
var _frame := 0


func reset() -> void:
	## A new world: the next frame is a tick's boundary.
	_frame = 0


func step(pacer: LiquidLayerPacer, solver: LiquidSolver, run_tick: Callable, run_substeps: Callable, draw: Callable,
		perf: PerfMonitor) -> void:
	## One physics frame: its phase taken from the counter and the counter
	## stepped, then the pacer's frame (LiquidLayerPacer.frame) with
	## run_tick as the boundary on a frame of phase 0 and no boundary (an
	## empty Callable) on any other, and run_substeps bound to the frame's
	## first substep and count, called by the pacer as
	## run_substeps(first, count) and answering whether it asked them of
	## the solver.
	var phase := _frame % TICK_FRAMES
	_frame += 1
	var boundary := run_tick if phase == 0 else Callable()
	pacer.frame(solver, boundary, run_substeps.bind(phase * SUBSTEPS_PER_FRAME, SUBSTEPS_PER_FRAME), draw, perf)
