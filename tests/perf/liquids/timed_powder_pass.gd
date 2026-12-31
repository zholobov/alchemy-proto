class_name TimedPowderPass
extends PowderPass
## The powder pass with a clock around the parts of its run (liquids
## design 2026-11-02, G6 and section 10 item 6; plan Task 22b: where a
## tick's time is with liquid present): the instrument of
## tests/perf/liquids/bridge_probe.gd and idle_probe.gd, not a test and
## not a pass of its own. run is PowderPass.run statement for statement,
## with the microsecond clock read between its parts; every part is the
## base class's method, unchanged, and nothing else is done inside the
## run, so that the tick's own figure for the pass stays the pass's. The
## probes hold the copy to the original: a scene run with the timed
## passes ends at the state hash of the same scene run with the passes
## themselves. Display code: the probes divide the integers for printing.
##
## The parts, in microseconds a run, each summed over the tick's
## FALL_SUBSTEPS substeps: "fall", the vertical phase over every column
## (_fall_column), with rule W1's flags found before it (_find_holders);
## "roll", the diagonal phase over the substep's pairs (_roll_pair);
## "rest", the rest rule (_rest); then, once a run, "settle" (_settle)
## and "sort" (the spawn requests' order). Rule W6: a run that returns at
## its head (PowderPass._returns_at_head) sorts the requests and notes
## every span, each 0, so a probe's lines keep their form and their count
## of ticks. Rule W7: a substep whose walks are passed by
## (PowderPass._begin_substep false) adds its head's time to "fall" and
## nothing to "roll" and "rest". The
## counts, taken by census() behind a run, outside every clock: "chunks",
## the chunks that were active in the run (whose cells each phase
## walks), and "powder_cells", the cells of those chunks that hold
## powder as the run left them (the cells a phase has something to do
## in).

## The spans and counts of every run since the last take, by name.
var spans: Dictionary[String, PackedInt64Array] = {}


func take() -> Dictionary[String, PackedInt64Array]:
	## The spans kept so far, which are then forgotten.
	var taken := spans
	spans = {}
	return taken


func _note(span: String, value: int) -> void:
	var held: PackedInt64Array = spans.get(span, PackedInt64Array())
	held.append(value)
	spans[span] = held


func census(world: CellWorld, sleep: ChunkSleep) -> void:
	## Notes the counts of the run just made (the header): the active
	## chunks and the cells of them holding powder.
	var chunks := 0
	var powder_cells := 0
	for c in range(sleep.chunk_count):
		if sleep.active[c] == 0:
			continue
		chunks += 1
		var x0 := (c % sleep.chunks_x) * CellWorld.CHUNK
		var y0 := (c / sleep.chunks_x) * CellWorld.CHUNK
		for y in range(y0, mini(y0 + CellWorld.CHUNK, world.height)):
			for x in range(x0, mini(x0 + CellWorld.CHUNK, world.width)):
				if world.powder_amount(y * world.width + x) > 0:
					powder_cells += 1
	_note("chunks", chunks)
	_note("powder_cells", powder_cells)


func run(world: CellWorld, props: CellProps, sleep: ChunkSleep, tick_index: int) -> void:
	var fall := 0
	var roll := 0
	var rest := 0
	walked_chunks = 0
	holder_searches = 0
	fall_walks = 0
	roll_walks = 0
	settle_walks = 0
	speed_walks = 0
	substeps_begun = 0
	substeps_walked = 0
	if _returns_at_head(sleep):
		world.sort_spawn_requests()
		for span: String in ["fall", "roll", "rest", "settle", "sort"]:
			_note(span, 0)
		return
	_size_scratch(world.cell_count)
	_moved.fill(0)
	for k in range(FALL_SUBSTEPS):
		var t0 := Time.get_ticks_usec()
		if not _begin_substep(world, sleep):
			fall += Time.get_ticks_usec() - t0
			continue
		var g := tick_index * FALL_SUBSTEPS + k
		for u in range(world.width):
			_fall_column(world, props, sleep, (world.width - 1 - u) if reverse_units else u)
		var t1 := Time.get_ticks_usec()
		var parity := g & 1
		var pairs := (world.width - parity) / 2
		for u in range(pairs):
			var pair := (pairs - 1 - u) if reverse_units else u
			_roll_pair(world, props, sleep, parity + 2 * pair)
		var t2 := Time.get_ticks_usec()
		_rest(world, props, sleep)
		var t3 := Time.get_ticks_usec()
		fall += t1 - t0
		roll += t2 - t1
		rest += t3 - t2
	var t4 := Time.get_ticks_usec()
	_settle(world, sleep)
	var t5 := Time.get_ticks_usec()
	world.sort_spawn_requests()
	_note("fall", fall)
	_note("roll", roll)
	_note("rest", rest)
	_note("settle", t5 - t4)
	_note("sort", Time.get_ticks_usec() - t5)
