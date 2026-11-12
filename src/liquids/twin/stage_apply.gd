class_name LiqApply
extends RefCounted
## The boundary's edits (liquids design 2026-11-02, 3 step 4, 7.3; design
## 5 on solutes; bounds B1 and B5; exact R1, R2, D4, P3, S1; rulings R7,
## R10, R13 and R18 of the plan's ledger): one serial walk per edited cell
## over the cell's particle list, cell_particles[cell_start[cell] ..
## cell_start[cell + 1]) in ascending index order (LiqCellLists, run just
## before), in the edits' order within the cell (LiquidEdits.sort: by
## cell, kind, a, b), a dispatch of one thread per edited cell that shares
## no writes with another (S1). A dead particle (amount 0) is absent to
## every edit (R10). The edits land on exactly the particles the merge
## described, since nothing moved since the readback (3), so every figure
## is the cell world's and the walk confirms nothing back.
##
## REMOVE (a = substance, b = kind, c = the amount removed, d = the total
## T, the key's whole amount in the cell as the merge reported it, its
## slot and its overflow entries; 7.3): each matching live particle (that
## substance and kind) gives floor(amount * c / d) (FixedMath.mul_div, a
## product of two words under 2^62 over a word, D4; the GPU's
## umulExtended and udiv64_32), and the remainder, c less the shares, is
## then taken in index order from the first matching particle that still
## holds some, as much as it holds, then the next, until c is met. A cell
## may hold several removes of one key, each with the same d (the
## build's, one for each place the merge reports a key of a sky cell in,
## ruling R76 of 2026-11-10; the handoff pass queues one, with c = d),
## walked in the edits' order: the key's particles hold T at the first
## and T less what the removes before it took at a later one, so a later
## remove's shares, floor(amount * c / d) of what each particle then
## holds, fall further short of c and its remainder takes the rest in
## index order. The shares never pass c (the particles hold at most d),
## and the walk ends with the remainder 0 when the particles still hold
## c, which they do while the key's removes ask at most T together (c <=
## d and the remainder ending at 0 are asserted). A particle brought to 0
## is dead: its energy and its two solute amounts are set to 0 (its other
## words stay for compaction to drop, design 5). The energy a removed
## share carries is the cell world's by energy_share as the edit was
## queued, and the bridge sends SET_ENERGY after every amount edit (7.3),
## so a live particle's energy is not touched here. The amount is a
## motion word, so a REMOVE sets the changed flag (R18) and the apply
## wakes the solver (6.4).
##
## SCALE_SOLUTE (a = substance, b = num, c = den): every live particle's
## solute slot of that id has its amount replaced by floor(amount * num /
## den) (mul_div), per particle. ADD_SOLUTE (a = solvent, b = substance,
## c = amount): the amount is shared among the cell's live KIND_LIQUID
## particles of the solvent substance (design 5: a liquid carries solutes,
## a bubble or a grain does not) by amount, floor(amount * a_i / A) with A
## their sum, the remainder to the lowest-index one (R1), each share into
## the particle's solute slot of that id or, when it carries none, its
## first empty slot (id 0, which it then claims); a particle whose two
## slots hold other ids has no room, an assert (the chemistry design's to
## rule; the twin fails rather than drop). The cell world's dissolved
## portions moved as the edit was queued, so A is above 0 (asserted).
## Both are the chemistry design's, defined here so the struct has room.
##
## SET_ENERGY (a = the cell's liquid energy after the passes; 7.3, R2) is
## applied after the cell's other edits whatever its place in the sorted
## order (7.3: amount and solute edits, then set_energy): the figure is
## partitioned among the cell's particles by fine thermal mass, m_i =
## fine(amount_i, substance_i) = (amount * density_q * heat_capacity_q)
## >> FINE_SHIFT on the substance table (LiqSpigot.fine, CellWorld.
## thermal_mass_fine_of ported), floor(a * m_i / M) with M their sum, by
## FixedMath.mul_div_wide (rulings R65 and R135 of 2026-11-12: a
## particle's fine mass is a word, up to 2^32 for a particle of a cell of
## a substance at the table's bound, and the figure is the energy of a
## cell's liquid, which passes 2^31 where the cell holds a portion near
## its bound, so the product passes 63 bits; mul_div's 64-bit product is
## the same figure wherever it fitted, an energy under 2^33 by a fine
## mass under 2^30 among them, and the device's stage forms the quotient
## in 96 bits either way, liq_apply's mul_div_wide),
## the remainder to the lowest-index particle with amount above 0,
## everything to it when M is 0 (every mass floored to 0), and 0 to a
## particle at amount 0; the partition sums to a exactly by construction,
## and a cell with no live particle takes a figure of 0 alone (asserted).
## The energy is not a motion word, so SET_ENERGY, SCALE_SOLUTE and
## ADD_SOLUTE leave the changed flag clear by construction (R18): a
## heated pool at rest stays asleep (6.4). Every stored word goes through
## LiquidState.set_particle (B1).
##
## The asserts on the state, and why the bridge's queue trips none
## (ruling R137 of 2026-11-12; the device's stage stores what its
## arithmetic gives where these stop). Three of the asserts below are
## about the solver's state and not about an edit's own operands, so no
## range check of the arguments can stand in for them
## (LiquidApplyLayout.edit_fault). The queue has one writer, the bridge,
## and its laws make each unreachable from a tick:
##   - a remove that finds less than it takes (_remove's last assert).
##     The removes of one key in one cell ask the key's whole amount
##     between them and no more: the build queues one for each place the
##     merge reports a key of a sky cell in, each with that row's amount
##     and the key's whole as its total (LiquidBridge._leave_by_sky,
##     _merge_key_amount), and the handoff pass one for a sediment portion
##     at rest, the whole portion (HandoffPass._rest), which is the key's
##     merge rows joined (a key enters the world whole or is refused
##     whole). The particles hold exactly that total, since nothing moves
##     between the readback and the apply (design 3; the bridge's apply
##     asserts that a build preceded it).
##   - an ADD_SOLUTE with no live particle of the solvent, or with no
##     free solute slot (_add_solute's and _add_to_slot's asserts). The
##     bridge queues no ADD_SOLUTE and no SCALE_SOLUTE: the two are the
##     chemistry design's, and no source calls their adders.
##   - a SET_ENERGY above 0 on a cell with no live particle
##     (_set_energy's assert). The apply forms the edit for a cell that
##     holds a liquid-owned portion as the passes left it
##     (LiquidBridge._holds_liquid), and such a portion is in the world
##     only through the merge of particles standing in that cell; a
##     remove of the tick takes a key whose portion left the liquid's
##     ownership as the remove was queued, so a cell still holding a
##     liquid-owned portion holds live particles after its removes.
## Each has its test, on a scene with both writers at work
## (tests/unit/test_liquid_edit_queue.gd): the removes' sums against the
## particles, the kinds the queue holds with a guard over the sources,
## and the live particles under every SET_ENERGY.


static func run(s: LiquidState, edits: LiquidEdits) -> void:
	## Walks every edited cell's run of the sorted edits.
	var n := edits.size()
	var first := 0
	while first < n:
		var cell := edits.cell[first]
		assert(first == 0 or cell > edits.cell[first - 1], "LiqApply: the edits are not sorted by cell")
		assert(cell >= 0 and cell < s.cell_count, "LiqApply: an edit's cell is off the grid")
		var last := first
		while last < n and edits.cell[last] == cell:
			last += 1
		_walk(s, edits, cell, first, last)
		first = last


static func _walk(s: LiquidState, edits: LiquidEdits, cell: int, first: int, last: int) -> void:
	## One cell's edits first to last - 1 in order, SET_ENERGY deferred to
	## the end.
	for e in range(first, last):
		var kind := edits.kind[e]
		if kind == LiquidEdits.REMOVE:
			_remove(s, cell, edits.a[e], edits.b[e], edits.c[e], edits.d[e])
		elif kind == LiquidEdits.SCALE_SOLUTE:
			_scale_solute(s, cell, edits.a[e], edits.b[e], edits.c[e])
		elif kind == LiquidEdits.ADD_SOLUTE:
			_add_solute(s, cell, edits.a[e], edits.b[e], edits.c[e])
		else:
			assert(kind == LiquidEdits.SET_ENERGY, "LiqApply: an edit of no kind")
	for e in range(first, last):
		if edits.kind[e] == LiquidEdits.SET_ENERGY:
			_set_energy(s, cell, edits.a[e])


static func _matches(s: LiquidState, i: int, substance: int, kind: int) -> bool:
	## Whether particle i is live and of the substance and kind.
	return (s.particle(i, LiquidConstants.W_AMOUNT) > 0
		and s.particle(i, LiquidConstants.W_SUBSTANCE) == substance
		and s.particle(i, LiquidConstants.W_KIND) == kind)


static func _remove(s: LiquidState, cell: int, substance: int, kind: int, c: int, d: int) -> void:
	## The remove walk: the shares, then the remainder in index order.
	if c == 0:
		return
	assert(d > 0 and c <= d, "LiqApply: a remove's total is not above 0 or its amount is above its total")
	assert(LiquidMath.fits_i32(c) and LiquidMath.fits_i32(d), "LiqApply: a remove's operand is not a word")
	var taken := 0
	for k in range(s.cell_start[cell], s.cell_start[cell + 1]):
		var i := s.cell_particles[k]
		if not _matches(s, i, substance, kind):
			continue
		var amount := s.particle(i, LiquidConstants.W_AMOUNT)
		var share := FixedMath.mul_div(amount, c, d)
		if share > 0:
			_leave(s, i, amount - share)
			taken += share
	var remainder := c - taken
	for k in range(s.cell_start[cell], s.cell_start[cell + 1]):
		if remainder == 0:
			break
		var i := s.cell_particles[k]
		if not _matches(s, i, substance, kind):
			continue
		var amount := s.particle(i, LiquidConstants.W_AMOUNT)
		var take := mini(remainder, amount)
		_leave(s, i, amount - take)
		remainder -= take
	assert(remainder == 0, "LiqApply: the cell's particles hold less than the remove")


static func _leave(s: LiquidState, i: int, amount: int) -> void:
	## Stores particle i's amount after a remove; at 0 the particle is
	## dead and its energy and solute amounts are 0 too.
	s.set_particle(i, LiquidConstants.W_AMOUNT, amount)
	if amount == 0:
		s.set_particle(i, LiquidConstants.W_ENERGY, 0)
		s.set_particle(i, LiquidConstants.W_SOLUTE_AMT_A, 0)
		s.set_particle(i, LiquidConstants.W_SOLUTE_AMT_B, 0)


static func _scale_solute(s: LiquidState, cell: int, substance: int, num: int, den: int) -> void:
	## Every live particle's solute slot of the id scaled by num / den.
	assert(num >= 0 and den > 0, "LiqApply: SCALE_SOLUTE's rational is not non-negative over positive")
	assert(LiquidMath.fits_i32(num) and LiquidMath.fits_i32(den), "LiqApply: SCALE_SOLUTE's operand is not a word")
	for k in range(s.cell_start[cell], s.cell_start[cell + 1]):
		var i := s.cell_particles[k]
		if s.particle(i, LiquidConstants.W_AMOUNT) == 0:
			continue
		if s.particle(i, LiquidConstants.W_SOLUTE_A) == substance:
			s.set_particle(i, LiquidConstants.W_SOLUTE_AMT_A, FixedMath.mul_div(s.particle(i, LiquidConstants.W_SOLUTE_AMT_A), num, den))
		if s.particle(i, LiquidConstants.W_SOLUTE_B) == substance:
			s.set_particle(i, LiquidConstants.W_SOLUTE_AMT_B, FixedMath.mul_div(s.particle(i, LiquidConstants.W_SOLUTE_AMT_B), num, den))


static func _is_solvent(s: LiquidState, i: int, solvent: int) -> bool:
	## Whether particle i is a live KIND_LIQUID particle of the solvent.
	return _matches(s, i, solvent, LiquidConstants.KIND_LIQUID)


static func _add_solute(s: LiquidState, cell: int, solvent: int, substance: int, amount: int) -> void:
	## The amount shared among the solvent's live liquid particles by
	## amount, the remainder to the lowest index, each share into the
	## particle's slot of the id or its first empty slot.
	if amount == 0:
		return
	assert(substance > 0 and LiquidMath.fits_i32(amount), "LiqApply: ADD_SOLUTE's substance or amount is out of range")
	var total := 0
	var lowest := -1
	for k in range(s.cell_start[cell], s.cell_start[cell + 1]):
		var i := s.cell_particles[k]
		if not _is_solvent(s, i, solvent):
			continue
		total += s.particle(i, LiquidConstants.W_AMOUNT)
		if lowest < 0:
			lowest = i
	assert(total > 0, "LiqApply: ADD_SOLUTE on a cell without a live particle of the solvent")
	var given := 0
	for k in range(s.cell_start[cell], s.cell_start[cell + 1]):
		var i := s.cell_particles[k]
		if not _is_solvent(s, i, solvent):
			continue
		var share := FixedMath.mul_div(amount, s.particle(i, LiquidConstants.W_AMOUNT), total)
		if share > 0:
			_add_to_slot(s, i, substance, share)
			given += share
	if amount > given:
		_add_to_slot(s, lowest, substance, amount - given)


static func _add_to_slot(s: LiquidState, i: int, substance: int, share: int) -> void:
	## Adds share to particle i's solute slot of the id, or claims its
	## first empty slot; no room is an assert.
	if s.particle(i, LiquidConstants.W_SOLUTE_A) == substance:
		s.set_particle(i, LiquidConstants.W_SOLUTE_AMT_A, s.particle(i, LiquidConstants.W_SOLUTE_AMT_A) + share)
	elif s.particle(i, LiquidConstants.W_SOLUTE_B) == substance:
		s.set_particle(i, LiquidConstants.W_SOLUTE_AMT_B, s.particle(i, LiquidConstants.W_SOLUTE_AMT_B) + share)
	elif s.particle(i, LiquidConstants.W_SOLUTE_A) == 0:
		s.set_particle(i, LiquidConstants.W_SOLUTE_A, substance)
		s.set_particle(i, LiquidConstants.W_SOLUTE_AMT_A, share)
	elif s.particle(i, LiquidConstants.W_SOLUTE_B) == 0:
		s.set_particle(i, LiquidConstants.W_SOLUTE_B, substance)
		s.set_particle(i, LiquidConstants.W_SOLUTE_AMT_B, share)
	else:
		assert(false, "LiqApply: ADD_SOLUTE finds no solute slot on a particle")


static func _fine(s: LiquidState, i: int) -> int:
	## Particle i's fine thermal mass on the table.
	var substance := s.particle(i, LiquidConstants.W_SUBSTANCE)
	return LiqSpigot.fine(s.particle(i, LiquidConstants.W_AMOUNT), s.substance_density[substance], s.substance_capacity[substance])


static func _set_energy(s: LiquidState, cell: int, energy: int) -> void:
	## The partition by fine thermal mass, the remainder to the lowest
	## live index. A share is floor(energy * m_i / M) whatever the size of
	## the product (FixedMath.mul_div_wide; the header): m_i is at most M,
	## so the share is at most the figure.
	assert(energy >= 0, "LiqApply: SET_ENERGY of a negative energy")
	var total_mass := 0
	var lowest := -1
	for k in range(s.cell_start[cell], s.cell_start[cell + 1]):
		var i := s.cell_particles[k]
		if s.particle(i, LiquidConstants.W_AMOUNT) == 0:
			continue
		total_mass += _fine(s, i)
		if lowest < 0:
			lowest = i
	assert(lowest >= 0 or energy == 0, "LiqApply: SET_ENERGY on a cell without a live particle")
	var given := 0
	for k in range(s.cell_start[cell], s.cell_start[cell + 1]):
		var i := s.cell_particles[k]
		var share := 0
		if total_mass > 0 and s.particle(i, LiquidConstants.W_AMOUNT) > 0:
			share = FixedMath.mul_div_wide(energy, _fine(s, i), total_mass)
		s.set_particle(i, LiquidConstants.W_ENERGY, share)
		given += share
	if lowest >= 0:
		s.set_particle(lowest, LiquidConstants.W_ENERGY, s.particle(lowest, LiquidConstants.W_ENERGY) + energy - given)
