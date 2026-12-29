class_name TimedGasPass
extends GasPass
## The gas pass with a clock around the steps of its run (liquids design
## 2026-11-02, G6 and section 10 item 6; plan Task 22b: where a tick's
## time is with liquid present): the instrument of
## tests/perf/liquids/bridge_probe.gd and idle_probe.gd, not a test and
## not a pass of its own. run is GasPass.run statement for statement,
## with the microsecond clock read between its steps; every step is the
## base class's method, unchanged, and beside the clock the run reads
## two things only, the chunks the snapshot is about to refresh and
## whether it changed a kind (a walk of the chunks' flags and a copy of
## the kinds, a few microseconds), so that the tick's own figure for the
## pass stays the pass's. The probes hold the copy to the original: a
## scene run with the timed passes ends at the state hash of the same
## scene run with the passes themselves. Display code: the probes divide
## the integers for printing.
##
## The steps, in microseconds a run: "snapshot" (_snapshot: every cell of
## an active or changed chunk refreshed, the active cells listed, the
## bodies rebuilt when a kind changed), "links" (_links), "advection"
## (GasAdvection.run), "diffusion" (_diffusion), "trap" (_trap_closed),
## "refresh" (the two refresh_touched of the run, added), "pooling"
## (GasPooling.run), "sky" (_reset_sky) and "sort". The counts a run:
## "active_cells", the cells the snapshot listed for the sweeps;
## "refreshed", the cells it refreshed (those of the active and of the
## changed chunks); "rebuilt", 1 when a refresh of it changed a cell's
## kind, so that it rebuilt the bodies; and, taken by count() behind a
## run, outside every clock, "closed", the listed cells of kind closed
## as the run left them, each of which the trap reads.

## The spans and counts of every run since the last take, by name.
var spans: Dictionary[String, PackedInt64Array] = {}
## Whether the last run made its sweeps (a run with no chunk active
## returns before them and lists nothing).
var _swept := false


func take() -> Dictionary[String, PackedInt64Array]:
	## The spans kept so far, which are then forgotten.
	var taken := spans
	spans = {}
	return taken


func _note(span: String, value: int) -> void:
	var held: PackedInt64Array = spans.get(span, PackedInt64Array())
	held.append(value)
	spans[span] = held


func _refreshed(world: CellWorld, sleep: ChunkSleep) -> int:
	## The cells the snapshot is about to refresh: those of the chunks
	## that are active or changed.
	var cells := 0
	for c in range(sleep.chunk_count):
		if sleep.active[c] == 0 and sleep.changed[c] == 0:
			continue
		var x0 := (c % sleep.chunks_x) * CellWorld.CHUNK
		var y0 := (c / sleep.chunks_x) * CellWorld.CHUNK
		cells += (mini(x0 + CellWorld.CHUNK, world.width) - x0) * (mini(y0 + CellWorld.CHUNK, world.height) - y0)
	return cells


func run(world: CellWorld, props: CellProps, sky_cells: PackedInt32Array, sleep: ChunkSleep) -> void:
	ledger.clear()
	same_sole_pairs = 0
	link_calls = 0
	diffusion_calls = 0
	if world != _world:
		field = GasField.new(world)
		advection = GasAdvection.new()
		pooling = GasPooling.new()
		field.refresh_all(world, props)
		_world = world
	if _active_cells.size() < world.cell_count:
		_active_cells.resize(world.cell_count)
	if _tab_sub.size() < 2 * CellWorld.SLOTS:
		_tab_sub.resize(2 * CellWorld.SLOTS)
		_tab_amt.resize(2 * CellWorld.SLOTS)
		_tab_solv.resize(2 * CellWorld.SLOTS)
		_union.resize(2 * CellWorld.SLOTS)
	if sleep.active_count() == 0:
		for span: String in ["snapshot", "links", "advection", "diffusion", "trap", "refresh", "pooling", "sky", "sort", "active_cells",
				"refreshed", "rebuilt"]:
			_note(span, 0)
		_swept = false
		return
	_swept = true
	var refreshed := _refreshed(world, sleep)
	var kinds := field.kind.duplicate()
	var t0 := Time.get_ticks_usec()
	_snapshot(world, props, sleep)
	var t1 := Time.get_ticks_usec()
	var rebuilt := 0 if field.kind == kinds else 1
	var t2 := Time.get_ticks_usec()
	_links(world, props, sleep)
	var t3 := Time.get_ticks_usec()
	advection.pass_by_dead = pass_by_dead
	advection.run(world, props, field, sleep)
	var t4 := Time.get_ticks_usec()
	_diffusion(world, props, sleep)
	var t5 := Time.get_ticks_usec()
	var t6 := t5
	_trap_closed(world, props, sleep)
	var t7 := Time.get_ticks_usec()
	field.refresh_touched(world, props)
	var t8 := Time.get_ticks_usec()
	pooling.run(world, props, field, sleep, ledger)
	var t9 := Time.get_ticks_usec()
	_reset_sky(world, props, sky_cells, sleep)
	var t10 := Time.get_ticks_usec()
	field.refresh_touched(world, props)
	var t11 := Time.get_ticks_usec()
	world.sort_spawn_requests()
	var t12 := Time.get_ticks_usec()
	_note("snapshot", t1 - t0)
	_note("links", t3 - t2)
	_note("advection", t4 - t3)
	_note("diffusion", t5 - t4)
	_note("trap", t7 - t6)
	_note("refresh", (t8 - t7) + (t11 - t10))
	_note("pooling", t9 - t8)
	_note("sky", t10 - t9)
	_note("sort", t12 - t11)
	_note("active_cells", _active_n)
	_note("refreshed", refreshed)
	_note("rebuilt", rebuilt)


func count() -> void:
	## Notes the count of the run just made that is read behind it (the
	## header): the listed cells of kind closed.
	var closed := 0
	if _swept:
		for a in range(_active_n):
			if field.kind[_active_cells[a]] == GasField.KIND_CLOSED:
				closed += 1
	_note("closed", closed)
