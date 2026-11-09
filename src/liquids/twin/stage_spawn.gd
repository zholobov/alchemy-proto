class_name LiqSpawn
extends RefCounted
## The boundary's spawns (liquids design 2026-11-02, 5, 7.3; exact P2, P3;
## bound B1): the cell world's sorted spawn requests ({cell, substance,
## kind, amount, energy}, CellWorld.sort_spawn_requests' order, by cell
## first) are appended in order after the edits and compaction, each as a
## particle at the position cell_x * POS_ONE + (h & 0xFFFF), cell_y *
## POS_ONE + ((h >> 16) & 0xFFFF) for h = FixedMath.hash32(run_seed,
## tick, cell, k), k the request's rank within its cell (0 for the
## first request of a cell in the list, counting up while the cell
## repeats), the two fractions under POS_ONE so the particle is inside
## its cell (P2: the hash is the one random source, and a replay spawns
## the same particles); velocity 0, carries 0, solutes 0 and the request's
## substance, kind, amount and energy. The matter and its energy left the
## cell world's books as the request was made (7.3), and the next build
## returns them through the merge. A spawn appends a particle, a changed
## state, so the stage sets the changed flag when it appended anything
## (the apply wakes the solver on a spawn, 6.4). The GPU appends through
## an atomic counter and the twin's list order is the tie-break (P3).
## Every appended word is asserted to fit (B1) before it is packed, as
## LiqSpigot does; the list's order by cell is asserted, since the ranks
## depend on it.


static func run(s: LiquidState, spawns: Array[Dictionary], tick: int, run_seed: int) -> void:
	## Appends the requests in order.
	var previous := -1
	var rank := 0
	for request in spawns:
		var cell: int = request["cell"]
		var substance: int = request["substance"]
		var kind: int = request["kind"]
		var amount: int = request["amount"]
		var energy: int = request["energy"]
		assert(cell >= 0 and cell < s.cell_count, "LiqSpawn: a request's cell is off the grid")
		assert(cell >= previous, "LiqSpawn: the requests are not sorted by cell")
		assert(substance > 0 and substance < s.sub_cap, "LiqSpawn: a request's substance is not in the table")
		assert(kind >= 0 and kind < LiquidState.MERGE_KINDS, "LiqSpawn: a request's kind is not a kind")
		assert(amount > 0 and energy >= 0, "LiqSpawn: a request's amount or energy is out of range")
		assert(LiquidState.fits_word(amount) and LiquidState.fits_word(energy), "LiqSpawn: a request's word does not fit int32")
		if cell == previous:
			rank += 1
		else:
			rank = 0
		previous = cell
		var h := FixedMath.hash32(run_seed, tick, cell, rank)
		var words := PackedInt32Array()
		words.resize(LiquidConstants.PARTICLE_WORDS)
		words[LiquidConstants.W_POS_X] = (cell % s.width) * FixedMath.POS_ONE + (h & 0xFFFF)
		words[LiquidConstants.W_POS_Y] = (cell / s.width) * FixedMath.POS_ONE + ((h >> 16) & 0xFFFF)
		words[LiquidConstants.W_SUBSTANCE] = substance
		words[LiquidConstants.W_KIND] = kind
		words[LiquidConstants.W_AMOUNT] = amount
		words[LiquidConstants.W_ENERGY] = energy
		s.append_particle(words)
	if spawns.size() > 0:
		s.changed[s.flag] = 1
