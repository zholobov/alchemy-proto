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
## Per cell, in the walk's order: the mend of the size rule (below),
## then the merge, then the split pass.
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
## settle stage's (the settling design of 2026-11-23: S6's compression
## term, 7.4), and the size rule below mends and divides within the
## cell (its 6.11).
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
## here bounds a cell's count, and no design does: the settling design
## bounds what a cell keeps (7.4) and its size rule mends slivers and
## divides above SIZE_MAX_Q, three a cell a boundary (6.11), and neither
## caps the count. No law of the merge changes for the cost.
##
## The split (the clause in force; the size rule adds a second clause,
## below): while the cell holds fewer than SPLIT_BELOW live particles,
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
## at a later boundary (a slot a join of this walk frees is free only
## after the compaction that follows it). The amount and the position
## are motion words, so a mend, a merge or a split sets the changed flag
## through set_particle (R18), and run returns whether it mended, merged
## or split anything: that is new motion state no
## substep has mapped to itself, so LiquidTwinSolver.apply wakes the
## solver and marks the readback on it as it does on a remove or a spawn
## (ruling R29 of the plan's ledger, amending 6.4's list; exact P5).
##
## The size rule (settling design 2026-11-23, 6.11, the author's law
## under the controller's call C4; the settling plan's Tasks 10 and 14
## and its decision 5): Task 10 built the walk with the rule as a second
## entry beside the walk before it, and Task 14 folded the two into run,
## the one walk. Shares make sizes drift: the settle stage
## leaves slivers behind and grows particles past the size paint lays.
## Per cell, in the walk's order:
##   - The mend, whatever the cell's count: while the cell holds a
##     sliver that has a partner, the lowest-index such sliver joins its
##     lowest-index partner, into the lower index of the two, by the
##     merge's law of joining (_join). A sliver is a live particle under
##     SIZE_MIN_Q, a 64th of a cell; a partner is another live particle
##     of its key in the cell, before it or after it in the list, whose
##     amount with the sliver's is at most SIZE_MAX_Q, a quarter of a
##     cell. A sliver alone of its key in its cell stays (a film over a
##     full row is the pool's top layer and no fault), and so does one
##     whose every partner would pass the size.
##   - The merge in force, unchanged: above MERGE_ABOVE, pairs within
##     the spawn amount.
##   - The split pass, each particle of the list once in list order: a
##     particle splits by the split's law in force (_halve) when its
##     amount is above SIZE_MAX_Q, whatever the cell's count, or above
##     SPAWN_AMOUNT_Q while the cell, counted with the splits this pass
##     made, holds fewer than SPLIT_BELOW (the clause in force); only
##     while the pool has a free slot (R108), and at most SPLIT_BELOW -
##     1 a cell a boundary by the two clauses together, so that the
##     pool's reserve (liquids 6.7, R123) and the device's cover stand
##     as they are. What is left divides at a later boundary.
##   - The lone particle (settling amendment 3 of 2026-12-26, 5.9's S33,
##     which amends 6.11; its plan's Task F6), in the same pass, after
##     the two clauses above and inside the same cap and the same
##     free-slot test: a particle neither clause divides is divided, by
##     the split's own law (_halve), when all of these hold: its amount
##     is at least two slivers (2 * SIZE_MIN_Q = 32_768), so that
##     neither half is a sliver; the cell, with the divisions made in it
##     at this boundary, holds fewer than MERGE_ABOVE live particles, so
##     that the merge does not join the halves again; its kind is
##     KIND_LIQUID; no other live particle of the cell's list has its
##     key (one walk of the list); and it is not in flight (S4's test,
##     LiqSettlePair.in_flight, read on stage 3's fields as the last
##     substep that ran left them: no stage forms them at the boundary,
##     so a spawn into a sleeping pool is judged by the fields as they
##     stand, the same on the device). Why: the flat law of the settle
##     stage moves no whole particle past its optimum, and its share and
##     its crossing with change both need a second particle of the key,
##     so a particle alone of its key in its cell was the end of every
##     thin layer; divided, one half can cross. A falling stream's
##     particles are in flight and stay as they were spawned. The law is
##     the measured code (the `lone` clause of spike 7: tests/perf/
##     liquids/settling_spikes/spike-7/spike-4.diff), its conditions
##     asked in the code's order. Its divisions and the particles its
##     flight test alone refused are counted for a probe when run is
##     handed a tally (LiqSettleTally.lone_splits, lone_flight; the
##     spike's counters of those names); the counts feed nothing.
## A cell may mend, merge and split at one boundary. A mended particle
## is at most SIZE_MAX_Q, so the size clause leaves it, though the clause
## in force may halve it in a cell under SPLIT_BELOW, and S33 when it is
## left alone of its key; a half of the two clauses is at least 65_536
## and a half of S33 at least SIZE_MIN_Q, so none is a sliver and the
## mend and the division cannot feed each other. The rule moves nothing between cells: a join is within a
## cell's list and a half stays in its particle's cell (R91), so the
## mirror law of liquids 7.4 stands. Neither a mend nor a division
## changes a cell's fill or its class sums; each changes amounts, motion
## words, and run returns it with the merge's and the split's
## (R29). What the mend's search costs: it starts over after every
## join, as the merge's does, and weighs each sliver it meets against
## the list up to that sliver's first partner; a sliver that has no
## partner is weighed against the whole list at every search.
##
## The sink credit (settling design 6.9; word W_SINK_CREDIT). A join
## takes it among its means: the credit of the
## particle that remains is the amount-weighted mean of the two by
## orientation, as its velocity is, so a sliver joined to a particle in
## mid-passage leaves that particle's progress about where it was. Its
## two products, a credit by an amount, are under 2^36 in magnitude
## (settling design 7.3, N9: LiqSettleSink.merge_product_fits, asserted
## where they are formed), and the two credits are asserted in their
## range where they are read (LiqSettleSink.credit_fits), as the stage
## asserts a credit it reads. A split's half is a copy of its particle's
## words, the credit among them, as it copies the carries: both halves
## are the same matter at the same place in its passage. Two credits
## of 0, as particles the pace has not touched hold them, mean 0.

const SLOTS_ABOVE := LiquidConstants.MERGE_ABOVE
const SPLIT_BELOW := LiquidConstants.SPLIT_BELOW
## The salt of the split axis draw, the fourth word of its hash32 (design
## 5, P2: a constant apart from the spigot's and the spawns' draws).
const SPLIT_AXIS_SALT := 0x5157
## The words of a merge key, of the weighted means and of the sums.
const KEY_WORDS: Array[int] = [LiquidConstants.W_SUBSTANCE, LiquidConstants.W_KIND,
	LiquidConstants.W_SOLUTE_A, LiquidConstants.W_SOLUTE_B]
const MEAN_WORDS: Array[int] = [LiquidConstants.W_POS_X, LiquidConstants.W_POS_Y,
	LiquidConstants.W_VEL_X, LiquidConstants.W_VEL_Y, LiquidConstants.W_SINK_CREDIT]
const SUM_WORDS: Array[int] = [LiquidConstants.W_AMOUNT, LiquidConstants.W_ENERGY,
	LiquidConstants.W_SOLUTE_AMT_A, LiquidConstants.W_SOLUTE_AMT_B]


static func run(s: LiquidState, tick: int, run_seed: int, tally: LiqSettleTally = null) -> bool:
	## The boundary's walk with the size rule (settling design 6.11, and
	## S33 of amendment 3): per cell the mend, the merge, then the split
	## pass with the size clause and the lone particle's; returns whether
	## any cell mended, merged or split. tally, when given, takes S33's
	## two counts and feeds nothing.
	var reshaped := false
	for cell in range(s.cell_count):
		var first := s.cell_start[cell]
		var last := s.cell_start[cell + 1]
		reshaped = _mend(s, first, last) or reshaped
		var count := _live(s, first, last)
		if count > SLOTS_ABOVE:
			reshaped = _merge(s, first, last, count) or reshaped
			count = _live(s, first, last)
		if count > 0:
			reshaped = _split(s, cell, first, last, count, tick, run_seed, tally) or reshaped
	return reshaped


static func _live(s: LiquidState, first: int, last: int) -> int:
	## The live particles of the list (amount above 0).
	var count := 0
	for k in range(first, last):
		if s.particle(s.cell_particles[k], LiquidConstants.W_AMOUNT) > 0:
			count += 1
	return count


static func _mend(s: LiquidState, first: int, last: int) -> bool:
	## The mend of the size rule: the sliver pair (_sliver_pair), joined,
	## while one exists; returns whether any sliver joined.
	var mended := false
	while true:
		var pair := _sliver_pair(s, first, last)
		if pair.is_empty():
			break
		_join(s, pair[0], pair[1])
		mended = true
	return mended


static func _sliver_pair(s: LiquidState, first: int, last: int) -> PackedInt32Array:
	## The pair the mend takes, [i, j] with i < j, the lower index first
	## (it holds the joined particle): the lowest-index sliver of the
	## list that has a partner, with its lowest-index partner; empty when
	## no sliver has one. A sliver is a live particle under SIZE_MIN_Q; a
	## partner is another live particle of the list, of a lower index or
	## a higher, that shares its key and whose amount with the sliver's
	## is within the size, a_i + a_j <= SIZE_MAX_Q. A sliver without a
	## partner is passed over. The list is in ascending index order
	## (LiqCellLists), so the first met is the lowest.
	for ki in range(first, last):
		var i := s.cell_particles[ki]
		var a_i := s.particle(i, LiquidConstants.W_AMOUNT)
		if a_i == 0 or a_i >= LiquidConstants.SIZE_MIN_Q:
			continue
		for kj in range(first, last):
			var j := s.cell_particles[kj]
			var a_j := s.particle(j, LiquidConstants.W_AMOUNT)
			if kj == ki or a_j == 0:
				continue
			if a_i + a_j <= LiquidConstants.SIZE_MAX_Q and _same_key(s, i, j):
				return PackedInt32Array([i, j]) if ki < kj else PackedInt32Array([j, i])
	return PackedInt32Array()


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
	## Merges particle j into particle i: the sums, the weighted means
	## (the sink credit's among them, its two credits asserted in their
	## range as read and its two products under 2^36: N9), j dead. j
	## keeps its other words, its credit too, for compaction to drop.
	var a_i := s.particle(i, LiquidConstants.W_AMOUNT)
	var a_j := s.particle(j, LiquidConstants.W_AMOUNT)
	var total := a_i + a_j
	assert(LiqSettleSink.credit_fits(s.particle(i, LiquidConstants.W_SINK_CREDIT)) and LiqSettleSink.credit_fits(s.particle(j, LiquidConstants.W_SINK_CREDIT)),
		"LiqMergeSplit: a sink credit read at a join is outside -POS_ONE to POS_ONE (N9)")
	for word in MEAN_WORDS:
		var of_i := s.particle(i, word) * a_i
		var of_j := s.particle(j, word) * a_j
		assert(word != LiquidConstants.W_SINK_CREDIT or (LiqSettleSink.merge_product_fits(of_i) and LiqSettleSink.merge_product_fits(of_j)),
			"LiqMergeSplit: a sink credit times an amount is not under 2^36 at a join (N9)")
		s.set_particle(i, word, LiquidMath.div_oriented_i64(of_i + of_j, total))
	for word in SUM_WORDS:
		s.set_particle(i, word, s.particle(i, word) + s.particle(j, word))
		s.set_particle(j, word, 0)


static func _split(s: LiquidState, cell: int, first: int, last: int, count: int, tick: int, run_seed: int, tally: LiqSettleTally) -> bool:
	## The split pass of the size rule over a cell of `count` live
	## particles, each particle of the list once: one above SIZE_MAX_Q
	## splits, and one above SPAWN_AMOUNT_Q while the cell, with the
	## splits made here, holds fewer than SPLIT_BELOW (the clause in
	## force); else a lone particle (S33: _lone) splits unless it is in
	## flight (LiqSettlePair.in_flight, asked last and only of a
	## particle every other condition of S33 holds for); while the pool
	## has a free slot (R108) and until SPLIT_BELOW - 1 are made by the
	## three clauses together; returns whether any split. With a tally,
	## S33's divisions and the particles its flight test alone refused
	## are counted (lone_splits, lone_flight).
	var pos_word := _axis_word(cell, tick, run_seed)
	var made := 0
	for k in range(first, last):
		if made >= SPLIT_BELOW - 1 or s.free_slots() == 0:
			break
		var i := s.cell_particles[k]
		var amount := s.particle(i, LiquidConstants.W_AMOUNT)
		if amount > LiquidConstants.SIZE_MAX_Q or (amount > LiquidConstants.SPAWN_AMOUNT_Q and count + made < SPLIT_BELOW):
			_halve(s, i, pos_word)
			made += 1
		elif _lone(s, i, first, last, amount, count + made):
			if LiqSettlePair.in_flight(s, i):
				if tally != null:
					tally.lone_flight += 1
			else:
				_halve(s, i, pos_word)
				made += 1
				if tally != null:
					tally.lone_splits += 1
	return made > 0


static func _lone(s: LiquidState, i: int, first: int, last: int, amount: int, held: int) -> bool:
	## S33's conditions on particle i of the list, but the flight test:
	## its amount is two slivers or more (so that neither half is a
	## sliver), the cell, with the divisions made in it at this boundary
	## (`held`), holds fewer than MERGE_ABOVE (so that the merge does not
	## join the halves again), it is liquid, and no other live particle
	## of the list has its key (_alone_of_key); asked in that order, as
	## the measured code asks them.
	return (amount >= 2 * LiquidConstants.SIZE_MIN_Q and held < SLOTS_ABOVE
		and s.particle(i, LiquidConstants.W_KIND) == LiquidConstants.KIND_LIQUID and _alone_of_key(s, i, first, last))


static func _alone_of_key(s: LiquidState, i: int, first: int, last: int) -> bool:
	## Whether no other live particle of the cell's list shares particle
	## i's key (one walk of the list).
	for k in range(first, last):
		var j := s.cell_particles[k]
		if j != i and s.particle(j, LiquidConstants.W_AMOUNT) > 0 and _same_key(s, i, j):
			return false
	return true


static func _axis_word(cell: int, tick: int, run_seed: int) -> int:
	## The position word a cell's splits of this tick offset: one draw a
	## cell a tick (P2), 0 for x and 1 for y.
	var axis := FixedMath.hash32(run_seed, tick, cell, SPLIT_AXIS_SALT) & 1
	return LiquidConstants.W_POS_X if axis == 0 else LiquidConstants.W_POS_Y


static func _halve(s: LiquidState, i: int, pos_word: int) -> void:
	## The split's law on particle i: the new particle is a copy of its
	## words, the carries and the sink credit among them, with half of
	## each sum (floors; the odd quantum stays with i), offset by
	## SPLIT_OFFSET_Q on pos_word, forward when that place is inside the
	## particle's cell and backward otherwise (R91), appended at the end.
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
