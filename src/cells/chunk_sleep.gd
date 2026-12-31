class_name ChunkSleep
extends RefCounted
## Chunk activity flags (spec 6.7). Passes mark cells they change; at the next
## tick start a chunk is active when it or any of its 8 neighbours changed.
## The heat pass keeps its own flag, heat_active, by temperature difference.

## Chunk columns, (width + CHUNK - 1) / CHUNK, the ceiling of width over
## CHUNK as an integer division; the last column may be partial.
var chunks_x: int
## Chunk rows, (height + CHUNK - 1) / CHUNK likewise; the last row may be
## partial.
var chunks_y: int
## chunks_x * chunks_y, the size of each per-chunk array.
var chunk_count: int
## 1 where a pass changed a cell this tick; read and cleared by begin_tick().
var changed := PackedInt32Array()
## 1 where the chunk or one of its 8 neighbours changed last tick; set by
## begin_tick(), and what the powder and gas passes visit.
var active := PackedInt32Array()
## 1 where the heat pass must visit. The heat pass owns it; mark_all() sets it.
var heat_active := PackedInt32Array()
## How many ticks the sleeper has begun: begin_tick() counts itself. The
## flags hold the marks of one tick (changed) and of the tick before it
## (active), so a reader that leans on them to know that nothing was
## written since it last looked must have looked one tick ago, and knows
## that by this count (the liquid bridge's build: a tick run with no
## solver attached steps the sleeper and calls no bridge; liquids plan
## Task 22b, ruling R164). Not state: nothing hashes or saves it, and a
## loaded tick has a new sleeper.
var ticks := 0
## 1 where the last begin_tick() made the chunk active and the chunk itself
## had not been marked since the begin_tick() before it: a chunk woken by a
## neighbour's mark alone (pass-speed design 2026-12-28, 5.4, rule W4).
## Written whole by begin_tick() from the `changed` it is about to clear;
## mark_all() fills it with 0. A flag set by hand leaves it as it was. Not
## state: nothing hashes or saves it.
var neighbour_woken := PackedInt32Array()
## The record of the heat pass's conduction cycles, kept by the heat pass
## (HeatPass._leave at the end of each run, HeatPass._enter at its head):
## 1 when a heat run of one cycle has visited every chunk, every heat run
## since made one cycle and no begin_tick() since went without a heat run
## behind it, so that every chunk was last visited at one cycle and the
## flags hold every mark the heat pass has not yet seen; otherwise the
## cycles of the last run of more than one, or 0 where no run has yet
## visited every chunk. 0 at construction and after mark_all(), and
## cleared to 0 by the heat run that finds more than one begin_tick()
## since the heat run before it (heat_ticks). A pair's flux divides by the
## cycles, so only under a record of 1 does "no pair of this chunk moved
## when it was last visited" hold for a run of one cycle (design 5.4 as
## corrected twice on 2026-12-28). Not state: nothing hashes or saves it.
var heat_cycles := 0
## The sleeper's `ticks` at the end of the last heat run (HeatPass._leave);
## 0 at construction, and mark_all() leaves it. The heat pass is the
## reader the comment of `ticks` speaks of: the flags hold one tick's
## marks, so a heat run that finds ticks above heat_ticks + 1 (a
## begin_tick() went by with no heat run behind it, and may have spent a
## mark the pass never saw) clears heat_cycles (design 5.4, the second
## correction of 2026-12-28; ruling PS-R16). Not state: nothing hashes or
## saves it.
var heat_ticks := 0
## Rule W8's switch (pass-speed design 2026-12-28, 16.5): begin_tick() with
## no chunk marked fills active and neighbour_woken with 0 in place of its
## walk. false walks, as before. Not state: nothing hashes or saves it.
var quiet_fill := true
## Rule W8's count: 1 when the last begin_tick() filled, else 0; written by
## every begin_tick(). Not state: nothing hashes or saves it.
var quiet_begin := 0

## World width in cells, for chunk_of.
var _width: int


func _init(p_width: int, p_height: int) -> void:
	## Sizes the flags for a p_width by p_height world and starts awake, see
	## mark_all(). Integer-only (P8): every division here is of non-negative
	## ints and floors.
	_width = p_width
	chunks_x = (p_width + CellWorld.CHUNK - 1) / CellWorld.CHUNK
	chunks_y = (p_height + CellWorld.CHUNK - 1) / CellWorld.CHUNK
	chunk_count = chunks_x * chunks_y
	changed.resize(chunk_count)
	active.resize(chunk_count)
	heat_active.resize(chunk_count)
	neighbour_woken.resize(chunk_count)
	mark_all()


func chunk_of(cell: int) -> int:
	## Index of the chunk holding cell, row-major over chunks_x:
	## (y / CHUNK) * chunks_x + x / CHUNK with x, y the cell's coordinates,
	## integer divisions.
	var x := cell % _width
	var y := cell / _width
	return (y / CellWorld.CHUNK) * chunks_x + x / CellWorld.CHUNK


func mark_cell(cell: int) -> void:
	## Flags the chunk holding cell as changed this tick.
	changed[chunk_of(cell)] = 1


func mark_all() -> void:
	## Every chunk changed, active and heat-active; none woken by a
	## neighbour's mark alone, and the record of heat's cycles back at 0, so
	## the next heat run visits every chunk and writes it anew.
	changed.fill(1)
	active.fill(1)
	heat_active.fill(1)
	neighbour_woken.fill(0)
	heat_cycles = 0


func begin_tick() -> void:
	## Computes active from changed, and neighbour_woken with it (1 where
	## the chunk comes out active and its own changed flag was 0), then
	## clears changed and counts the tick; with no chunk marked and
	## quiet_fill on, fills the two with 0 in place of the walk (rule W8).
	# Rule W8 (design 16.5): with no chunk marked, the walk gives a chunk
	# active 1 only where the chunk or a neighbour was marked, so nowhere,
	# and neighbour_woken 1 only where active is 1, so nowhere; changed is
	# already clear. The fill writes those zeros and counts the tick, as
	# the walk would. It leans on changed holding 0 or 1 alone (mark_cell
	# and mark_all write 1, begin_tick clears to 0).
	if quiet_fill and not changed.has(1):
		active.fill(0)
		neighbour_woken.fill(0)
		ticks += 1
		quiet_begin = 1
		return
	quiet_begin = 0
	for c in range(chunk_count):
		var cx := c % chunks_x
		var cy := c / chunks_x
		var a := 0
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var nx := cx + dx
				var ny := cy + dy
				if nx < 0 or ny < 0 or nx >= chunks_x or ny >= chunks_y:
					continue
				if changed[ny * chunks_x + nx] == 1:
					a = 1
		active[c] = a
		neighbour_woken[c] = 1 if a == 1 and changed[c] == 0 else 0
	changed.fill(0)
	ticks += 1


func is_active(cell: int) -> bool:
	## Whether the chunk holding cell is active this tick.
	return active[chunk_of(cell)] == 1


func active_count() -> int:
	## Number of active chunks.
	var n := 0
	for c in range(chunk_count):
		n += active[c]
	return n
