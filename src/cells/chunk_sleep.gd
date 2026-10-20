class_name ChunkSleep
extends RefCounted
## Chunk activity flags (spec 6.7). Passes mark cells they change; at the next
## tick start a chunk is active when it or any of its 8 neighbours changed.
## The heat pass keeps its own flag, heat_active, by temperature difference.

## Chunk columns, ceil(width / CHUNK); the last column may be partial.
var chunks_x: int
## Chunk rows, ceil(height / CHUNK); the last row may be partial.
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

## World width in cells, for chunk_of.
var _width: int


func _init(p_width: int, p_height: int) -> void:
	## Sizes the flags for a p_width by p_height world and starts awake, see
	## mark_all().
	_width = p_width
	chunks_x = int(ceil(float(p_width) / float(CellWorldF.CHUNK)))
	chunks_y = int(ceil(float(p_height) / float(CellWorldF.CHUNK)))
	chunk_count = chunks_x * chunks_y
	changed.resize(chunk_count)
	active.resize(chunk_count)
	heat_active.resize(chunk_count)
	mark_all()


func chunk_of(cell: int) -> int:
	## Index of the chunk holding cell, row-major over chunks_x.
	var x := cell % _width
	var y := int(float(cell) / float(_width))
	return int(float(y) / float(CellWorldF.CHUNK)) * chunks_x + int(float(x) / float(CellWorldF.CHUNK))


func mark_cell(cell: int) -> void:
	## Flags the chunk holding cell as changed this tick.
	changed[chunk_of(cell)] = 1


func mark_all() -> void:
	## Every chunk changed, active and heat-active.
	changed.fill(1)
	active.fill(1)
	heat_active.fill(1)


func begin_tick() -> void:
	## Computes active from changed and clears changed.
	for c in range(chunk_count):
		var cx := c % chunks_x
		var cy := int(float(c) / float(chunks_x))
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


func is_active(cell: int) -> bool:
	## Whether the chunk holding cell is active this tick.
	return active[chunk_of(cell)] == 1


func active_count() -> int:
	## Number of active chunks.
	var n := 0
	for c in range(chunk_count):
		n += active[c]
	return n
