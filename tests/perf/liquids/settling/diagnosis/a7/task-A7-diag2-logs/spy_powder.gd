extends PowderPass
## Diagnosis 2 (scratch): the powder pass, with the watched cells' ash
## and water printed before and after it.

var watch: Callable


func run(world: CellWorld, props: CellProps, sleep: ChunkSleep, tick_index: int) -> void:
	var before: String = watch.call(world)
	super.run(world, props, sleep, tick_index)
	var after: String = watch.call(world)
	if before != after:
		print("  POWDER PASS tick %d changed: before %s | after %s" % [tick_index, before, after])
