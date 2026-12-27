class_name LiqSettle
extends RefCounted
## The settle stage, stage 14b (settling design 2026-11-23, 6.1's S1,
## 6.2's S2, 7.3's N5 and the call C11, as amendment 3 of 2026-12-26
## amends them: 5.2's S26; the amendment's plan, Tasks F4 and F6,
## decisions 2 to 4, rulings R406 and R409): the flat law, static and
## without state. Four phases a stage call, each a plan of every pair of
## cells of the phase and then an apply of every particle; amounts and
## whole particles pass between neighbouring cells by the descent of one
## potential (LiqSettlePotential) on pairs of cells that share no cell,
## so that a pool poured into a vessel comes to rest in a right state by
## generic laws on fills, densities, pressures and viscosities, with no
## rule for a situation. The substep calls it between advection and the
## free-surface conversion (LiquidTwinSolver).
##
## The law is the measured code: LiqSettleFlat.run and run_phase of
## spike 7 (tests/perf/liquids/settling_spikes/spike-7/spike-4.diff)
## under the candidate's switches. A pair's plan is LiqSettlePlan (the
## single transfers of S27, the exchanges of S29, the pace of S30, the
## loud pair's clauses of S31), a planned delivery LiqSettleDeliver
## (S28), the apply LiqSettleApply (S26, S32), the order words
## LiqSettleOrders. The tree's first law of this stage (S7's pass loop
## over valued candidates, with its whole moves, swaps, exchanges,
## shares and exchange shares) left with amendment 3 (2026-12-26, Task
## F6).
##
## What it reads and writes (S1). It reads the particles as advection
## left them, this substep's stage 3 fields (type, fill_all, dominant,
## formed before advection and written by no phase), this substep's
## stage 8 pressure p, the obstacle mask and the substance table. It
## writes particle words, through LiquidState.set_particle, so a changed
## motion word sets the changed flag and exact P5 stands; the per-cell
## lists it rebuilds before each phase; and the order words
## (LiquidState.settle_orders, a stage's working array: all zero outside
## a phase); nothing else. The lists it leaves are those of its last
## phase's start.
##
## Phases and pairs (S2). Four phases a run, in this order, the per-cell
## lists rebuilt before each (LiqCellLists.run: the phase before may have
## moved particles between cells):
##   phase 0  horizontal pairs, cell (x, y) with (x + 1, y), x even;
##   phase 1  the same, x odd;
##   phase 2  vertical pairs, cell (x, y) with (x, y + 1), y even;
##   phase 3  the same, y odd.
## a is the left cell of a horizontal pair and the upper cell of a
## vertical one, b the other; x runs to width - 2 and y to height - 2,
## so no pair leaves the grid or wraps a row. A pair is skipped when
## either cell is an obstacle or when neither holds a live particle
## (pair_runs), and the skip comes before the pair is asked anything: a
## pair of no live particle would read as gas alone and loud and has no
## class for the guard. The walk (pairs_of) and a pair's plan
## (LiqSettlePlan.run) both take the skip from the one predicate.
##
## One phase (run_phase; S26):
##   1. The order words are cleared, all of them (ruling R409; the
##      spike's `_op.fill(0)`): a plan ors its marks into them, so a
##      state saved, copied or woken with words left from another phase
##      plans as one whose words are clear.
##   2. The plan, one thread a pair of the phase (LiqSettlePlan.run),
##      over the pairs that run (pairs_of) in the order the flags name
##      (pairs_walked). The pairs of a phase share no cell and a plan
##      writes order words of its own two cells' particles alone, so
##      every order of the threads leaves the same words.
##   3. The apply, one thread a particle (LiqSettleApply.run), in the
##      order the same flags name. It carries each order out on its own
##      particle's words and clears the slot, so the order words are all
##      zero again when the phase ends (ruling R406).
##
## The order of the threads (the plan's decision 4; the spike's
## run_phase; exact S1 and the gate H6: a phase's result does not depend
## on the order its threads are taken in). No flag: the pairs in walk
## order, the particles ascending. REVERSED alone: the pairs' list
## reversed (pairs_of) and walked in order, the particles descending.
## SHUFFLED, with or without REVERSED: the pairs' list in walk order,
## walked in the seeded shuffle of the ascending order
## (LiqSettleOrders.order_of with the seed PAIR_SEED + phase), and the
## particles in theirs (LiqSettleApply.SEED + phase). The flags are the
## order test's and no law's; no other flag is taken (asserted).
##
## The gravity guard (N5; gravity_open) is read by a pair's plan once,
## on the pair as the phase found it, from the largest live amount in
## the pair, the out particles among them, the pair's densest class and
## the larger of its two fills (LiqSettlePotential.guard_open). A pair
## whose guard is closed plans its single transfers by the compression
## point alone and no exchange (LiqSettlePlan's header).
##
## Gas (S4, C11). Gas beside anything but gas is out of the pair and a
## bubble rises by stage 13b and the projection; a pair of gas alone
## takes part and is loud. Both are the pair's readings
## (LiqSettlePair.takes_part, loud), which the plan gates on.
##
## A tally (LiqSettleTally) counts for a probe and feeds no law: a stage
## handed none counts nothing and leaves the same words. With one, the
## books (books: amount and energy by substance, solute amount by
## solute) are taken before and after a stage call, and a call that did
## not keep them is counted in books_bad.

## run's flags: REVERSED walks each phase's pairs' list reversed and its
## particles descending (S2's order test).
const REVERSED := 1
## The flag for a shuffled order of the threads (settling amendment 3 of
## 2026-12-26, gate H6; its plan's decision 4): a seeded shuffle of a
## pass's threads (LiqSettleOrders.order_of), the spike's permutation
## and seeds, so that a shuffled run can be held to the spike's. With or
## without REVERSED it gives the shuffled order; REVERSED alone the
## reversed one.
const SHUFFLED := 4
## The seed of the pairs' walk in phase 0 (the spike's; a phase adds
## its number).
const PAIR_SEED := 7919
## The phases of a run, and the first of the two vertical ones.
const PHASES := 4
const VERTICAL_FROM := 2
## The runs of books: a substance's amount, its energy, and the amount of
## it held as a solute.
const BOOK_RUNS := 3


static func run(s: LiquidState, flags: int = 0, tally: LiqSettleTally = null) -> void:
	## A stage call (the header; S2 and S26): the four phases in order,
	## the per-cell lists rebuilt before each. With a tally, the books
	## are taken before and after and a difference is counted in
	## books_bad.
	var before := books(s) if tally != null else PackedInt64Array()
	for phase in range(PHASES):
		LiqCellLists.run(s)
		run_phase(s, phase, flags, tally)
	if tally != null and books(s) != before:
		tally.books_bad += 1


static func run_phase(s: LiquidState, phase: int, flags: int = 0, tally: LiqSettleTally = null) -> void:
	## One phase (the header): the order words cleared, the plan of each
	## pair that runs, in the flags' order, then the apply. The per-cell
	## lists must be current. No flag but REVERSED and SHUFFLED is taken
	## (asserted).
	assert((flags & ~(REVERSED | SHUFFLED)) == 0, "LiqSettle.run_phase: a flag that is neither REVERSED nor SHUFFLED")
	s.settle_orders.fill(0)
	var pairs := pairs_walked(s, phase, flags)
	for at in range(0, pairs.size(), 2):
		LiqSettlePlan.new(s, pairs[at], pairs[at + 1], phase < VERTICAL_FROM, tally).run()
	LiqSettleApply.run(s, phase, flags)


static func pair_walk(count: int, phase: int, flags: int) -> PackedInt32Array:
	## The order the plan's threads take a phase's list of count pairs
	## in, as indices into that list (the header): ascending, or under
	## SHUFFLED the seeded shuffle of the ascending order, with or
	## without REVERSED (which reverses the list and not this walk).
	return LiqSettleOrders.order_of(count, false, (flags & SHUFFLED) != 0, PAIR_SEED + phase)


static func pairs_walked(s: LiquidState, phase: int, flags: int) -> PackedInt32Array:
	## The pairs of the phase that run, [a, b, a, b, ...], in the order
	## their plans are taken (the header): the list pairs_of gives,
	## reversed under REVERSED alone, walked by pair_walk. The per-cell
	## lists must be current.
	var reversed := (flags & REVERSED) != 0
	var shuffled := (flags & SHUFFLED) != 0
	var listed := pairs_of(s, phase, reversed and not shuffled)
	var walked := PackedInt32Array()
	for at in pair_walk(listed.size() / 2, phase, flags):
		walked.append(listed[2 * at])
		walked.append(listed[2 * at + 1])
	return walked


static func pairs_of(s: LiquidState, phase: int, reversed: bool) -> PackedInt32Array:
	## The pairs of the phase that run, [a, b, a, b, ...], in walk order:
	## a horizontal phase row by row and in a row by x, a vertical one row
	## by row and in a row by x; reversed, the same pairs in the opposite
	## order, each still [a, b]. The per-cell lists must be current: a
	## pair is in the list when neither cell is an obstacle and one of
	## them holds a live particle (pair_runs).
	assert(phase >= 0 and phase < PHASES, "LiqSettle.pairs_of: the phase is not 0 to 3")
	var parity := phase & 1
	var forward := PackedInt32Array()
	if phase < VERTICAL_FROM:
		for y in range(s.height):
			for x in range(parity, s.width - 1, 2):
				var a := y * s.width + x
				if pair_runs(s, a, a + 1):
					forward.append(a)
					forward.append(a + 1)
	else:
		for y in range(parity, s.height - 1, 2):
			for x in range(s.width):
				var a := y * s.width + x
				if pair_runs(s, a, a + s.width):
					forward.append(a)
					forward.append(a + s.width)
	if not reversed:
		return forward
	var backward := PackedInt32Array()
	for at in range(forward.size() - 2, -1, -2):
		backward.append(forward[at])
		backward.append(forward[at + 1])
	return backward


static func pair_runs(s: LiquidState, a: int, b: int) -> bool:
	## S2's skip, the one predicate of the walk and of the plan: a pair
	## runs when neither of its cells is an obstacle and at least one
	## holds a live particle (amount above 0; a dead particle is listed
	## until the boundary's compaction and is absent to the stage). The
	## per-cell lists must be current.
	if s.obstacle[a] == 1 or s.obstacle[b] == 1:
		return false
	return _holds_live(s, a) or _holds_live(s, b)


static func gravity_open(pair: LiqSettlePair) -> bool:
	## N5's guard of the pair as it stands when its plan begins:
	## LiqSettlePotential.guard_open of the largest live amount in the
	## pair's two cells (the out particles among them: they stand in the
	## fills), the pair's densest class and the larger of the two fills.
	## The pair holds a live particle (S2's skip came first), so it has a
	## class. The densest class is the pair's as it stands (ruling R183):
	## rho's first, which holds a live amount in one of the two cells
	## (LiqSettlePair asserts it where it forms the sums), so a pair
	## formed anew on the state reads the same guard.
	assert(not pair.rho.is_empty(), "LiqSettle.gravity_open: a pair of no live particle is asked its guard (S2's skip comes first)")
	var x_hi := 0
	for side in range(2):
		for i in pair.members(side):
			x_hi = maxi(x_hi, pair.amount_of(i))
	return LiqSettlePotential.guard_open(x_hi, pair.rho[0], maxi(pair.fill_a, pair.fill_b))


static func books(s: LiquidState) -> PackedInt64Array:
	## The books of a state, for a probe and the tally (the gate G3's
	## measure): for each substance id of the table its amount over every
	## particle, its energy over every particle, and the amount of it held
	## as a solute in either solute slot; three runs of sub_cap entries,
	## [amount by substance, energy by substance, solute amount by solute
	## id]. The stage moves matter and never makes or loses any, so a run
	## leaves them as they were.
	var sums := PackedInt64Array()
	sums.resize(BOOK_RUNS * s.sub_cap)
	for i in range(s.live):
		var substance := s.particle(i, LiquidConstants.W_SUBSTANCE)
		sums[substance] += s.particle(i, LiquidConstants.W_AMOUNT)
		sums[s.sub_cap + substance] += s.particle(i, LiquidConstants.W_ENERGY)
		sums[2 * s.sub_cap + s.particle(i, LiquidConstants.W_SOLUTE_A)] += s.particle(i, LiquidConstants.W_SOLUTE_AMT_A)
		sums[2 * s.sub_cap + s.particle(i, LiquidConstants.W_SOLUTE_B)] += s.particle(i, LiquidConstants.W_SOLUTE_AMT_B)
	return sums


static func _holds_live(s: LiquidState, cell: int) -> bool:
	## Whether the cell's list holds a particle with an amount above 0.
	for at in range(s.cell_start[cell], s.cell_start[cell + 1]):
		if s.particle(s.cell_particles[at], LiquidConstants.W_AMOUNT) > 0:
			return true
	return false
