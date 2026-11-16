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
##
## The pool's bound (ruling R108 of 2026-11-11, plan Task 21a): the
## particle pool holds LiquidState.capacity slots and nothing appends
## past it. The entries are taken in their order while the pool has a
## free slot (LiquidState.free_slots, read after the compaction that
## precedes the spawns); the first that finds none is refused and every
## entry after it with it, so the refused ones are the tail of the list,
## and run returns how many it took. Nothing of a refused entry is
## appended and nothing of it is lost: its matter and energy stay handed
## in the bridge's books, the readback carries the count taken
## (BridgeReadback.spawns_taken) and the bridge hands the tail again at
## the next tick (LiquidBridge). The ranks, and so the hashed positions,
## of the entries taken are the ones they had: a refused tail changes no
## particle that was appended.
##
## The work's bound (ruling R137 of 2026-11-12, the safety item): a
## request is as many entries as it holds cells, and nothing bounds a
## request's amount (the gas pass's trap hands a closed cell's gas whole,
## the powder pass a portion whole), so no caller forms the entries of a
## request list whole. expand takes a limit and forms the first `limit`
## entries and no more: the pool's free slots here (entries_for, which run
## iterates: an entry is taken only while a slot is free, so no entry past
## them can be), the pool's capacity on the GPU solver's CPU side and in
## the bridge (an entry behind as many as the pool has slots is refused
## whatever the pool holds). What lies behind the limit is not lost and
## not formed: rest_of gives it as the rest of each request, a row a
## request, which the bridge keeps waiting (LiquidBridge._keep_waiting)
## and hands again; a rest expands into the very parts it was the sum of.
## A request the pool takes whole is formed as it always was. The limit is
## a parameter no caller can leave out (ruling R149 of 2026-11-12); the
## law's whole expansion is asked for by name, NO_LIMIT, which the tests
## that hold the law do and no source under src does (the static guards
## hold that: the name stands in no code line under src but its
## definition, ruling R152).

## The limit that is none: expand forms every entry and rest_of, past no
## limit, gives no row (the two read it in one sense; any limit below 0
## is taken as it).
const NO_LIMIT := -1


static func expand(spawns: Array[Dictionary], limit: int) -> Array[Dictionary]:
	## The particles the sorted requests enter as, one entry per particle
	## in the order of the appends: {cell, substance, kind, amount, energy,
	## rank}; the first `limit` of them, or all with NO_LIMIT (ruling
	## R137: the work is bounded by what the pool can take). A pure
	## function of the request list and the limit (no state, no hash, the
	## list unchanged), so the twin and the GPU's driver form the same
	## particles from it. A request of amount A gives n = (A + FRAC_ONE -
	## 1) / FRAC_ONE entries (ruling R79), its amount and its energy
	## divided by part_of, so every entry holds 1 to FRAC_ONE; the rank
	## counts the entries of a cell from 0, across the cell's requests.
	## Asserted, since the ranks and the parts depend on them, for every
	## request of the list whether or not an entry of it is formed: the
	## list's order by cell, and each request's amount above 0 and energy
	## at least 0. It is expand_from from the expansion's first entry.
	return expand_from(spawns, 0, limit)


static func expand_from(spawns: Array[Dictionary], first: int, limit: int) -> Array[Dictionary]:
	## The entries of expand(spawns, limit) from the place `first` on, the
	## ones before it not formed (plan Task 22b: the bridge keeps the
	## entries the pool may refuse, those behind the ones sure of a slot,
	## and formed the sure ones only to drop them, up to the pool's
	## capacity in dictionaries). Entry k of the result is entry first + k
	## of expand's, with the rank it has there: the ranks and the places
	## are counted over the entries passed by as over the ones formed,
	## and every request is asserted as expand asserts it. A `first` at
	## or past the entries the limit leaves gives none; `first` is at
	## least 0.
	assert(first >= 0, "LiqSpawn.expand_from: a negative first place")
	var entries: Array[Dictionary] = []
	var previous := -1
	var rank := 0
	var place := 0
	for request in spawns:
		var cell: int = request["cell"]
		var amount: int = request["amount"]
		var energy: int = request["energy"]
		assert(cell >= previous, "LiqSpawn: the requests are not sorted by cell")
		assert(amount > 0 and energy >= 0, "LiqSpawn: a request's amount or energy is out of range")
		if cell != previous:
			rank = 0
		previous = cell
		var parts := parts_of(amount)
		var within := parts if limit < 0 else mini(parts, limit - place)
		var passed := clampi(first - place, 0, within)
		rank += passed
		place += passed
		for k in range(passed, within):
			entries.append({
				"cell": cell, "substance": request["substance"], "kind": request["kind"],
				"amount": part_of(amount, parts, k), "energy": part_of(energy, parts, k), "rank": rank,
			})
			rank += 1
			place += 1
	return entries


static func rest_of(spawns: Array[Dictionary], limit: int) -> Array[Dictionary]:
	## What lies behind the first `limit` entries of the requests'
	## expansion, without forming it (ruling R137): a row {cell, substance,
	## kind, amount, energy} for each request with a part past the limit,
	## in the list's order: the request whole when none of its parts is
	## within the limit, else the sum of its parts past it, its amount and
	## its energy each less the sum of the parts within (sum_of_parts). A
	## rest row expands into the parts it was the sum of: the m parts past
	## the limit of a request of n hold more than m - 1 cells and at most
	## m, so they are m parts again, and a request's odd quanta stand at
	## its lowest ranks, so the tail keeps the ones it had as its own
	## lowest. Empty when the limit takes every entry, and so with
	## NO_LIMIT, past which nothing lies.
	var rest: Array[Dictionary] = []
	if limit < 0:
		return rest
	var before := 0
	for request in spawns:
		var amount: int = request["amount"]
		var energy: int = request["energy"]
		var parts := parts_of(amount)
		var within := clampi(limit - before, 0, parts)
		before += parts
		if within < parts:
			rest.append({
				"cell": request["cell"], "substance": request["substance"], "kind": request["kind"],
				"amount": amount - sum_of_parts(amount, parts, within), "energy": energy - sum_of_parts(energy, parts, within),
			})
	return rest


static func parts_of(amount: int) -> int:
	## The particles a request of `amount` enters as (ruling R79): (amount
	## + FRAC_ONE - 1) / FRAC_ONE, one for an amount of at most a cell.
	return (amount + FixedMath.FRAC_ONE - 1) / FixedMath.FRAC_ONE


static func entries_of(spawns: Array[Dictionary]) -> int:
	## The number of entries expand gives for the requests, the sum of
	## their parts_of, without forming them and in any order of the list:
	## what the tick counts against the pool's room before the list is
	## sorted (ruling R108; CellTick._spigot_of_tick).
	var count := 0
	for request in spawns:
		var amount: int = request["amount"]
		count += parts_of(amount)
	return count


static func part_of(whole: int, parts: int, k: int) -> int:
	## Part k, from 0, of a word divided in `parts` equal parts with the
	## odd quanta one each to the lowest: whole / parts, and one more when
	## k < whole % parts, so the parts sum to the whole (the split's law
	## of halves for n parts; the whole is at least 0, so the quotient is a
	## floor).
	return whole / parts + (1 if k < whole % parts else 0)


static func sum_of_parts(whole: int, parts: int, count: int) -> int:
	## The sum of the first `count` parts of a word divided in `parts`
	## (part_of): count * (whole / parts), and one more for each of them
	## that holds an odd quantum, min(count, whole % parts).
	return count * (whole / parts) + mini(count, whole % parts)


static func entries_for(s: LiquidState, spawns: Array[Dictionary]) -> Array[Dictionary]:
	## The entries run forms for the state: the first free_slots of the
	## requests' expansion and no more (ruling R137: each entry taken
	## fills a slot, so none past them could be taken, and a request of
	## very many cells costs the pool's room and no more). A function of
	## its own so that the limit is held from above, by its length (ruling
	## R152 of 2026-11-12): a larger limit changes no result of run, which
	## takes an entry only while a slot is free, so nothing run returns or
	## writes could show it.
	return expand(spawns, s.free_slots())


static func run(s: LiquidState, spawns: Array[Dictionary], tick: int, run_seed: int) -> int:
	## Appends the requests' particles in order while the pool has a free
	## slot (ruling R108) and returns how many it appended: the entries
	## from that count on are refused. The entries are entries_for's, the
	## first free_slots of the expansion (ruling R137), and run expands
	## nothing itself.
	var taken := 0
	for entry in entries_for(s, spawns):
		if s.free_slots() == 0:
			break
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
		taken += 1
	if taken > 0:
		s.changed[s.flag] = 1
	return taken
