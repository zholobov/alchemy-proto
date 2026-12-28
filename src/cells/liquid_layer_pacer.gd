class_name LiquidLayerPacer
extends RefCounted
## The sandbox's liquid layer a physics frame (liquids design 7.6; plan
## Task 23b): the order in which a frame asks the solver for its layer, so
## that the layer is drawn at the frame's rate and no frame waits for the
## device. A frame (frame): first the layer the frame before prepared,
## read (LiquidSolver.layer_bytes) and handed to `draw`; then a tick
## frame's boundary; then the frame's substeps; then, when the substeps
## were asked of the solver, the layer of the state they left prepared
## (LiquidSolver.prepare_layer), which the GPU solver records behind them
## in the same submit and the next frame reads, when the device has had a
## frame to make it: what is drawn is the liquid of one frame ago. A
## prepare that prepared nothing (false: a solver at rest, which knows on
## the CPU that nothing ran, or one that cannot be used) is followed by no
## read: the layer drawn last stands. needs_readback_layer says when the
## tick frame draws the bridge's readback's layer instead, as Task 23a's
## sandbox did once a tick: with no solver, before a layer of the
## solver's own was drawn, after a read that handed none, and once the
## solver cannot be used. With a PerfMonitor, the read and the prepare
## are timed as "layer read" and "layer prepare".

## Whether the last prepare prepared a layer that no read has taken.
var _due := false
## Whether the layer drawn last is the solver's own (a read handed one).
var _drawn := false


func frame(solver: LiquidSolver, boundary: Callable, substeps: Callable, draw: Callable, perf: PerfMonitor = null) -> void:
	## One physics frame in the order of the header: `draw` takes the
	## bytes of a layer read, `boundary` (invalid on a frame that is no
	## tick frame) runs the tick's boundary, and `substeps` runs the
	## frame's substeps and answers whether it asked them of the solver.
	## Nothing is asked of a null solver.
	if solver != null and _due:
		_due = false
		if perf != null:
			perf.begin_timing("layer read")
		var bytes := solver.layer_bytes()
		if perf != null:
			perf.end_timing("layer read")
		_drawn = not bytes.is_empty()
		if _drawn:
			draw.call(bytes)
	if boundary.is_valid():
		boundary.call()
	var asked: bool = substeps.call()
	if solver == null or not asked:
		return
	if perf != null:
		perf.begin_timing("layer prepare")
	_due = solver.prepare_layer()
	if perf != null:
		perf.end_timing("layer prepare")


func needs_readback_layer(solver: LiquidSolver) -> bool:
	## Whether the tick frame draws the readback's layer (the header): no
	## solver, no layer of its own drawn yet or since a read that handed
	## none, or a solver that cannot be used (its unusable(), which reads
	## nothing).
	return solver == null or not _drawn or solver.unusable() != ""
