class_name LiqSettleWhole
extends RefCounted
## The whole-particle candidates of the settle stage, stage 14b (settling
## design 2026-11-23, 6.5's S7 and 6.10's S16; plan Task 4): static and
## without state. Each builder values its candidates on the pair as it
## stands (LiqSettlePair's fills, class sums and weights) by
## LiqSettlePotential and offers them to the pass's choice in S7's order;
## it applies nothing.
##
## moves is S7's candidates 1 and 2: each taking-part particle of a, in
## a's order (ascending index, S3), crosses to b with its whole amount,
## then each of b's to a. A particle of class k and amount m crossing is
## one transfer of t = m (a to b) or t = -m (b to a):
##   dcomp = comp_change of a from F_a to F_a - t under w_a
##         + comp_change of b from F_b to F_b + t under w_b      (N2)
##   dgrav = td(k, t) = LiqSettlePotential.transfer              (N5)
## Each compression change is under 2^60 (N2: |e' - e| is at most the
## particle, e' + e + w under 2^40) and their sum is asserted under 2^62
## where it is formed; td is asserted under 2^62 by transfer.
##
## What S16 then gives, with no rule written for it: the move down of a
## particle of m over a cell at F_b has dcomp = 0 exactly when F_b + m <=
## FRAC_ONE, and then dgrav = 2 * rho * m * (F_b + m - FRAC_ONE - F_a) for
## one class, negative since F_a >= m; so a particle moves down exactly
## when it fits, which is the support's fit test (LiqBuoyancy.
## carried_fit). And in a horizontal pair of one class the change is 2 *
## rho * m * (F_b - F_a + m): a particle crosses from the fuller cell
## when m < F_a - F_b, and a change of 0 is not a descent.
##
## The gates, read on the pair and on the pass:
##   - a particle that does not take part is no candidate (S4: in flight,
##     or gas beside anything but gas); it is not valued;
##   - in a loud pair (S5; a pair of gas alone is one, C11) a move is a
##     candidate only when dcomp < 0;
##   - gravity false is a pass the guard of N5 closed: no gravity change
##     is formed, dgrav reads 0 and, as in a loud pair, a move is a
##     candidate only when dcomp < 0, so the least dcomp is taken and a
##     tie stays with the first. (With dgrav 0 a move of dcomp 0 or more
##     could not stand under (0, 0) in any case: the gate states N5's
##     law and changes no choice.)
##
## Deduplication (the plan's decision 2; design 9.1's equivalent form). A
## later particle of the same side whose class and amount equal an
## earlier taking-part one's is the same transfer under the same gates:
## it has the same value and would lose the tie to the first, so it is
## not valued. plain values every one; the two walks take the same
## candidate. Two particles of different classes are never one figure,
## whatever their values.
##
## Every candidate offered meets the premises LiqSettlePair.cross
## asserts: the particle is live (members lists the live alone), takes
## part (read before it is valued) and stands on the side it crosses
## from; its mirror is in the pair's other cell (S9, asserted there).

const FRAC_ONE := FixedMath.FRAC_ONE
## The radix of a move's deduplication figure, class * AMOUNT_RADIX +
## amount: an amount is 1 to FRAC_ONE (R75).
const AMOUNT_RADIX := FRAC_ONE + 1


static func moves(pair: LiqSettlePair, best: LiqSettleChoice, gravity: bool, plain: bool) -> void:
	## S7's candidates 1 and 2, offered to best in order: the moves a to
	## b, each taking-part particle of a in a's order, then the moves b to
	## a likewise. gravity is the guard of N5 as read at the pass's start
	## (false: closed); plain values every particle, with no
	## deduplication.
	_moves_from(pair, best, 0, gravity, plain)
	_moves_from(pair, best, 1, gravity, plain)


static func _moves_from(pair: LiqSettlePair, best: LiqSettleChoice, side: int, gravity: bool, plain: bool) -> void:
	## The moves out of the cell of `side` (0: a to b, 1: b to a), each
	## valued on the pair as it stands, as the transfer t of its amount (a
	## to b positive), and offered to best. A particle offered is live,
	## takes part and stands on this side: cross's premises (the header).
	var relief_only := pair.loud or not gravity
	var kind := LiqSettleChoice.MOVE_AB if side == 0 else LiqSettleChoice.MOVE_BA
	var seen := {}
	for i in pair.members(side):
		if not pair.takes_part(i):
			continue
		var k := pair.class_at(i)
		var amount := pair.amount_of(i)
		assert(amount > 0 and LiquidState.amount_in_range(amount), "LiqSettleWhole.moves: a live amount is not 1 to FRAC_ONE (R75)")
		if not plain:
			var figure := k * AMOUNT_RADIX + amount
			if seen.has(figure):
				continue
			seen[figure] = true
		var t := amount if side == 0 else -amount
		best.valued += 1
		var dcomp := (LiqSettlePotential.comp_change(pair.fill_a, pair.fill_a - t, pair.w_a)
			+ LiqSettlePotential.comp_change(pair.fill_b, pair.fill_b + t, pair.w_b))
		assert(LiqSettlePotential.fits_62(dcomp), "LiqSettleWhole.moves: dcomp is not under 2^62 (N2)")
		if relief_only and dcomp >= 0:
			continue
		var dgrav := 0
		if gravity:
			dgrav = LiqSettlePotential.transfer(pair.rho, pair.sums_a, pair.sums_b, k, t, pair.hh_a)
		if best.offer(kind, dcomp, dgrav):
			best.i = i
