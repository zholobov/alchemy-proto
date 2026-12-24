class_name LiquidSettleStates
extends RefCounted
## The states the settle stage is judged on, each a whole LiquidState the
## device can be handed (liquid settling design 2026-11-23, sections 6.1
## to 6.9, 7.3 and 9.1; the settling plan's decision 7 and Task 18). Not
## a test: no test_ prefix. tests/unit/test_liquid_settle_pack.gd proves
## the fixture headless: every state is one the solver takes and the twin
## runs without stopping, the states together meet what they were laid
## for (MUST_MEET over tally), and the stage's form in GDScript
## (LiquidSettlePack) equals the twin on each; the windowed parity of
## Tasks 19 and 20 runs the device's stage on the same states. The laws
## themselves are derived by hand in the law tests of Tasks 3 to 9
## (tests/unit/test_liquid_settle.gd, _pair, _potential, _share, _change
## and _sink); the states here are those tests' pair states under their
## names, the arithmetic's edges, and six pairs no law test lays
## (guard_closed_by_an_out_particle, sink_medium_at_equal_amounts,
## sink_medium_of_two_substances, exchange_tries_tie and the two
## memo_ten_classes pairs of the settling plan's Task 20b: each says where
## it is laid what form of the stage it tells from the law).
##
## A case is {"name", "state": the state before the stage, its fields
## formed (LiquidTestHelpers.settle_fields: the cell lists as the stage
## rebuilds them, type, fill_all and dominant of stage 3) and its
## pressures laid by hand, "props": the substance table its solver is set
## up on, "meets": the names of MUST_MEET the state was laid for, each of
## which the tally must find in it, and, for the states whose outcome the
## pack's test derives by hand, "leaves": {"cells": the cell of every
## particle after the stage, "amounts": its amount, "credits": its sink
## credit}}.
##
## The fixtures: "h" is LiquidTestHelpers.settle_pair(true), cells 5 and 6
## of a 4 by 3 ring of obstacles, which phase 1 pairs; "v" is
## settle_pair(false), cell 4 over cell 7 of a 3 by 4 ring, which phase 3
## pairs (the upper row 1, odd); "low" is a 3 by 5 ring with cell 4 an
## obstacle, cell 7 over cell 10, which phase 2 pairs (the upper row 2,
## even). A row of a cell is [substance, kind, amounts]; the particles are
## laid in a's rows and then b's, so their indexes run in that order;
## words are [particle, word, value] set before the fields are formed.
## Where the origin test's fixture gives every particle of a vertical
## pair's upper cell a sink credit of POS_ONE (test_liquid_settle.gd and
## test_liquid_settle_change.gd: a paced candidate is then due at once),
## the state is laid with `credit` true.
##
## tally(s, phase, seen) runs the twin's phase on a copy by the twin's own
## public parts (LiqSettlePair, LiqSettle.choose, LiqSettleSink.holder_of,
## LiqSettle.apply), counting into `seen` what each pair and each pass
## meets, and returns the copy, which the test holds equal to
## LiqSettle.run_phase's own result, so the tally is of the twin's run and
## of nothing else.

const L := preload("res://tests/unit/liquid_test_helpers.gd")
const H := preload("res://tests/unit/cell_test_helpers.gd")

const FRAC_ONE := FixedMath.FRAC_ONE
const POS_ONE := FixedMath.POS_ONE
const EIGHTH := FRAC_ONE / 8
const QUIET := LiquidConstants.QUIET_SPEED_Q
const LIQUID := LiquidConstants.KIND_LIQUID
const GAS := LiquidConstants.KIND_GAS
const SEDIMENT := LiquidConstants.KIND_SEDIMENT
const W_POS_X := LiquidConstants.W_POS_X
const W_POS_Y := LiquidConstants.W_POS_Y
const W_VEL_X := LiquidConstants.W_VEL_X
const W_VEL_Y := LiquidConstants.W_VEL_Y
const W_SUBSTANCE := LiquidConstants.W_SUBSTANCE
const W_KIND := LiquidConstants.W_KIND
const W_AMOUNT := LiquidConstants.W_AMOUNT
const W_ENERGY := LiquidConstants.W_ENERGY
const W_SOLUTE_A := LiquidConstants.W_SOLUTE_A
const W_SOLUTE_AMT_A := LiquidConstants.W_SOLUTE_AMT_A
const W_SOLUTE_B := LiquidConstants.W_SOLUTE_B
const W_SOLUTE_AMT_B := LiquidConstants.W_SOLUTE_AMT_B
const W_CARRY_X := LiquidConstants.W_CARRY_X
const W_CARRY_Y := LiquidConstants.W_CARRY_Y
const W_SINK_CREDIT := LiquidConstants.W_SINK_CREDIT
const WORD_MAX := LiquidMath.I32_MAX

## The class of the fixture's and the registry's mercury, 13.5 times
## water's 2^20 quanta, shifted by SETTLE_RHO_SHIFT: 14_155_776 >> 6.
const MERCURY_CLASS := 221_184
## N5's guard at a whole-cell particle of mercury (design 7.3): open at a
## fill of 2_873_852, closed one quantum on.
const GUARD_OPEN_FILL := 2_873_852
const GUARD_CLOSED_FILL := 2_873_853
const DRAWN_SEED := 1812
## The ten liquids of memo_props, densest first, in parts per million of
## water's density: each a class of its own (density_q >> 6).
const MEMO_DENSITIES: Array[int] = [13_000_000, 9_000_000, 7_000_000, 5_000_000, 3_000_000, 2_000_000, 1_500_000, 1_200_000, 1_100_000, 800_000]

## What no state can meet; the tally counts each where it would be taken
## and the test holds both at none.
## An exchange of one particle for a group of one: its transfer is the
## swap's of the same two particles (the group's one is the first of its
## class in the other cell's order, which the swaps reach), its value and
## its holder are the swap's, and S7 offers the swaps before the exchanges
## with ties to the first: the swap stands.
## A share that leaves its giver dead (the share's amount is the giver's):
## in a quiet pair's open pass the remainder rule keeps the amount under
## the least particle of the giving cell's key, so under the giver's; in a
## loud pair or a closed pass, where the rule is off, a share of the
## giver's whole amount is that particle's move, of the same class and
## the same net transfer and so valued alike, a candidate under the same
## gate (S7: only when it lowers the compression) and offered first
## (design 6.6): the move stands; and a share at its pace is a part of
## its amount (the dead band keeps it from the one quantum the pace
## would leave whole). An exchange share can leave a giver dead, and its
## name stands in MUST_MEET.
const NEVER_MET: PackedStringArray = ["exchange: one for one", "share: the giver left dead"]

## What the states must meet together. The test fails while a name stands
## that no state's tally finds.
const MUST_MEET: PackedStringArray = [
	"cell: no pair in the phase",
	"pair: skipped for an obstacle",
	"pair: skipped for no live particle",
	"pair: horizontal",
	"pair: vertical",
	"pair: quiet",
	"pair: loud by a speed",
	"pair: gas alone",
	"pair: a dead particle in a run",
	"pair: an out particle in flight",
	"pair: a gas out beside a liquid",
	"pair: one class",
	"pair: two classes",
	"pair: three classes or more",
	"pair: two keys of one class",
	"pair: a pressure weighs",
	"pair: two classes of equal amounts under the pace, the denser the one that paces",
	"pair: under the pace, the medium's most viscous substance neither its first particle's nor its last's",
	"pair: under the pace, the medium named by the amount of a particle that takes no part",
	"pair: the pace acts, upper row even",
	"pair: the pace acts, upper row odd",
	"pair: nothing taken",
	"pair: the pass cap reached",
	"pass: the guard closed",
	"pass: the guard closed by the amount of a particle that takes no part",
	"pass: relief taken",
	"pass: gravity taken",
	"taken: move a to b",
	"taken: move b to a",
	"taken: swap",
	"taken: exchange",
	"taken: share",
	"taken: exchange share",
	"taken: exchange with change",
	"move: of a gas alone",
	"move: in a closed pass",
	"move: in a pair loud by a speed",
	"swap: paced",
	"swap: unpaced",
	"swap: in a pair loud by a speed",
	"exchange: from a",
	"exchange: from b",
	"exchange: one for many",
	"exchange: the group equals the amount",
	"exchange: the group passes the amount",
	"exchange: one short of the reaching count",
	"exchange: the two tries at one value, the count one short taken",
	"exchange: the whole class crosses and falls short",
	"exchange: paced",
	"exchange: unpaced",
	"change: from a",
	"change: from b",
	"change: nothing crosses back",
	"change: with a group crossing",
	"change: the receiver in the particle's cell",
	"change: the receiver in the crossing group",
	"change: refused for want of a receiver",
	"change: paced",
	"change: unpaced",
	"share: a to b",
	"share: b to a",
	"share: paced, the key marked",
	"share: unpaced",
	"share: in a loud pair",
	"share: in a closed pass",
	"share: carries energy or a solute",
	"exchange share: horizontal",
	"exchange share: under the pace",
	"exchange share: a giver left dead",
	"pace: a holder waited",
	"pace: paid in an even row",
	"pace: paid in an odd row",
	"credit: accrued from -POS_ONE",
	"credit: held to POS_ONE at the store",
	"credit: reset on a particle that held no candidate",
	"credit: stored on a particle that died in the pair",
	"credit: untouched where the pace does not act",
	"edge: a fill at the word's end",
	"edge: a pressure of 2^31 - 1",
	"edge: a negative pressure",
	"edge: the guard open at 2_873_852",
	"edge: the guard closed at 2_873_853",
	"edge: a whole-cell particle of mercury",
	"edge: class 2",
	"edge: class 1_048_575",
	"edge: an amount of one quantum",
]


static func partner(s: LiquidState, a: int, phase: int) -> int:
	## The cell that cell a is paired with in the phase when a is the
	## pair's a, or -1 (S2): its right neighbour in phases 0 and 1 when
	## a's x has the phase's parity, its lower one in phases 2 and 3 when
	## a's y has, and none off the grid.
	var parity := phase & 1
	if phase < LiqSettle.VERTICAL_FROM:
		var x := a % s.width
		return a + 1 if x % 2 == parity and x + 1 < s.width else -1
	var y := a / s.width
	return a + s.width if y % 2 == parity and y + 1 < s.height else -1


static func tally(s: LiquidState, phase: int, seen: Dictionary) -> LiquidState:
	## The twin's phase run on a copy of s by its public parts, with what
	## it meets counted into `seen`; the copy as the phase left it.
	var t := LiquidParity.copy_of(s)
	for a in range(t.cell_count):
		var b := partner(t, a, phase)
		if b < 0:
			LiquidParity.count(seen, "cell: no pair in the phase")
		elif t.obstacle[a] == 1 or t.obstacle[b] == 1:
			LiquidParity.count(seen, "pair: skipped for an obstacle")
		elif not LiqSettle.pair_runs(t, a, b):
			LiquidParity.count(seen, "pair: skipped for no live particle")
		else:
			_tally_pair(t, a, b, phase < LiqSettle.VERTICAL_FROM, seen)
	return t


static func _run_of(s: LiquidState, cell: int) -> PackedInt32Array:
	return s.cell_particles.slice(s.cell_start[cell], s.cell_start[cell + 1])


static func _key_of(s: LiquidState, i: int) -> Array:
	return [s.particle(i, W_SUBSTANCE), s.particle(i, W_KIND), s.particle(i, W_SOLUTE_A), s.particle(i, W_SOLUTE_B)]


static func _tally_start(t: LiquidState, pair: LiqSettlePair, seen: Dictionary) -> void:
	## What a pair meets as it stands before its first pass.
	LiquidParity.count(seen, "pair: horizontal" if pair.horizontal else "pair: vertical")
	var fast := false
	var keys := {}
	for cell: int in [pair.a, pair.b]:
		for i in _run_of(t, cell):
			var amount := t.particle(i, W_AMOUNT)
			if amount == 0:
				LiquidParity.count(seen, "pair: a dead particle in a run")
				continue
			if absi(t.particle(i, W_VEL_X)) >= QUIET or absi(t.particle(i, W_VEL_Y)) >= QUIET:
				fast = true
			if not pair.takes_part(i):
				var beside := t.particle(i, W_KIND) == GAS and not pair.gas_alone
				LiquidParity.count(seen, "pair: a gas out beside a liquid" if beside else "pair: an out particle in flight")
			var density := LiqSettlePotential.class_of(t.substance_density[t.particle(i, W_SUBSTANCE)])
			if amount == FRAC_ONE and density == MERCURY_CLASS:
				LiquidParity.count(seen, "edge: a whole-cell particle of mercury")
			if amount == 1:
				LiquidParity.count(seen, "edge: an amount of one quantum")
			var key := _key_of(t, i)
			if keys.has(density) and keys[density] != key:
				LiquidParity.count(seen, "pair: two keys of one class")
			keys[density] = key
	if pair.gas_alone:
		LiquidParity.count(seen, "pair: gas alone")
	elif fast:
		LiquidParity.count(seen, "pair: loud by a speed")
	else:
		LiquidParity.count(seen, "pair: quiet")
	var classes := pair.rho.size()
	LiquidParity.count(seen, "pair: one class" if classes == 1 else ("pair: two classes" if classes == 2 else "pair: three classes or more"))
	if pair.rho.has(LiqSettlePotential.RHO_MIN):
		LiquidParity.count(seen, "edge: class 2")
	if pair.rho.has(LiqSettlePotential.RHO_END - 1):
		LiquidParity.count(seen, "edge: class 1_048_575")
	if pair.w_a > 0 or pair.w_b > 0:
		LiquidParity.count(seen, "pair: a pressure weighs")
	if t.p[pair.a] == WORD_MAX or t.p[pair.b] == WORD_MAX:
		LiquidParity.count(seen, "edge: a pressure of 2^31 - 1")
	if t.p[pair.a] < 0 or t.p[pair.b] < 0:
		LiquidParity.count(seen, "edge: a negative pressure")
	if pair.fill_a == WORD_MAX or pair.fill_b == WORD_MAX:
		LiquidParity.count(seen, "edge: a fill at the word's end")
	if pair.sink != null:
		var even := (pair.a / t.width) % 2 == 0
		LiquidParity.count(seen, "pair: the pace acts, upper row even" if even else "pair: the pace acts, upper row odd")
		if _medium_ties(t, pair):
			LiquidParity.count(seen, "pair: two classes of equal amounts under the pace, the denser the one that paces")
		if _medium_by_out(t, pair):
			LiquidParity.count(seen, "pair: under the pace, the medium named by the amount of a particle that takes no part")
		if _medium_mixed(t, pair):
			LiquidParity.count(seen, "pair: under the pace, the medium's most viscous substance neither its first particle's nor its last's")


static func _medium_by_out(t: LiquidState, pair: LiqSettlePair) -> bool:
	## Whether, between two classes of the pair that each hold a particle
	## that takes part, the one with the larger live amount over the two
	## cells (S18's medium) is another than the one with the larger
	## amount among the particles that take part: the medium's amounts
	## are of the live particles, the out ones among them.
	var live := {}
	var part := {}
	for cell: int in [pair.a, pair.b]:
		for i in _run_of(t, cell):
			var amount := t.particle(i, W_AMOUNT)
			if amount == 0:
				continue
			var density := LiqSettlePotential.class_of(t.substance_density[t.particle(i, W_SUBSTANCE)])
			live[density] = int(live.get(density, 0)) + amount
			if pair.takes_part(i):
				part[density] = int(part.get(density, 0)) + amount
	for k_1: int in part:
		for k_2: int in part:
			if k_1 != k_2 and live[k_1] > live[k_2] and part[k_1] < part[k_2]:
				return true
	return false


static func _medium_mixed(t: LiquidState, pair: LiqSettlePair) -> bool:
	## Whether a class of the pair that is the medium against another
	## (its live amount over the two cells is at least the other's, S18)
	## has its largest viscosity in neither the first nor the last of its
	## live particles, by index over the two cells: the medium's
	## viscosity is the largest among its live particles' substances,
	## which a read of one particle would miss.
	var amounts := {}
	var thick := {}
	var indexes := PackedInt32Array()
	for cell: int in [pair.a, pair.b]:
		indexes.append_array(_run_of(t, cell))
	indexes.sort()
	for i in indexes:
		var amount := t.particle(i, W_AMOUNT)
		if amount == 0:
			continue
		var sub := t.particle(i, W_SUBSTANCE)
		var density := LiqSettlePotential.class_of(t.substance_density[sub])
		amounts[density] = int(amounts.get(density, 0)) + amount
		if not thick.has(density):
			thick[density] = PackedInt32Array()
		thick[density].append(t.substance_viscosity[sub])
	for k_1: int in amounts:
		var of_class: PackedInt32Array = thick[k_1]
		var most := 0
		for v in of_class:
			most = maxi(most, v)
		if of_class[0] == most or of_class[of_class.size() - 1] == most:
			continue
		for k_2: int in amounts:
			if k_1 != k_2 and amounts[k_1] >= amounts[k_2]:
				return true
	return false


static func _medium_ties(t: LiquidState, pair: LiqSettlePair) -> bool:
	## Whether two classes of the pair hold equal live amounts over its two
	## cells and the denser is the more viscous and paces (a class's
	## viscosity is its live particles' largest, and one over
	## SHARE_PACE_Q paces): S18's medium between them is then the more
	## viscous of the two, the denser, and the gain is paced where the
	## lighter class's viscosity would leave it whole.
	var amounts := {}
	var thick := {}
	for cell: int in [pair.a, pair.b]:
		for i in _run_of(t, cell):
			var amount := t.particle(i, W_AMOUNT)
			if amount == 0:
				continue
			var sub := t.particle(i, W_SUBSTANCE)
			var density := LiqSettlePotential.class_of(t.substance_density[sub])
			amounts[density] = int(amounts.get(density, 0)) + amount
			thick[density] = maxi(int(thick.get(density, 0)), t.substance_viscosity[sub])
	for k_1: int in amounts:
		for k_2: int in amounts:
			if k_1 > k_2 and amounts[k_1] == amounts[k_2] and thick[k_1] > thick[k_2] and LiqSettleShare.paces(thick[k_1]):
				return true
	return false


static func _tally_guard(pair: LiqSettlePair, open: bool, seen: Dictionary) -> void:
	## The guard's two sides at a whole-cell particle of mercury (N5).
	var x_hi := 0
	var x_part := 0
	for side in range(2):
		for i in pair.members(side):
			x_hi = maxi(x_hi, pair.amount_of(i))
			if pair.takes_part(i):
				x_part = maxi(x_part, pair.amount_of(i))
	var f_hi := maxi(pair.fill_a, pair.fill_b)
	## The guard reads the largest live amount, the out particles among
	## them (they stand in the fills): closed here, and open were it read
	## from the particles that take part.
	if not open and LiqSettlePotential.guard_open(x_part, pair.rho[0], f_hi):
		LiquidParity.count(seen, "pass: the guard closed by the amount of a particle that takes no part")
	if x_hi != FRAC_ONE or pair.rho[0] != MERCURY_CLASS:
		return
	if f_hi == GUARD_OPEN_FILL and open:
		LiquidParity.count(seen, "edge: the guard open at 2_873_852")
	if f_hi == GUARD_CLOSED_FILL and not open:
		LiquidParity.count(seen, "edge: the guard closed at 2_873_853")


static func _tally_taken(t: LiquidState, pair: LiqSettlePair, best: LiqSettleChoice, holder: int, open: bool, fast: bool, seen: Dictionary) -> void:
	## What the candidate a pass takes meets, read before it is applied.
	var kind := best.kind
	LiquidParity.count(seen, "pass: relief taken" if best.dcomp < 0 else "pass: gravity taken")
	var paced := "paced" if holder >= 0 else "unpaced"
	if kind == LiqSettleChoice.MOVE_AB or kind == LiqSettleChoice.MOVE_BA:
		LiquidParity.count(seen, "taken: move a to b" if kind == LiqSettleChoice.MOVE_AB else "taken: move b to a")
		if pair.gas_alone:
			LiquidParity.count(seen, "move: of a gas alone")
		if not open:
			LiquidParity.count(seen, "move: in a closed pass")
		if fast:
			LiquidParity.count(seen, "move: in a pair loud by a speed")
	elif kind == LiqSettleChoice.SWAP:
		LiquidParity.count(seen, "taken: swap")
		LiquidParity.count(seen, "swap: " + paced)
		if fast:
			LiquidParity.count(seen, "swap: in a pair loud by a speed")
	elif kind == LiqSettleChoice.EXCHANGE:
		LiquidParity.count(seen, "taken: exchange")
		LiquidParity.count(seen, "exchange: " + paced)
		LiquidParity.count(seen, "exchange: from a" if best.dir == 0 else "exchange: from b")
		LiquidParity.count(seen, "exchange: one for one" if best.m == 1 else "exchange: one for many")
		var sum := 0
		for j in LiqSettleWhole.group(pair, 1 - best.dir, best.klass, best.m):
			sum += pair.amount_of(j)
		var across := 0
		for j in pair.members(1 - best.dir):
			if pair.takes_part(j) and pair.class_at(j) == best.klass:
				across += 1
		var amount := pair.amount_of(best.i)
		if sum == amount:
			LiquidParity.count(seen, "exchange: the group equals the amount")
		elif sum > amount:
			LiquidParity.count(seen, "exchange: the group passes the amount")
		elif across > best.m:
			LiquidParity.count(seen, "exchange: one short of the reaching count")
			if _tries_tie(pair, best, sum):
				LiquidParity.count(seen, "exchange: the two tries at one value, the count one short taken")
		else:
			LiquidParity.count(seen, "exchange: the whole class crosses and falls short")
	elif kind == LiqSettleChoice.CHANGE:
		LiquidParity.count(seen, "taken: exchange with change")
		LiquidParity.count(seen, "change: " + paced)
		LiquidParity.count(seen, "change: from a" if best.dir == 0 else "change: from b")
		LiquidParity.count(seen, "change: nothing crosses back" if best.m == 0 else "change: with a group crossing")
		var home := pair.side_of(best.receiver) == best.dir
		LiquidParity.count(seen, "change: the receiver in the particle's cell" if home else "change: the receiver in the crossing group")
	elif kind == LiqSettleChoice.SHARE:
		LiquidParity.count(seen, "taken: share")
		LiquidParity.count(seen, "share: a to b" if pair.side_of(best.giver) == 0 else "share: b to a")
		var viscosity := t.substance_viscosity[t.particle(best.giver, W_SUBSTANCE)]
		LiquidParity.count(seen, "share: paced, the key marked" if LiqSettleShare.paces(viscosity) else "share: unpaced")
		if pair.amount_of(best.giver) == best.amount:
			LiquidParity.count(seen, "share: the giver left dead")
		if pair.loud:
			LiquidParity.count(seen, "share: in a loud pair")
		if not open:
			LiquidParity.count(seen, "share: in a closed pass")
		if (t.particle(best.giver, W_ENERGY) > 0 or t.particle(best.giver, W_SOLUTE_AMT_A) > 0
				or t.particle(best.giver, W_SOLUTE_AMT_B) > 0):
			LiquidParity.count(seen, "share: carries energy or a solute")
	else:
		LiquidParity.count(seen, "taken: exchange share")
		if pair.horizontal:
			LiquidParity.count(seen, "exchange share: horizontal")
		if pair.sink != null:
			LiquidParity.count(seen, "exchange share: under the pace")
		if pair.amount_of(best.giver) == best.amount or pair.amount_of(best.giver_back) == best.amount:
			LiquidParity.count(seen, "exchange share: a giver left dead")


static func _tries_tie(pair: LiqSettlePair, best: LiqSettleChoice, sum: int) -> bool:
	## Whether the exchange the pass takes, the try of the count one short
	## of the reaching count (its group sums to `sum`, under the single
	## particle's amount, and the class holds a further taking-part
	## particle across), stands at the very value of the try of the
	## reaching count, the group with its next particle: S8 gives the
	## count one short first and S7 gives a tie to the first, so that
	## the order of the two tries is what the pass decides by. The
	## reaching try is valued here as the twin values a try (the
	## compression of the net transfer and LiqSettlePotential's
	## transfer_pair, on the pair as it stands before the pass is
	## applied) and held beside the value the twin's choice carries.
	var crossing := LiqSettleWhole.group(pair, 1 - best.dir, best.klass, best.m + 1)
	var reaching := sum + pair.amount_of(crossing[best.m])
	var way := 1 if best.dir == 0 else -1
	var amount := pair.amount_of(best.i)
	var net := way * (amount - reaching)
	var dcomp := (LiqSettlePotential.comp_change(pair.fill_a, pair.fill_a - net, pair.w_a)
		+ LiqSettlePotential.comp_change(pair.fill_b, pair.fill_b + net, pair.w_b))
	var dgrav := LiqSettlePotential.transfer_pair(pair.rho, pair.sums_a, pair.sums_b, pair.class_at(best.i), way * amount, best.klass,
		-way * reaching, pair.hh_a)
	return dcomp == best.dcomp and dgrav == best.dgrav


static func _tally_pair(t: LiquidState, a: int, b: int, horizontal: bool, seen: Dictionary) -> void:
	## LiqSettle.run_pair by its parts, with the tally taken around them.
	var pair := LiqSettlePair.new(t, a, b, horizontal)
	_tally_start(t, pair, seen)
	var fast := pair.loud and not pair.gas_alone
	var upper := pair.members(0)
	var stored := {}
	for i in upper:
		stored[i] = t.particle(i, W_SINK_CREDIT)
	var counts := LiqSettleTally.new()
	var paid := {}
	var taken := 0
	while taken < LiquidConstants.SETTLE_PASS_CAP:
		var open := LiqSettle.gravity_open(pair)
		_tally_guard(pair, open, seen)
		var best := LiqSettle.choose(pair, t, false, counts)
		if best.kind == LiqSettleChoice.NONE:
			break
		var holder := LiqSettleSink.holder_of(pair, best)
		_tally_taken(t, pair, best, holder, open, fast, seen)
		if holder >= 0:
			pair.sink.pay(holder)
			paid[holder] = true
			var even := (a / t.width) % 2 == 0
			LiquidParity.count(seen, "pace: paid in an even row" if even else "pace: paid in an odd row")
		LiqSettle.apply(pair, t, best)
		taken += 1
	if taken == 0:
		LiquidParity.count(seen, "pair: nothing taken")
	if taken == LiquidConstants.SETTLE_PASS_CAP:
		LiquidParity.count(seen, "pair: the pass cap reached")
	if counts.passes_closed > 0:
		LiquidParity.count(seen, "pass: the guard closed")
	if counts.no_receiver > 0:
		LiquidParity.count(seen, "change: refused for want of a receiver")
	if pair.sink == null:
		for i: int in stored:
			var kept: int = stored[i]
			if kept != 0 and not horizontal and t.particle(i, W_SINK_CREDIT) == kept:
				LiquidParity.count(seen, "credit: untouched where the pace does not act")
		return
	pair.sink.finish()
	if pair.sink.waited:
		LiquidParity.count(seen, "pace: a holder waited")
	for i: int in stored:
		var before: int = stored[i]
		var after := t.particle(i, W_SINK_CREDIT)
		## A particle of the upper cell that held no paced candidate is
		## stored 0 (S18), so one that is left a credit other than 0 held
		## one.
		if before == -POS_ONE and after != 0:
			LiquidParity.count(seen, "credit: accrued from -POS_ONE")
		## A holder left POS_ONE that did not pay was due and its candidate
		## was not taken: its credit as accrued, the stored credit and its
		## gain, is at or past POS_ONE and is held to it.
		if after == POS_ONE and not paid.has(i):
			LiquidParity.count(seen, "credit: held to POS_ONE at the store")
		if before != 0 and after == 0 and not paid.has(i) and t.particle(i, W_AMOUNT) > 0:
			LiquidParity.count(seen, "credit: reset on a particle that held no candidate")
		if t.particle(i, W_AMOUNT) == 0:
			LiquidParity.count(seen, "credit: stored on a particle that died in the pair")


static func eighths(n: int, last: int = EIGHTH) -> Array[int]:
	## n amounts of an eighth of a cell, the last one `last`.
	var amounts: Array[int] = []
	for k in range(n):
		amounts.append(last if k == n - 1 else EIGHTH)
	return amounts


static func run_of(head: Array, count: int, tail: Array = []) -> Array[int]:
	## The amounts of `head`, then `count` eighths, then those of `tail`.
	var amounts: Array[int] = []
	for amount: int in head:
		amounts.append(amount)
	for _k in range(count):
		amounts.append(EIGHTH)
	for amount: int in tail:
		amounts.append(amount)
	return amounts


static func ring(props: CellProps, w: int, h: int) -> LiquidState:
	## A w by h state on the table `props` with a ring of obstacles
	## (LiquidTestHelpers.state's shape on any table).
	var s := LiquidState.new(w, h, props.size())
	s.set_substance_table(props)
	for y in range(h):
		for x in range(w):
			if x == 0 or y == 0 or x == w - 1 or y == h - 1:
				s.obstacle[y * w + x] = 1
	return s


static func fixture(props: CellProps, sort: String) -> LiquidState:
	## The pair fixture `sort` on the table: "h", "v" or "low" (the
	## header).
	if sort == "h":
		return ring(props, 4, 3)
	if sort == "v":
		return ring(props, 3, 4)
	assert(sort == "low", "LiquidSettleStates.fixture: not a fixture's name")
	var s := ring(props, 3, 5)
	s.obstacle[4] = 1
	return s


static func cell_a(sort: String) -> int:
	return 5 if sort == "h" else (4 if sort == "v" else 7)


static func cell_b(sort: String) -> int:
	return 6 if sort == "h" else (7 if sort == "v" else 10)


static func lay_rows(s: LiquidState, cell: int, rows: Array) -> void:
	for row: Array in rows:
		var sub: int = row[0]
		var kind: int = row[1]
		var amounts: Array[int] = []
		amounts.assign(row[2])
		L.lay(s, cell, sub, kind, amounts)


static func set_words(s: LiquidState, words: Array) -> void:
	for row: Array in words:
		var i: int = row[0]
		var word: int = row[1]
		var value: int = row[2]
		s.set_particle(i, word, value)


static func form(s: LiquidState) -> void:
	## The fields the stage reads, formed as a substep forms them before
	## it, and the changed flags lowered.
	L.settle_fields(s)
	s.changed.fill(0)


static func stand(props: CellProps, sort: String, rows_a: Array, rows_b: Array, words: Array = [], credit: bool = false,
		pressures: Array = []) -> LiquidState:
	## The fixture `sort` with a's rows and b's laid, the words set, with
	## `credit` every particle of a vertical pair's upper cell that no
	## word names a credit for given POS_ONE, the fields formed and the
	## two pressures laid ([p of a, p of b]; none: 0).
	var s := fixture(props, sort)
	lay_rows(s, cell_a(sort), rows_a)
	lay_rows(s, cell_b(sort), rows_b)
	set_words(s, words)
	if credit and sort != "h":
		var named := {}
		for row: Array in words:
			if row[1] == W_SINK_CREDIT:
				named[row[0]] = true
		for i in range(s.live):
			if s.cell_of_particle(i) == cell_a(sort) and not named.has(i):
				s.set_particle(i, W_SINK_CREDIT, POS_ONE)
	form(s)
	if pressures.size() == 2:
		s.p[cell_a(sort)] = pressures[0]
		s.p[cell_b(sort)] = pressures[1]
	return s


static func registry_props() -> CellProps:
	## The game's substance table, the registry's files in its order.
	var registry := load("res://src/substance/substance_registry.gd")
	var defs: Array = [null]
	for path: String in registry.SUBSTANCE_PATHS:
		defs.append(load(path) as SubstanceDef)
	return CellProps.from_substances(defs)


static func carried(props: CellProps) -> Array:
	## The substances of the table a liquid particle is of, each with its
	## kind, as [id, kind]: a liquid as KIND_LIQUID, a gas as KIND_GAS, a
	## powder as KIND_SEDIMENT; a solid is no particle's substance.
	var found: Array = []
	for id in range(1, props.size()):
		if props.phase[id] == SubstanceDef.Phase.LIQUID:
			found.append([id, LIQUID])
		elif props.phase[id] == SubstanceDef.Phase.GAS:
			found.append([id, GAS])
		elif props.phase[id] == SubstanceDef.Phase.POWDER:
			found.append([id, SEDIMENT])
	return found


static func _pick(n: int, what: int, at: int) -> int:
	return FixedMath.hash32(DRAWN_SEED, n, what, at)


static func drawn(n: int, props: CellProps) -> LiquidState:
	## Pair n of the drawn pairs, drawn by FixedMath.hash32 under
	## DRAWN_SEED on the table `props` (the registry's): one of the three
	## fixtures (two draws in four the horizontal one), each cell laid
	## with 0 to 7 particles of a palette of one to four of the table's
	## carried substances, each with its kind. The amounts are 1 to
	## FRAC_ONE: by the pair's shape they fill a cell, leave it part full,
	## stand a quantum off a cell, pass it by up to a cell or crowd it
	## with two to four cells; one cell in three is laid in eighths, one
	## particle in sixteen is a single quantum, one in sixteen a whole
	## cell, and one in twenty-four is followed by a dead particle. One
	## particle in four carries a solute (a second key of its class), and
	## every particle an energy, small motion words and a sink credit: 0,
	## POS_ONE, -POS_ONE, or a figure from -POS_ONE to POS_ONE. One pair
	## in six has a particle at the quiet gate or past it (a loud pair),
	## one in six a particle one quantum under it. The fields are formed
	## and the pressures laid by the pair's sort: 0, small, up to 2^20,
	## any positive word, or 2^31 - 1 in one cell and a negative word in
	## the other.
	var ids := carried(props)
	var sorts: Array[String] = ["h", "h", "v", "low"]
	var sort := sorts[_pick(n, 0, 0) % 4]
	var s := fixture(props, sort)
	var shape := _pick(n, 1, 0) % 8
	var palette: Array = []
	for k in range(1 + _pick(n, 2, 0) % 4):
		palette.append(ids[_pick(n, 3, k) % ids.size()])
	var speed_sort := _pick(n, 4, 0) % 6
	var speeds: Array[int] = [QUIET, -QUIET, QUIET + 1 + _pick(n, 5, 0) % QUIET, -WORD_MAX - 1, QUIET - 1, 1 - QUIET]
	var fast_at := -1
	for side in range(2):
		var cell := cell_a(sort) if side == 0 else cell_b(sort)
		var room := FRAC_ONE
		if shape == 0:
			room = 300_000 + _pick(n, 6, side) % 900_000
		elif shape == 1:
			room = FRAC_ONE + _pick(n, 6, side) % 3 - 1
		elif shape == 2:
			room = FRAC_ONE + _pick(n, 6, side) % FRAC_ONE
		elif shape == 3:
			room = (2 + _pick(n, 6, side) % 3) * FRAC_ONE
		var in_eighths := _pick(n, 7, side) % 3 == 0
		var count := _pick(n, 8, side) % 8
		for j in range(count):
			var at := side * 16 + j
			var amount := room
			if j < count - 1:
				amount = mini(room, 1 + _pick(n, 9, at) % maxi(1, 2 * room / count))
				if in_eighths and room >= EIGHTH:
					amount = EIGHTH
			var edge := _pick(n, 10, at) % 16
			if edge == 0:
				amount = 1
			elif edge == 1:
				amount = FRAC_ONE
			amount = mini(mini(amount, room), FRAC_ONE)
			if amount <= 0:
				continue
			room -= amount
			var sub: Array = palette[_pick(n, 11, at) % palette.size()]
			var substance: int = sub[0]
			var kind: int = sub[1]
			var i := L.lay(s, cell, substance, kind, [amount])[0]
			s.set_particle(i, W_ENERGY, _pick(n, 12, at) % 100_000)
			if _pick(n, 13, at) % 4 == 0:
				var solute: Array = ids[_pick(n, 14, at) % ids.size()]
				var solute_id: int = solute[0]
				s.set_particle(i, W_SOLUTE_A, solute_id)
				s.set_particle(i, W_SOLUTE_AMT_A, _pick(n, 15, at) % 5000)
			s.set_particle(i, W_VEL_X, _pick(n, 16, at) % 201 - 100)
			s.set_particle(i, W_VEL_Y, _pick(n, 17, at) % 201 - 100)
			s.set_particle(i, W_CARRY_X, _pick(n, 18, at) % 15 - 7)
			s.set_particle(i, W_CARRY_Y, _pick(n, 19, at) % 15 - 7)
			var credit := 0
			var credit_sort := _pick(n, 20, at) % 5
			if credit_sort == 1:
				credit = POS_ONE
			elif credit_sort == 2:
				credit = -POS_ONE
			elif credit_sort > 2:
				credit = _pick(n, 21, at) % (2 * POS_ONE + 1) - POS_ONE
			s.set_particle(i, W_SINK_CREDIT, credit)
			if fast_at < 0 or _pick(n, 22, at) % 3 == 0:
				fast_at = i
			if _pick(n, 23, at) % 24 == 0:
				L.lay(s, cell, substance, kind, [0])
	form(s)
	## The speed at the gate is laid behind the fields: the stage reads
	## the word alone, and the stages that form the fields are not laid
	## for a speed at a word's end.
	if speed_sort < 2 and fast_at >= 0:
		var speed := speeds[_pick(n, 24, 0) % 4 if speed_sort == 0 else 4 + _pick(n, 24, 0) % 2]
		s.set_particle(fast_at, W_VEL_X if _pick(n, 25, 0) % 2 == 0 else W_VEL_Y, speed)
		s.changed.fill(0)
	var pressure_sort := _pick(n, 26, 0) % 6
	for side in range(2):
		var cell := cell_a(sort) if side == 0 else cell_b(sort)
		var p := 0
		if pressure_sort == 2:
			p = _pick(n, 27, side) % 1000
		elif pressure_sort == 3:
			p = _pick(n, 27, side) % (FRAC_ONE + 1)
		elif pressure_sort == 4:
			p = _pick(n, 27, side) & WORD_MAX
		elif pressure_sort == 5:
			p = WORD_MAX if side == _pick(n, 28, 0) % 2 else -1 - (_pick(n, 27, side) & WORD_MAX)
		s.p[cell] = p
	return s


static func heavy_props() -> CellProps:
	## The fixture's table with "Heavy", a liquid of the top class,
	## 1_048_575 (N8's end): 63_999_999 ppm is density_q 67_108_862, which
	## the shift by SETTLE_RHO_SHIFT takes to 2^20 - 1.
	var p := L.props()
	p.add_ppm("Heavy", SubstanceDef.Phase.LIQUID, 63_999_999, 33_000, 300_000, 1_000_000, Color.WHITE, 1_000_000, 150_000)
	return p


static func light_props() -> CellProps:
	## The fixture's table with "Light", a liquid of steam's class, 9.
	var p := L.props()
	p.add_ppm("Light", SubstanceDef.Phase.LIQUID, 600, 1_000_000, 300_000, 1_000_000, Color.WHITE, 1_000_000, 300_000)
	return p


static func _liq(sub: int, amounts: Array) -> Array:
	return [sub, LIQUID, amounts]


static func _sand(amounts: Array) -> Array:
	return [H.SAND, SEDIMENT, amounts]


static func _steam(amounts: Array) -> Array:
	return [H.STEAM, GAS, amounts]


static func _case(rows: Array[Dictionary], case_name: String, props: CellProps, s: LiquidState, meets: Array, leaves: Dictionary = {}) -> void:
	var names := PackedStringArray()
	for what: String in meets:
		names.append(what)
	rows.append({"name": case_name, "state": s, "props": props, "meets": names, "leaves": leaves})


static func _put(rows: Array[Dictionary], case_name: String, sort: String, rows_a: Array, rows_b: Array, meets: Array, words: Array = [],
		credit: bool = false, pressures: Array = [], leaves: Dictionary = {}) -> void:
	## A case of the fixture `sort` on the fixture's table.
	var props := L.props()
	_case(rows, case_name, props, stand(props, sort, rows_a, rows_b, words, credit, pressures), meets, leaves)


static func credits_at(first: int, values: Array) -> Array:
	## Sink credit words for the particles from `first` on.
	var words: Array = []
	for k in range(values.size()):
		words.append([first + k, W_SINK_CREDIT, values[k]])
	return words


static func tracer_rows() -> Array:
	## An eighth of mercury over water, cell over cell (design 6.10's
	## tracer): [a's rows, b's rows].
	return [[_liq(H.MERCURY, [EIGHTH]), _liq(H.WATER, eighths(7))], [_liq(H.WATER, eighths(8))]]


static func grain_rows() -> Array:
	## A grain of sand of 16_573 q over water (design 6.10's exchange with
	## change): [a's rows, b's rows].
	return [[_sand([16_573]), _liq(H.WATER, run_of([114_499], 7))], [_liq(H.WATER, eighths(8))]]


static func cases() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	_level_cases(rows)
	_pair_cases(rows)
	_whole_cases(rows)
	_share_cases(rows)
	_xshare_cases(rows)
	_change_cases(rows)
	_sink_cases(rows)
	_edge_cases(rows)
	_memo_cases(rows)
	_scene_cases(rows)
	return rows


static func _level_cases(rows: Array[Dictionary]) -> void:
	## The whole moves, the gates and the guard (test_liquid_settle.gd,
	## Tasks 3 and 4).
	var water := H.WATER
	var mercury := H.MERCURY
	_put(rows, "level_three_one", "h", [_liq(water, eighths(3))], [_liq(water, eighths(1))],
		["pair: horizontal", "pair: quiet", "pair: one class", "taken: move a to b", "pass: gravity taken"], [], false, [],
		{"cells": [6, 5, 5, 6], "amounts": [EIGHTH, EIGHTH, EIGHTH, EIGHTH]})
	_put(rows, "level_one_three", "h", [_liq(water, eighths(1))], [_liq(water, eighths(3))], ["taken: move b to a"], [], false, [],
		{"cells": [5, 5, 6, 6], "amounts": [EIGHTH, EIGHTH, EIGHTH, EIGHTH]})
	_put(rows, "level_two_one", "h", [_liq(water, eighths(2))], [_liq(water, eighths(1))],
		["taken: share", "share: a to b", "share: paced, the key marked"], [], false, [],
		{"cells": [5, 5, 6], "amounts": [98_304, EIGHTH, 163_840]})
	_put(rows, "level_one_none", "h", [_liq(water, eighths(1))], [], ["pair: nothing taken"])
	_put(rows, "move_two_classes", "v", [_liq(water, [EIGHTH]), _liq(mercury, [EIGHTH])], [_liq(water, eighths(4))], ["pair: vertical", "pair: two classes"],
		[], true)
	_put(rows, "relief_before_gravity", "v", [_liq(water, eighths(2))], [_liq(water, eighths(9))], ["pass: relief taken", "taken: move b to a"], [], true)
	var pressed: Array = [[100, 40], [40, 100], [70, 70], [100, -50]]
	for pair: Array in pressed:
		var meets: Array = ["pair: a pressure weighs"]
		if pair[1] < 0:
			meets.append("edge: a negative pressure")
		_put(rows, "pressed_%d_%d" % pair, "h", [_liq(water, eighths(9))], [_liq(water, eighths(8))], meets, [], false, pair)
	_put(rows, "sped_three_at_the_gate", "h", [_liq(water, eighths(3))], [_liq(water, [EIGHTH])], ["pair: loud by a speed"], [[3, W_VEL_Y, QUIET]])
	_put(rows, "sped_three_under_the_gate", "h", [_liq(water, eighths(3))], [_liq(water, [EIGHTH])], ["pair: quiet", "taken: move a to b"],
		[[3, W_VEL_Y, QUIET - 1]])
	_put(rows, "sped_nine_at_the_gate", "h", [_liq(water, eighths(9))], [_liq(water, [EIGHTH])],
		["pair: loud by a speed", "move: in a pair loud by a speed", "pass: relief taken"], [[9, W_VEL_X, -QUIET]])
	_put(rows, "sped_nine_under_the_gate", "h", [_liq(water, eighths(9))], [_liq(water, [EIGHTH])], ["pair: quiet"], [[9, W_VEL_X, 1 - QUIET]])
	## Order by index: the particles of a laid around one of b, so a's
	## order is not a run of indexes.
	var props := L.props()
	var around := fixture(props, "h")
	L.lay(around, 5, water, LIQUID, [EIGHTH])
	L.lay(around, 6, water, LIQUID, [EIGHTH])
	L.lay(around, 5, water, LIQUID, eighths(2))
	form(around)
	_case(rows, "ties_to_first_around", props, around, ["taken: move a to b"], {"cells": [6, 6, 5, 5]})
	var u := 16_384
	_put(rows, "ties_across_classes", "h", [_liq(water, [4 * u, 51 * u])], [_liq(mercury, [6 * u, 6 * u])], ["pair: two classes"])
	var forty: Array[int] = []
	for _k in range(40):
		forty.append(16_384)
	_put(rows, "pass_cap_forty", "v", [_liq(water, forty)], [], ["pair: the pass cap reached"], [], true)
	_put(rows, "guard_closed_three", "h", [_liq(mercury, [FRAC_ONE, FRAC_ONE, FRAC_ONE])], [],
		["pass: the guard closed", "move: in a closed pass", "edge: a whole-cell particle of mercury", "pass: relief taken"], [], false, [],
		{"cells": [6, 5, 5], "amounts": [FRAC_ONE, FRAC_ONE, FRAC_ONE]})
	_put(rows, "guard_closed_mixed", "h", [_liq(water, [1]), _liq(mercury, [FRAC_ONE, FRAC_ONE, FRAC_ONE])], [],
		["pass: the guard closed", "edge: an amount of one quantum"])
	## The guard reads the largest live amount, the out particles among
	## them (N5; LiqSettle.gravity_open: "they stand in the fills"). Cell
	## a holds twenty eighths of water (particles 0 to 19), a whole cell
	## of steam (20), which is out beside the liquids, and forty eighths
	## of mercury (21 to 60): a fill of 60 * 131_072 + 1_048_576 =
	## 8_912_896; b is empty. With the steam's whole cell and mercury's
	## class the guard is closed while the larger fill is at least
	## 2_873_853 (221_185 * 4_971_005 = 1_099_511_740_925, not under
	## 2^40), and it is at every pass: after 31 moves of an eighth a
	## still holds 4_849_664. From the particles that take part the
	## largest amount would be an eighth: (221_184 * 131_072 >> 20) + 1
	## = 27_649, times at most 1_048_576 + 131_072 + 8_912_896 =
	## 10_092_544, is 279_048_749_056, under 2^40: open. So every pass is
	## closed and only relief counts. A move of an eighth from a to b
	## relieves at every pass (at the thirty-second, a's excess is
	## 3_801_088 and b's 3_014_656: 131_072 * (131_072 - 7_602_176 +
	## 6_029_312 + 131_072) is under 0), every eighth of a relieves
	## alike, and the first in a's order crosses: the twenty waters, then
	## twelve mercuries, when the pass cap of 32 ends the pair. (A share
	## is the equalising amount, half the fills' difference, which is
	## over a cell until pass 26 and then an eighth's worth, the whole
	## move's value, which comes first.) Were a pass open, the gravity
	## change would tell the water's move from the mercury's and other
	## particles would cross. No law test of Tasks 3 to 9 lays this pair.
	_put(rows, "guard_closed_by_an_out_particle", "h",
		[_liq(water, eighths(20)), _steam([FRAC_ONE]), _liq(mercury, eighths(40))], [],
		["pass: the guard closed by the amount of a particle that takes no part", "pair: a gas out beside a liquid", "move: in a closed pass",
			"pair: the pass cap reached"], [], false, [],
		{"cells": [6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 5, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6,
			5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5]})
	_put(rows, "gas_alone_relieves", "h", [_steam(eighths(9))], [], ["pair: gas alone", "move: of a gas alone"])
	_put(rows, "water_alone_relieves", "h", [_liq(water, eighths(9))], [], ["pass: relief taken", "taken: move a to b"])
	_put(rows, "gas_beside_liquid", "h", [_steam(eighths(9))], [_liq(water, [EIGHTH])], ["pair: a gas out beside a liquid"])
	_put(rows, "gas_with_water_in_a", "h", [_steam(eighths(8)), _liq(water, [EIGHTH])], [], ["pair: a gas out beside a liquid"])
	for late: Array in [[4, 9], [7, 8]]:
		## A gas laid after the fields were formed: the cell's fill of
		## stage 3 does not count it.
		var thin := fixture(props, "v")
		L.lay(thin, 4, H.STEAM, GAS, [EIGHTH])
		L.lay(thin, 7, H.STEAM, GAS, [EIGHTH])
		form(thin)
		var late_cell: int = late[0]
		var late_count: int = late[1]
		L.lay(thin, late_cell, H.STEAM, GAS, eighths(late_count))
		LiqCellLists.run(thin)
		_case(rows, "thin_gas_%d_%d" % late, props, thin, ["pair: gas alone"])
	for count_b: int in [3, 4]:
		_put(rows, "film_over_%d" % count_b, "v", [_liq(water, [EIGHTH])], [_liq(water, eighths(count_b))], ["pair: vertical"], [[0, W_VEL_Y, 5000]])


static func _pair_cases(rows: Array[Dictionary]) -> void:
	## The pair's read (test_liquid_settle_pair.gd, Task 3).
	var water := H.WATER
	var mercury := H.MERCURY
	_put(rows, "classes_by_shift", "h", [_liq(water, [300_000]), _steam([1000])], [_sand([200_000]), _liq(mercury, [EIGHTH])],
		["pair: three classes or more", "pair: a gas out beside a liquid", "edge: a negative pressure"], [], false, [100, -5])
	_put(rows, "dead_particle_absent", "h", [_liq(water, [EIGHTH]), _liq(mercury, [0]), _liq(water, [EIGHTH])], [_liq(water, [EIGHTH])],
		["pair: a dead particle in a run", "pair: quiet", "pair: one class"], [[1, W_VEL_X, 100_000]])
	_put(rows, "out_particles_count", "v", [_liq(water, [EIGHTH]), _steam([1000])], [_steam([2000]), _liq(water, [EIGHTH])],
		["pair: a gas out beside a liquid"])
	_put(rows, "one_class_two_keys", "h", [_liq(water, [300_000, 300_000])], [_liq(water, [200_000, 150_000])], ["pair: two keys of one class"],
		[[2, W_SOLUTE_A, H.ASH], [2, W_SOLUTE_AMT_A, 1000], [3, W_SOLUTE_A, H.ASH], [3, W_SOLUTE_AMT_A, 1000]])
	_put(rows, "one_class_upright", "v", [_liq(water, [300_000, 300_000])], [_liq(water, [200_000, 150_000])],
		["pair: one class", "credit: untouched where the pace does not act"], [[0, W_SINK_CREDIT, 1111], [1, W_SINK_CREDIT, -2222]])
	_put(rows, "flight_over_air", "v", [_liq(water, [EIGHTH])], [], ["pair: an out particle in flight", "pair: nothing taken"])


static func _whole_cases(rows: Array[Dictionary]) -> void:
	## The swap and the exchange (test_liquid_settle.gd, Tasks 5 and 6).
	var water := H.WATER
	var mercury := H.MERCURY
	var tracer := tracer_rows()
	var motion: Array = [
		[0, W_VEL_X, 100], [0, W_VEL_Y, 200], [0, W_CARRY_X, 3], [0, W_CARRY_Y, 4], [8, W_VEL_X, 100], [8, W_VEL_Y, 200], [8, W_CARRY_X, 3],
		[8, W_CARRY_Y, 4],
	]
	_put(rows, "tracer_first_swap", "v", tracer[0], tracer[1],
		["taken: swap", "swap: paced", "pace: paid in an odd row", "pair: the pace acts, upper row odd",
		"credit: reset on a particle that held no candidate"], motion, true, [],
		{"cells": [7, 4, 4, 4, 4, 4, 4, 4, 4, 7, 7, 7, 7, 7, 7, 7], "credits": [5056, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]})
	_put(rows, "swap_levels_an_interface", "h", [_liq(mercury, eighths(8))], [_liq(water, eighths(8))], ["taken: swap", "swap: unpaced"])
	_put(rows, "swap_loud_at_the_gate", "v", tracer[0], tracer[1], ["pair: loud by a speed", "pair: nothing taken"], [[1, W_VEL_X, QUIET]], true)
	_put(rows, "swap_loud_under_the_gate", "v", tracer[0], tracer[1], ["pair: quiet", "taken: swap"], [[1, W_VEL_X, QUIET - 1]], true)
	_put(rows, "swap_loud_relief", "v", [_liq(mercury, [300_000]), _liq(water, eighths(6))],
		[_liq(water, [262_144, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, 93_216])], ["swap: in a pair loud by a speed", "pass: relief taken"],
		[[1, W_VEL_X, QUIET]], true)
	var crowd := _liq(mercury, [FRAC_ONE, FRAC_ONE])
	_put(rows, "swap_closed", "v", [_liq(mercury, [300_000]), _liq(water, eighths(5)), crowd],
		[_liq(water, eighths(7)), _liq(mercury, [224_288]), crowd], ["pass: the guard closed"], [], true)
	var one_for_two: Array = [[_liq(mercury, [2 * EIGHTH]), _liq(water, eighths(6))], [_liq(water, eighths(8))]]
	_put(rows, "exchange_one_for_two", "v", one_for_two[0], one_for_two[1],
		["taken: exchange", "exchange: from a", "exchange: one for many", "exchange: the group equals the amount", "exchange: paced"], [], true, [],
		{"cells": [7, 4, 4, 4, 4, 4, 4, 4, 4, 7, 7, 7, 7, 7, 7], "credits": [5056, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]})
	_put(rows, "exchange_one_for_two_even_row", "low", one_for_two[0], one_for_two[1],
		["taken: exchange", "pace: paid in an even row", "pair: the pace acts, upper row even"], [], true)
	_put(rows, "three_tries_one_short", "v", [_liq(mercury, [300_000]), _liq(water, [EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, 93_216])],
		[_liq(water, eighths(8, 93_216))], ["taken: exchange"], [], true)
	_put(rows, "three_tries_reaching", "v", [_liq(mercury, [300_000]), _liq(water, eighths(5))], [_liq(water, eighths(9, 93_216))],
		["taken: exchange"], [], true)
	_put(rows, "three_tries_all_short", "v", [_liq(mercury, [FRAC_ONE])], [_liq(water, eighths(5))],
		["exchange: the whole class crosses and falls short", "edge: a whole-cell particle of mercury"], [], true)
	_put(rows, "three_classes_below", "v", [_liq(mercury, [2 * EIGHTH])], [_sand([2 * EIGHTH]), _liq(water, eighths(5))],
		["pair: three classes or more"], [], true)
	var mixed_b: Array = []
	for _k in range(4):
		mixed_b.append(_sand([EIGHTH]))
		mixed_b.append(_liq(water, [EIGHTH]))
	_put(rows, "three_classes_alternating", "v", [_liq(mercury, [2 * EIGHTH]), _liq(water, eighths(6))], mixed_b,
		["pair: three classes or more", "taken: exchange"], [], true)
	_put(rows, "exchange_from_below", "v", [_liq(mercury, eighths(8))], [_liq(water, [2 * EIGHTH]), _liq(water, eighths(6))],
		["exchange: from b", "exchange: one for many"], [], true)
	_put(rows, "exchange_loud_at_the_gate", "v", one_for_two[0], one_for_two[1], ["pair: loud by a speed", "pair: nothing taken"],
		[[1, W_VEL_Y, -QUIET]], true)
	_put(rows, "exchange_loud_under_the_gate", "v", one_for_two[0], one_for_two[1], ["taken: exchange"], [[1, W_VEL_Y, 1 - QUIET]], true)
	_put(rows, "exchange_not_in_a_closed_pass", "v", [_liq(mercury, [300_000]), _liq(water, eighths(5)), crowd],
		[_liq(water, eighths(8, 224_288)), crowd], ["pass: the guard closed"], [], true)
	_put(rows, "exchange_needs_two_classes", "v", [_liq(mercury, [300_000, 300_000])], [_liq(mercury, [200_000, 150_000])], ["pair: one class"], [], true)
	_put(rows, "exchange_out_particles_absent", "v", [_liq(mercury, [2 * EIGHTH]), _liq(water, eighths(6))], [_steam([EIGHTH]), _liq(water, eighths(7))],
		["pair: a gas out beside a liquid"], [], true)
	_put(rows, "exchange_out_beside", "h", [_steam([EIGHTH]), _liq(water, eighths(7))], [_liq(mercury, eighths(8))],
		["pair: a gas out beside a liquid"])
	var light := light_props()
	var light_id := light.id_of("Light")
	_case(rows, "group_passes_over_out", light,
		stand(light, "v", [_liq(water, [2 * EIGHTH]), _liq(light_id, eighths(6))], [_steam([EIGHTH]), _liq(light_id, eighths(7))], [], true),
		["pair: a gas out beside a liquid"])
	var u := 65_536
	_put(rows, "swap_exchange_ties", "h", [_liq(water, [3 * u, 2 * u])], [_liq(mercury, [2 * u])], ["pair: two classes"])
	_put(rows, "swap_exchange_ties_keyed", "h", [_liq(water, [3 * u, 2 * u, 3 * u])], [_liq(mercury, [2 * u, 4 * u, 2 * u])],
		["pair: two keys of one class"], [[1, W_SOLUTE_A, H.ASH]])
	for sort: String in ["h", "v"]:
		_put(rows, "valued_" + sort, sort, [_liq(mercury, eighths(2)), _liq(water, eighths(1))], [_liq(water, eighths(4)), _liq(mercury, eighths(1))],
			["pair: two classes"], [], true)
	_put(rows, "whole_mercury_over_water", "v", [_liq(mercury, [FRAC_ONE])], [_liq(water, eighths(8))],
		["edge: a whole-cell particle of mercury", "exchange: one for many"], [], true)
	## The tie of an exchange's two tries (S8, S7; the state the review of
	## Task 18 found): no law test lays it, and without it the order of
	## the two tries is held by nothing (the pack with the reaching count
	## tried first equals the twin on every other state). Side by side, u
	## a sixteenth of a cell (65_536): a holds 4 u and 4 u of mercury
	## (particles 0 and 1) and 5 u of water (2); b holds water of 1 u, 2 u,
	## 2 u and 8 u (3 to 6). The waters 2, 3, 4 and 6 carry ash as their
	## first solute and are of one key; particle 5 is of a key no other
	## particle holds. Both cells hold 13 u, no pressure is laid, so a
	## candidate whose net transfer is at most 3 u leaves the compression
	## as it is, 0.
	## In a pair side by side (hh = 0) a cell of M of mercury under W of
	## water holds the gravity rho_m * M^2 + rho_w * W * (2 * M + W) (S6:
	## each class by its own amount and twice what lies under it; the
	## slopes of slope_of are its derivatives). When t of mercury passes
	## from a to b and s of water from b to a it changes by
	##   rho_m * ((M_a - t)^2 + (M_b + t)^2 - M_a^2 - M_b^2)
	##   + 2 * rho_w * t * (W_b - W_a)
	##   + 2 * rho_w * (s^2 - s * (F_b - F_a + 2 * t)),
	## F the two fills. Where the fills are equal the last line is 2 *
	## rho_w * ((s - t)^2 - t^2): the water's sum counts by its distance
	## from the mercury's amount alone, on whichever side of it.
	## S8's walk of b's water for particle 0 (t = 4 u) sums 1 u, 3 u and
	## 5 u and stops at the third particle, whose sum passes 4 u: the
	## tries are the first two (3 u, the count one short) and then the
	## first three (5 u, the reaching count), 1 u either side of 4 u. Each
	## is valued, with M_a = 8 u, M_b = 0, W_a = 5 u and W_b = 13 u,
	##   rho_m * (16 + 16 - 64) u^2 + 2 * rho_w * 4 * 8 u^2
	##   + 2 * rho_w * (1 - 16) u^2 = (-32 * rho_m + 34 * rho_w) * u^2
	##   = (-7_077_888 + 557_056) * 2^32 = -28_006_760_182_710_272,
	## and each leaves the compression as it is (a net of 1 u to b, of 1 u
	## to a). S8 gives the count one short first and S7 gives a tie to the
	## first: the first two cross.
	## The rest of the first pass, by the same formula. A move out of a
	## puts b past a cell (a's least particle is 4 u), and so does the 8 u
	## out of b; a water of 1 u or 2 u out of b raises the gravity (2 *
	## rho_w * s^2). The swap of a mercury for the water of 1 u is (-32 *
	## rho_m + 50 * rho_w) * u^2 = -26_880_860_275_867_648 and for one of
	## 2 u (-32 * rho_m + 40 * rho_w) * u^2 = -27_584_547_717_644_288,
	## both above the tries (s further from t); for the 8 u it puts a past
	## a cell. Out of b, the try of a water of 1 u or 2 u for a's first
	## mercury is that swap again, and the 8 u for both mercuries mirrors
	## the pair: 0. Particle 1's tries are particle 0's, later. No key
	## stands in both cells off its optimum (the ash key's is 0 at equal
	## fills; mercury is in a alone, so no exchange share either). The
	## exchange with change, particle 0 for the first two waters and 1 u
	## of the third, would be valued (-32 * rho_m + 32 * rho_w) * u^2 =
	## -28_147_497_671_065_600, under the tries: it is refused, because
	## particle 5, the giver of the change, has no receiver of its key in
	## a or among the crossing two (S17); out of b, a water's change
	## would be mercury's to give and no mercury stands in b to take it.
	## That is what the solute words are for: without them particle 0's
	## change is taken and the tries' order shows nowhere. The outcome of
	## the stage is derived in the pack's test
	## (settle_pack_equals_twin_on_states).
	## Why a pair side by side: a tie needs the two tries at one distance
	## either side of the particle's amount and both leaving the
	## compression as it is, which equal fills under a cell give. In a
	## vertical pair the upper cell's height stands in its slopes: for a
	## mercury leaving the upper cell the last line's F_b - F_a becomes
	## F_b - F_a - FRAC_ONE, so the tie asks a lower cell a whole cell
	## fuller than the upper, which is over a cell, where the two tries'
	## opposite nets change the compression unlike. No tie was found in
	## a vertical pair by search either (Task 18's and its review's).
	_put(rows, "exchange_tries_tie", "h", [_liq(mercury, [4 * u, 4 * u]), _liq(water, [5 * u])], [_liq(water, [u, 2 * u, 2 * u, 8 * u])],
		["taken: exchange", "exchange: from a", "exchange: one for many", "exchange: unpaced", "exchange: one short of the reaching count",
		"exchange: the two tries at one value, the count one short taken", "change: refused for want of a receiver",
		"pair: two keys of one class", "taken: share", "share: b to a", "share: paced, the key marked", "share: unpaced"],
		[[2, W_SOLUTE_A, H.ASH], [3, W_SOLUTE_A, H.ASH], [4, W_SOLUTE_A, H.ASH], [6, W_SOLUTE_A, H.ASH]], false, [],
		{"cells": [6, 5, 5, 5, 5, 6, 6], "amounts": [259_717, 264_571, 327_680, 98_304, 131_072, 131_072, 491_520]})


static func _share_cases(rows: Array[Dictionary]) -> void:
	## The share (test_liquid_settle_share.gd, Task 7).
	var water := H.WATER
	var mercury := H.MERCURY
	var three: Array[int] = [200_000, 200_000, 200_000]
	var two: Array[int] = [200_000, 200_000]
	_put(rows, "share_worked_water", "h", [_liq(water, three)], [_liq(water, two)], ["taken: share", "share: a to b", "share: paced, the key marked"],
		[], false, [], {"cells": [5, 5, 5, 6, 6], "amounts": [150_000, 200_000, 200_000, 250_000, 200_000]})
	_put(rows, "share_worked_mercury", "h", [_liq(mercury, three)], [_liq(mercury, two)], ["taken: share", "share: unpaced"],
		[], false, [], {"cells": [5, 5, 5, 6, 6], "amounts": [100_000, 200_000, 200_000, 300_000, 200_000]})
	_put(rows, "share_film", "v", [_liq(mercury, [80_000])], [_liq(mercury, eighths(8, 51_222))], ["taken: share", "share: unpaced"],
		[], false, [], {"cells": [4, 7, 7, 7, 7, 7, 7, 7, 7], "amounts": [150, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH]})
	_put(rows, "share_remainder_under", "h", [_liq(mercury, [300_000, 100_000])], [_liq(mercury, [200_002])], ["pair: one class"])
	_put(rows, "share_remainder_at", "h", [_liq(mercury, [300_000, 100_000])], [_liq(mercury, [200_000])], ["pair: one class"])
	_put(rows, "share_ceiling_near", "h", [_liq(mercury, [900_000, 400_000])], [_liq(mercury, [FRAC_ONE - 3000])], ["taken: share"])
	_put(rows, "share_ceiling_smallest", "h", [_liq(mercury, [900_000, 400_000])], [_liq(mercury, [FRAC_ONE, 30_000, 30_000])], ["taken: share"])
	_put(rows, "share_ceiling_mirrored", "h", [_liq(mercury, [FRAC_ONE - 3000])], [_liq(mercury, [900_000, 400_000])], ["share: b to a"])
	var registry := registry_props()
	var bands: Array = [["Mercury", 202_047, 200_000], ["Oil", 202_047, 200_000], ["Mercury", 202_048, 200_000], ["Oil", 202_048, 200_000],
		["Mercury", 200_000, 202_047], ["Mercury", 200_000, 202_048]]
	for band: Array in bands:
		var sub_name: String = band[0]
		var sub := registry.id_of(sub_name)
		var amount_a: int = band[1]
		var amount_b: int = band[2]
		var taken := absi(amount_a - amount_b) == 2048
		_case(rows, "share_band_%s_%d_%d" % band, registry, stand(registry, "h", [_liq(sub, [amount_a])], [_liq(sub, [amount_b])]),
			["taken: share"] if taken else ["pair: nothing taken"])
	var motion: Array = [[0, W_VEL_X, 100], [0, W_VEL_Y, 200], [0, W_CARRY_X, 3], [0, W_CARRY_Y, 4], [2, W_VEL_X, -50], [2, W_VEL_Y, 60],
		[2, W_CARRY_X, 5], [2, W_CARRY_Y, -6]]
	_put(rows, "share_level", "h", [_liq(mercury, [200_000])], [_liq(mercury, [900_000, 100_000])], ["share: b to a"])
	_put(rows, "share_upright", "v", [_liq(mercury, [200_000])], [_liq(mercury, [900_000, 100_000])], ["pair: vertical"], motion)
	_put(rows, "share_books", "h", [_liq(water, three)], [_liq(water, two)], ["share: carries energy or a solute"],
		[[0, W_ENERGY, 1001], [0, W_SOLUTE_AMT_A, 7], [0, W_SOLUTE_AMT_B, 3], [3, W_ENERGY, 40], [3, W_SOLUTE_AMT_A, 2]])
	_put(rows, "share_with_dead_in_b", "h", [_liq(mercury, [300_000])], [_liq(mercury, [0, 200_000])], ["pair: a dead particle in a run", "taken: share"])
	_put(rows, "share_with_dead_alone", "h", [_liq(mercury, [300_000])], [_liq(mercury, [0])], ["pair: a dead particle in a run", "pair: nothing taken"])
	_put(rows, "share_with_dead_in_a", "h", [_liq(mercury, [0, 300_000])], [_liq(mercury, [200_000])], ["pair: a dead particle in a run", "taken: share"])
	_put(rows, "share_two_keys", "h", [_liq(water, [150_000]), _liq(water, [250_000])], [_liq(water, [200_000]), _liq(water, [100_000])],
		["pair: two keys of one class"], [[1, W_SOLUTE_A, H.ASH], [3, W_SOLUTE_A, H.ASH]])
	_put(rows, "share_ends_film", "v", [_liq(mercury, [80_000])], [_liq(mercury, [FRAC_ONE - 1])], ["pair: vertical"])
	_put(rows, "share_ends_quantum", "h", [_liq(mercury, [1])], [_liq(mercury, [600_000])], ["edge: an amount of one quantum"])
	_put(rows, "share_ends_ones", "h", [_liq(mercury, [1, 1, 1])], [_liq(mercury, [1])], ["edge: an amount of one quantum"])
	_put(rows, "share_ends_salted", "h", [_liq(mercury, [1]), _liq(mercury, [FRAC_ONE])], [_liq(mercury, [100_000])], ["pair: loud by a speed"],
		[[1, W_SOLUTE_A, H.ASH], [1, W_SOLUTE_AMT_A, 5], [2, W_VEL_X, QUIET]])
	_put(rows, "share_ends_whole", "h", [_liq(mercury, [FRAC_ONE])], [_liq(mercury, [FRAC_ONE])], ["edge: a whole-cell particle of mercury"])
	_put(rows, "share_range_words", "h", [_liq(mercury, [1])], [_liq(mercury, [FRAC_ONE - 1])], ["share: b to a", "edge: an amount of one quantum"],
		[[0, W_ENERGY, WORD_MAX], [0, W_SOLUTE_A, H.ASH], [0, W_SOLUTE_AMT_A, WORD_MAX], [1, W_SOLUTE_A, H.ASH]])
	_put(rows, "share_range_words_wide", "h", [_liq(mercury, [600_000])], [_liq(mercury, [400_000])], ["share: carries energy or a solute"],
		[[0, W_ENERGY, WORD_MAX], [0, W_SOLUTE_A, H.ASH], [0, W_SOLUTE_AMT_A, WORD_MAX], [1, W_SOLUTE_A, H.ASH]])
	_put(rows, "share_two_classes_sums", "h", [_liq(mercury, [200_000]), _liq(water, [300_000])], [_liq(mercury, [200_000]), _liq(water, [100_000])],
		["pair: two classes"])
	_put(rows, "share_over", "h", [_liq(mercury, [900_000, 200_000])], [_liq(mercury, [100_000])], ["pass: relief taken"])
	_put(rows, "share_over_loud", "h", [_liq(mercury, [900_000, 200_000])], [_liq(mercury, [100_000])], ["share: in a loud pair"],
		[[2, W_VEL_X, QUIET]])
	_put(rows, "share_crowd_closed", "h", [_liq(mercury, [FRAC_ONE, FRAC_ONE, FRAC_ONE, 300_000])], [_liq(mercury, [FRAC_ONE, FRAC_ONE, 100_000])],
		["share: in a closed pass", "pass: the guard closed"])
	var heavy := heavy_props()
	var heavy_id := heavy.id_of("Heavy")
	_case(rows, "share_heavy_closed", heavy, stand(heavy, "h", [_liq(heavy_id, [900_000, 400_000])], [_liq(heavy_id, [700_000])]),
		["edge: class 1_048_575", "pass: the guard closed"])
	_put(rows, "share_out_particles_absent", "h", [_steam([300_000]), _liq(water, [200_000])], [_steam([100_000]), _liq(water, [200_000])],
		["pair: a gas out beside a liquid"])
	_put(rows, "share_whole_amount_ties", "h", [_liq(mercury, [60_000]), _steam(eighths(8))], [_liq(mercury, [100_000])], ["pair: loud by a speed"],
		[[9, W_VEL_X, QUIET]])


static func _xshare_cases(rows: Array[Dictionary]) -> void:
	## The exchange share (test_liquid_settle_share.gd, Task 8).
	var water := H.WATER
	var mercury := H.MERCURY
	_put(rows, "xshare_level", "h", [_liq(mercury, [500_000]), _liq(water, [548_576])], [_liq(mercury, [500_000]), _liq(water, [548_576])],
		["pair: nothing taken"])
	_put(rows, "xshare_near", "h", [_liq(mercury, [500_001]), _sand([548_575])], [_liq(mercury, [500_000]), _sand([548_576])], ["pair: two classes"])
	_put(rows, "xshare_shut", "v", [_liq(mercury, [500]), _liq(water, [1_048_076])], [_liq(mercury, [500_000]), _liq(water, [548_576])],
		["pair: the pace acts, upper row odd"])
	var scenes: Array = [
		["h", [700_000], [348_576], [100_000], [948_576]], ["h", [200_000, 250_000, 250_000], [348_576], [100_000], [948_576]],
		["h", [700_000], [348_576], [100_000], [228_576, 240_000, 240_000, 240_000]],
		["h", [150_000, 250_000, 250_000, 50_000], [100_000, 100_000, 148_576], [60_000, 20_000, 20_000], [300_000, 348_576, 300_000]],
		["v", [300_000], [748_576], [950_000], [400_000]], ["v", [300_000], [950_000], [500_000], [548_576]],
		["v", [1023], [1_047_553], [500_000], [548_576]], ["v", [1024], [1_047_552], [500_000], [548_576]],
		["h", [502_047], [546_529], [500_000], [548_576]], ["h", [502_048], [546_528], [500_000], [548_576]],
		["h", [600_001], [448_575], [400_000], [648_576]],
	]
	for at in range(scenes.size()):
		var scene: Array = scenes[at]
		var sort: String = scene[0]
		_put(rows, "xshare_scene_%d" % at, sort, [_liq(mercury, scene[1]), _sand(scene[2])], [_liq(mercury, scene[3]), _sand(scene[4])],
			["pair: two classes"])
	_put(rows, "xshare_amount_and_bands", "h", [_liq(mercury, [502_048]), _liq(water, [546_528])], [_liq(mercury, [500_000]), _liq(water, [548_576])],
		["taken: exchange share", "exchange share: horizontal"], [], false, [],
		{"cells": [5, 5, 6, 6], "amounts": [501_536, 547_040, 500_512, 548_064]})
	for lighter: Array in [[water, LIQUID, "water"], [H.SAND, SEDIMENT, "sand"]]:
		var light_sub: int = lighter[0]
		var light_kind: int = lighter[1]
		var light_name: String = lighter[2]
		var rows_a: Array = [_liq(mercury, [300_000]), [light_sub, light_kind, [748_576]]]
		var rows_b: Array = [_liq(mercury, [500_000]), [light_sub, light_kind, [548_576]]]
		_put(rows, "xshare_sorts_" + light_name, "v", rows_a, rows_b, ["taken: exchange share", "exchange share: under the pace"])
		_put(rows, "xshare_loud_" + light_name, "v", rows_a, rows_b, ["pair: loud by a speed"], [[3, W_VEL_X, QUIET]])
		_put(rows, "xshare_levels_" + light_name, "h", [_liq(mercury, [600_000]), [light_sub, light_kind, [448_576]]],
			[_liq(mercury, [400_000]), [light_sub, light_kind, [648_576]]], ["taken: exchange share", "exchange share: horizontal"])
	_put(rows, "xshare_only_when_nothing_lowers_compression", "h", [_liq(mercury, [400_000]), _liq(water, [648_576, 100_000])],
		[_liq(mercury, [600_000]), _liq(water, [348_576])], ["pass: relief taken"])
	var waters: Array = [
		[400_000, 324_288, 600_000, 224_288, false, false], [400_000, 324_288, 600_000, 224_288, true, false],
		[600_000, 224_288, 400_000, 324_288, false, false], [600_000, 224_288, 400_000, 324_288, false, true],
	]
	for at in range(waters.size()):
		var row: Array = waters[at]
		var salted_a := 1 if row[4] else 2
		var salted_b := 4 if row[5] else 5
		_put(rows, "xshare_two_waters_%d" % at, "h", [_liq(mercury, [row[0]]), _liq(water, [row[1], row[1]])],
			[_liq(mercury, [row[2]]), _liq(water, [row[3], row[3]])], ["pair: two keys of one class"],
			[[salted_a, W_SOLUTE_A, H.ASH], [salted_b, W_SOLUTE_A, H.ASH]])
	_put(rows, "xshare_keys_order_and_ties", "h", [_liq(mercury, [400_000]), _sand([300_000]), _liq(water, [348_576])],
		[_liq(mercury, [400_000]), _sand([200_000]), _liq(water, [448_576])], ["pair: three classes or more"])
	## The scene of the nesting of the keys (carry-forward, Task 8's
	## review): the first share's class the outer walk.
	_put(rows, "xshare_keys_nesting", "h", [_sand([8800, 8800, 8800]), _liq(mercury, [500_000]), _liq(water, [261_088, 261_088])],
		[_sand([150]), _liq(mercury, [494_350]), _liq(water, [5000, 549_076])], ["pair: three classes or more", "pair: two keys of one class"],
		[[5, W_SOLUTE_A, H.ASH], [9, W_SOLUTE_A, H.ASH]])
	_put(rows, "xshare_dead_giver", "v", [_liq(mercury, [100_000]), _sand([948_576])], [_liq(mercury, [500_000]), _sand([548_576])],
		["exchange share: a giver left dead", "credit: stored on a particle that died in the pair"],
		[[0, W_ENERGY, 900], [0, W_VEL_X, 50], [0, W_SINK_CREDIT, 300]])
	_put(rows, "xshare_dead_giver_absent", "h", [_liq(mercury, [0, 400_000]), _sand([648_576])], [_liq(mercury, [600_000]), _sand([448_576])],
		["pair: a dead particle in a run"])
	_put(rows, "xshare_out_particles_absent", "h", [_liq(mercury, [600_000]), _steam([448_576])], [_liq(mercury, [400_000]), _steam([648_576])],
		["pair: a gas out beside a liquid"])


static func _change_cases(rows: Array[Dictionary]) -> void:
	## The exchange with change (test_liquid_settle_change.gd, Task 9).
	var water := H.WATER
	var mercury := H.MERCURY
	var grain := grain_rows()
	var eight := _liq(water, eighths(8))
	_put(rows, "change_grain", "v", grain[0], grain[1],
		["taken: exchange with change", "change: from a", "change: nothing crosses back", "change: the receiver in the particle's cell",
		"change: paced"], [], true, [],
		{"cells": [7, 4, 4, 4, 4, 4, 4, 4, 4, 7, 7, 7, 7, 7, 7, 7, 7],
		"amounts": [16_573, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, 114_499, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH,
		EIGHTH], "credits": [3276, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]})
	_put(rows, "change_grain_even_row", "low", grain[0], grain[1], ["taken: exchange with change", "pace: paid in an even row"], [], true)
	_put(rows, "change_receiver_smallest", "v", [_liq(mercury, [200_000]), _liq(water, [300_000, 90_000, 360_000, 98_576])], [eight],
		["taken: exchange with change"], [[2, W_SOLUTE_A, H.ASH]], true)
	_put(rows, "change_receiver_keyed", "v", [_liq(mercury, [200_000]), _liq(water, [448_576, 400_000])], [eight], ["pair: two classes"],
		[[1, W_SOLUTE_A, H.ASH], [2, W_SOLUTE_A, H.ASH]], true)
	_put(rows, "change_receiver_tie", "v", [_liq(mercury, [200_000]), _liq(water, [EIGHTH, EIGHTH, 586_432])], [eight], ["taken: exchange with change"],
		[], true)
	_put(rows, "change_receiver_first", "v", [_liq(mercury, [200_000]), _liq(water, [300_000, 548_576])], [eight], ["taken: exchange with change"],
		[], true)
	_put(rows, "change_receiver_crossing", "v", [_liq(mercury, [300_000]), _liq(water, [748_576])], [_liq(water, [200_000, 50_000, 798_576])],
		["change: with a group crossing"], [[1, W_SOLUTE_A, H.ASH]], true)
	_put(rows, "change_ceiling_met", "v", [_liq(mercury, [100_000]), _liq(water, [948_576])], [eight], ["taken: exchange with change"], [], true)
	_put(rows, "change_ceiling_over", "v", [_liq(mercury, [100_000]), _liq(water, [948_577])], [eight], ["pair: two classes"], [], true)
	_put(rows, "change_no_receiver_of_the_key", "v", [_liq(mercury, [100_000]), _liq(water, [948_476])], [eight],
		["change: refused for want of a receiver"], [[1, W_SOLUTE_A, H.ASH]], true)
	_put(rows, "change_fitting_swap_wins", "v", [_liq(mercury, [EIGHTH]), _liq(water, eighths(7))], [_liq(water, run_of([2 * EIGHTH], 6))],
		["taken: swap"], [], true)
	_put(rows, "change_level_small", "h", [_liq(mercury, [300_000, 300_000]), _liq(water, [93_216])], [_liq(water, eighths(5))],
		["pair: horizontal"])
	_put(rows, "change_carries_energy_and_solutes", "v", grain[0], grain[1], ["taken: exchange with change"], [
		[0, W_ENERGY, 77],
		[1, W_SOLUTE_A, H.ASH], [1, W_SOLUTE_B, H.SAND], [1, W_ENERGY, 500], [1, W_SOLUTE_AMT_A, 40], [1, W_SOLUTE_AMT_B, 9],
		[1, W_VEL_X, -50], [1, W_VEL_Y, 60], [1, W_CARRY_X, 5], [1, W_CARRY_Y, -6], [1, W_SINK_CREDIT, -4321],
		[9, W_SOLUTE_A, H.ASH], [9, W_SOLUTE_B, H.SAND], [9, W_ENERGY, 1_000_003], [9, W_SOLUTE_AMT_A, 5000], [9, W_SOLUTE_AMT_B, 7],
		[9, W_VEL_X, 70], [9, W_VEL_Y, -80], [9, W_CARRY_X, -7], [9, W_CARRY_Y, 8], [9, W_SINK_CREDIT, 1234],
	], true)
	_put(rows, "change_loud_at_the_gate", "v", grain[0], grain[1], ["pair: loud by a speed"], [[10, W_VEL_Y, -QUIET]], true)
	_put(rows, "change_loud_under_the_gate", "v", grain[0], grain[1], ["taken: exchange with change"], [[10, W_VEL_Y, 1 - QUIET]], true)
	_put(rows, "change_only_when_nothing_lowers_compression", "v", [_sand([16_573]), _liq(water, run_of([114_499], 7, [50_000]))],
		[_liq(water, run_of([], 7, [81_072]))], ["pass: relief taken"], [], true)
	_put(rows, "change_ends_quantum", "v", [_sand([1]), _liq(water, run_of([131_071], 7))], [eight],
		["edge: an amount of one quantum", "taken: exchange with change"], [[9, W_ENERGY, 262_143]], true)
	_put(rows, "change_ends_whole", "v", [_sand([16_573]), _liq(water, [1_032_003])], [_liq(water, [FRAC_ONE])], ["pair: two classes"], [], true)
	_put(rows, "change_ends_mercury", "v", [_liq(mercury, [FRAC_ONE])], [_liq(water, run_of([], 7, [EIGHTH + 1]))],
		["edge: a whole-cell particle of mercury"], [], true)
	_put(rows, "change_ends_below", "v", [_liq(mercury, eighths(8))], [_liq(water, [1]), _liq(mercury, run_of([131_071], 7))],
		["edge: an amount of one quantum"], [], true)
	_put(rows, "change_from_below", "v", [_liq(mercury, [100_000, 200_000, 250_000, 250_000, 248_576])],
		[_liq(mercury, [50_000]), _liq(water, run_of([2 * EIGHTH], 5, [81_072]))], ["change: from b"], [], true)
	_put(rows, "change_from_below_three", "v", [_liq(mercury, eighths(8))], [_liq(water, [100_000]), _sand([948_576])],
		["pair: three classes or more"], [], true)
	_put(rows, "change_levels_an_interface", "h", [_liq(mercury, [300_000, 300_000]), _liq(water, [448_576])], [eight],
		["taken: exchange with change", "change: unpaced"], [[0, W_VEL_X, 100], [0, W_VEL_Y, 200], [0, W_CARRY_X, 3], [0, W_CARRY_Y, 4]])


static func _sink_cases(rows: Array[Dictionary]) -> void:
	## The sink pace (test_liquid_settle_sink.gd, Task 9's amendment).
	var water := H.WATER
	var mercury := H.MERCURY
	var tracer := tracer_rows()
	var gain_water := 5056
	_put(rows, "sink_tracer_waits", "v", tracer[0], tracer[1], ["pace: a holder waited", "pair: nothing taken"], [], false, [],
		{"cells": [4, 4, 4, 4, 4, 4, 4, 4, 7, 7, 7, 7, 7, 7, 7, 7], "credits": [5056, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]})
	_put(rows, "sink_tracer_even_row", "low", tracer[0], tracer[1], ["pace: paid in an even row", "taken: swap", "swap: paced"], [], true, [],
		{"cells": [10, 7, 7, 7, 7, 7, 7, 7, 7, 10, 10, 10, 10, 10, 10, 10], "credits": [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]})
	var ends: Array = [[-POS_ONE, "credit: accrued from -POS_ONE"], [POS_ONE, "pace: paid in an odd row"],
		[POS_ONE - gain_water, "pace: paid in an odd row"], [POS_ONE - gain_water - 1, "pace: a holder waited"]]
	for end: Array in ends:
		var credit: int = end[0]
		_put(rows, "sink_credit_read_%d" % credit, "v", tracer[0], tracer[1], [end[1]], [[0, W_SINK_CREDIT, credit]])
	var waiting := credits_at(1, [1000, -2000, POS_ONE, -POS_ONE, 5, 6, 7]) + [[8, W_SINK_CREDIT, 4321], [15, W_SINK_CREDIT, -4321]]
	_put(rows, "sink_reset_of_a_non_holder", "v", tracer[0], tracer[1], ["credit: reset on a particle that held no candidate", "pace: a holder waited"],
		waiting)
	_put(rows, "sink_reset_sorted", "v", [_liq(water, eighths(8))], [_liq(mercury, eighths(8))], ["credit: reset on a particle that held no candidate"],
		credits_at(0, [1000, -2000, POS_ONE, -POS_ONE, 5, 6, 7, 8]))
	_put(rows, "sink_reset_moved", "v", [_liq(mercury, [EIGHTH]), _liq(water, [EIGHTH])], [_liq(mercury, eighths(6))], ["pair: two classes"],
		credits_at(0, [1111, -2222]))
	_put(rows, "sink_below", "v", [_liq(mercury, eighths(2)), _liq(water, eighths(6))], [_liq(water, [2 * EIGHTH, 2 * EIGHTH, 2 * EIGHTH, 2 * EIGHTH])],
		["pair: the pace acts, upper row odd"], [], true)
	_put(rows, "sink_change_below", "v", [_liq(mercury, [400_000]), _liq(water, [648_576])],
		[_liq(water, [500_000, EIGHTH]), _liq(mercury, [417_504])], ["pair: the pace acts, upper row odd"], [], true)
	_put(rows, "sink_gain_water_first", "v", [_liq(mercury, [EIGHTH]), _sand(eighths(7))], [_liq(water, [EIGHTH]), _sand(eighths(7))],
		["pair: three classes or more"], [], true)
	_put(rows, "sink_gain_sand_first", "v", [_liq(mercury, [EIGHTH]), _sand(eighths(7))], [_sand(eighths(7)), _liq(water, [EIGHTH])],
		["pair: three classes or more"], [], true)
	_put(rows, "sink_not_asked_behind_a_relief", "v", [_liq(mercury, [EIGHTH]), _liq(water, eighths(8))], [_liq(water, eighths(7))],
		["pass: relief taken"])
	## A column of three cells, the pair of the even row over the pair of
	## the odd one.
	var props := L.props()
	var column := ring(props, 3, 6)
	column.obstacle[4] = 1
	lay_rows(column, 7, [_liq(mercury, [EIGHTH]), _liq(water, eighths(8))])
	lay_rows(column, 10, [_liq(water, eighths(7))])
	lay_rows(column, 13, [_liq(water, eighths(8))])
	form(column)
	_case(rows, "sink_column_of_three", props, column, ["pair: the pace acts, upper row even"])
	_put(rows, "sink_stored_range", "v", [_liq(mercury, eighths(2)), _liq(water, eighths(6))], [_liq(mercury, eighths(7)), _liq(water, [EIGHTH])],
		["credit: held to POS_ONE at the store"], credits_at(0, [POS_ONE, 60_000, POS_ONE, POS_ONE, POS_ONE, POS_ONE, POS_ONE, POS_ONE]), false, [],
		{"cells": [7, 4, 4, 4, 4, 4, 4, 4, 7, 7, 7, 7, 7, 7, 7, 4], "credits": [10_112, POS_ONE, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]})
	## The medium between two classes of equal amounts (S18): a full cell
	## of water over a full cell of ash, eight eighths each. The denser
	## class, water, is the more viscous and paces; ash, the lighter, has
	## no viscosity in the fixture's table. No law test of Tasks 3 to 9
	## lays this pair: it is here because the pack's medium at equal
	## amounts read from the lighter class alone was equal to the twin on
	## every other state and on the drawn pairs.
	_put(rows, "sink_medium_at_equal_amounts", "v", [_liq(water, eighths(8))], [[H.ASH, SEDIMENT, eighths(8)]],
		["pair: two classes of equal amounts under the pace, the denser the one that paces", "pace: a holder waited", "pair: nothing taken"],
		[], false, [],
		{"cells": [4, 4, 4, 4, 4, 4, 4, 4, 7, 7, 7, 7, 7, 7, 7, 7], "credits": [2730, 2730, 2730, 2730, 2730, 2730, 2730, 2730, 0, 0, 0, 0, 0, 0, 0, 0]})
	## The medium's amount and its viscosity are read over the live
	## particles, the out ones among them (S18; LiqSettleSink's header):
	## an eighth of steam and seven of mercury over six eighths of Light
	## (a liquid of steam's class, 9, as viscous as water) and a quarter
	## of steam. Class 9 holds nine eighths of the pair with the steams,
	## six without, to mercury's seven: it is the medium by the steams'
	## amounts. By index its particles are a steam (no viscosity in the
	## fixture's table), the six Lights and a steam: its viscosity, the
	## largest of them, is Light's. No law test of Tasks 3 to 9 lays this
	## pair: it is here because a medium read from the particles that
	## take part, and one whose viscosity was its last particle's, were
	## each equal to the twin on every other state and on the drawn
	## pairs.
	var light := light_props()
	var light_id := light.id_of("Light")
	_case(rows, "sink_medium_of_two_substances", light,
		stand(light, "v", [_steam([EIGHTH]), _liq(mercury, eighths(7))], [_liq(light_id, eighths(6)), _steam([2 * EIGHTH])]),
		["pair: under the pace, the medium's most viscous substance neither its first particle's nor its last's",
			"pair: under the pace, the medium named by the amount of a particle that takes no part", "pace: a holder waited",
			"pair: nothing taken", "pair: a gas out beside a liquid"],
		{"cells": [4, 4, 4, 4, 4, 4, 4, 4, 7, 7, 7, 7, 7, 7, 7], "credits": [0, 5460, 5460, 5460, 5460, 5460, 5460, 5460, 0, 0, 0, 0, 0, 0, 0]})
	for lighter: Array in [[water, LIQUID, "water", [668_576]], [H.SAND, SEDIMENT, "sand", [748_576]]]:
		var light_sub: int = lighter[0]
		var light_kind: int = lighter[1]
		var light_name: String = lighter[2]
		_put(rows, "sink_share_cap_" + light_name, "v", [_liq(mercury, [200_000, 180_000]), [light_sub, light_kind, lighter[3]]],
			[[light_sub, light_kind, [500_000, 190_000]], _liq(mercury, [358_576])], ["exchange share: under the pace"],
			[[0, W_SOLUTE_A, H.ASH], [3, W_SOLUTE_A, H.ASH]])
	_put(rows, "sink_shares_leave_credits", "v", [_liq(mercury, [80_000])], [_liq(mercury, eighths(8, 51_222))],
		["credit: untouched where the pace does not act"], [[0, W_SINK_CREDIT, -777]])


static func _edge_cases(rows: Array[Dictionary]) -> void:
	## The arithmetic's edges (design 7.3, N1 to N9).
	var water := H.WATER
	var mercury := H.MERCURY
	## A fill at the word's end (N1): 2047 whole cells and one a quantum
	## short, 2^31 - 1 q, beside a single quantum, in cells 105 and 106
	## (the lowest open row, over the ring, so that nothing is in flight)
	## of a 13 by 10 ring, whose 130 cells hold the 2049 slots. The fields
	## are left as a cleared state's (the stages before the settle are
	## not laid for such a fill): the lists alone are formed. The pair is
	## loud by nothing and its guard is closed, so it relieves by whole
	## moves until the pass cap.
	var props := L.props()
	var full := ring(props, 13, 10)
	for k in range(2048):
		L.add(full, POS_ONE + POS_ONE / 2, 8 * POS_ONE + POS_ONE / 2, 0, 0, water, LIQUID, FRAC_ONE if k < 2047 else FRAC_ONE - 1, 0)
	L.add(full, 2 * POS_ONE + POS_ONE / 2, 8 * POS_ONE + POS_ONE / 2, 0, 0, water, LIQUID, 1, 0)
	LiqCellLists.run(full)
	_case(rows, "edge_fill_at_the_words_end", props, full,
		["edge: a fill at the word's end", "pair: the pass cap reached", "pass: the guard closed", "edge: an amount of one quantum"])
	var tops: Array = [[WORD_MAX, 0], [0, WORD_MAX], [WORD_MAX, WORD_MAX], [WORD_MAX, -WORD_MAX - 1]]
	for at in range(tops.size()):
		_put(rows, "edge_pressure_top_%d" % at, "h", [_liq(water, eighths(9))], [_liq(water, eighths(8))],
			["edge: a pressure of 2^31 - 1", "pair: a pressure weighs"], [], false, tops[at])
		_put(rows, "edge_pressure_top_share_%d" % at, "h", [_liq(mercury, [900_000, 400_000])], [_liq(mercury, [FRAC_ONE - 3000])],
			["edge: a pressure of 2^31 - 1"], [], false, tops[at])
	_put(rows, "edge_guard_open", "h", [_liq(mercury, [FRAC_ONE, FRAC_ONE, 776_700])], [], ["edge: the guard open at 2_873_852"])
	_put(rows, "edge_guard_closed", "h", [_liq(mercury, [FRAC_ONE, FRAC_ONE, 776_701])], [], ["edge: the guard closed at 2_873_853"])
	_put(rows, "edge_guard_open_upright", "v", [_liq(mercury, [FRAC_ONE, FRAC_ONE, 776_700])], [_liq(water, eighths(8))],
		["edge: the guard open at 2_873_852"], [], true)
	var thin := L.thin_props()
	var thin_id := thin.id_of("Thin")
	_case(rows, "edge_class_two_share", thin, stand(thin, "h", [_liq(thin_id, [600_000])], [_liq(thin_id, [400_000])]), ["edge: class 2"])
	_case(rows, "edge_class_two_under_water", thin, stand(thin, "v", [_liq(water, [EIGHTH]), _liq(thin_id, eighths(7))], [_liq(thin_id, eighths(8))],
		[], true), ["edge: class 2", "taken: swap"])
	var heavy := heavy_props()
	var heavy_id := heavy.id_of("Heavy")
	_case(rows, "edge_class_top_over_water", heavy, stand(heavy, "v", [_liq(heavy_id, [2 * EIGHTH]), _liq(water, eighths(6))],
		[_liq(water, eighths(8))], [], true), ["edge: class 1_048_575", "taken: exchange"])
	var ends := _both_ends()
	var top_id := ends.id_of("Heavy")
	var low_id := ends.id_of("Thin")
	_case(rows, "edge_class_top_over_class_two", ends, stand(ends, "v", [_liq(top_id, [EIGHTH]), _liq(low_id, eighths(7))],
		[_liq(low_id, eighths(8))], [], true), ["edge: class 1_048_575", "edge: class 2"])


static func _both_ends() -> CellProps:
	## The fixture's table with "Thin" (class 2) and "Heavy" (class
	## 1_048_575), the two ends of N8.
	var p := L.thin_props()
	p.add_ppm("Heavy", SubstanceDef.Phase.LIQUID, 63_999_999, 33_000, 300_000, 1_000_000, Color.WHITE, 1_000_000, 150_000)
	return p


static func memo_props() -> CellProps:
	## The fixture's table with ten liquids of ten classes, "Memo0" (the
	## densest) to "Memo9" (the lightest), for the pairs of more classes
	## than the settle stage's device form keeps the slopes of in a pass
	## (LiquidSettlePack.CLASS_MEMO = 8, UNDER_MEMO = 9): heat capacity
	## 100_000 ppm (the densest's product with its density_q, 13_631_488 *
	## 104_857, is under 2^42), viscosity 100_000 ppm (104_857, under SHARE_PACE_Q: unpaced).
	var p := L.props()
	for k in range(MEMO_DENSITIES.size()):
		p.add_ppm("Memo%d" % k, SubstanceDef.Phase.LIQUID, MEMO_DENSITIES[k], 100_000, 300_000, 1_000_000, Color.WHITE, 1_000_000, 100_000)
	return p


static func memo_classes(props: CellProps) -> Array[int]:
	## The classes of memo_props' ten liquids, densest first.
	var classes: Array[int] = []
	for k in range(MEMO_DENSITIES.size()):
		classes.append(props.density_q[props.id_of("Memo%d" % k)] >> LiquidConstants.SETTLE_RHO_SHIFT)
	return classes


static func memo_state(sort: String) -> LiquidState:
	## A pair of the ten classes of memo_props, both cells full (FRAC_ONE
	## each, so that no move and no swap of unequal amounts is valued under
	## (0, 0)): in a, a quarter of a cell of the densest and three
	## thirty-seconds of each of the next eight, densest first; in b eight
	## eighths of the lightest. The fixture "v" with every particle of the
	## upper cell given a sink credit of POS_ONE, or "h".
	var props := memo_props()
	var ids: Array[int] = []
	for k in range(MEMO_DENSITIES.size()):
		ids.append(props.id_of("Memo%d" % k))
	var rows_a: Array = [_liq(ids[0], [2 * EIGHTH])]
	for k in range(1, 9):
		rows_a.append(_liq(ids[k], [98_304]))
	return stand(props, sort, rows_a, [_liq(ids[9], eighths(8))], [], true)


static func _memo_cases(rows: Array[Dictionary]) -> void:
	## More classes than the memo holds (the settling plan's Task 20b): the
	## device form keeps the slopes of CLASS_MEMO = 8 classes a pass and
	## UNDER_MEMO = 9 askings of the next class, and serves a class past
	## that room by its walk.
	var props := memo_props()
	_case(rows, "memo_ten_classes_upright", props, memo_state("v"), ["pair: three classes or more", "taken: exchange", "exchange: one for many"])
	_case(rows, "memo_ten_classes_side_by_side", props, memo_state("h"), ["pair: three classes or more", "pair: horizontal", "taken: exchange"])


static func _scene_cases(rows: Array[Dictionary]) -> void:
	## Whole scenes: many pairs a phase, pairs at the grid's edges, cells
	## that are no pair's a.
	var water := H.WATER
	var props := L.props()
	var edge := LiquidState.new(3, 3, props.size())
	edge.set_substance_table(props)
	L.lay(edge, 6, water, LIQUID, eighths(3))
	L.lay(edge, 8, water, LIQUID, eighths(4))
	L.lay(edge, 5, water, LIQUID, [EIGHTH])
	L.lay(edge, 2, water, LIQUID, [EIGHTH])
	form(edge)
	_case(rows, "scene_open_edges", props, edge, ["cell: no pair in the phase", "pair: skipped for no live particle"])
	var open := LiquidState.new(4, 4, props.size())
	open.set_substance_table(props)
	for c in range(16):
		L.lay(open, c, water, LIQUID, [EIGHTH])
	LiqCellLists.run(open)
	_case(rows, "scene_open_unformed", props, open, ["pair: an out particle in flight"])
	var scene := L.state(6, 5)
	L.lay(scene, 19, water, LIQUID, eighths(5))
	L.lay(scene, 20, water, LIQUID, eighths(1))
	L.lay(scene, 21, water, LIQUID, eighths(9))
	L.lay(scene, 22, H.MERCURY, LIQUID, eighths(2))
	L.lay(scene, 22, water, LIQUID, eighths(1))
	L.lay(scene, 13, water, LIQUID, eighths(4))
	L.lay(scene, 14, water, LIQUID, eighths(3))
	L.lay(scene, 14, H.MERCURY, LIQUID, eighths(1))
	L.lay(scene, 15, water, LIQUID, eighths(2))
	L.lay(scene, 7, water, LIQUID, eighths(1))
	L.lay(scene, 8, water, LIQUID, [16_384, 16_384, 16_384, 300_000, 300_000])
	L.lay(scene, 10, H.STEAM, GAS, eighths(1))
	form(scene)
	for c in range(scene.cell_count):
		scene.p[c] = 37 * (c % 7)
	_case(rows, "scene_rooms", props, scene, ["pair: skipped for an obstacle", "pair: a pressure weighs"])
	var every := L.every_kind_scene()
	form(every)
	_case(rows, "scene_every_kind", props, every, ["pair: skipped for an obstacle"])
