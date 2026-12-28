class_name TestLiquidLayerPacer
extends RefCounted
## Unit tests of the sandbox's liquid layer a physics frame (plan Task
## 23b, C3 and C4): LiquidLayerPacer.frame's order over a solver double
## (StubLiquidSolver, its layer pair counted by name): the layer the last
## frame prepared read and drawn first, before a tick frame's boundary and
## before the frame's substeps; the substeps; then the layer of the state
## they left prepared. A prepare that prepared nothing (a solver at rest)
## is followed by no read; a frame whose substeps were not asked prepares
## nothing; and the readback's layer is the picture's fallback while no
## layer of the device's is drawn.

const H := preload("res://tests/unit/cell_test_helpers.gd")


static func run_tests() -> Array:
	return [
		_test_pacer_order(),
		_test_pacer_fallback(),
	]


static func _bytes(first: int) -> PackedByteArray:
	## Eight bytes, a 2x1 layer, the first one `first`: a laid layer told
	## apart from another by it.
	var b := PackedByteArray([first, 2, 3, 4, 5, 6, 7, 8])
	return b


static func _frame(pacer: LiquidLayerPacer, stub: StubLiquidSolver, tick_frame: bool, drawn: Array, asked: bool = true) -> PackedStringArray:
	## One frame of the sandbox's order over the stub, the stub's calls of
	## that frame handed back: the boundary is the stub's set_obstacles (a
	## call a tick's boundary makes of a solver), the substeps one call of two,
	## asked when `asked`, and a drawn layer's first byte appended to
	## `drawn`.
	var from := stub.calls.size()
	var boundary := (func() -> void: stub.set_obstacles(PackedInt32Array())) if tick_frame else Callable()
	var substeps := func() -> bool:
		if asked:
			stub.run_substeps(0, 2)
		return asked
	var draw := func(bytes: PackedByteArray) -> void: drawn.append(bytes[0])
	pacer.frame(stub, boundary, substeps, draw)
	return stub.calls.slice(from)


static func _test_pacer_order() -> Dictionary:
	## Seven frames over a stub whose laid layer changes every frame (its
	## first byte 11, 12, ...): frame 1, [run_substeps, prepare_layer],
	## nothing drawn; frame 2, [layer_bytes, run_substeps, prepare_layer],
	## 11 drawn (the layer prepared a frame before, not the one laid now);
	## frame 3 a tick frame, [layer_bytes, set_obstacles, run_substeps,
	## prepare_layer], 12 drawn: the read before the boundary, the boundary
	## before the substeps; then the stub's layer stands (a solver at
	## rest): frame 4 reads the layer frame 3 prepared, 13, and frame 5
	## reads nothing, [run_substeps, prepare_layer], nothing drawn; frame 6
	## a tick frame at rest, [set_obstacles, run_substeps, prepare_layer]; frame
	## 7 asks no substeps (the sandbox's tick 0, a solver stopped): the
	## layer moves again but nothing is prepared, [] after its read of
	## nothing. Break: prepare before the substeps, read in the same frame
	## as the prepare, read after a prepare that answered false, or
	## prepare in a frame whose substeps were not asked.
	var pacer := LiquidLayerPacer.new()
	var stub := StubLiquidSolver.new()
	var drawn: Array = []
	var got: Array = []
	for n in range(3):
		stub.layer = _bytes(11 + n)
		got.append(_frame(pacer, stub, n == 2, drawn))
	stub.layer_stands = true
	stub.layer = _bytes(14)
	got.append(_frame(pacer, stub, false, drawn))
	got.append(_frame(pacer, stub, false, drawn))
	got.append(_frame(pacer, stub, true, drawn))
	stub.layer_stands = false
	stub.layer = _bytes(15)
	got.append(_frame(pacer, stub, false, drawn, false))
	var want: Array = [
		PackedStringArray(["run_substeps", "prepare_layer"]),
		PackedStringArray(["layer_bytes", "run_substeps", "prepare_layer"]),
		PackedStringArray(["layer_bytes", "set_obstacles", "run_substeps", "prepare_layer"]),
		PackedStringArray(["layer_bytes", "run_substeps", "prepare_layer"]),
		PackedStringArray(["run_substeps", "prepare_layer"]),
		PackedStringArray(["set_obstacles", "run_substeps", "prepare_layer"]),
		PackedStringArray([]),
	]
	var ok := got == want and drawn == [11, 12, 13]
	var msg := "expected the stub's calls a frame %s and the layers drawn [11, 12, 13]; got %s and %s" % [str(want), str(got), str(drawn)]
	return H.result("layer_pacer_order", ok, msg)


static func _test_pacer_fallback() -> Dictionary:
	## Whether the tick frame draws the readback's layer instead
	## (needs_readback_layer): with no solver, yes; over a stub that can be
	## used, yes until a layer of its own is drawn, then no; yes again once
	## the stub says it cannot be used (lost), whatever was drawn; and yes
	## after a read that handed an empty layer (a solver that prepared one
	## and then could hand none). A frame with no solver asks nothing and
	## draws nothing. Break: fall back only when there is no solver, or
	## keep a device's layer as drawn behind an empty read.
	var pacer := LiquidLayerPacer.new()
	var drawn: Array = []
	var none_asked := func() -> bool: return true
	pacer.frame(null, Callable(), none_asked, func(bytes: PackedByteArray) -> void: drawn.append(bytes[0]))
	var with_none := pacer.needs_readback_layer(null)
	var stub := StubLiquidSolver.new()
	stub.layer = _bytes(21)
	var before := pacer.needs_readback_layer(stub)
	_frame(pacer, stub, false, drawn)
	var prepared_only := pacer.needs_readback_layer(stub)
	_frame(pacer, stub, false, drawn)
	var after_draw := pacer.needs_readback_layer(stub)
	stub.why = StubLiquidSolver.LOST_OPENING + "the read failed"
	var when_lost := pacer.needs_readback_layer(stub)
	stub.why = ""
	stub.layer = PackedByteArray()
	_frame(pacer, stub, false, drawn)
	_frame(pacer, stub, false, drawn)
	var after_empty := pacer.needs_readback_layer(stub)
	var got := [with_none, before, prepared_only, after_draw, when_lost, after_empty]
	var ok := got == [true, true, true, false, true, true] and drawn == [21, 21]
	var msg := "expected [no solver, before a draw, prepared not drawn, drawn, lost, an empty read] = [true, true, true, false, true, true] and the layers drawn [21, 21]; got %s and %s" % [
		str(got), str(drawn)]
	return H.result("layer_pacer_fallback", ok, msg)
