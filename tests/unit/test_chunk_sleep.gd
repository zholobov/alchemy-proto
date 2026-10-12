class_name TestChunkSleep
extends RefCounted
## Unit tests for chunk activity (spec 6.7).

const H := preload("res://tests/unit/cell_test_helpers.gd")


static func run_tests() -> Array:
	return [
		_test_chunk_grid_and_mapping(),
		_test_changed_wakes_neighbours_for_one_tick(),
		_test_partial_chunks_on_odd_sizes(),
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
	var s := ChunkSleep.new(w)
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
	var s := ChunkSleep.new(w)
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
	var s := ChunkSleep.new(w)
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
