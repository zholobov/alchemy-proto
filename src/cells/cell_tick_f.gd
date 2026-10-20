class_name CellTickF
extends RefCounted
## Runs one cell-world tick in spec 10.2 order. Synchronous in plan 1. Plan 4
## calls run_tick from a worker thread unchanged, which is why nothing in here
## touches the scene tree: messages and timings are collected, not logged.

## The arrays every pass reads and writes.
var world: CellWorldF
## Per-substance properties, indexed by substance id.
var props: CellProps
## Static mask and the cell lists the heat and gas passes take.
var vessel: Vessel
## Chunk activity flags; begin_tick() runs before the passes each tick.
var sleep: ChunkSleep
var heat := HeatPassF.new()
var powder := PowderPassF.new()
var gas := GasPassF.new()
## Ticks run so far, and the index of the next one.
var tick_index := 0
## With tick_index, the seed of the powder RNG each tick (spec 6.7).
var run_seed := 42
## Milliseconds per pass from the last tick: sleep, heat, powder, gas, total.
var timings_ms: Dictionary = {}
## Warnings produced by the last tick, for the game log.
var messages := PackedStringArray()


func _init(p_world: CellWorldF, p_props: CellProps, p_vessel: Vessel) -> void:
	## Binds the world, props and vessel; the sleep tracker starts awake.
	world = p_world
	props = p_props
	vessel = p_vessel
	sleep = ChunkSleep.new(world.width, world.height)


func run_tick() -> void:
	## One tick: the world's begin, the powder RNG seeded from the run seed and
	## the tick index, sleep flags, heat, powder, gas; then the timings and the
	## messages of the tick. The powder pass holds the only RNG, so the same
	## seed and inputs give the same arrays.
	var dt := CellWorldF.TICK_DT
	messages.clear()
	world.begin_tick()
	powder.rng.seed = hash([run_seed, tick_index])
	var t0 := Time.get_ticks_usec()
	sleep.begin_tick()
	var t1 := Time.get_ticks_usec()
	heat.run(world, props, vessel.burner_cells, vessel.boundary_cells, sleep, dt)
	var t2 := Time.get_ticks_usec()
	powder.run(world, props, sleep, dt)
	var t3 := Time.get_ticks_usec()
	gas.run(world, props, vessel.sky_cells, sleep, dt)
	var t4 := Time.get_ticks_usec()
	timings_ms = {
		"sleep": (t1 - t0) / 1000.0,
		"heat": (t2 - t1) / 1000.0,
		"powder": (t3 - t2) / 1000.0,
		"gas": (t4 - t3) / 1000.0,
		"total": (t4 - t0) / 1000.0,
	}
	if world.overflow_count > 0:
		messages.append("tick %d: %d portion overflows" % [tick_index, world.overflow_count])
	if not world.spawn_requests.is_empty():
		messages.append("tick %d: %d spawn requests and no solver to take them" % [tick_index, world.spawn_requests.size()])
	tick_index += 1
