class_name TimedHeatPass
extends HeatPass
## The heat pass with a clock around the parts of its run (liquids design
## 2026-11-02, G6 and section 10 item 6; plan Task 22b: where a tick's
## time is with liquid present): the instrument of
## tests/perf/liquids/bridge_probe.gd and idle_probe.gd, not a test and
## not a pass of its own. run is HeatPass.run statement for statement,
## with the microsecond clock read between its parts; every part is the
## base class's method, unchanged, and nothing else is done inside the
## run, so that the tick's own figure for the pass stays the pass's. The
## probes hold the copy to the original: a scene run with the timed
## passes ends at the state hash of the same scene run with the passes
## themselves. Display code: the probes divide the integers for printing.
##
## The parts, in microseconds a run: "conduct", the walk of the visited
## chunks' pairs (_conduct_chunk, with the snapshot of every cell a pair
## touches, _prep); "apply", the fluxes applied (_apply); "burner" (_burn)
## and "boundary" (_relax). The counts, taken by count() behind a run,
## outside every clock: "chunks", the chunks the run visited (once a
## conduction cycle), "cells", the cells its last cycle prepared
## (_touched_n), and "moved", the cells whose energy that cycle's apply
## changed.

## The spans and counts of every run since the last take, by name.
var spans: Dictionary[String, PackedInt64Array] = {}
## The chunks the last run visited.
var _chunks := 0


func take() -> Dictionary[String, PackedInt64Array]:
	## The spans kept so far, which are then forgotten.
	var taken := spans
	spans = {}
	return taken


func _note(span: String, value: int) -> void:
	var held: PackedInt64Array = spans.get(span, PackedInt64Array())
	held.append(value)
	spans[span] = held


func run(world: CellWorld, props: CellProps, burner_cells: PackedInt32Array,
		boundary_cells: PackedInt32Array, sleep: ChunkSleep) -> void:
	var conduct := 0
	var applied := 0
	_chunks = 0
	burner_energy_in = 0
	burner_energy_out = 0
	boundary_energy_in = 0
	boundary_energy_out = 0
	_size_scratch(world.cell_count, sleep.chunk_count)
	_next_active.fill(0)
	for _step in range(substeps):
		var t0 := Time.get_ticks_usec()
		_substep_id += 1
		_touched_n = 0
		for c in range(sleep.chunk_count):
			if _visits(sleep, c):
				_chunks += 1
				_conduct_chunk(world, props, sleep, c)
		var t1 := Time.get_ticks_usec()
		_apply(world, sleep)
		conduct += t1 - t0
		applied += Time.get_ticks_usec() - t1
	var t3 := Time.get_ticks_usec()
	if burner_on:
		_burn(world, props, burner_cells, sleep)
	var t4 := Time.get_ticks_usec()
	_relax(world, props, boundary_cells, sleep)
	var t5 := Time.get_ticks_usec()
	for c in range(sleep.chunk_count):
		sleep.heat_active[c] = _next_active[c]
	_note("conduct", conduct)
	_note("apply", applied)
	_note("burner", t4 - t3)
	_note("boundary", t5 - t4)


func count() -> void:
	## Notes the counts of the run just made (the header), read off the
	## pass's scratch as that run left it.
	var moved := 0
	for i in range(_touched_n):
		if _delta[_touched[i]] != 0:
			moved += 1
	_note("chunks", _chunks)
	_note("cells", _touched_n)
	_note("moved", moved)
