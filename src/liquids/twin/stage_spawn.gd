class_name LiqSpawn
extends RefCounted
## The boundary's spawns (liquids design 2026-11-02, 4, 5, 7.3; exact P2,
## P3; bound B1; ruling R79 of the plan's ledger): the cell world's sorted
## spawn requests ({cell, substance, kind, amount, energy},
## CellWorld.sort_spawn_requests' order, by cell first) are appended in
## order after the edits and compaction, each as particles within a cell
## (expand): a request of amount A enters as n = (A + FRAC_ONE - 1) /
## FRAC_ONE particles, one when A is at most a cell, its amount and its
## energy each divided in n equal parts with the odd quanta one each to
## the lowest ranks (part_of). Design 4 gives a particle at most a cell,
## and the gas pass's trap may request more than a cell of a closed
## cell's gas (ruling R79 of 2026-11-10, plan Task 15b; a request was one
## particle before it, and one above a cell stopped on the amount's
## guard). A particle sits at the position cell_x * POS_ONE + (h &
## 0xFFFF), cell_y * POS_ONE + ((h >> 16) & 0xFFFF) for h =
## FixedMath.hash32(run_seed, tick, cell, k), k the particle's rank
## within its cell (0 for the first particle appended in a cell at this
## boundary, counting up over a request's parts and over the cell's
## later requests), the two fractions under POS_ONE so the particle is
## inside its cell (P2: the hash is the one random source, and a replay
## spawns the same particles); velocity 0, carries 0, solutes 0 and the
## request's substance and kind. The matter and its energy left the cell
## world's books as the request was made (7.3), and the next build
## returns them through the merge. A spawn appends a particle, a changed
## state, so the stage sets the changed flag when it appended anything
## (the apply wakes the solver on a spawn, 6.4). The GPU appends through
## an atomic counter and the twin's list order is the tie-break (P3);
## its driver uploads expand's entries, one per particle. Every appended
## word is asserted to fit (B1) before it is packed, as LiqSpigot does;
## the list's order by cell is asserted, since the ranks depend on it.


static func expand(spawns: Array[Dictionary]) -> Array[Dictionary]:
	## The particles the sorted requests enter as, one entry per particle
	## in the order of the appends: {cell, substance, kind, amount, energy,
	## rank}. A pure function of the request list (no state, no hash, the
	## list unchanged), so the twin and the GPU's driver form the same
	## particles from it. A request of amount A gives n = (A + FRAC_ONE -
	## 1) / FRAC_ONE entries (ruling R79), its amount and its energy
	## divided by part_of, so every entry holds 1 to FRAC_ONE; the rank
	## counts the entries of a cell from 0, across the cell's requests.
	## Asserted, since the ranks and the parts depend on them: the list's
	## order by cell, and each request's amount above 0 and energy at
	## least 0.
	var entries: Array[Dictionary] = []
	var previous := -1
	var rank := 0
	for request in spawns:
		var cell: int = request["cell"]
		var amount: int = request["amount"]
		var energy: int = request["energy"]
		assert(cell >= previous, "LiqSpawn: the requests are not sorted by cell")
		assert(amount > 0 and energy >= 0, "LiqSpawn: a request's amount or energy is out of range")
		if cell != previous:
			rank = 0
		previous = cell
		var parts := (amount + FixedMath.FRAC_ONE - 1) / FixedMath.FRAC_ONE
		for k in range(parts):
			entries.append({
				"cell": cell, "substance": request["substance"], "kind": request["kind"],
				"amount": part_of(amount, parts, k), "energy": part_of(energy, parts, k), "rank": rank,
			})
			rank += 1
	return entries


static func part_of(whole: int, parts: int, k: int) -> int:
	## Part k, from 0, of a word divided in `parts` equal parts with the
	## odd quanta one each to the lowest: whole / parts, and one more when
	## k < whole % parts, so the parts sum to the whole (the split's law
	## of halves for n parts; the whole is at least 0, so the quotient is a
	## floor).
	return whole / parts + (1 if k < whole % parts else 0)


static func run(s: LiquidState, spawns: Array[Dictionary], tick: int, run_seed: int) -> void:
	## Appends the requests' particles (expand) in order.
	for entry in expand(spawns):
		var cell: int = entry["cell"]
		var substance: int = entry["substance"]
		var kind: int = entry["kind"]
		var amount: int = entry["amount"]
		var energy: int = entry["energy"]
		var rank: int = entry["rank"]
		assert(cell >= 0 and cell < s.cell_count, "LiqSpawn: a request's cell is off the grid")
		assert(substance > 0 and substance < s.sub_cap, "LiqSpawn: a request's substance is not in the table")
		assert(kind >= 0 and kind < LiquidState.MERGE_KINDS, "LiqSpawn: a request's kind is not a kind")
		assert(LiquidState.fits_word(amount) and LiquidState.fits_word(energy), "LiqSpawn: a request's word does not fit int32")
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
