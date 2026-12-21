extends HandoffPass
## Diagnosis 2 (scratch): the handoff pass, with the watched cells' ash
## and water printed before and after it.

var watch: Callable


func run(world: CellWorld, props: CellProps, bridge: LiquidBridge, sleep: ChunkSleep) -> void:
	var before: String = watch.call(world)
	super.run(world, props, bridge, sleep)
	var after: String = watch.call(world)
	if before != after:
		print("  HANDOFF PASS changed: before %s | after %s" % [before, after])
