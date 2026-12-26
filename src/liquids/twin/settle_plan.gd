class_name LiqSettlePlan
extends RefCounted
## One pair's plan in the settle stage's flat law, stage 14b (settling
## amendment 3 of 2026-12-26, 5.2's S26, 5.3's S27, 5.7's S31 as the
## single transfers read it; its plan's Task F3, decisions 2 and 5): one
## thread a pair of cells, an object as LiqSettlePair is. It reads its
## two cells' lists and particle words as the phase found them, stage
## 3's fields, the pressure and the table, and writes order words of its
## own two cells' particles (LiqSettleOrders) and nothing else: no
## particle word changes until the apply (LiqSettleApply). So far it
## plans the pair's single transfers; the exchanges (S29), the sink pace
## (S30) and what a loud pair's exchange passes over (S31) come after
## them with the plan's Task F4. It stands alone for now: its law tests
## run it and no substep does.
##
## The law is the measured code: LiqSettleFlat._plan of spike 7
## (tests/perf/liquids/settling_spikes/spike-7/spike-4.diff) to its call
## of the exchanges, under the candidate's switches; the branches of the
## switches the candidate leaves off (`relief`, `relief1`,
## `relieflight`, `uplight`, `loudsink`, `loudfall`, `loudlevel`, `over`,
## `over1`, `greedy`, `near`, `nopace`, `quietchange`) are not built.
##
## run, in the spike's order:
##   1. S2's skip (LiqSettle.pair_runs): a pair with an obstacle cell or
##      with no live particle plans nothing: no pair is formed and no
##      step counted.
##   2. The gather. The pair's view (LiqSettlePair: the classes densest
##      first, the keys, who takes part, the class sums and the fills,
##      the weights, the quiet gate) and the two cells' lists in S3's
##      order (members); the running figures start as the pair's sums
##      and fills.
##   3. What is read once, on the pair as the phase found it, and serves
##      every transfer of the pair (S26): whether the pair is loud
##      (pair.loud), whether N5's guard is open (gravity:
##      LiqSettle.gravity_open, from the fills and the largest amount as
##      found), and S31's third test (falls): a loud vertical pair whose
##      guard is open, whose upper cell is typed FLUID and whose
##      particles that are no gas are of two classes or more
##      (classes_no_gas) asks its single transfers with gravity, as a
##      quiet pair does. None is formed again from what the plan's own
##      transfers leave.
##   4. The upper marks. In a vertical pair of more than one class (the
##      pair's sink, where S30's pace acts) every live particle of the
##      upper cell, those that take no part among them, is marked UPPER,
##      with EVEN when the upper cell's row is even: the apply stores an
##      upper particle's credit by them.
##   5. The single transfers (S27), one a class, the densest first:
##      - t is S13's optimum of the class (LiqSettlePotential.optimum)
##        on the running sums and fills, a to b positive, with gravity
##        where the pair is quiet and the guard open or where falls
##        holds, and otherwise the compression point alone (t_g reads
##        0); t = 0: nothing for the class.
##      - The delivery (LiqSettleDeliver.plan) of |t| of the class out
##        of the giving cell: no paced side, no cap, change allowed, no
##        particle passed over for an order or for its motion (those are
##        the exchanges').
##      - The share: under the dead band, SHARE_MIN_Q, it is dropped;
##        otherwise it is paced by the giver's substance (S12:
##        LiqSettleShare.paced_amount). The remainder of a crossing with
##        change is dropped as well when, after the pace, it is under
##        SIZE_MIN_Q or the taker would hold more than SHARE_CEIL_Q.
##      - With anything delivered, the orders are written
##        (LiqSettleDeliver.write) and the running sums and fills move
##        by what crossed whole plus the share.
## What the flat law does not do is the tree's move past the optimum: a
## whole particle crosses only while the prefix stays within t.
##
## The running figures (sums_a, sums_b, fill_a, fill_b) are the plan's
## and not the pair's: the pair's own sums stay as the phase found them
## (no particle word changes while a plan runs). They are asserted
## non-negative class sums that total a word fill where a transfer moves
## them (N1: LiqSettlePair.sums_fit), which is the premise of the
## optimum's slopes (N4) and of the guard as found (N5).
##
## The counts (LiqSettleTally; decision 5), fed only when a tally is
## handed in and never read: passes_closed for a pair whose guard is
## closed, transfers for each single transfer that passed an amount,
## and, at the plan's end, steps and steps_most. steps is the plan's own
## count of list entries visited (N16): the two lists' lengths for the
## gather, one a class asked, and each delivery's walks.

const UPPER := LiqSettleOrders.UPPER
const EVEN := LiqSettleOrders.EVEN

## The list entries the plan visited (N16), 0 for a pair that did not
## run.
var steps: int = 0
## The pair's view, null until run has gathered a pair that runs.
var pair: LiqSettlePair = null
## The two cells' lists as the phase found them: cell a's, cell b's.
var members: Array[PackedInt32Array] = []
## N5's guard as the phase found it, read once.
var gravity: bool = false
## S31's third test, read once: a loud pair that asks its single
## transfers with gravity.
var falls: bool = false
## The amount of each class in cell a and in cell b and the two fills,
## as the transfers planned so far leave them.
var sums_a: PackedInt64Array = PackedInt64Array()
var sums_b: PackedInt64Array = PackedInt64Array()
var fill_a: int = 0
var fill_b: int = 0

var _s: LiquidState
var _a: int
var _b: int
var _horizontal: bool
var _tally: LiqSettleTally


func _init(s: LiquidState, a: int, b: int, horizontal: bool, tally: LiqSettleTally = null) -> void:
	## The plan of the pair (a, b) of state s, a the left cell of a
	## horizontal pair or the upper cell of a vertical one. Nothing is
	## read until run. tally, when given, takes the plan's counts.
	_s = s
	_a = a
	_b = b
	_horizontal = horizontal
	_tally = tally


func run() -> void:
	## Plans the pair (the header): the skip, the gather with what is
	## read once and the upper marks, then the single transfers; the
	## counts of steps go to the tally at the end. The per-cell lists
	## must be current (LiqCellLists.run before the phase).
	if not LiqSettle.pair_runs(_s, _a, _b):
		return
	_gather()
	_single_transfers()
	if _tally != null:
		_tally.steps += steps
		_tally.steps_most = maxi(_tally.steps_most, steps)


func classes_no_gas() -> int:
	## The pair's classes that a live particle of a kind other than gas
	## holds (liquid or sediment), counted over both lists, the particles
	## that take no part among them (S31's third clause: a pocket's gas
	## is no second class).
	var seen := PackedInt32Array()
	for side in range(2):
		for i in members[side]:
			if _s.particle(i, LiquidConstants.W_KIND) != LiquidConstants.KIND_GAS and not seen.has(pair.class_at(i)):
				seen.append(pair.class_at(i))
	return seen.size()


func _gather() -> void:
	## Steps 2 to 4 of the header: the pair's view and lists, the guard
	## and S31's third test read once, the running figures, and the
	## upper marks of a paced pair.
	pair = LiqSettlePair.new(_s, _a, _b, _horizontal)
	members = [pair.members(0), pair.members(1)]
	steps = members[0].size() + members[1].size()
	gravity = LiqSettle.gravity_open(pair)
	if _tally != null and not gravity:
		_tally.passes_closed += 1
	falls = pair.loud and gravity and not _horizontal and _s.type[_a] == LiquidConstants.TYPE_FLUID and classes_no_gas() >= 2
	sums_a = pair.sums_a.duplicate()
	sums_b = pair.sums_b.duplicate()
	fill_a = pair.fill_a
	fill_b = pair.fill_b
	if pair.sink != null:
		var bits := UPPER | (EVEN if (_a / _s.width) % 2 == 0 else 0)
		for i in members[0]:
			LiqSettleOrders.add(_s, i, bits)


func _single_transfers() -> void:
	## Step 5 of the header: one single transfer a class, the densest
	## first, each on the running sums and fills.
	var with_gravity := (not pair.loud and gravity) or falls
	for k in range(pair.rho.size()):
		steps += 1
		var t := LiqSettlePotential.optimum(pair.rho, sums_a, sums_b, k, fill_a, fill_b, pair.w_a, pair.w_b, pair.hh_a, with_gravity)
		if t == 0:
			continue
		var from := 0 if t > 0 else 1
		var d := LiqSettleDeliver.plan(_s, pair, members[from], members[1 - from], k, absi(t), false, 0, 0, true, false, 0, false)
		steps += d.steps
		var share := d.share
		if share < LiquidConstants.SHARE_MIN_Q:
			share = 0
		else:
			share = LiqSettleShare.paced_amount(share, _s.substance_viscosity[_s.particle(d.giver, LiquidConstants.W_SUBSTANCE)])
		if d.change and (share < LiquidConstants.SIZE_MIN_Q
				or _s.particle(d.receiver, LiquidConstants.W_AMOUNT) + _s.particle(d.giver, LiquidConstants.W_AMOUNT) - share > LiquidConstants.SHARE_CEIL_Q):
			share = 0
		var moved := d.whole + share
		if moved == 0:
			continue
		LiqSettleDeliver.write(_s, d, share)
		if _tally != null:
			_tally.transfers += 1
		var to_b := moved if from == 0 else -moved
		sums_a[k] -= to_b
		sums_b[k] += to_b
		fill_a -= to_b
		fill_b += to_b
		assert(LiqSettlePair.sums_fit(sums_a, fill_a) and LiqSettlePair.sums_fit(sums_b, fill_b), "LiqSettlePlan: a cell's class sums are not non-negative words that total a word fill after a transfer (N1)")
