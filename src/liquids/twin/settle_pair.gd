class_name LiqSettlePair
extends RefCounted
## One pair's view of its two cells in the settle stage, stage 14b
## (settling design 2026-11-23, 6.2, 6.3's S3 to S5, 6.5's S9, 6.6's S12
## and S14, 6.9's S18 and 7.3's N1; plan Tasks 3, 6, 7 and 9), and the
## three ways of applying a candidate. The stage's working state lives here, in the
## pair being run; LiquidState gains no array. The later classes of the
## stage build their candidates on this view and value them by
## LiqSettlePotential.
##
## The pair (S2). Cell a is the left cell of a horizontal pair or the
## upper cell of a vertical one and b the other, a's right or lower
## neighbour (asserted). The per-cell lists must be current
## (LiqCellLists.run before the phase): the pair reads its two cells'
## runs of them once, at its start, and asserts each listed particle to
## be in the cell that lists it.
##
## What is read once, at the pair's start (S3 to S5):
##   - The particles: the live ones (amount above 0) of the two cells. A
##     dead particle is absent: in no order, no fill, no sum, no class,
##     and neither the quiet gate nor the reading of gas alone sees it.
##   - The classes. A particle's class is its substance's density_q >>
##     SETTLE_RHO_SHIFT (LiqSettlePotential.class_of; gas and sediment
##     are classed as liquids are), and rho holds the pair's distinct
##     classes densest first, the order every array indexed by class is
##     in and LiqSettlePotential.slope leans on (asserted:
##     densest_first). class_at(i) is particle i's index into rho.
##   - The keys. key_of(i) is equal for two particles exactly when their
##     substance, kind, solute_a and solute_b are (the merge's key,
##     liquids 5): the four words in mixed radix, each id asserted under
##     the table's size and the kind under LiquidState.MERGE_KINDS
##     (key_fits), so that no two keys can share a figure.
##   - Who takes part (S4). A particle is out when it is in flight
##     (in_flight, below) or when it is gas in a pair that holds anything
##     but gas. An out particle is no candidate and neither gives nor
##     receives; it still counts in its cell's fill and class sums and
##     stands in its cell's order. takes_part(i) is that reading, kept
##     for the pair's life: a particle that crossed keeps it.
##   - Gas alone (C11 in S4): gas_alone is true when no live particle of
##     KIND_LIQUID or KIND_SEDIMENT is in either cell, read on these
##     lists and on nothing else; the gas of such a pair takes part.
##   - The quiet gate (S5): loud is true when any live particle of the
##     two cells, the out ones included, has |vel_x| or |vel_y| at
##     QUIET_SPEED_Q or more, and for a pair of gas alone, which is run
##     as a loud pair (only what lowers compression is taken).
##   - The weights of S6, w_a and w_b, from this substep's stage 8
##     pressure at the two cells (LiqSettlePotential.weight), and hh_a,
##     cell a's height over cell b: FRAC_ONE for a vertical pair, 0 for
##     a horizontal one.
##
## What is kept current: sums_a and sums_b, the amount of each class in
## each cell, and fill_a and fill_b, their totals, exact sums over the
## live particles with the out ones in; and the order.
##   - A cell's order (S3; design section 14, item 1) is ascending
##     particle index over the particles in the cell now: members(side)
##     walks the pair's particles in index order and keeps those that are
##     live and stand in that cell by their position words, as a GPU
##     thread forms it with no storage. No arrival log is kept, so a
##     particle that crossed takes its index's place in its new cell.
##   - The bounds (N1; the premise of N4). A fill is a positive signed
##     word (LiqSettlePotential.fill_fits, N1's one statement: ruling
##     R181), and a cell's class sums are each 0 or more and together
##     its fill (sums_fit), so each is a word. _hold asserts both cells
##     wherever the sums are formed: at the pair's start and at the end
##     of each way of applying.
##   - The classes' amounts over the pair (plan Task 9). Every way of
##     applying passes an amount between the pair's two cells or between
##     two particles of one key, so of one class: a class's amount over
##     the two cells together is what it was at the pair's start, at
##     every pass. _hold asserts it with the sums (totals_stand). The
##     medium of S18's pace, "the class with the larger amount in the
##     pair's two cells as they stand", is therefore read once, at the
##     pair's start (LiqSettleSink), and is the medium as the pair
##     stands.
##   - The classes as the pair stands (ruling R183). rho is formed once
##     and is still the pair's classes whatever was applied since: no
##     way of applying takes a class's last live particle out of the
##     pair. A crossing and a swap land their particles in the pair's
##     other cell; a share may leave its giver dead, but its receiver is
##     live, of the giver's key and so of its class, and an exchange
##     share is two such shares (it is the one candidate a pass takes
##     that does leave a giver dead: LiqSettleShare's header). So every
##     class of rho holds a live amount in one of the two cells at every
##     pass, and a reader of the pair's classes (the guard's densest
##     class, "more than one class") reads what a pair formed anew on
##     the state would read, which is how a device that re-forms the
##     classes by scans reads them. _hold asserts it with the sums
##     (classes_live): were a later way of applying to empty a class,
##     the twin stops there and does not read a class the device would
##     not.
##
## The paced keys (S12 and S15; design 7.2: the mark lives for one pair
## in one phase). paced holds the key of every share the stage took in
## this pair whose substance is thicker than SHARE_PACE_Q (LiqSettleShare.
## take marks it), and both keys of every exchange share it took that
## the thicker of its two substances paced (take_exchange): such a key
## is in no share and no exchange share of this pair again in this
## phase, else the pass loop would take its fraction again and again, to
## the whole optimum. A pair lives for one run of its passes, so the
## mark dies with it.
##
## The pace (S18; plan Task 9). sink is the pair's LiqSettleSink, made
## at the pair's start, once the lists, the classes and the sums are
## formed, for a vertical pair that holds more than one class, and null
## for every other pair: sink != null is the stage's one predicate of
## "a vertical pair of more than one class", where the pace acts. The
## classes stand for the pair's life (ruling R183, above), so the
## predicate does. The pace's working state (each holder's credit as
## accrued and its gain) lives in it, for one pair in one phase, as the
## paced keys do here; the stage pays through it when it takes a paced
## candidate and ends it at the pair's end (LiqSettle.run_pair), which
## is where the credits are stored. No way of applying reads or writes
## a sink credit.
##
## The three ways of applying, each asserting that its particles take
## part and are live, each leaving the sums and the fills as the state
## then is:
##   - cross(i), S9's whole move: the particle lands at its mirror
##     across the shared face, pos = 2 * face - 1 - pos on the axis
##     across the face, face = b's column (or row) times POS_ONE, formed
##     as face + (face - 1 - pos), the same number with every value
##     within a cell of the face and so a word on any grid. The other
##     position word stays. The mirror of a place in one cell of the
##     pair is a place in the other; the landing cell is asserted. The
##     velocity and the carry of the crossed axis are zeroed (the seat
##     takes the momentum, as a wall takes it in stage 14's clamp;
##     without it advection carries the particle back across the face
##     every substep, spike 1, 4.3), those of the other axis kept.
##   - swap(i, j), two particles on the two sides of the face: both
##     position words are exchanged and both particles seated as a
##     crossing seats one.
##   - pass_amount(giver, receiver, d), S14's share between two
##     particles of one key: d of the amount, and E * d / A of the
##     giver's energy and of each of its two solute amounts, A its
##     amount before, floored (LiquidMath.mul_div_u: a word by at most
##     2^20 over at most 2^20, N6; the words asserted 0 or more), the
##     remainder staying with the giver and all of it passing when d is
##     the whole amount. No other word of either particle changes: a
##     share moves no particle and leaves both sink credits. A giver
##     left at 0 is dead and absent from then on. The receiver's sums
##     are stored through LiquidState.set_particle, which asserts the
##     word (B1) and the amount's range (R75).
## Every store goes through set_particle, so a changed motion word sets
## the changed flag (design 6.1: exact P5 is unchanged).
##
## in_flight(s, i) is S4's test, read on this substep's stage 3 fields
## and the particle's cell as stage 14 left it: the cell is typed AIR,
## the cell below does not carry the particle (LiqBuoyancy.
## carried_below, the support on the fit test) and the cell below is
## not typed FLUID.
## It is stage 14's own test of free flight narrowed by its last clause:
## a film particle over a pool cell with room is seated by the stage and
## not dropped into it at gravity (spike 1, 4.4).

const FRAC_ONE := FixedMath.FRAC_ONE
const POS_ONE := FixedMath.POS_ONE
## The words a share carries in proportion to the amount (S14).
const SHARE_WORDS: Array[int] = [LiquidConstants.W_ENERGY, LiquidConstants.W_SOLUTE_AMT_A, LiquidConstants.W_SOLUTE_AMT_B]

## The pair's cells, a the left or the upper one, and its axis.
var a: int
var b: int
var horizontal: bool
## Cell a's height over cell b: FRAC_ONE for a vertical pair, else 0.
var hh_a: int
## The pair's class densities, densest first.
var rho := PackedInt64Array()
## The amount of each class in cell a and in cell b, and the two fills,
## kept current by the three ways of applying.
var sums_a := PackedInt64Array()
var sums_b := PackedInt64Array()
var fill_a := 0
var fill_b := 0
## S6's weights from the pressure at the two cells.
var w_a: int
var w_b: int
## S5's gate and C11's reading, read once at the pair's start.
var loud := false
var gas_alone := true
## S12's paced keys: the keys (key_of) marked in this pair in this phase,
## each mapped to true. A marked key shares no more in the pair.
var paced := {}
## S18's pace (the header): made at the pair's start for a vertical pair
## of more than one class, null for every other pair.
var sink: LiqSettleSink = null

var _s: LiquidState
## The pair's particles, ascending index, and for each, at its place in
## that order: its class's index into rho, its key, and 1 when it is out.
var _all := PackedInt32Array()
var _class := PackedInt32Array()
var _key := PackedInt64Array()
var _out := PackedInt32Array()
## The amount of each class over the two cells together, as read at the
## pair's start; no way of applying changes it (the header).
var _total := PackedInt64Array()


func _init(s: LiquidState, p_a: int, p_b: int, p_horizontal: bool) -> void:
	## Reads the pair at its start: the live particles of the two cells'
	## lists in index order, their classes and keys, the class sums and
	## the fills, the weights, the quiet gate, gas alone and who takes
	## part; and, for a vertical pair of more than one class, makes its
	## pace (sink, S18), which reads the pair so formed.
	assert(p_a >= 0 and p_b < s.cell_count, "LiqSettlePair: a cell of the pair is off the grid")
	assert(p_b == p_a + (1 if p_horizontal else s.width) and (not p_horizontal or p_b % s.width != 0),
		"LiqSettlePair: b is not a's right neighbour (horizontal) or its lower one (vertical)")
	_s = s
	a = p_a
	b = p_b
	horizontal = p_horizontal
	hh_a = 0 if horizontal else FRAC_ONE
	w_a = LiqSettlePotential.weight(s.p[a])
	w_b = LiqSettlePotential.weight(s.p[b])
	for cell: int in [a, b]:
		for at in range(s.cell_start[cell], s.cell_start[cell + 1]):
			var i := s.cell_particles[at]
			assert(s.cell_of_particle(i) == cell, "LiqSettlePair: the cell lists are not current")
			if s.particle(i, LiquidConstants.W_AMOUNT) > 0:
				_all.append(i)
	_all.sort()
	var densities := PackedInt64Array()
	for i in _all:
		var density := LiqSettlePotential.class_of(s.substance_density[s.particle(i, LiquidConstants.W_SUBSTANCE)])
		densities.append(density)
		if not rho.has(density):
			rho.append(density)
		var kind := s.particle(i, LiquidConstants.W_KIND)
		if kind == LiquidConstants.KIND_LIQUID or kind == LiquidConstants.KIND_SEDIMENT:
			gas_alone = false
		if (absi(s.particle(i, LiquidConstants.W_VEL_X)) >= LiquidConstants.QUIET_SPEED_Q
				or absi(s.particle(i, LiquidConstants.W_VEL_Y)) >= LiquidConstants.QUIET_SPEED_Q):
			loud = true
		_key.append(_key_from(i))
	loud = loud or gas_alone
	rho.sort()
	rho.reverse()
	assert(densest_first(rho), "LiqSettlePair: the classes are not densest first (N4's premise)")
	sums_a.resize(rho.size())
	sums_b.resize(rho.size())
	for at in range(_all.size()):
		var i := _all[at]
		var k := rho.find(densities[at])
		var amount := s.particle(i, LiquidConstants.W_AMOUNT)
		_class.append(k)
		if s.cell_of_particle(i) == a:
			sums_a[k] += amount
			fill_a += amount
		else:
			sums_b[k] += amount
			fill_b += amount
		var gas_beside := s.particle(i, LiquidConstants.W_KIND) == LiquidConstants.KIND_GAS and not gas_alone
		_out.append(1 if gas_beside or in_flight(s, i) else 0)
	for k in range(rho.size()):
		_total.append(sums_a[k] + sums_b[k])
	_hold()
	if not horizontal and rho.size() > 1:
		sink = LiqSettleSink.new(self, s)


func members(side: int) -> PackedInt32Array:
	## The cell's order (S3): the live particles in cell a (side 0) or b
	## (side 1) now, ascending particle index, the out ones among them,
	## whatever crossed and whatever died since the pair's start.
	assert(side == 0 or side == 1, "LiqSettlePair.members: the side is not 0 or 1")
	var cell := a if side == 0 else b
	var found := PackedInt32Array()
	for i in _all:
		if _s.particle(i, LiquidConstants.W_AMOUNT) > 0 and _s.cell_of_particle(i) == cell:
			found.append(i)
	return found


func takes_part(i: int) -> bool:
	## S4: whether particle i of the pair takes part, as read at the
	## pair's start: not in flight, and not gas unless the pair holds gas
	## alone.
	return _out[_at(i)] == 0


func class_at(i: int) -> int:
	## Particle i's class, as its index into rho.
	return _class[_at(i)]


func key_of(i: int) -> int:
	## Particle i's key: equal for two particles of the pair exactly when
	## their substance, kind, solute_a and solute_b are.
	return _key[_at(i)]


func amount_of(i: int) -> int:
	## Particle i's amount as it stands, 0 once it has given everything.
	assert(_holds(i), "LiqSettlePair.amount_of: not a particle of the pair")
	return _s.particle(i, LiquidConstants.W_AMOUNT)


func side_of(i: int) -> int:
	## The side particle i stands on now, by its position words: 0 in
	## cell a, 1 in cell b. A particle of the pair is in one of the two
	## (asserted).
	assert(_holds(i), "LiqSettlePair.side_of: not a particle of the pair")
	var cell := _s.cell_of_particle(i)
	assert(cell == a or cell == b, "LiqSettlePair.side_of: the particle is in neither cell of the pair")
	return 0 if cell == a else 1


func cross(i: int) -> void:
	## S9's whole move: particle i lands at its mirror across the shared
	## face, in the other cell (asserted), seated; its amount passes from
	## its cell's sums and fill to the other's.
	assert(takes_part(i), "LiqSettlePair.cross: an out particle crosses (S4)")
	var amount := _s.particle(i, LiquidConstants.W_AMOUNT)
	assert(amount > 0, "LiqSettlePair.cross: a dead particle crosses")
	var from := side_of(i)
	var word := LiquidConstants.W_POS_X if horizontal else LiquidConstants.W_POS_Y
	var face := (b % _s.width if horizontal else b / _s.width) * POS_ONE
	var depth := face - 1 - _s.particle(i, word)
	_s.set_particle(i, word, face + depth)
	assert(_s.cell_of_particle(i) == (b if from == 0 else a), "LiqSettlePair.cross: the mirror is not in the pair's other cell (S9)")
	_seat(i)
	_carry(_class[_at(i)], from, amount)
	_hold()


func swap(i: int, j: int) -> void:
	## S9's swap of two particles on the two sides of the face: both
	## position words exchanged, both particles seated, each amount
	## passing from its cell's sums and fill to the other's.
	assert(takes_part(i) and takes_part(j), "LiqSettlePair.swap: an out particle is swapped (S4)")
	var amount_i := _s.particle(i, LiquidConstants.W_AMOUNT)
	var amount_j := _s.particle(j, LiquidConstants.W_AMOUNT)
	assert(amount_i > 0 and amount_j > 0, "LiqSettlePair.swap: a dead particle is swapped")
	var from_i := side_of(i)
	var from_j := side_of(j)
	assert(from_i != from_j, "LiqSettlePair.swap: the two particles are on one side of the face")
	for word: int in [LiquidConstants.W_POS_X, LiquidConstants.W_POS_Y]:
		var place := _s.particle(i, word)
		_s.set_particle(i, word, _s.particle(j, word))
		_s.set_particle(j, word, place)
	_seat(i)
	_seat(j)
	_carry(_class[_at(i)], from_i, amount_i)
	_carry(_class[_at(j)], from_j, amount_j)
	_hold()


func pass_amount(giver: int, receiver: int, d: int) -> void:
	## S14's share: d of the giver's amount passes to the receiver, a
	## live particle of its key, with E * d / A of its energy and of each
	## solute amount, floored; no other word of either changes. The sums
	## and the fills follow when the two stand in different cells.
	assert(giver != receiver, "LiqSettlePair.pass_amount: a particle passes to itself")
	assert(takes_part(giver) and takes_part(receiver), "LiqSettlePair.pass_amount: an out particle gives or receives (S4)")
	assert(_key[_at(giver)] == _key[_at(receiver)], "LiqSettlePair.pass_amount: giver and receiver are not of one key")
	var held := _s.particle(giver, LiquidConstants.W_AMOUNT)
	var had := _s.particle(receiver, LiquidConstants.W_AMOUNT)
	assert(had > 0, "LiqSettlePair.pass_amount: a dead particle receives")
	assert(d > 0 and d <= held, "LiqSettlePair.pass_amount: the amount passed is not 1 to the giver's amount")
	for word in SHARE_WORDS:
		var whole := _s.particle(giver, word)
		assert(whole >= 0, "LiqSettlePair.pass_amount: a shared word of the giver is negative (N6)")
		var part := LiquidMath.mul_div_u(whole, d, held)
		_s.set_particle(giver, word, whole - part)
		_s.set_particle(receiver, word, _s.particle(receiver, word) + part)
	var from := side_of(giver)
	var to := side_of(receiver)
	_s.set_particle(giver, LiquidConstants.W_AMOUNT, held - d)
	_s.set_particle(receiver, LiquidConstants.W_AMOUNT, had + d)
	if from != to:
		_carry(_class[_at(giver)], from, d)
	_hold()


static func in_flight(s: LiquidState, i: int) -> bool:
	## S4's flight test for live particle i: its cell is typed AIR by this
	## substep's stage 3c, the cell below does not carry it (the support
	## on the fit test, LiqBuoyancy.carried_below) and the cell below is
	## not typed FLUID. A particle that is not carried has a cell below it, on
	## the grid and no obstacle, whose type is then read.
	var cell := s.cell_of_particle(i)
	if s.type[cell] != LiquidConstants.TYPE_AIR or LiqBuoyancy.carried_below(s, i):
		return false
	return s.type[cell + s.width] != LiquidConstants.TYPE_FLUID


static func sums_fit(sums: PackedInt64Array, fill: int) -> bool:
	## The guard of a cell's class sums (N1; the premise of N4): each is 0
	## or more and together they are the fill, a word, so each is a word.
	if not LiqSettlePotential.fill_fits(fill):
		return false
	var total := 0
	for sum in sums:
		if sum < 0:
			return false
		total += sum
	return total == fill


static func classes_live(of_a: PackedInt64Array, of_b: PackedInt64Array) -> bool:
	## Whether every class of a pair holds a live amount in one of its two
	## cells, by the two cells' class sums (ruling R183: the pair's classes
	## are read as the pair stands, and a class with no live particle left
	## in the two cells would be no class of the pair).
	for k in range(of_a.size()):
		if of_a[k] + of_b[k] <= 0:
			return false
	return true


static func totals_stand(of_a: PackedInt64Array, of_b: PackedInt64Array, totals: PackedInt64Array) -> bool:
	## Whether each class's amount over a pair's two cells, by the two
	## cells' class sums, is the given total: what the pair read at its
	## start (the header: no way of applying changes a class's amount
	## over the pair, which is what lets S18's medium be read once).
	for k in range(totals.size()):
		if of_a[k] + of_b[k] != totals[k]:
			return false
	return true


static func densest_first(densities: PackedInt64Array) -> bool:
	## Whether the class densities are strictly decreasing: the order
	## LiqSettlePotential.slope reads a cell's classes in (N4's premise),
	## with no class named twice.
	for k in range(1, densities.size()):
		if densities[k] >= densities[k - 1]:
			return false
	return true


static func key_fits(substance: int, kind: int, solute_a: int, solute_b: int, sub_cap: int) -> bool:
	## The guard of a key's four words: each id 0 to sub_cap - 1 (a
	## substance id indexes the table; 0 is no solute) and the kind one of
	## the three, so that their mixed radix is one figure a key.
	for id: int in [substance, solute_a, solute_b]:
		if id < 0 or id >= sub_cap:
			return false
	return kind >= 0 and kind < LiquidState.MERGE_KINDS


func _key_from(i: int) -> int:
	## The key of particle i: ((solute_b * sub_cap + solute_a) *
	## MERGE_KINDS + kind) * sub_cap + substance, the four words asserted
	## inside their radices (key_fits).
	var cap := _s.sub_cap
	var substance := _s.particle(i, LiquidConstants.W_SUBSTANCE)
	var kind := _s.particle(i, LiquidConstants.W_KIND)
	var solute_a := _s.particle(i, LiquidConstants.W_SOLUTE_A)
	var solute_b := _s.particle(i, LiquidConstants.W_SOLUTE_B)
	assert(key_fits(substance, kind, solute_a, solute_b, cap), "LiqSettlePair: a key word is outside the table or the kinds")
	return ((solute_b * cap + solute_a) * LiquidState.MERGE_KINDS + kind) * cap + substance


func _holds(i: int) -> bool:
	## Whether particle i is one of the pair's: live at the pair's start
	## and then in one of its two cells.
	var at := _all.bsearch(i)
	return at < _all.size() and _all[at] == i


func _at(i: int) -> int:
	## Particle i's place in the pair's order; it is a particle of the
	## pair (asserted).
	assert(_holds(i), "LiqSettlePair: not a particle of the pair")
	return _all.bsearch(i)


func _seat(i: int) -> void:
	## Zeroes particle i's velocity and carry on the axis across the face
	## (S9): x in a horizontal pair, y in a vertical one.
	_s.set_particle(i, LiquidConstants.W_VEL_X if horizontal else LiquidConstants.W_VEL_Y, 0)
	_s.set_particle(i, LiquidConstants.W_CARRY_X if horizontal else LiquidConstants.W_CARRY_Y, 0)


func _carry(k: int, from: int, amount: int) -> void:
	## Passes amount of class k from the sums and the fill of the side
	## `from` to the other side's.
	if from == 0:
		sums_a[k] -= amount
		fill_a -= amount
		sums_b[k] += amount
		fill_b += amount
	else:
		sums_b[k] -= amount
		fill_b -= amount
		sums_a[k] += amount
		fill_a += amount


func _hold() -> void:
	## Asserts the bounds of both cells' sums and fills where they were
	## just formed (N1): non-negative class sums that total a word fill;
	## that every class of rho is a class of the pair as it stands
	## (ruling R183; the header); and that each class's amount over the
	## two cells is what it was at the pair's start (the header).
	assert(sums_fit(sums_a, fill_a), "LiqSettlePair: cell a's class sums are not non-negative words that total a word fill (N1)")
	assert(sums_fit(sums_b, fill_b), "LiqSettlePair: cell b's class sums are not non-negative words that total a word fill (N1)")
	assert(classes_live(sums_a, sums_b), "LiqSettlePair: a class of the pair holds no live particle in its two cells (R183)")
	assert(totals_stand(sums_a, sums_b, _total), "LiqSettlePair: a class's amount over the pair's two cells changed in the pair's life (S18's medium is read at its start)")
