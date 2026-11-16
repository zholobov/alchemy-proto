class_name TestLiquidIdle
extends RefCounted
## The idle cost of a pool in the cell world's passes (liquids design
## 2026-11-02, section 10 item 6 with its fallback, and G6; plan Task 22b
## of 2026-11-15, part D): the passes skip the chunks of a pool whose
## merge did not change, and the skip is exact (P5: the run with the skip
## and the run without it reach the same state hash at every tick).
##
## The skip is the chunk sleeper's, as the passes have it for every other
## chunk (core 6.7, exact R5 and P5), and what brings a pool under it is
## the bridge: its build marks a cell only when the cell's portions or
## energy changed (LiquidBridge's header), and where the build is the
## identity it is not made at all (plan Task 22b, part B), so a merge
## that did not change leaves the pool's chunks unmarked and the heat,
## the powder and the gas pass visit none of them. The probe of that item
## (tests/perf/liquids/idle_probe.gd) times the other case, the pool's
## chunks marked at every tick, which is how the passes find a pool that
## moves; no pass has a rule of its own for a chunk that holds liquid.
##
## The scene is the probe's pool with a solver that sleeps: the sandbox's
## 96x72 iron vessel full of air, every open cell of rows 40 to 70 laid
## water ONE by a stub solver (StubLiquidSolver) that hands the one
## readback at every tick, the cells' air taken out. Integer equalities
## alone.

const H := preload("res://tests/unit/cell_test_helpers.gd")

const ONE := FixedMath.FRAC_ONE
## The pool's rows, the plan's probe's.
const FIRST_ROW := 40
const LAST_ROW := 70
## The ticks of each run.
const TICKS := 6


static func run_tests() -> Array:
	return [
		_test_passes_skip_unchanged_liquid_chunks(),
	]


static func _pool() -> CellTick:
	## The scene: the vessel under a tick whose stub solver hands one laid
	## readback, water ONE at ambient in every open cell of rows FIRST_ROW
	## to LAST_ROW, each such cell emptied of its air.
	var w := CellWorld.new(96, 72)
	var p: CellProps = H.make_props()
	var v := Vessel.build(w, H.IRON)
	H.fill_air(w, p)
	var t := CellTick.new(w, p, v)
	var r := TestLiquidBridgeRest._blank(w)
	for y in range(FIRST_ROW, LAST_ROW + 1):
		for x in range(w.width):
			var cell := w.idx(x, y)
			if w.mask[cell] != CellWorld.MASK_OPEN:
				continue
			for s in range(w.count[cell]):
				w.amount[cell * CellWorld.SLOTS + s] = 0
			w.compact(cell)
			w.set_ambient(cell, p)
			TestLiquidBridgeRest._lay(w, p, r, cell, H.WATER, LiquidConstants.KIND_LIQUID, ONE)
	var stub := StubLiquidSolver.new()
	stub.laid = [r]
	t.solver = stub
	return t


static func _liquid_only(t: CellTick) -> PackedInt32Array:
	## The chunks that hold liquid and nothing a pass acts on: every cell
	## of the chunk is a wall or holds liquid-owned portions alone, and
	## one of them at least holds liquid.
	var chunks := PackedInt32Array()
	var w := t.world
	for chunk in range(t.sleep.chunk_count):
		var x0 := (chunk % t.sleep.chunks_x) * CellWorld.CHUNK
		var y0 := (chunk / t.sleep.chunks_x) * CellWorld.CHUNK
		var only := true
		var holds := false
		for y in range(y0, mini(y0 + CellWorld.CHUNK, w.height)):
			for x in range(x0, mini(x0 + CellWorld.CHUNK, w.width)):
				var cell := w.idx(x, y)
				if w.mask[cell] == CellWorld.MASK_WALL:
					continue
				if w.count[cell] == 0:
					only = false
				for s in range(w.count[cell]):
					if w.owner[cell * CellWorld.SLOTS + s] == CellWorld.OWNER_LIQUID:
						holds = true
					else:
						only = false
		if only and holds:
			chunks.append(chunk)
	return chunks


static func _run(awake: bool) -> Dictionary:
	## TICKS ticks of the scene; with `awake` every chunk is marked before
	## each tick (ChunkSleep.mark_all: changed, active and heat-active),
	## so that the build is made and every pass visits every chunk.
	## Returns the tick's state hash at each hash point, the chunks active
	## in each tick's passes, how many of the liquid-only chunks were
	## active or heat-active in each, the liquid-only chunks as the last
	## tick leaves them, and the bridge's counts of builds.
	var t := _pool()
	var hashes: Array[int] = []
	var active: Array[int] = []
	var visited: Array[int] = []
	for _n in range(TICKS):
		if awake:
			t.sleep.mark_all()
		var heat_before := t.sleep.heat_active.duplicate()
		t.run_tick()
		hashes.append(t.state_hash())
		active.append(t.sleep.active_count())
		var n := 0
		for chunk in _liquid_only(t):
			if t.sleep.active[chunk] == 1 or heat_before[chunk] == 1:
				n += 1
		visited.append(n)
	var builds: Array[int] = [int(t.bridge.builds_run), int(t.bridge.builds_skipped)]
	return {"hashes": hashes, "active": active, "visited": visited, "only": _liquid_only(t), "builds": builds, "chunks": t.sleep.chunk_count}


static func _test_passes_skip_unchanged_liquid_chunks() -> Dictionary:
	## The fallback of design 10 item 6, held: the passes skip the
	## liquid-only chunks of a pool whose merge did not change, and the
	## skip is exact. The scene (_pool) run twice, TICKS ticks each.
	## As it is: tick 0 has every chunk awake (a new sleeper), so its
	## passes visit all 108 chunks, the 42 liquid-only ones among them,
	## and its build enters the pool; tick 1's build is made once more
	## (the first apply uploaded the mask, and the chunks were awake) and
	## marks nothing, the pool's cells holding what its merge brings;
	## from there no build is made, and from tick 1 on no chunk at all
	## is active in the passes and none of the liquid-only chunks is
	## active or heat-active: ACTIVE and VISITED hold the rows. With
	## every chunk
	## marked before each tick (ChunkSleep.mark_all), the build is made at
	## every tick and the heat, the powder and the gas pass visit all 108
	## chunks at every tick, the liquid-only ones among them. The two runs
	## reach the same state hash at each of the six hash points: what the
	## passes do in a chunk of liquid whose merge did not change is
	## nothing, so leaving it out moves no result (P5). The liquid-only
	## chunks are the same at the end of both, LIQUID_ONLY of them (the
	## chunks every cell of which is a wall or holds liquid alone).
	## Pinned by replay: the counts. Break: mark the pool's cells at a
	## build that changed nothing (the passes then visit them at every
	## tick, the cost the item's probe times), or let a pass write a cell
	## of liquid it visits (the hashes part).
	var as_it_is := _run(false)
	var all_awake := _run(true)
	var only: PackedInt32Array = as_it_is["only"]
	var awake_visits: Array[int] = []
	var awake_active: Array[int] = []
	for _n in range(TICKS):
		awake_visits.append(LIQUID_ONLY)
		awake_active.append(108)
	var ok: bool = (as_it_is["hashes"] == all_awake["hashes"] and only.size() == LIQUID_ONLY and all_awake["only"] == only
		and as_it_is["active"] == ACTIVE and as_it_is["visited"] == VISITED and all_awake["active"] == awake_active
		and all_awake["visited"] == awake_visits and as_it_is["builds"] == [2, TICKS - 2] and all_awake["builds"] == [TICKS, 0]
		and int(as_it_is["chunks"]) == 108)
	var msg := "expected the pool's run and the run with every chunk marked before each tick to reach equal state hashes at each of %d hash points, %d liquid-only chunks of 108 in both, the chunks active a tick %s and the liquid-only chunks visited a tick %s as it is ([2, %d] builds run and not made) against %s and %s with every chunk marked ([%d, 0]); got hashes %s and %s, liquid-only %d and %d, active %s and %s, visited %s and %s, builds %s and %s" % [
		TICKS, LIQUID_ONLY, str(ACTIVE), str(VISITED), TICKS - 2, str(awake_active), str(awake_visits), TICKS, str(as_it_is["hashes"]),
		str(all_awake["hashes"]), only.size(), (all_awake["only"] as PackedInt32Array).size(), str(as_it_is["active"]), str(all_awake["active"]),
		str(as_it_is["visited"]), str(all_awake["visited"]), str(as_it_is["builds"]), str(all_awake["builds"])]
	return H.result("passes_skip_unchanged_liquid_chunks", ok, msg)


## passes_skip_unchanged_liquid_chunks, pinned by replay: the liquid-only
## chunks of the scene, the chunks active in each tick's passes as the
## scene is, and the liquid-only chunks active or heat-active in each.
const LIQUID_ONLY := 42
const ACTIVE: Array[int] = [108, 0, 0, 0, 0, 0]
const VISITED: Array[int] = [42, 0, 0, 0, 0, 0]
