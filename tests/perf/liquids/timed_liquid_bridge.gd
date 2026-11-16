class_name TimedLiquidBridge
extends LiquidBridge
## The bridge with a clock around its two calls (liquids design 2026-11-02,
## G6 and T7; plan Task 22a): the instrument of
## tests/perf/liquids/gpu_probe.gd beside TimedGpuSolver, not a test and
## not a bridge of its own. take_readback, build and apply are the base
## class's, unchanged (super, the apply with the tick's sleeper as the
## tick hands it, plan Task 22b); each keeps the microseconds it took on the
## main thread, the solver's calls inside it included: "build" is the
## tick's readback and build (design 3 steps 1 and 2: the solver's
## readback, with whatever wait it takes, then the world's side; the two
## calls' spans added, as the one call's was until the tick took the
## readback first, ruling R140), "apply" the tick's apply (step 4: the
## SET_ENERGY edits formed, the mask, the solver's apply). The two halves
## of "build" are kept apart as well (plan Task 22b: the figures give the
## readback, the build and the apply apart): "bridge_readback" is
## take_readback alone (the solver's call with whatever it waits for and
## reads) and "bridge_build" LiquidBridge.build alone, the world's side.
## A tick that does not run keeps no span. The probe puts one in a
## CellTick's place of its bridge before the first tick, when both hold
## nothing. Display code: the probe divides the integers for printing.

## The microseconds of every build and every apply since the last take.
var build_us := PackedInt64Array()
var apply_us := PackedInt64Array()
## The two halves of every build_us entry: the readback taken and the
## build made on it.
var readback_us := PackedInt64Array()
var build_alone_us := PackedInt64Array()
## The microseconds of the readback taken that no build has added yet.
var _take_us := 0


func _init(p_world: CellWorld, p_props: CellProps) -> void:
	super(p_world, p_props)


func take_readback(solver: LiquidSolver) -> String:
	var entered := Time.get_ticks_usec()
	var why := super(solver)
	_take_us = Time.get_ticks_usec() - entered
	return why


func build(sleep: ChunkSleep, messages: PackedStringArray) -> void:
	var entered := Time.get_ticks_usec()
	super(sleep, messages)
	var built := Time.get_ticks_usec() - entered
	build_us.append(_take_us + built)
	readback_us.append(_take_us)
	build_alone_us.append(built)
	_take_us = 0


func apply(solver: LiquidSolver, tick_index: int, spigot: Dictionary, sleep: ChunkSleep = null) -> void:
	var entered := Time.get_ticks_usec()
	super(solver, tick_index, spigot, sleep)
	apply_us.append(Time.get_ticks_usec() - entered)


func take() -> Dictionary[String, PackedInt64Array]:
	## The spans kept so far, {"build", "apply", "bridge_readback",
	## "bridge_build"}, which are then forgotten.
	var taken: Dictionary[String, PackedInt64Array] = {"build": build_us, "apply": apply_us, "bridge_readback": readback_us,
		"bridge_build": build_alone_us}
	build_us = PackedInt64Array()
	apply_us = PackedInt64Array()
	readback_us = PackedInt64Array()
	build_alone_us = PackedInt64Array()
	return taken
