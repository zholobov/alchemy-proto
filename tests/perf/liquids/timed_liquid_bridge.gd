class_name TimedLiquidBridge
extends LiquidBridge
## The bridge with a clock around its two calls (liquids design 2026-11-02,
## G6 and T7; plan Task 22a): the instrument of
## tests/perf/liquids/gpu_probe.gd beside TimedGpuSolver, not a test and
## not a bridge of its own. build and apply are the base class's,
## unchanged (super); each keeps the microseconds it took on the main
## thread, the solver's calls inside it included: "build" is the tick's
## readback and build (design 3 steps 1 and 2: the solver's readback, with
## whatever wait it takes, then the world's side), "apply" the tick's
## apply (step 4: the SET_ENERGY edits formed, the mask, the solver's
## apply). The probe puts one in a CellTick's place of its bridge before
## the first tick, when both hold nothing. Display code: the probe divides
## the integers for printing.

## The microseconds of every build and every apply since the last take.
var build_us := PackedInt64Array()
var apply_us := PackedInt64Array()


func _init(p_world: CellWorld, p_props: CellProps) -> void:
	super(p_world, p_props)


func build(solver: LiquidSolver, sleep: ChunkSleep, messages: PackedStringArray) -> void:
	var entered := Time.get_ticks_usec()
	super(solver, sleep, messages)
	build_us.append(Time.get_ticks_usec() - entered)


func apply(solver: LiquidSolver, tick_index: int, spigot: Dictionary) -> void:
	var entered := Time.get_ticks_usec()
	super(solver, tick_index, spigot)
	apply_us.append(Time.get_ticks_usec() - entered)


func take() -> Dictionary[String, PackedInt64Array]:
	## The spans kept so far, {"build", "apply"}, which are then forgotten.
	var taken: Dictionary[String, PackedInt64Array] = {"build": build_us, "apply": apply_us}
	build_us = PackedInt64Array()
	apply_us = PackedInt64Array()
	return taken
