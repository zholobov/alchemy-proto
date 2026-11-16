class_name LiqMergeSplit
extends RefCounted
## Merging and splitting at the tick boundary (liquids design 2026-11-02,
## 4 and 5; exact P2, P3, R1, R3; bounds B1 and B5; rulings R7, R10, R13,
## R75 and R78 of the plan's ledger): the particle density is kept near
## the target of eight per cell without creating or deleting matter. One
## serial walk per cell over its list, cell_particles[cell_start[c] ..
## cell_start[c + 1]) in ascending index order (LiqCellLists, run just
## before, after the spawns), counting its live particles (amount above
## 0; a dead one is absent, R10); the cells in index order (a dispatch of
## one thread per cell, whose appends go through the counter the GPU
## keeps atomically, the twin's cell order being the tie-break, P3).
##
## The merge: while the cell holds more than MERGE_ABOVE live particles,
## the lowest-index live particle that has a partner merges with its
## lowest-index partner, into the lower index. A partner is a live
## particle that shares substance, kind, solute_a and solute_b and whose
## amount with the first's does not exceed the spawn amount,
## SPAWN_AMOUNT_Q = FRAC_ONE / 8, the size particles are spawned at and
## the size above which the split divides one (rulings R75 and R78 of
## 2026-11-10, plan Task 15b). The merge as first built had no ceiling:
## under a spigot left on, the lowest index of a crowded cell absorbed
## tick after tick, a particle grew past a cell, out of the range
## design 4 gives an amount, 1 to FRAC_ONE, and its hop from one cell
## to the next emptied the one and overfilled the other. R75 held a
## pair's sum to a cell; that kept the range and still built lumps of
## up to a cell, eight times the target density's particle, and a
## merged particle above the spawn amount is a lump whose one hop
## moves its whole amount of fill. So the merge mends fragments and
## the split divides what is larger (R78). The amounts, the energies
## and the two solute amounts are summed (each sum a word, B1, asserted
## by set_particle, which holds the amount to its range as well), the
## position and the velocity become the amount-weighted means, (p_i *
## a_i + p_j * a_j) / (a_i + a_j) per axis, floored by orientation
## (LiquidMath.div_oriented_i64, B5, R13: a position's sum is
## non-negative and floors, a velocity's mirrors exactly), each product
## a position or a capped velocity times an amount, under 2^50 (R7), the
## remainder of the position staying with the lower index, which holds
## the merged particle; the higher index is dead at amount 0, energy 0
## and solute amounts 0; the lower index keeps its carries. When no pair
## shares a key within the spawn amount the cell stays as it is, above
## MERGE_ABOVE. A cell holding at most a cell of one key never does,
## and ends the boundary with at most 16 particles: seventeen with no
## pair within FRAC_ONE / 8 hold at least sixteen above FRAC_ONE / 16
## (two at or under it would be a pair), which is more than a cell,
## and no half arrives from a neighbour, a split's half staying in its
## particle's cell (below; ruling R91). A
## cell above the target fill may keep more than 16; its relief is the
## density correction's (the cell-fill premise is ruling R65's item).
## The bound is a key's: particles of different keys never pair, so a
## cell of three keys or more may keep more than 16 within a cell
## (fifteen of one key with no pair and one each of two others).
##
## What the search costs (ruling R124 of 2026-11-11; the safety item's
## part 3 of 2026-11-15 and its fix round). When no live particle of a
## cell has a partner the search here weighs every pair once and ends:
## n * (n - 1) / 2 steps for the cell's n particles (_lowest_pair passes
## nothing over). On the device one invocation of liq_merge_split's scan
## makes the same joins and passes over, without a scan, a particle too
## large to pair with the cell's least: its search is n * (n - 1) / 2
## steps too where nothing is passed over and nothing pairs, and at most
## 2n - 1 in a cell of one key alone with no pair (every particle but
## the least is passed over there). That bound is by reading the stage's
## merge_run (n steps of its outer walk and at most n - 1 of the least's
## one scan); it was not measured. Measured on the device (plan Task
## 21b), on water of half the spawn amount and a quantum each beside a
## quantum of mercury: 1024 in a cell, 523_776 steps, took 65 to 98 ms,
## and 4096, 8_386_560 steps, outlasted the second the Metal driver
## waits for a dispatch, which since the safety item's part 2 is a loud
## loss of the solver (LiquidGpuSolver.lost) and no longer a pool read
## back empty. Measured too (plan Task 22a): the most particles of one
## key the sandbox's size showed in a cell, under a stream of a cell a
## tick, is 93. Task 22a's figure for that cell, 4278 steps and about
## 0.5 to 0.75 ms, is an estimate and no measurement: n * (n - 1) / 2 at
## 93, timed by the figure at 1024. It is this function's search on such
## a cell; the device's on 93 of one key is at most 185 steps. Nothing
## here bounds a cell's count: what does is the settling redesign's to
## give, and no law of the merge changes for the cost.
##
## The split: while the cell holds fewer than SPLIT_BELOW live particles,
## the particles of its list are considered once each in index order,
## and one whose amount is above SPAWN_AMOUNT_Q splits: the new particle
## is a copy of its words with amount / 2, energy / 2 and each solute
## amount / 2 (floors; the odd quantum stays with the original, R1), the
## same velocity, substance, kind, solute ids and carries, and the
## position offset by SPLIT_OFFSET_Q on the axis FixedMath.hash32(
## run_seed, tick, cell, SPLIT_AXIS_SALT) & 1 chooses, 0 for x and 1 for
## y, one draw per cell per tick (P2): forward when that place is inside
## the particle's cell, backward otherwise (ruling R91 of 2026-11-11,
## plan Task 16b; SPLIT_OFFSET_Q is an eighth of a cell, so one of the
## two is inside). The half therefore stays in its particle's cell: it
## never lands in a neighbour, where an obstacle's push-out (stage 14,
## 6.8) would set it down on a wall's rim it never flowed over and the
## mirror law of 7.4 would fail at that hash point. It is appended
## at the end (the next index); the original keeps the rest. A half still
## above SPAWN_AMOUNT_Q splits again at the next boundary. A split
## appends a particle, so it happens only while the particle pool has a
## free slot (LiquidState.free_slots; ruling R108 of 2026-11-11, plan
## Task 21a: nothing appends past the pool), in this walk's order, the
## cells in index order and a cell's particles in list order; a split
## that finds no slot does not happen, changes nothing and is tried again
## at a later boundary (a slot a merge of this walk frees is free only
## after the compaction that follows it). The two
## branches exclude each other (a cell is not both above 16 and under 4).
## The amount and the position are motion words, so a merge or a split
## sets the changed flag through set_particle (R18), and run returns
## whether it merged or split anything: that is new motion state no
## substep has mapped to itself, so LiquidTwinSolver.apply wakes the
## solver and marks the readback on it as it does on a remove or a spawn
## (ruling R29 of the plan's ledger, amending 6.4's list; exact P5).

const SLOTS_ABOVE := LiquidConstants.MERGE_ABOVE
const SPLIT_BELOW := LiquidConstants.SPLIT_BELOW
## The salt of the split axis draw, the fourth word of its hash32 (design
## 5, P2: a constant apart from the spigot's and the spawns' draws).
const SPLIT_AXIS_SALT := 0x5157
## The words of a merge key, of the weighted means and of the sums.
const KEY_WORDS: Array[int] = [LiquidConstants.W_SUBSTANCE, LiquidConstants.W_KIND,
	LiquidConstants.W_SOLUTE_A, LiquidConstants.W_SOLUTE_B]
const MEAN_WORDS: Array[int] = [LiquidConstants.W_POS_X, LiquidConstants.W_POS_Y,
	LiquidConstants.W_VEL_X, LiquidConstants.W_VEL_Y]
const SUM_WORDS: Array[int] = [LiquidConstants.W_AMOUNT, LiquidConstants.W_ENERGY,
	LiquidConstants.W_SOLUTE_AMT_A, LiquidConstants.W_SOLUTE_AMT_B]


static func run(s: LiquidState, tick: int, run_seed: int) -> bool:
	## Merges the crowded cells and splits the sparse ones; returns whether
	## any cell merged or split.
	var reshaped := false
	for cell in range(s.cell_count):
		var first := s.cell_start[cell]
		var last := s.cell_start[cell + 1]
		var count := 0
		for k in range(first, last):
			if s.particle(s.cell_particles[k], LiquidConstants.W_AMOUNT) > 0:
				count += 1
		if count > SLOTS_ABOVE:
			reshaped = _merge(s, first, last, count) or reshaped
		elif count > 0 and count < SPLIT_BELOW:
			reshaped = _split(s, cell, first, last, count, tick, run_seed) or reshaped
	return reshaped


static func _merge(s: LiquidState, first: int, last: int, count: int) -> bool:
	## The lowest pair (_lowest_pair), joined, while the count is above
	## MERGE_ABOVE and a pair exists; returns whether any pair merged.
	var merged := false
	while count > SLOTS_ABOVE:
		var pair := _lowest_pair(s, first, last)
		if pair.is_empty():
			break
		_join(s, pair[0], pair[1])
		count -= 1
		merged = true
	return merged


static func _lowest_pair(s: LiquidState, first: int, last: int) -> PackedInt32Array:
	## The pair the merge takes, [i, j] with i < j: the lowest-index live
	## particle of the list that has a partner, with its lowest-index
	## partner; empty when no particle has one. A partner of i is a live
	## particle j of a higher index that shares substance, kind and solute
	## ids with it and whose amount with i's is within the spawn amount,
	## a_i + a_j <= SPAWN_AMOUNT_Q (rulings R75 and R78: the merged
	## particle holds a_i + a_j, at most the amount a particle is spawned
	## at, so far within a cell). An index without a partner is passed
	## over, not the end of the search: a particle too large for any
	## other leaves the later ones free to pair.
	for ki in range(first, last):
		var i := s.cell_particles[ki]
		var a_i := s.particle(i, LiquidConstants.W_AMOUNT)
		if a_i == 0:
			continue
		for kj in range(ki + 1, last):
			var j := s.cell_particles[kj]
			var a_j := s.particle(j, LiquidConstants.W_AMOUNT)
			if a_j == 0:
				continue
			if a_i + a_j <= LiquidConstants.SPAWN_AMOUNT_Q and _same_key(s, i, j):
				return PackedInt32Array([i, j])
	return PackedInt32Array()


static func _same_key(s: LiquidState, i: int, j: int) -> bool:
	## Whether particles i and j share substance, kind, solute_a and
	## solute_b.
	for word in KEY_WORDS:
		if s.particle(i, word) != s.particle(j, word):
			return false
	return true


static func _join(s: LiquidState, i: int, j: int) -> void:
	## Merges particle j into particle i: the sums, the weighted means,
	## j dead.
	var a_i := s.particle(i, LiquidConstants.W_AMOUNT)
	var a_j := s.particle(j, LiquidConstants.W_AMOUNT)
	var total := a_i + a_j
	for word in MEAN_WORDS:
		var mean := LiquidMath.div_oriented_i64(s.particle(i, word) * a_i + s.particle(j, word) * a_j, total)
		s.set_particle(i, word, mean)
	for word in SUM_WORDS:
		s.set_particle(i, word, s.particle(i, word) + s.particle(j, word))
		s.set_particle(j, word, 0)


static func _split(s: LiquidState, cell: int, first: int, last: int, count: int, tick: int, run_seed: int) -> bool:
	## Each particle of the list once: one above SPAWN_AMOUNT_Q splits
	## while the count is under SPLIT_BELOW and the pool has a free slot
	## (ruling R108); returns whether any split.
	var axis := FixedMath.hash32(run_seed, tick, cell, SPLIT_AXIS_SALT) & 1
	var pos_word := LiquidConstants.W_POS_X if axis == 0 else LiquidConstants.W_POS_Y
	var split := false
	for k in range(first, last):
		if count >= SPLIT_BELOW or s.free_slots() == 0:
			break
		var i := s.cell_particles[k]
		var amount := s.particle(i, LiquidConstants.W_AMOUNT)
		if amount <= LiquidConstants.SPAWN_AMOUNT_Q:
			continue
		var words := PackedInt32Array()
		words.resize(LiquidConstants.PARTICLE_WORDS)
		for w in range(LiquidConstants.PARTICLE_WORDS):
			words[w] = s.particle(i, w)
		for word in SUM_WORDS:
			var whole := s.particle(i, word)
			var half := whole / 2
			words[word] = half
			s.set_particle(i, word, whole - half)
		var forward := words[pos_word] + LiquidConstants.SPLIT_OFFSET_Q
		if forward >> FixedMath.POS_SHIFT == words[pos_word] >> FixedMath.POS_SHIFT:
			words[pos_word] = forward
		else:
			words[pos_word] -= LiquidConstants.SPLIT_OFFSET_Q
		s.append_particle(words)
		count += 1
		split = true
	return split
