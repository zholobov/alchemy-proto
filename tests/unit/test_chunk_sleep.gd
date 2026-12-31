class_name TestChunkSleep
extends RefCounted
## Unit tests for chunk activity (spec 6.7).

const H := preload("res://tests/unit/cell_test_helpers.gd")
const P := preload("res://tests/unit/pass_speed_helpers.gd")


static func run_tests() -> Array:
	return [
		_test_chunk_grid_and_mapping(),
		_test_changed_wakes_neighbours_for_one_tick(),
		_test_partial_chunks_on_odd_sizes(),
		_test_starts_awake_and_mark_all(),
		_test_neighbour_woken(),
		_test_quiet_fill_is_the_walk(),
		_test_quiet_begin_count(),
	]


static func _active_chunks(s: ChunkSleep) -> String:
	## The active chunk indices as "[a, b, ...]", for a result message.
	var parts := PackedStringArray()
	for c in range(s.chunk_count):
		if s.active[c] == 1:
			parts.append(str(c))
	return "[" + ", ".join(parts) + "]"


static func _test_chunk_grid_and_mapping() -> Dictionary:
	## 12x9 chunks of 8 cells.
	var w := CellWorld.new()
	var s := ChunkSleep.new(w.width, w.height)
	var ok := s.chunks_x == 12 and s.chunks_y == 9 and s.chunk_count == 108
	ok = ok and s.chunk_of(w.idx(0, 0)) == 0 and s.chunk_of(w.idx(95, 71)) == 107
	ok = ok and s.chunk_of(w.idx(8, 7)) == 1 and s.chunk_of(w.idx(7, 8)) == 12
	var msg := ("expected chunks 12x9 = 108, chunk_of (0,0) 0, (95,71) 107, (8,7) 1, (7,8) 12; "
		+ "got chunks %dx%d = %d, chunk_of (0,0) %d, (95,71) %d, (8,7) %d, (7,8) %d") % [
			s.chunks_x, s.chunks_y, s.chunk_count, s.chunk_of(w.idx(0, 0)),
			s.chunk_of(w.idx(95, 71)), s.chunk_of(w.idx(8, 7)), s.chunk_of(w.idx(7, 8))]
	return H.result("sleep_chunk_mapping", ok, msg)


static func _test_changed_wakes_neighbours_for_one_tick() -> Dictionary:
	## A new tracker starts awake; a changed chunk wakes itself and its 8
	## neighbours for one tick.
	var w := CellWorld.new()
	var s := ChunkSleep.new(w.width, w.height)
	var count_new := s.active_count()
	s.begin_tick()
	s.begin_tick()
	var count_quiet := s.active_count()
	var quiet := s.active_count() == 0
	s.mark_cell(w.idx(10, 10))
	s.begin_tick()
	var count_woken := s.active_count()
	var woken := _active_chunks(s)
	var at_0_0 := s.is_active(w.idx(0, 0))
	var at_23_23 := s.is_active(w.idx(23, 23))
	var at_24_0 := s.is_active(w.idx(24, 0))
	var nine := s.active_count() == 9 and s.is_active(w.idx(0, 0)) and s.is_active(w.idx(23, 23))
	nine = nine and not s.is_active(w.idx(24, 0))
	s.begin_tick()
	var count_quiet_again := s.active_count()
	var quiet_again := s.active_count() == 0
	var msg := ("expected active 0 after two ticks, 9 after marking (10,10) with (0,0) and (23,23) "
		+ "active and (24,0) not, 0 after one more tick; got new tracker %d, after two ticks %d, "
		+ "after marking %d %s, (0,0) %s, (23,23) %s, (24,0) %s, after one more tick %d") % [
			count_new, count_quiet, count_woken, woken, str(at_0_0), str(at_23_23), str(at_24_0),
			count_quiet_again]
	return H.result("sleep_wake_neighbours", quiet and nine and quiet_again, msg)


static func _test_partial_chunks_on_odd_sizes() -> Dictionary:
	## 10x10 world has 2x2 chunks and every cell maps inside.
	var w := CellWorld.new(10, 10)
	var s := ChunkSleep.new(w.width, w.height)
	var ok := s.chunks_x == 2 and s.chunks_y == 2 and s.chunk_of(w.idx(9, 9)) == 3
	ok = ok and s.chunk_of(w.idx(9, 0)) == 1 and s.chunk_of(w.idx(0, 9)) == 2
	s.begin_tick()
	s.begin_tick()
	var count_quiet := s.active_count()
	ok = ok and s.active_count() == 0
	s.mark_cell(w.idx(9, 9))
	s.begin_tick()
	var count_woken := s.active_count()
	ok = ok and s.active_count() == 4
	var msg := ("expected chunks 2x2, chunk_of (9,9) 3, (9,0) 1, (0,9) 2, active 0 after two ticks, "
		+ "4 after marking (9,9); got chunks %dx%d, chunk_of (9,9) %d, (9,0) %d, (0,9) %d, "
		+ "active %d after two ticks, %d after marking (9,9) %s") % [
			s.chunks_x, s.chunks_y, s.chunk_of(w.idx(9, 9)), s.chunk_of(w.idx(9, 0)),
			s.chunk_of(w.idx(0, 9)), count_quiet, count_woken, _active_chunks(s)]
	return H.result("sleep_partial_chunks", ok, msg)


static func _sum(flags: PackedInt32Array) -> int:
	## Number of set flags.
	var n := 0
	for f in flags:
		n += f
	return n


static func _test_starts_awake_and_mark_all() -> Dictionary:
	## A new tracker has all three flags set over chunk_count entries (20x12 is
	## 3x2 chunks); begin_tick computes active from changed and clears changed but
	## leaves heat_active alone; mark_all sets all three again. Break: skip
	## mark_all in _init, or clear heat_active in begin_tick.
	var w := CellWorld.new(20, 12)
	var s := ChunkSleep.new(w.width, w.height)
	var sized := s.chunk_count == 6 and s.changed.size() == 6 and s.active.size() == 6 and s.heat_active.size() == 6
	var fresh := _sum(s.changed) == 6 and s.active_count() == 6 and _sum(s.heat_active) == 6
	s.begin_tick()
	var first := s.active_count() == 6 and _sum(s.changed) == 0 and _sum(s.heat_active) == 6
	s.begin_tick()
	var second := s.active_count() == 0 and _sum(s.heat_active) == 6
	s.heat_active[2] = 0
	s.heat_active[4] = 0
	s.mark_cell(w.idx(0, 0))
	s.begin_tick()
	var heat_kept := s.heat_active == PackedInt32Array([1, 1, 0, 1, 0, 1])
	var woken := s.active_count() == 4 and s.active[0] == 1 and s.active[1] == 1 and s.active[3] == 1 and s.active[4] == 1
	var heat_after := _flags(s.heat_active)
	var active_after := _active_chunks(s)
	s.mark_all()
	var all_set := _sum(s.changed) == 6 and s.active_count() == 6 and _sum(s.heat_active) == 6
	var msg := ("expected 6 chunks with all flags set when new, active 6 / changed 0 / heat 6 after one tick, "
		+ "active 0 / heat 6 after two, heat_active [1, 1, 0, 1, 0, 1] kept through a tick that wakes "
		+ "chunks 0, 1, 3, 4, then all set by mark_all; got sized %s, fresh %s, first %s, second %s, "
		+ "heat after %s, active after %s, all set %s") % [
			str(sized), str(fresh), str(first), str(second), heat_after, active_after, str(all_set)]
	return H.result("sleep_starts_awake_and_mark_all", sized and fresh and first and second and heat_kept and woken and all_set, msg)


static func _flags(flags: PackedInt32Array) -> String:
	## The flags as "[0, 1, ...]", for a result message.
	var parts := PackedStringArray()
	for f in flags:
		parts.append(str(f))
	return "[" + ", ".join(parts) + "]"


static func _test_neighbour_woken() -> Dictionary:
	## neighbour_woken (pass-speed design 5.4, rule W4) is 1 exactly where the
	## last begin_tick made the chunk active and the chunk itself had not been
	## marked, and heat_cycles, the record of heat's cycles, is 0 at
	## construction and after mark_all. 24 by 8 is three chunks in a row. A
	## new sleeper: every chunk is marked, so none is woken by a neighbour
	## alone, [0, 0, 0], and the record is 0. The first begin_tick finds every
	## chunk itself changed: active [1, 1, 1], still [0, 0, 0]. Cell 0 marked
	## (chunk 0) and a begin_tick: chunk 0 changed itself, chunk 1 is active
	## beside it with no mark of its own, chunk 2 is not beside it: active
	## [1, 1, 0], neighbour_woken [0, 1, 0]. Another begin_tick with nothing
	## marked: both all 0. Cell 0 marked and a begin_tick once more:
	## neighbour_woken [0, 1, 0] again, so that mark_all, called with the
	## record set to 1 by hand, is seen to fill an array that held a 1
	## (ruling PS-R16): the record 0 and neighbour_woken [0, 0, 0]. 24 by 24
	## is three chunks by three; after a begin_tick that spends the
	## construction's marks, the cell (12, 12) of the centre chunk, 4, is
	## marked and a begin_tick makes all nine active, the centre by its own
	## mark and the eight around it by their neighbour's alone:
	## [1, 1, 1, 1, 0, 1, 1, 1, 1]. Break: mark_all does not fill
	## neighbour_woken; or begin_tick writes neighbour_woken 1 wherever the
	## chunk comes out active, its own changed flag not read.
	var s := ChunkSleep.new(24, 8)
	var fresh := _flags(s.neighbour_woken)
	var fresh_record := s.heat_cycles
	s.begin_tick()
	var first := _flags(s.neighbour_woken)
	s.mark_cell(0)
	s.begin_tick()
	var woken_active := _flags(s.active)
	var woken := _flags(s.neighbour_woken)
	s.begin_tick()
	var quiet_active := _flags(s.active)
	var quiet := _flags(s.neighbour_woken)
	s.mark_cell(0)
	s.begin_tick()
	var again := _flags(s.neighbour_woken)
	s.heat_cycles = 1
	s.mark_all()
	var all_record := s.heat_cycles
	var all_marked := _flags(s.neighbour_woken)
	var w := CellWorld.new(24, 24)
	var nine := ChunkSleep.new(w.width, w.height)
	nine.begin_tick()
	nine.mark_cell(w.idx(12, 12))
	nine.begin_tick()
	var centre := nine.chunk_of(w.idx(12, 12))
	var around := _flags(nine.neighbour_woken)
	var ok := (s.neighbour_woken.size() == 3 and fresh == "[0, 0, 0]" and fresh_record == 0 and first == "[0, 0, 0]"
		and woken_active == "[1, 1, 0]" and woken == "[0, 1, 0]" and quiet_active == "[0, 0, 0]" and quiet == "[0, 0, 0]"
		and again == "[0, 1, 0]" and all_record == 0 and all_marked == "[0, 0, 0]" and centre == 4 and nine.active_count() == 9
		and around == "[1, 1, 1, 1, 0, 1, 1, 1, 1]")
	var msg := ("expected neighbour_woken [0, 0, 0] and the record 0 when new, [0, 0, 0] after one tick, active "
		+ "[1, 1, 0] and neighbour_woken [0, 1, 0] after cell 0 was marked, both [0, 0, 0] a tick later, [0, 1, 0] "
		+ "after cell 0 was marked again, the record 0 and [0, 0, 0] after mark_all, and around the marked centre "
		+ "chunk 4 of nine active [1, 1, 1, 1, 0, 1, 1, 1, 1]; got %s and %d, %s, %s and %s, %s and %s, %s, %d and "
		+ "%s, chunk %d of %d active %s") % [
			fresh, fresh_record, first, woken_active, woken, quiet_active, quiet, again, all_record, all_marked,
			centre, nine.active_count(), around]
	return H.result("chunk_sleep_neighbour_woken", ok, msg)


static func _test_quiet_fill_is_the_walk() -> Dictionary:
	## Rule W8 (pass-speed design 2026-12-28, 16.5): a begin_tick that finds
	## no chunk marked fills active and neighbour_woken with 0 and counts
	## the tick, where the walk would give the same. Two pairs of sleepers,
	## the first of each pair with quiet_fill on (as made), the second with
	## it off: 24 by 24 is (24 + 7) / 8 = 3 chunks by 3, 9 chunks, so 2^9 =
	## 512 sets of chunks; 20 by 12 is (20 + 7) / 8 = 3 by (12 + 7) / 8 = 2,
	## 6 chunks, 64 sets, the last column of chunks 20 - 16 = 4 cells wide
	## and the last row 12 - 8 = 4 cells tall. Each pair's first begin_tick
	## spends the construction's marks (every flag of changed 1, so both
	## walk). Then for every set, by its bits in chunk order: the first cell
	## of each chunk of the set ((c % chunks_x) * 8, (c / chunks_x) * 8) is
	## marked on both, begin_tick on both, then begin_tick on both again
	## with nothing marked, so the fill meets the active and neighbour_woken
	## the marked tick left. Behind the marked tick: a set of one chunk or
	## more holds a changed flag of 1, so the first sleeper walks as the
	## second does; the empty set holds none, the first fills and the
	## second's walk finds no changed flag in any chunk's 3 by 3, so active
	## comes out 0 everywhere and neighbour_woken (1 only where active is
	## 1) too: the flags equal. Behind the second: the marked tick cleared
	## changed and nothing was marked since, so the first fills
	## (quiet_begin 1) and the second walks (its switch off, quiet_begin 0)
	## to the same zeros; heat_active, heat_cycles and heat_ticks are
	## touched by neither; each begin_tick counts one tick on both, so
	## ticks equal. Every set passes every check: [512, 64]. No randomness.
	## Break: the fill without neighbour_woken.fill(0): a set leaves a
	## neighbour_woken of 1 behind its marked tick unless every chunk beside
	## a marked one is marked, which in a connected grid of chunks is the
	## empty set and the whole one alone: [2, 2], fewer than 512.
	var good: Array[int] = []
	var first_bad := ""
	for size: Vector2i in [Vector2i(24, 24), Vector2i(20, 12)]:
		var filling := ChunkSleep.new(size.x, size.y)
		var walking := ChunkSleep.new(size.x, size.y)
		walking.quiet_fill = false
		filling.begin_tick()
		walking.begin_tick()
		var n := 0
		for chunk_set in range(1 << filling.chunk_count):
			var bad := ""
			for c in range(filling.chunk_count):
				if chunk_set & (1 << c) != 0:
					var cell := (c / filling.chunks_x) * CellWorld.CHUNK * size.x + (c % filling.chunks_x) * CellWorld.CHUNK
					filling.mark_cell(cell)
					walking.mark_cell(cell)
			for second: bool in [false, true]:
				filling.begin_tick()
				walking.begin_tick()
				var what := P.sleepers_differ(filling, walking)
				if what == "" and filling.ticks != walking.ticks:
					what = "ticks %d against %d" % [filling.ticks, walking.ticks]
				if what == "" and second and (filling.quiet_begin != 1 or walking.quiet_begin != 0):
					what = "quiet_begin %d and %d behind the quiet tick" % [filling.quiet_begin, walking.quiet_begin]
				if bad == "" and what != "":
					bad = "%s tick: %s" % ["the quiet" if second else "the marked", what]
			if bad == "":
				n += 1
			elif first_bad == "":
				first_bad = "%d by %d, set %d, %s" % [size.x, size.y, chunk_set, bad]
		good.append(n)
	var ok := str(good) == "[512, 64]"
	var msg := "expected every set good, [512, 64]; got %s, first bad: %s" % [str(good), first_bad]
	return H.result("chunk_sleep_quiet_fill_is_the_walk", ok, msg)


static func _quiet_sequence(fill: bool) -> String:
	## A 24 by 24 sleeper with quiet_fill as given: mark_all(), begin_tick();
	## begin_tick(); mark_cell(0), begin_tick(); begin_tick(). Returns
	## [quiet_begin, ticks, active_count()] behind each begin_tick, as a
	## string.
	var s := ChunkSleep.new(24, 24)
	s.quiet_fill = fill
	var reads: Array = []
	s.mark_all()
	s.begin_tick()
	reads.append([s.quiet_begin, s.ticks, s.active_count()])
	s.begin_tick()
	reads.append([s.quiet_begin, s.ticks, s.active_count()])
	s.mark_cell(0)
	s.begin_tick()
	reads.append([s.quiet_begin, s.ticks, s.active_count()])
	s.begin_tick()
	reads.append([s.quiet_begin, s.ticks, s.active_count()])
	return str(reads)


static func _test_quiet_begin_count() -> Dictionary:
	## Rule W8's count, quiet_begin: 1 when the last begin_tick filled, else
	## 0. A 24 by 24 sleeper, 3 chunks by 3. mark_all() sets every changed
	## flag, so the first begin_tick walks (quiet_begin 0, ticks 1) and
	## every chunk is active by its own mark: 9. It cleared changed, so the
	## second finds no chunk marked and fills (quiet_begin 1, ticks 2,
	## active 0). mark_cell(0) marks chunk 0, the corner: the third walks
	## (quiet_begin 0, ticks 3), and active is chunk 0 and its neighbours in
	## range, chunks 1, 3 and 4: 4. The fourth finds nothing marked and
	## fills (quiet_begin 1, ticks 4, active 0). Reads [quiet_begin, ticks,
	## active_count()]: [0, 1, 9], [1, 2, 0], [0, 3, 4], [1, 4, 0]. With
	## quiet_fill false every begin_tick walks, quiet_begin 0, and the walk
	## of a tick with nothing marked gives active 0 as the fill does: [0, 1,
	## 9], [0, 2, 0], [0, 3, 4], [0, 4, 0].
	## Break: the fill without ticks += 1: the second reads [1, 1, 0].
	var on := _quiet_sequence(true)
	var off := _quiet_sequence(false)
	var ok := (on == "[[0, 1, 9], [1, 2, 0], [0, 3, 4], [1, 4, 0]]"
		and off == "[[0, 1, 9], [0, 2, 0], [0, 3, 4], [0, 4, 0]]")
	var msg := ("expected [[0, 1, 9], [1, 2, 0], [0, 3, 4], [1, 4, 0]] with quiet_fill on and "
		+ "[[0, 1, 9], [0, 2, 0], [0, 3, 4], [0, 4, 0]] with it off; got %s and %s") % [on, off]
	return H.result("chunk_sleep_quiet_begin_count", ok, msg)
