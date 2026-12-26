class_name LiqSettle
extends RefCounted
## The settle stage, stage 14b (settling design 2026-11-23, 6.1's S1,
## 6.2's S2, 6.5's S7 to S9, 6.6's S10 to S14, 6.7's S15, 6.8's S17,
## 6.9's S18, 7.3's N5 and the call C11; plan Tasks 4 to 9): the phases,
## their pairs and the passes of a pair, static and without state. Whole
## particles move between neighbouring cells, the remainder under one
## particle passes as a share, two classes pass through each other
## between full cells as an exchange share, and an irregular amount
## passes through full cells as an exchange with change, by the descent
## of one potential
## (LiqSettlePotential) on pairs of cells that share no cell, so that a
## pool poured into a vessel comes to rest in a right state by generic
## laws on fills, densities, pressures and viscosities, with no rule for
## a situation. It stands alone for now: its law tests call it and no
## substep does (the plan's Task 14 wires it in between advection and
## the free-surface conversion).
##
## What it reads and writes (S1). It reads the particles as advection
## left them, this substep's stage 3 fields (type, fill_all, dominant,
## formed before advection and written by no phase), this substep's
## stage 8 pressure p, the obstacle mask and the substance table. It
## writes particle words, through LiquidState.set_particle, so a changed
## motion word sets the changed flag and exact P5 stands, and the
## per-cell lists it rebuilds before each phase; nothing else. The lists
## it leaves are those of its last phase's start.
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
## class for the guard. The walk (pairs_of) and run_pair both take the
## skip from the one predicate.
##
## The pairs of a phase share no cell, and a pair reads and writes only
## its own two cells' particles and reads fields no phase writes, so a
## phase's result does not depend on the order its pairs are taken in
## (exact S1; the gate H6). REVERSED walks every phase's pairs in the
## opposite order and must leave the same words: it is the switch of
## that test and nothing else.
##
## The passes of a pair (S7). A pair makes up to SETTLE_PASS_CAP = 32
## passes in a phase. Each pass (choose) reads the gravity guard, values
## every candidate on the pair as it stands (LiqSettlePair keeps the
## fills and the class sums current) and offers them to one
## LiqSettleChoice in S7's order; the least value stands, if it is
## strictly under (0, 0), ties with the first, and is applied (apply). A
## pass that finds none ends the pair. The candidates of this build,
## in S7's order: the whole moves (LiqSettleWhole.moves), the swaps
## (swaps), S8's exchanges of one for many and, after the tries of each
## particle and class, its exchange with change of S17 (exchanges),
## S10's shares (LiqSettleShare.shares) and S15's exchange shares
## (exchange_shares), which are asked last. An exchange with change and
## an exchange share form a candidate only when the best so far leaves
## compression as it is. A move is applied by LiqSettlePair.cross,
## the particle landing at its mirror across the shared face, seated
## (S9); a swap by LiqSettlePair.swap, the two particles exchanging
## their places, both seated; an exchange as crossings, its single
## particle one way and each particle of its group the other, each to
## its own mirror; an exchange with change as an exchange's crossings,
## its single particle and the m - 1 of its group, and then one share
## (LiqSettlePair.pass_amount, S14) of the remainder from the group's
## next particle to its receiver, neither of which moves; a share by
## LiqSettleShare.take, an amount passing
## from one particle to another of its key with no particle moved
## (S14), its key marked paced in the pair when its liquid is thicker
## than SHARE_PACE_Q (S12); an exchange share by LiqSettleShare.
## take_exchange, as two shares of one amount, one each way, both keys
## marked when the thicker of the two liquids is paced (S15). Every
## candidate taken lowers the pair's potential strictly, so a pair's
## passes end with or without the cap.
##
## The sink pace (S18; LiqSettleSink, held by the pair it acts in as its
## sink: a vertical pair of more than one class). There a swap, a try of
## an exchange or an exchange with change that leaves compression as it
## is and descends is a candidate only when its holder, the upper cell's
## particle in it, holds a credit of a cell; the builders ask the pace
## where they value such a candidate while the best so far leaves
## compression as it is (ruling R186: behind a relief nothing is asked)
## and do not offer one that waits, and an exchange share's amount is
## held to the pace's cap. What the
## stage does of it is in run_pair: when the candidate it takes is paced
## (LiqSettleSink.holder_of names its holder on the pair as it stands,
## so it is read before the candidate is applied), the holder pays; and
## at the pair's end, whatever was taken, the pace is finished: each
## holder's credit is stored and every other particle that was in the
## upper cell at the pair's start is stored 0 (LiqSettleSink.finish).
## The stores are of particle words through LiquidState.set_particle,
## and the credit is a motion word, so a pair in which a passage waits
## sets the changed flag by its grown credit and a pool with a passage
## pending stays awake (design 6.1, 6.9), with no flag set by hand.
##
## The gravity guard (N5), read at the start of each pass (gravity_open)
## from the largest live amount in the pair, the out particles among
## them, the pair's densest class and the larger of its two fills
## (LiqSettlePotential.guard_open), each as the pair stands at that
## pass (the classes: ruling R183, LiqSettlePair's header). An open
## pass forms gravity changes, each then under 2^62. A closed pass runs
## as a loud pair whose gravity changes read 0: only a candidate that
## lowers compression strictly is taken, least dcomp first, ties to the
## first; a share's gravity point reads 0; there are no exchanges and
## no exchanges with change (a try's gravity is what the guard bounds);
## and there are no exchange shares. Every builder gates its own closed
## pass (ruling R182): choose asks each whatever the guard and hands it
## the guard it read. Relief is never guarded; sorting and levelling in
## that pair wait until the crowding has gone.
##
## Gas (S4, C11). Gas beside anything but gas is out of the pair and a
## bubble rises by stage 13b and the projection; a pair of gas alone
## takes part and is loud, so a cell over-full by gas alone is relieved
## and nothing else is done to it. Both are the pair's readings
## (LiqSettlePair.takes_part, loud); the candidates' builders gate on
## them.
##
## PLAIN values every candidate, without the deduplication of equal
## candidates that the builders otherwise make (the plan's decision 2):
## the two walks take the same candidates and leave the same words, the
## sink credits among them. A tally (LiqSettleTally) counts for a probe
## and feeds no law: a stage handed none counts nothing and leaves the
## same words.

## run's flags: REVERSED walks each phase's pairs in the opposite order
## (S2's order test); PLAIN values every candidate (no deduplication).
const REVERSED := 1
const PLAIN := 2
## The flag for a shuffled order of the flat law's threads (settling
## amendment 3 of 2026-12-26, gate H6; its plan's decision 4): a seeded
## shuffle of a pass's threads (LiqSettleOrders.order_of), the spike's
## permutation and seeds, so that a shuffled run can be held to the
## spike's. With or without REVERSED it gives the shuffled order;
## REVERSED alone the reversed one. The flat law's passes read it
## (LiqSettleApply.run); this stage's own run_phase does not take it.
const SHUFFLED := 4
## The phases of a run, and the first of the two vertical ones.
const PHASES := 4
const VERTICAL_FROM := 2
## The runs of books: a substance's amount, its energy, and the amount of
## it held as a solute.
const BOOK_RUNS := 3


static func run(s: LiquidState, flags: int = 0, tally: LiqSettleTally = null) -> void:
	## S2: the four phases in order, the per-cell lists rebuilt before
	## each. With a tally, the books are taken before and after and a
	## difference is counted in books_bad.
	var before := books(s) if tally != null else PackedInt64Array()
	for phase in range(PHASES):
		LiqCellLists.run(s)
		run_phase(s, phase, flags, tally)
	if tally != null and books(s) != before:
		tally.books_bad += 1


static func run_phase(s: LiquidState, phase: int, flags: int = 0, tally: LiqSettleTally = null) -> void:
	## One phase: each of its pairs that runs, in walk order, or in the
	## opposite order under REVERSED. The per-cell lists must be current.
	## The pairs share no cell, so the list taken at the phase's start is
	## the list of the pairs that run whatever an earlier pair did.
	assert((flags & ~(REVERSED | PLAIN)) == 0, "LiqSettle.run_phase: a flag that is neither REVERSED nor PLAIN")
	var pairs := pairs_of(s, phase, (flags & REVERSED) != 0)
	for at in range(0, pairs.size(), 2):
		run_pair(s, pairs[at], pairs[at + 1], phase < VERTICAL_FROM, flags, tally)


static func run_pair(s: LiquidState, a: int, b: int, horizontal: bool, flags: int = 0, tally: LiqSettleTally = null) -> void:
	## The passes of one pair, a and its right neighbour b (horizontal) or
	## its lower one, both on the grid (LiqSettlePair asserts the
	## adjacency), the per-cell lists current. A pair S2 skips is left as
	## it is, before anything is read of it. Else up to SETTLE_PASS_CAP
	## passes: each chooses the least candidate on the pair as it stands
	## and applies it, and a pass that finds none ends the pair. In a
	## pair the sink pace acts in (pair.sink != null, S18): the holder of
	## a paced candidate that is taken pays, read on the pair as it
	## stands before the candidate is applied (LiqSettleSink.holder_of;
	## -1 for a candidate that is not paced), and when the passes have
	## ended the pace is finished, which stores the credits (the header).
	## With a tally: the candidates taken by kind, the pair counted
	## capped when it took one in every pass, the pair counted waiting
	## when a paced candidate waited in it, and the pair's valuations
	## over all its passes held against the most so far; and, when the
	## tally watches a particle that is live in one of the pair's two
	## cells at its start, the watch's counts (LiqSettleTally's header):
	## the pair-phase, whether the pair was loud, and whether the
	## particle changed cell by a paced candidate and by one that is not
	## paced, read from its cell before and after each candidate is
	## applied. The watch reads and stores no word of the state.
	if not pair_runs(s, a, b):
		return
	var pair := LiqSettlePair.new(s, a, b, horizontal)
	var plain := (flags & PLAIN) != 0
	var watched := -1
	if tally != null and tally.watched >= 0 and tally.watched < s.live and s.particle(tally.watched, LiquidConstants.W_AMOUNT) > 0:
		var at := s.cell_of_particle(tally.watched)
		if at == a or at == b:
			watched = tally.watched
	var by_paced := false
	var by_unpaced := false
	var taken := 0
	var valued := 0
	while taken < LiquidConstants.SETTLE_PASS_CAP:
		var best := choose(pair, s, plain, tally)
		valued += best.valued
		if best.kind == LiqSettleChoice.NONE:
			break
		var holder := LiqSettleSink.holder_of(pair, best)
		if holder >= 0:
			pair.sink.pay(holder)
		var from := s.cell_of_particle(watched) if watched >= 0 else -1
		apply(pair, s, best)
		if watched >= 0 and s.cell_of_particle(watched) != from:
			if holder >= 0:
				by_paced = true
			else:
				by_unpaced = true
		if tally != null:
			tally.taken[best.kind] += 1
		taken += 1
	if pair.sink != null:
		pair.sink.finish()
		if tally != null and pair.sink.waited:
			tally.waits += 1
	if tally != null:
		if taken == LiquidConstants.SETTLE_PASS_CAP:
			tally.pairs_capped += 1
		tally.valuations_most = maxi(tally.valuations_most, valued)
		if watched >= 0:
			tally.watch_pairs += 1
			if pair.loud:
				tally.watch_loud += 1
			if by_paced:
				tally.watch_paced += 1
			if by_unpaced:
				tally.watch_unpaced += 1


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
	## S2's skip, the one predicate of the walk and of run_pair: a pair
	## runs when neither of its cells is an obstacle and at least one
	## holds a live particle (amount above 0; a dead particle is listed
	## until the boundary's compaction and is absent to the stage). The
	## per-cell lists must be current.
	if s.obstacle[a] == 1 or s.obstacle[b] == 1:
		return false
	return _holds_live(s, a) or _holds_live(s, b)


static func gravity_open(pair: LiqSettlePair) -> bool:
	## N5's guard for the pass about to run on the pair as it stands:
	## LiqSettlePotential.guard_open of the largest live amount in the
	## pair's two cells (the out particles among them: they stand in the
	## fills), the pair's densest class and the larger of the two fills.
	## The pair holds a live particle (S2's skip came first), so it has a
	## class. The densest class is the pair's as it stands (ruling R183):
	## rho's first, which holds a live amount in one of the two cells at
	## every pass (LiqSettlePair asserts it wherever it forms the sums), so
	## a pair formed anew on the state reads the same guard.
	assert(not pair.rho.is_empty(), "LiqSettle.gravity_open: a pair of no live particle is asked its guard (S2's skip comes first)")
	var x_hi := 0
	for side in range(2):
		for i in pair.members(side):
			x_hi = maxi(x_hi, pair.amount_of(i))
	return LiqSettlePotential.guard_open(x_hi, pair.rho[0], maxi(pair.fill_a, pair.fill_b))


static func choose(pair: LiqSettlePair, s: LiquidState, plain: bool, tally: LiqSettleTally = null) -> LiqSettleChoice:
	## One pass's valuing (S7): the guard read, every candidate valued on
	## the pair as it stands and offered in S7's order, the moves, the
	## swaps, the exchanges with their exchanges with change, then the
	## shares and last the exchange shares, both of which read a liquid's
	## viscosity from the table of s, the pair's state; returns the
	## choice, its kind NONE when no candidate is strictly under (0, 0).
	## Nothing is applied. Each builder is handed the guard and gates its
	## own closed pass (N5, ruling R182). The exchanges with change and
	## the exchange shares read the best so far: they are candidates only
	## when nothing before them lowers compression (S7), so the exchanges
	## come after the moves and the swaps and the exchange shares last.
	## With a tally, a pass the guard closed is counted, and so are the
	## passages an exchange with change was refused for want of a
	## receiver (LiqSettleWhole.exchanges).
	var gravity := gravity_open(pair)
	if tally != null and not gravity:
		tally.passes_closed += 1
	var best := LiqSettleChoice.new()
	LiqSettleWhole.moves(pair, best, gravity, plain)
	LiqSettleWhole.swaps(pair, best, gravity, plain)
	LiqSettleWhole.exchanges(pair, best, gravity, plain, tally)
	LiqSettleShare.shares(pair, s, best, gravity)
	LiqSettleShare.exchange_shares(pair, s, best, gravity)
	return best


static func apply(pair: LiqSettlePair, s: LiquidState, best: LiqSettleChoice) -> void:
	## Applies the candidate that stands in best to the pair, whose state
	## is s; one stands (asserted), of a kind this build offers. A move's
	## particle crosses (S9, LiqSettlePair.cross). A swap's two exchange
	## their places (LiqSettlePair.swap). An exchange's single particle
	## crosses out of the cell its direction names and the group, the
	## first m taking-part particles of its class in the other cell as
	## the pair stands (LiqSettleWhole.group, read before anything
	## crosses), cross into it, each to its own mirror. An exchange with
	## change makes those crossings with the m it names, the walk's count
	## less one (none when the walk passed at its first particle), and
	## then its giver, the walk's next particle, which stands in the cell
	## the single particle crossed into, passes its amount, the
	## remainder, to its receiver, which stands in the cell the single
	## particle left (both sides asserted once the crossings are made;
	## LiqSettlePair.pass_amount, S14, asserts one key, a live receiver
	## and the amount's range); neither moves, and both fills stand
	## (asserted: exactly the single particle's amount crossed each way,
	## S17). A share's amount
	## passes from its giver to its receiver and its key is marked paced
	## when its liquid is (LiqSettleShare.take, which reads the viscosity
	## from the table of s). An exchange share's one amount passes each
	## way, from giver to receiver and from giver_back to receiver_back,
	## and both keys are marked when the thicker of the two liquids is
	## paced (LiqSettleShare.take_exchange). The builders offered every
	## particle live, taking part and on the side its candidate names;
	## the sides are asserted here, in take and in take_exchange against
	## the pair as it stands, the rest by the pair's appliers.
	var kind := best.kind
	assert(kind >= LiqSettleChoice.MOVE_AB and kind <= LiqSettleChoice.CHANGE, "LiqSettle.apply: a kind no candidate of the stage offers")
	if kind == LiqSettleChoice.XSHARE:
		LiqSettleShare.take_exchange(pair, s, best)
	elif kind == LiqSettleChoice.SHARE:
		LiqSettleShare.take(pair, s, best)
	elif kind == LiqSettleChoice.SWAP:
		assert(pair.side_of(best.i) == 0 and pair.side_of(best.j) == 1, "LiqSettle.apply: a swap's particles are not one in a and one in b")
		pair.swap(best.i, best.j)
	elif kind == LiqSettleChoice.EXCHANGE or kind == LiqSettleChoice.CHANGE:
		assert((best.dir == 0 or best.dir == 1) and pair.side_of(best.i) == best.dir,
			"LiqSettle.apply: an exchange's particle is not in the cell its direction names")
		var fill_a := pair.fill_a
		var fill_b := pair.fill_b
		var crossing := LiqSettleWhole.group(pair, 1 - best.dir, best.klass, best.m)
		pair.cross(best.i)
		for j in crossing:
			pair.cross(j)
		if kind == LiqSettleChoice.CHANGE:
			assert(pair.side_of(best.giver) == 1 - best.dir and pair.side_of(best.receiver) == best.dir,
				"LiqSettle.apply: an exchange with change's giver is not in the cell its particle crossed into, or its receiver not in the cell it left")
			pair.pass_amount(best.giver, best.receiver, best.amount)
			assert(pair.fill_a == fill_a and pair.fill_b == fill_b, "LiqSettle.apply: a fill did not stand under an exchange with change (S17)")
	else:
		assert(pair.side_of(best.i) == (0 if kind == LiqSettleChoice.MOVE_AB else 1), "LiqSettle.apply: a move's particle is not in the cell it crosses from")
		pair.cross(best.i)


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
