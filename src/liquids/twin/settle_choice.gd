class_name LiqSettleChoice
extends RefCounted
## The best candidate of one pass of a pair in the settle stage, stage 14b
## (settling design 2026-11-23, 6.5's S7; plan Task 4). A pass values
## every candidate on the pair as it stands and takes the one whose value
## (dcomp, dgrav) is least, provided it is strictly under (0, 0); ties go
## to the first candidate in the order S7 gives. One choice lives for one
## pass: the builders of the candidates offer each value in S7's order,
## and what stands at the end is what the stage applies.
##
## The value starts at (0, 0) with the kind NONE, so a candidate stands
## only when it lowers the pair's potential strictly, and offer takes a
## candidate only when its value is strictly under the one that stands
## (LiqSettlePotential.less: compression first, gravity between equal
## compressions): an equal value stays with the first. The two terms are
## compared and never subtracted or summed (a candidate of two transfers
## is under 2^63, not 2^62).
##
## What the kind applies is named by the builder after its offer was
## taken; offer clears those fields, so they are always the standing
## candidate's own. A move names i, the particle that crosses. A swap
## names i, its particle of a, and j, its particle of b. An exchange
## (S8) names i, its single particle, dir, the side i leaves (0: a to b,
## 1: b to a), klass, the group's class as its index into the pair's
## classes, and m, the group's count: the first m taking-part particles
## of that class in the other cell. A share (S10; plan Task 6) names
## giver, the particle that gives, receiver, the particle of its key in
## the pair's other cell, and amount, the quanta that pass, 1 or more.
## An exchange share (S15; plan Task 7) names its two shares of one
## amount: giver, in a, and receiver, in b, of its first key, and
## giver_back, in b, and receiver_back, in a, of its second, with amount
## the quanta that pass each way. An exchange with change (S17; plan
## Task 8) names i, the particle that crosses whole, dir, the side i
## leaves, klass, the other class as its index into the pair's classes,
## and m, the count of that class's particles that cross back whole:
## the first m taking-part particles of the class in the other cell
## (the walk's count less one; 0 when the walk passed i's amount at its
## first particle); and its one share: giver, the walk's next particle,
## which stays in the other cell, receiver, the particle of its key that
## is in the cell i left once the crossings are made, and amount, the
## remainder that passes, 1 or more.
##
## valued counts the candidates a pass valued, raised by whoever forms a
## candidate's value, whether it then stands or not; offer does not count.
## It is for a probe (LiqSettleTally.valuations_most, design risk 12) and
## feeds no law.

const NONE := 0
const MOVE_AB := 1
const MOVE_BA := 2
const SWAP := 3
const EXCHANGE := 4
const SHARE := 5
const XSHARE := 6
const CHANGE := 7
## The number of kinds, NONE among them: the length of a count by kind.
const KINDS := 8

## The standing candidate's kind and value; NONE and (0, 0) while none
## stands.
var kind := NONE
var dcomp := 0
var dgrav := 0
## What the standing candidate's kind applies (the header): i is a
## move's particle, a swap's particle of a and the single particle of an
## exchange or of an exchange with change; j a swap's particle of b;
## dir, klass and m the direction, group class and count that cross
## whole of an exchange or of an exchange with change; giver, receiver
## and amount a share's two particles and the quanta that pass, an
## exchange share's first two, and the two particles and the remainder
## of an exchange with change's one share, with giver_back and
## receiver_back an exchange share's second two.
var i := -1
var j := -1
var dir := 0
var klass := -1
var m := 0
var giver := -1
var receiver := -1
var giver_back := -1
var receiver_back := -1
var amount := 0
## The candidates valued in this pass; a probe's count, no law's.
var valued := 0


func offer(p_kind: int, p_dcomp: int, p_dgrav: int) -> bool:
	## Offers a candidate of the kind p_kind valued (p_dcomp, p_dgrav).
	## Returns true, with the candidate standing and what the kind before
	## applied cleared, when the value is strictly under the standing one;
	## false, with nothing changed, otherwise: a tie stays with the first.
	assert(p_kind > NONE and p_kind < KINDS, "LiqSettleChoice.offer: not a candidate's kind")
	if not LiqSettlePotential.less(p_dcomp, p_dgrav, dcomp, dgrav):
		return false
	kind = p_kind
	dcomp = p_dcomp
	dgrav = p_dgrav
	i = -1
	j = -1
	dir = 0
	klass = -1
	m = 0
	giver = -1
	receiver = -1
	giver_back = -1
	receiver_back = -1
	amount = 0
	return true
