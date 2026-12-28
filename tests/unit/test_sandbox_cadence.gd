class_name TestSandboxCadence
extends RefCounted
## Unit tests of the cells sandbox's frame cadence (SandboxCadence; liquids
## design 3, timing; plan Task 24, fix round 1, ruling R469): the mapping
## from a physics frame to the tick's boundary and to the frame's
## substeps, run over a real LiquidLayerPacer and a solver double
## (StubLiquidSolver). The order of the pacer's steps within a frame is
## layer_pacer_order's (test_liquid_layer_pacer.gd), not restated here.

const H := preload("res://tests/unit/cell_test_helpers.gd")


static func run_tests() -> Array:
	return [
		_test_frame_cadence(),
	]


static func _test_frame_cadence() -> Dictionary:
	## Liquids design 3, timing: "the cell tick every sixth physics frame.
	## Each physics frame dispatches two solver substeps; a tick holds
	## SUBSTEPS_PER_TICK = 12 substeps", and the physics frames a tick are
	## fixed. Thirteen frames of SandboxCadence.step over a real pacer and
	## the stub, then reset() and one frame more. The boundary records
	## "b<frame>" (and makes the stub's set_obstacles, a boundary's call),
	## the substeps record "s<frame>:<first>,<count>" (and make the stub's
	## run_substeps(first, count)), each into one ordered list.
	##
	## By hand: 12 / 6 = 2 substeps a frame; frame f has phase f mod 6 and
	## runs the substeps from 2 * (f mod 6), two of them; a frame of phase
	## 0 is a boundary. So frames 0 to 12 give, in order:
	##   b0, s0:0,2, s1:2,2, s2:4,2, s3:6,2, s4:8,2, s5:10,2,
	##   b6, s6:0,2, s7:2,2, s8:4,2, s9:6,2, s10:8,2, s11:10,2,
	##   b12, s12:0,2
	## (the boundary at frames 0, 6 and 12 alone, before that frame's
	## substeps; thirteen substeps calls, one a frame; the tick's twelve
	## substeps 0 to 11 once each and in order in frames 0 to 5 and again
	## in 6 to 11). After reset() the next frame (labelled 13) is a
	## boundary with the substeps from 0: b13, s13:0,2. The stub sees
	## fourteen run_substeps and four set_obstacles. The lists are written
	## out here, not computed from the constants under test. Break: the
	## substeps bound to 0 for every frame, the boundary on every frame or
	## on none, a cadence of four or five frames, a counter that reset()
	## does not clear.
	var cadence := SandboxCadence.new()
	var pacer := LiquidLayerPacer.new()
	var stub := StubLiquidSolver.new()
	var got: Array[String] = []
	var at: Array[int] = [0]
	var run_tick := func() -> void:
		stub.set_obstacles(PackedInt32Array())
		got.append("b%d" % at[0])
	var run_substeps := func(first: int, count: int) -> bool:
		stub.run_substeps(first, count)
		got.append("s%d:%d,%d" % [at[0], first, count])
		return true
	var draw := func(_bytes: PackedByteArray) -> void: pass
	for f in range(13):
		at[0] = f
		cadence.step(pacer, stub, run_tick, run_substeps, draw, null)
	cadence.reset()
	at[0] = 13
	cadence.step(pacer, stub, run_tick, run_substeps, draw, null)
	var want: Array[String] = [
		"b0", "s0:0,2", "s1:2,2", "s2:4,2", "s3:6,2", "s4:8,2", "s5:10,2",
		"b6", "s6:0,2", "s7:2,2", "s8:4,2", "s9:6,2", "s10:8,2", "s11:10,2",
		"b12", "s12:0,2",
		"b13", "s13:0,2",
	]
	var stub_counts: Array[int] = [stub.calls.count("run_substeps"), stub.calls.count("set_obstacles")]
	var ok := got == want and stub_counts == [14, 4]
	var msg := "expected the frames' calls %s and the stub's [run_substeps, set_obstacles] = [14, 4]; got %s and %s" % [
		str(want), str(got), str(stub_counts)]
	return H.result("liquid_frame_cadence", ok, msg)
