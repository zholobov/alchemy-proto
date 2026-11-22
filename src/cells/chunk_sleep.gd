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
	## Every chunk changed, active and heat-active.
	changed.fill(1)
	active.fill(1)
	heat_active.fill(1)


func begin_tick() -> void:
	## Computes active from changed, clears changed and counts the tick.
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
