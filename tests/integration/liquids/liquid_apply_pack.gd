class_name LiquidApplyPack
extends RefCounted
## The device's road through the apply, in GDScript (liquids design
## 2026-11-02, sections 3 step 4, 5 and 7.3; exact S1, P3; rulings R108
## and R120; plan Task 21b): what the apply's stages (liq_apply,
## liq_compact_scan, liq_compact_scatter, liq_spawn, liq_merge_split) do to
## a state, part by part and helper by helper under the GLSL's names, so
## that the forms the stages are written in, where they are not the twin's
## line for line, can be held to the twin's apply without a device. It
## holds the form and not the stages, as LiquidReadbackPack does for the
## readback: it is a second transcription by hand, and nothing but the
## windowed parity (test_liquid_parity_apply.gd) ties a stage's text to
## it, so a change of a stage wants the same change here. Not a test and
## not the solver's code: no test_ prefix, and nothing in src reads it.
## tests/unit/test_liquid_apply_pack.gd holds it to the twin on the states
## laid for each law (LiquidApplyStates) and on drawn ones.
##
## The forms, where they are not the twin's line for line:
##   - the edits. The twin walks a cell's edits in the sorted order with
##     SET_ENERGY put off; here the rows of the batches are run as they
##     stand (LiquidApplyLayout.pack_edits packed them in the order they
##     run), an item at a time. The sums the twin keeps in one 64-bit int
##     are two words (an ADD_SOLUTE's total of amounts, a SET_ENERGY's
##     total of fine masses and its energy), divided by mul_div_wide, 96
##     rounds of shift and subtract; the SET_ENERGY's remainder is formed
##     from low words;
##   - the compaction. The twin counts the survivors as it walks; here a
##     survivor's new index is the count of the survivors in the blocks of
##     COMPACT_BLOCK slots before its own and of those before it in its
##     block, and the survivors are gathered and copied back;
##   - the spawns. The count taken is formed once, the lesser of the
##     entries handed and the free slots, and entry n lands in slot first +
##     n;
##   - the merge and split, with the size rule (merge_split, below). A
##     cell's mend and merge scan on from where they stood
##     (liq_merge_split.glsl's header gives the proof that the merge's
##     joins are the twin's; the mend's is below), the merge passing over
##     a particle too large for any partner; the splits a cell is due are
##     counted by the pass's clauses (the size rule's two and the lone
##     clause), three at the most, summed over the cells before, and made
##     by each cell into the slots its sum names, the first `free` of
##     them.
##
## The walk with the size rule (merge_split; settling design 2026-11-23,
## 6.11 and 6.9; the settling plan's Tasks 11 and 14; rulings R188 and
## R190): the device's road for LiqMergeSplit.run. Task 11 wrote it as a
## second walk beside the form before the rule; Task 14 folded the two.
## Its parts are the three of liq_merge_split.glsl, whose text took the
## rule at the settling plan's Task 17, under the stage's names (the
## count pass, _count here, is the stage's count_pass):
##   part 0  a cell an invocation (reshape_cell). The cell mends
##           (mend_run), whatever its count. Its live particles and the
##           least of their amounts are counted behind the mend; above
##           MERGE_ABOVE it merges by the scan in force (merge_run), and
##           its live particles are counted again behind the merge. Then
##           the splits it is due are counted into its word of `splits`
##           (splits_due): the particles of its list, in list order, that
##           a clause of the split pass takes (split_clause: one of the
##           two of the size rule, divides: an amount above SIZE_MAX_Q,
##           or above the spawn amount while the cell, with the splits
##           counted so far, holds fewer than SPLIT_BELOW; or the lone
##           clause, lone_divides, below), until SPLITS_PER_CELL are
##           counted. That count does not
##           depend on the pool: the twin's split pass considers each
##           particle of the list once, splits one a clause takes, counts
##           it into what the clause in force reads, and leaves at the
##           third split or at the first the pool has no slot for; so
##           with slots to spare it makes exactly these, in list order,
##           and with too few it makes the first of them;
##   part 1  the serial sum in force (sum_splits): each cell's word takes
##           the splits due in the cells before it, the header the slot
##           of the walk's first half and the slots the pool has free
##           (a slot a mend or a merge of this walk emptied is in use
##           until the compaction that follows), and `live` moves on by
##           the splits that happen;
##   part 2  a cell an invocation: its live particles are counted again,
##           as part 0 left them, and it walks its list as part 0
##           counted it (split_run): its t-th split is split
##           number before + t of the whole walk, happens while that
##           number is under the free slots and lands in the slot first +
##           before + t, the index the twin's append has.
## An invocation of part 0 or part 2 reads and writes the particles of
## its own cell's run and its own word of `splits`, and the slots part 2
## writes are one a (cell, t): the cells may be taken in any order.
##
## The lone clause (settling amendment 3 of 2026-12-26, 5.9's S33; its
## plan's Task F6, ruling R421): the third clause of the split pass, the
## twin's LiqMergeSplit._lone with LiqSettlePair.in_flight. It stands
## here in the form of the stage text that spike 8 measured equal to the
## twin on both drivers (tests/perf/liquids/settling_spikes/spike-8/
## spike.diff, its change to liq_merge_split.glsl), under that text's
## names, its walk, its order of tests and its operands:
##   split_clause   divides_at of the particle's amount, or lone_divides:
##                  what splits_due counts and split_run makes, where
##                  they asked divides_at alone;
##   lone_divides   false when the amount is under two slivers, when the
##                  cell with the divisions made holds MERGE_ABOVE or
##                  more, or when the kind is not liquid (one test of
##                  three, in that order); then one walk of the cell's
##                  run for another live particle of the key (same_key),
##                  false at the first; then not in_flight;
##   in_flight      S4's flight test on stage 3's buffers as the last
##                  substep left them: the particle's cell typed AIR, the
##                  cell below not carrying it (carried_below, the grid
##                  include's, LiqBuoyancy.carried_below) and not typed
##                  FLUID.
## It reads only, before any store to its particle: part 2 stores a
## particle behind the clause's answer, and a particle halved earlier in
## the run keeps its key, so the walk for another of the key reads the
## same in part 0 and in part 2 (a half lands in a slot outside the
## run). The stage text is MS_LONE's branch in the spike; Task F8 ports
## it into the tree's liq_merge_split.glsl, which until then holds the
## two clauses alone: the windowed apply parity is expected unequal on
## a state in which S33 acts (split_axes's cell 35 among the fixture's)
## until that task. The reads the clause adds (type, fill_all, dominant,
## obstacle, the density table) are of the particle's own cell and the
## cell below it and no stage of the apply writes them, so the cells
## may still be taken in any order.
##
## The count the clause in force reads (ruling R190) is the cell's live
## particles behind the mend and behind the merge, with the splits of
## the pass so far. Part 0 counts behind the mend, and again behind the
## merge in a cell that merged; part 2 counts the cell as part 0 left
## it, a split killing none. A count taken once, before the mend, is
## another walk: a cell of four that the mend takes to three splits its
## particle above the spawn amount (TestLiquidSizeRule.
## laid_count_after_mend, among LiquidApplyStates.sized_cases). The
## count behind the merge is the twin's and is kept, though as the
## constants stand no result hangs on it: the merge joins only while the
## cell holds more than MERGE_ABOVE = 16, so it leaves 16 or more, and
## the clause in force is silent from SPLIT_BELOW = 4 whether it reads
## that count or the one before the merge.
##
## The mend (mend_run), in a form that equals the twin's and costs less.
## The twin (LiqMergeSplit._mend) searches the list from its first
## particle for the lowest-index sliver that has a partner, joins it with
## its lowest-index partner into the lower index of the two, and searches
## again from the first, until no sliver has a partner. A sliver is a
## live particle under SIZE_MIN_Q; a partner of a sliver is another live
## particle of the list, before it or behind it, that shares substance,
## kind and the two solute ids with it and whose amount with the
## sliver's is within SIZE_MAX_Q. Here the walk goes on from where it
## stood. At each live sliver i of the list in turn, a first scan looks
## through the list before i for a partner and joins i into the first it
## meets; i is dead then and the walk goes on. When it meets none, a
## second scan goes through the list behind i and joins into i every
## partner it meets, going on behind each, while i is a sliver. The two
## make the same joins in the same order:
##   - no sliver gains a partner by a join. A join grows one particle,
##     kills another and changes no key. A particle that was no partner
##     of a sliver t, by its key or because its amount with t's passed
##     the size, is none after it grew, and a dead one is none; and when
##     t itself grew, its sum with every other amount grew with it. So a
##     sliver a search of the twin has passed, having no partner, is
##     passed by every later search;
##   - when the walk stands at i, the twin's search, started over,
##     passes every particle before i. Each is dead, or no sliver (a join
##     makes none: it grows an amount or kills its particle), or a sliver
##     the walk left without a partner: its first scan met none before
##     it and its second reached the list's end, every particle it
##     passed being no partner when it was passed, and the sliver having
##     only grown since. And the twin's search takes i when i has a
##     partner, with the lowest-index partner of the whole list;
##   - when that partner lies before i, the first scan meets it first,
##     and the join is into it, the lower index of the two. The next
##     search passes i, which is dead;
##   - when no partner lies before i, the first one the second scan
##     meets is the lowest of the list, and the join is into i. The
##     twin's next search comes to i again, and if i is still a sliver
##     its next partner lies behind the one just taken: the particles
##     before i were no partners and i has only grown, and the live ones
##     between i and the one taken were none when it was taken, it being
##     the lowest;
##   - the second scan leaves when i has grown to SIZE_MIN_Q, where the
##     twin's search passes i as no sliver, or at the list's end, where
##     i has no partner left and gains none.
## So the walk ends as the twin's search does, with no sliver of the
## list holding a partner, after the same joins. No cap and no bound
## stands in the form: it scans to the list's end wherever the twin's
## search would look that far.
##
## What the mend costs a cell of n particles. The walk reads each amount
## once, and each live sliver it meets scans the list once: the part
## before it up to the partner it joins, or all of that part and then
## the part behind it, n - 1 steps at the most, a step a read of an
## amount and, where the amounts allow, a comparison of the key. So at
## most n + S * (n - 1) steps for the S slivers the cell holds when the
## walk starts (a join makes no sliver), n reads in a cell without one,
## and n * n where every particle is a sliver and none has a partner
## (keys that are all different): twice the merge's longest search on
## such a cell. The twin's search starts over after every join and
## weighs every sliver that has no partner against the whole list each
## time, up to n * n steps a search and n searches. Measured on the
## device's stage, which runs this form (the settling plan's Task 17,
## the apply parity's crowd_keys: slivers with no partner by the keys,
## the mend's scans and then the merge's search): 512 in a cell took 75
## ms on Vulkan and on Metal, 1024 took 281 ms on Vulkan and 280 ms on
## Metal, where the merge's search alone took 26 ms and 98 ms on Vulkan
## before the stage took the rule; liq_merge_split.glsl's header has the
## figures whole. The twin's search was not timed.
##
## The pool's reserve and the splits' cover stand, three a cell. A cell
## is counted at most SPLITS_PER_CELL = SPLIT_BELOW - 1 = 3 splits by the
## pass's clauses together (S33's among them: the cap is the pass's), and
## makes no more, so a boundary's walk appends
## at most three particles a cell: what the apply's last cover adds to
## the count before the walk (LiquidApplyLayout.covers) and what the
## bridge's pool_room keeps free (liquids 6.7, ruling R123). Before the
## size rule three was a bound the walk stayed under, its most being two;
## under the rule a cell of three or more above the size meets it, and
## what is left there divides at a later boundary.
##
## The sink credit (settling design 6.9) rides one road. join takes it
## among its means (LiqMergeSplit.MEAN_WORDS), and every mean is two
## products of a word and an amount, formed and summed in two words and
## divided by orientation (mean_of: mul64, add64 and div_oriented64, the
## stage's three). A credit's product needs the second word as a
## velocity's does: a credit of POS_ONE by an amount of SIZE_MAX_Q - 1 is
## 2^34 less 2^16 (N9: under 2^36). A split's half is a copy of its
## particle's words, the credit among them.
##
## The stores are the device's: a word is stored when it differs, the
## changed flag set for a motion word, with no assert of a range, each
## value held to a signed word as a buffer holds it. Of the holds by which
## a stage keeps a word a buffer could hold inside its buffer, the form
## repeats one, fine_of's substance held to the table's ids; it does not
## repeat the others, and nothing here says anything of them: the bounds
## of a cell's run and a particle's index (run_first, run_count,
## run_particle), an item's cell and its rows, the count of the spawn
## entries (SP_COUNT) and the slot an entry or a half lands in, a cell's
## count of splits due, and the ranges of the particle dispatches by
## `sc.live`. Every word they hold was packed by the CPU's checked side or
## written by a stage of the same apply, so no state reaches them through
## the solver's doors; the stale-slot shape of the windowed parity is what
## holds the ranges. `order` is the order the invocations of a part over
## the cells or the items are run in: a result that is the same for the
## cells ascending and descending is the order-freedom a dispatch needs
## (exact S1).

const WORDS := LiquidConstants.PARTICLE_WORDS
const W_AMOUNT := LiquidConstants.W_AMOUNT
const W_ENERGY := LiquidConstants.W_ENERGY
const W_SUBSTANCE := LiquidConstants.W_SUBSTANCE
const W_KIND := LiquidConstants.W_KIND
const W_SOLUTE_A := LiquidConstants.W_SOLUTE_A
const W_SOLUTE_AMT_A := LiquidConstants.W_SOLUTE_AMT_A
const W_SOLUTE_B := LiquidConstants.W_SOLUTE_B
const W_SOLUTE_AMT_B := LiquidConstants.W_SOLUTE_AMT_B
const MASK32 := LiquidMath.MASK32
const SPAWN := LiquidConstants.SPAWN_AMOUNT_Q
const SIZE_MAX := LiquidConstants.SIZE_MAX_Q
const SIZE_MIN := LiquidConstants.SIZE_MIN_Q
const BLOCK := LiquidApplyLayout.COMPACT_BLOCK
const ROW := LiquidApplyLayout.EDIT_ROW_WORDS


static func run(s: LiquidState, edits: LiquidEdits, spawns: Array[Dictionary], tick: int, run_seed: int, ascending: bool) -> Dictionary:
	## The whole apply on s in the device's order (LiquidGpuApply.run): with
	## edits the cell lists and the edits, batch by batch; the compaction;
	## the spawns; the cell lists; the merge and split; the compaction.
	## The cell lists are the twin's stage (the two list stages are held to
	## it by the stage parity). Returns {"taken": the spawn entries the pool
	## took, "woken": whether a cell merged or split}.
	var batches := LiquidApplyLayout.pack_edits(edits, s.cell_count)
	if not batches.is_empty():
		LiqCellLists.run(s)
		for batch in batches:
			apply_edits(s, batch, ascending)
	compact(s)
	var taken := spawn(s, LiqSpawn.expand(spawns, LiqSpawn.NO_LIMIT), tick, run_seed, ascending)
	LiqCellLists.run(s)
	var woken := merge_split(s, tick, run_seed, ascending)
	compact(s)
	return {"taken": taken, "woken": woken}


static func word(v: int) -> int:
	## v as a signed word holds it: its low 32 bits read signed, the wrap
	## of a store into a buffer of int.
	v &= MASK32
	return v - LiquidMath.TWO32 if v > LiquidMath.I32_MAX else v


static func set_particle(s: LiquidState, i: int, at: int, value: int) -> void:
	## The grid include's set_particle: the word stored when it differs,
	## the changed flag set for a motion word; no assert of a range.
	var place := i * WORDS + at
	var stored := word(value)
	if s.particles[place] != stored:
		s.particles[place] = stored
		if (LiquidState.MOTION_WORD_MASK >> at) & 1 == 1:
			s.changed[s.flag & 1] = 1


static func umul(a: int, b: int) -> PackedInt64Array:
	## The product of two unsigned words as [hi, lo], umulExtended: by
	## 16-bit limbs, so that nothing passes 64 bits.
	var al := a & 0xFFFF
	var ah := (a >> 16) & 0xFFFF
	var bl := b & 0xFFFF
	var bh := (b >> 16) & 0xFFFF
	var ll := al * bl
	var mid := al * bh + ah * bl + (ll >> 16)
	return PackedInt64Array([ah * bh + (mid >> 16), ((mid & 0xFFFF) << 16) | (ll & 0xFFFF)])


static func mul_div_wide(a_hi: int, a_lo: int, b: int, d_hi: int, d_lo: int) -> int:
	## liq_apply.glsl's mul_div_wide on unsigned words: the low word of
	## floor(a * b / d), the product three words, the quotient by 96 rounds
	## of restoring division with a remainder of two words. The carry of
	## the remainder's shift is a hold, as in the stage (its comment): no
	## state the CPU's side packs reaches it. The carry into the product's
	## third word was taken for one and is none: a cell at the portion's
	## bound reaches it (the dense cell: apply_pack_set_energy_past_63_bits
	## and the fixture's edits_dense). tests/unit/test_liquid_apply_pack.gd
	## holds each by a value of its own too (apply_pack_wide_quotient).
	var low := umul(a_lo, b)
	var high := umul(a_hi, b)
	var p0 := low[1]
	var p1 := (high[1] + low[0]) & MASK32
	# The carry into the product's third word.
	var p2 := (high[0] + (1 if p1 < low[0] else 0)) & MASK32
	var r_hi := 0
	var r_lo := 0
	var q := 0
	for _bit in range(96):
		var carry := r_hi >> 31
		r_hi = ((r_hi << 1) | (r_lo >> 31)) & MASK32
		r_lo = ((r_lo << 1) | (p2 >> 31)) & MASK32
		p2 = ((p2 << 1) | (p1 >> 31)) & MASK32
		p1 = ((p1 << 1) | (p0 >> 31)) & MASK32
		p0 = (p0 << 1) & MASK32
		q = (q << 1) & MASK32
		# `carry` is a hold: the carry of the remainder's shift.
		if carry != 0 or r_hi > d_hi or (r_hi == d_hi and r_lo >= d_lo):
			var borrow := 1 if r_lo < d_lo else 0
			r_lo = (r_lo - d_lo) & MASK32
			r_hi = (r_hi - d_hi - borrow) & MASK32
			q |= 1
	return q


static func run_of(s: LiquidState, cell: int) -> PackedInt32Array:
	## The particles of cell's run of the lists, in list order (run_first,
	## run_count and run_particle of the apply's include, on lists the
	## list stage built).
	return s.cell_particles.slice(s.cell_start[cell], s.cell_start[cell + 1])


static func apply_edits(s: LiquidState, batch: Array, ascending: bool) -> void:
	## liq_apply on one batch: an item an invocation, the items in the
	## order given.
	var head: PackedInt32Array = batch[0]
	var rows: PackedInt32Array = batch[1]
	var items := head[LiquidApplyLayout.ED_ITEMS]
	for n in range(items):
		var item := n if ascending else items - 1 - n
		var at := LiquidApplyLayout.ED_HEADER_WORDS + item * LiquidApplyLayout.ED_ITEM_WORDS
		walk_item(s, rows, head[at], head[at + 1], head[at + 2])


static func walk_item(s: LiquidState, rows: PackedInt32Array, cell: int, row_first: int, row_count: int) -> void:
	## walk_item: the rows of one item in the order they stand.
	var members := run_of(s, cell)
	for r in range(row_count):
		var at := (row_first + r) * ROW
		var kind := rows[at]
		if kind == LiquidApplyLayout.EDIT_REMOVE:
			remove_edit(s, members, rows[at + 1], rows[at + 2], rows[at + 3], rows[at + 4])
		elif kind == LiquidApplyLayout.EDIT_SCALE_SOLUTE:
			scale_solute_edit(s, members, rows[at + 1], rows[at + 2], rows[at + 3])
		elif kind == LiquidApplyLayout.EDIT_ADD_SOLUTE:
			add_solute_edit(s, members, rows[at + 1], rows[at + 2], rows[at + 3])
		elif kind == LiquidApplyLayout.EDIT_SET_ENERGY:
			set_energy_edit(s, members, rows[at + 1] & MASK32, rows[at + 2] & MASK32)


static func matches(s: LiquidState, i: int, substance: int, kind: int) -> bool:
	## matches: live, and of the substance and kind.
	return s.particle(i, W_AMOUNT) > 0 and s.particle(i, W_SUBSTANCE) == substance and s.particle(i, W_KIND) == kind


static func leave(s: LiquidState, i: int, amount: int) -> void:
	## leave: the amount after a remove; at 0 the energy and the solute
	## amounts are 0 too; the amount stored last, as the stage stores it.
	if amount == 0:
		set_particle(s, i, W_ENERGY, 0)
		set_particle(s, i, W_SOLUTE_AMT_A, 0)
		set_particle(s, i, W_SOLUTE_AMT_B, 0)
	set_particle(s, i, W_AMOUNT, amount)


static func remove_edit(s: LiquidState, members: PackedInt32Array, substance: int, kind: int, c: int, d: int) -> void:
	## remove_edit: the shares by mul_div_u, then the remainder in index
	## order.
	if c == 0:
		return
	var taken := 0
	for i in members:
		if not matches(s, i, substance, kind):
			continue
		var amount := s.particle(i, W_AMOUNT)
		var share := LiquidMath.mul_div_u(amount, c, d)
		if share > 0:
			taken += share
			leave(s, i, amount - share)
	var remainder := c - taken
	for i in members:
		if remainder == 0:
			break
		if not matches(s, i, substance, kind):
			continue
		var amount := s.particle(i, W_AMOUNT)
		var part := mini(remainder, amount)
		remainder -= part
		leave(s, i, amount - part)


static func scale_solute_edit(s: LiquidState, members: PackedInt32Array, substance: int, num: int, den: int) -> void:
	## scale_solute_edit: each live particle's slot of the id by
	## orientation.
	for i in members:
		if s.particle(i, W_AMOUNT) == 0:
			continue
		if s.particle(i, W_SOLUTE_A) == substance:
			set_particle(s, i, W_SOLUTE_AMT_A, LiquidMath.mul_div_oriented(s.particle(i, W_SOLUTE_AMT_A), num, den))
		if s.particle(i, W_SOLUTE_B) == substance:
			set_particle(s, i, W_SOLUTE_AMT_B, LiquidMath.mul_div_oriented(s.particle(i, W_SOLUTE_AMT_B), num, den))


static func add_to_slot(s: LiquidState, i: int, substance: int, share: int) -> void:
	## add_to_slot: the slot of the id, or the first empty one; nothing
	## where the twin stops.
	if s.particle(i, W_SOLUTE_A) == substance:
		set_particle(s, i, W_SOLUTE_AMT_A, s.particle(i, W_SOLUTE_AMT_A) + share)
	elif s.particle(i, W_SOLUTE_B) == substance:
		set_particle(s, i, W_SOLUTE_AMT_B, s.particle(i, W_SOLUTE_AMT_B) + share)
	elif s.particle(i, W_SOLUTE_A) == 0:
		set_particle(s, i, W_SOLUTE_A, substance)
		set_particle(s, i, W_SOLUTE_AMT_A, share)
	elif s.particle(i, W_SOLUTE_B) == 0:
		set_particle(s, i, W_SOLUTE_B, substance)
		set_particle(s, i, W_SOLUTE_AMT_B, share)


static func add_solute_edit(s: LiquidState, members: PackedInt32Array, solvent: int, substance: int, amount: int) -> void:
	## add_solute_edit: the total two words, the shares by mul_div_wide.
	if amount == 0:
		return
	var total_hi := 0
	var total_lo := 0
	var lowest := -1
	for i in members:
		if not matches(s, i, solvent, LiquidConstants.KIND_LIQUID):
			continue
		var sum := (total_lo + s.particle(i, W_AMOUNT)) & MASK32
		if sum < total_lo:
			total_hi += 1
		total_lo = sum
		if lowest < 0:
			lowest = i
	if lowest < 0:
		return
	var given := 0
	for i in members:
		if not matches(s, i, solvent, LiquidConstants.KIND_LIQUID):
			continue
		var share := word(mul_div_wide(0, amount, s.particle(i, W_AMOUNT), total_hi, total_lo))
		if share > 0:
			add_to_slot(s, i, substance, share)
			given += share
	if amount > given:
		add_to_slot(s, lowest, substance, amount - given)


static func fine_of(s: LiquidState, i: int) -> int:
	## fine_of: the fine thermal mass on the table, the substance held to
	## the table's ids, as an unsigned word.
	var sub := clampi(s.particle(i, W_SUBSTANCE), 0, s.sub_cap - 1)
	return LiquidMath.thermal_mass_fine(s.particle(i, W_AMOUNT), s.substance_density[sub], s.substance_capacity[sub]) & MASK32


static func set_energy_edit(s: LiquidState, members: PackedInt32Array, energy_lo: int, energy_hi: int) -> void:
	## set_energy_edit: the mass sum two words, the shares by mul_div_wide,
	## the remainder from low words.
	var mass_hi := 0
	var mass_lo := 0
	var lowest := -1
	for i in members:
		if s.particle(i, W_AMOUNT) == 0:
			continue
		var sum := (mass_lo + fine_of(s, i)) & MASK32
		if sum < mass_lo:
			mass_hi += 1
		mass_lo = sum
		if lowest < 0:
			lowest = i
	var massive := mass_hi != 0 or mass_lo != 0
	var given := 0
	for i in members:
		var share := 0
		if massive and s.particle(i, W_AMOUNT) > 0:
			share = word(mul_div_wide(energy_hi, energy_lo, fine_of(s, i), mass_hi, mass_lo))
		set_particle(s, i, W_ENERGY, share)
		given = (given + share) & MASK32
	if lowest >= 0:
		set_particle(s, lowest, W_ENERGY, s.particle(lowest, W_ENERGY) + word(energy_lo - given))


static func compact(s: LiquidState) -> void:
	## liq_compact_scan and liq_compact_scatter: the survivors counted by
	## block, the blocks' counts summed, each survivor gathered at the
	## count before its block and the survivors before it in its block,
	## and the survivors copied back; `live` is their count.
	var blocks := (s.live + BLOCK - 1) / BLOCK
	var counts := PackedInt32Array()
	counts.resize(blocks)
	counts.fill(0)
	for i in range(s.live):
		if s.particle(i, W_AMOUNT) != 0:
			counts[i / BLOCK] += 1
	var running := 0
	for b in range(blocks):
		var before := running
		running += counts[b]
		counts[b] = before
	if running == s.live:
		return
	var moved := PackedInt32Array()
	moved.resize(running * WORDS)
	for i in range(s.live - 1, -1, -1):
		if s.particle(i, W_AMOUNT) == 0:
			continue
		var before := 0
		for j in range((i / BLOCK) * BLOCK, i):
			if s.particle(j, W_AMOUNT) != 0:
				before += 1
		var to := counts[i / BLOCK] + before
		for w in range(WORDS):
			moved[to * WORDS + w] = s.particles[i * WORDS + w]
	s.particles = moved
	s.live = running


static func spawn(s: LiquidState, entries: Array[Dictionary], tick: int, run_seed: int, ascending: bool) -> int:
	## liq_spawn: the count taken, then entry n into the slot first + n,
	## the entries in the order given.
	var count := mini(entries.size(), s.capacity)
	var first := s.live
	var taken := mini(count, s.capacity - first)
	if taken > 0:
		s.changed[s.flag & 1] = 1
	s.particles.resize((first + taken) * WORDS)
	s.live = first + taken
	for k in range(taken):
		var n := k if ascending else taken - 1 - k
		var entry := entries[n]
		var cell: int = entry["cell"]
		var rank: int = entry["rank"]
		var draw := LiquidMath.hash32((run_seed >> 32) & MASK32, run_seed & MASK32, (tick >> 32) & MASK32, tick & MASK32, 0, cell, 0, rank)
		var base := (first + n) * WORDS
		for w in range(WORDS):
			s.particles[base + w] = 0
		s.particles[base + LiquidConstants.W_POS_X] = (cell % s.width) * FixedMath.POS_ONE + (draw & 0xFFFF)
		s.particles[base + LiquidConstants.W_POS_Y] = (cell / s.width) * FixedMath.POS_ONE + ((draw >> 16) & 0xFFFF)
		s.particles[base + W_SUBSTANCE] = entry["substance"]
		s.particles[base + W_KIND] = entry["kind"]
		s.particles[base + W_AMOUNT] = entry["amount"]
		s.particles[base + W_ENERGY] = entry["energy"]
	return taken


static func _count(s: LiquidState, c: int) -> PackedInt32Array:
	## A cell's count pass: [its live particles, the least live amount].
	var count := 0
	var least := FixedMath.FRAC_ONE
	for i in run_of(s, c):
		var amount := s.particle(i, W_AMOUNT)
		if amount > 0:
			count += 1
			least = mini(least, amount)
	return PackedInt32Array([count, least])


static func same_key(s: LiquidState, i: int, j: int) -> bool:
	## same_key: substance, kind and the two solute ids.
	return (s.particle(i, W_SUBSTANCE) == s.particle(j, W_SUBSTANCE) and s.particle(i, W_KIND) == s.particle(j, W_KIND)
		and s.particle(i, W_SOLUTE_A) == s.particle(j, W_SOLUTE_A) and s.particle(i, W_SOLUTE_B) == s.particle(j, W_SOLUTE_B))


static func mean_of(p_i: int, a_i: int, p_j: int, a_j: int) -> int:
	## mean_of: two products of a word and an amount, summed in two words
	## and divided by orientation.
	var first := LiquidMath.mul64(p_i, a_i)
	var second := LiquidMath.mul64(p_j, a_j)
	var sum := LiquidMath.add64(first[0], first[1], second[0], second[1])
	return LiquidMath.div_oriented64(sum[0], sum[1], a_i + a_j)


static func join(s: LiquidState, i: int, j: int) -> void:
	## join: the weighted means, the sink credit's among them, each by
	## mean_of's two words (a credit's two products pass a word as a
	## velocity's do: N9), then the sums, j dead.
	var a_i := s.particle(i, W_AMOUNT)
	var a_j := s.particle(j, W_AMOUNT)
	for at: int in LiqMergeSplit.MEAN_WORDS:
		set_particle(s, i, at, mean_of(s.particle(i, at), a_i, s.particle(j, at), a_j))
	for at: int in LiqMergeSplit.SUM_WORDS:
		set_particle(s, i, at, s.particle(i, at) + s.particle(j, at))
		set_particle(s, j, at, 0)


static func merge_run(s: LiquidState, members: PackedInt32Array, count: int, least: int) -> bool:
	## merge_run: the scan that goes on from where it stood, a particle too
	## large for any partner passed over, the absorber's amount read at
	## every step, as the join stored it.
	var merged := false
	var n := members.size()
	for ki in range(n):
		if count <= LiquidConstants.MERGE_ABOVE:
			break
		var i := members[ki]
		if s.particle(i, W_AMOUNT) == 0 or s.particle(i, W_AMOUNT) > SPAWN - least:
			continue
		for kj in range(ki + 1, n):
			var a_i := s.particle(i, W_AMOUNT)
			if count <= LiquidConstants.MERGE_ABOVE or a_i > SPAWN - least:
				break
			var j := members[kj]
			var a_j := s.particle(j, W_AMOUNT)
			if a_j == 0 or a_j > SPAWN - a_i or not same_key(s, i, j):
				continue
			join(s, i, j)
			count -= 1
			merged = true
	return merged


static func axis_word(cell: int, tick: int, run_seed: int) -> int:
	## The position word a cell's splits of this tick offset: the draw of
	## split_run, both words of the seed and of the tick, 0 for x and 1
	## for y.
	var draw := LiquidMath.hash32((run_seed >> 32) & MASK32, run_seed & MASK32, (tick >> 32) & MASK32, tick & MASK32, 0, cell, 0,
		LiquidApplyLayout.SPLIT_AXIS_SALT)
	return LiquidConstants.W_POS_X if draw & 1 == 0 else LiquidConstants.W_POS_Y


static func split_to(s: LiquidState, i: int, to: int, pos_word: int) -> void:
	## One split of split_run: the half, a copy of particle i's words (the
	## carries and the sink credit among them), written whole into the
	## slot whose first word is `to`; each sum halved by orientation, the
	## rest staying with i (halve); the half's place offset on pos_word,
	## forward when that lies in the particle's cell and backward
	## otherwise.
	for w in range(WORDS):
		s.particles[to + w] = s.particles[i * WORDS + w]
	for at: int in LiqMergeSplit.SUM_WORDS:
		var whole := s.particle(i, at)
		var part := LiquidMath.div_oriented(whole, 2)
		s.particles[to + at] = part
		set_particle(s, i, at, whole - part)
	var place := s.particles[to + pos_word]
	var forward := place + LiquidConstants.SPLIT_OFFSET_Q
	s.particles[to + pos_word] = forward if forward >> FixedMath.POS_SHIFT == place >> FixedMath.POS_SHIFT else place - LiquidConstants.SPLIT_OFFSET_Q


static func merge_split(s: LiquidState, tick: int, run_seed: int, ascending: bool) -> bool:
	## The stage's three parts with the size rule (the header's section):
	## the cells of parts 0 and 2 in the order given, `splits` the
	## stage's buffer of that name; returns whether a cell mended, merged
	## or split (the wake).
	var cells := s.cell_count
	var splits := PackedInt32Array()
	splits.resize(LiquidApplyLayout.splits_words(cells))
	splits.fill(0)
	var woken := false
	for n in range(cells):
		woken = reshape_cell(s, splits, n if ascending else cells - 1 - n, 0, tick, run_seed) or woken
	sum_splits(s, splits)
	for n in range(cells):
		woken = reshape_cell(s, splits, n if ascending else cells - 1 - n, 2, tick, run_seed) or woken
	return woken


static func reshape_cell(s: LiquidState, splits: PackedInt32Array, c: int, part: int, tick: int, run_seed: int) -> bool:
	## reshape_cell, one cell of part 0 or of part 2.
	## Part 0: the mend; the count behind it; the merge in force above
	## MERGE_ABOVE and the count again behind it; the splits due into the
	## cell's word. Part 2: the count as part 0 left the cell, and the
	## splits. Returns whether the cell mended, merged or split.
	var members := run_of(s, c)
	var at := LiquidApplyLayout.SL_HEADER_WORDS + c
	var woken := false
	if part == 0:
		woken = mend_run(s, members)
	var figures := _count(s, c)
	var count := figures[0]
	if part == 0:
		if count > LiquidConstants.MERGE_ABOVE:
			woken = merge_run(s, members, count, figures[1]) or woken
			count = _count(s, c)[0]
		splits[at] = splits_due(s, members, count)
	elif count > 0:
		woken = split_run(s, c, members, count, splits[at], splits[LiquidApplyLayout.SL_FIRST], splits[LiquidApplyLayout.SL_FREE],
			tick, run_seed)
	return woken


static func mend_run(s: LiquidState, members: PackedInt32Array) -> bool:
	## mend_run: the mend of the size rule in the order-equal form of the
	## header. The walk goes on from where it stood; a live sliver joins
	## the first partner the list holds before it, or, having none there,
	## takes every partner behind it in turn while it is a sliver. The
	## two amounts of a step are read from the buffer in that step, as
	## the last join stored them, and named by no statement behind a
	## join (the stage's rule of a value read from a buffer). Returns
	## whether any sliver joined.
	var mended := false
	var n := members.size()
	for ki in range(n):
		var i := members[ki]
		if s.particle(i, W_AMOUNT) == 0 or s.particle(i, W_AMOUNT) >= SIZE_MIN:
			continue
		for kj in range(ki):
			var j := members[kj]
			var a_j := s.particle(j, W_AMOUNT)
			if a_j == 0 or a_j > SIZE_MAX - s.particle(i, W_AMOUNT) or not same_key(s, j, i):
				continue
			join(s, j, i)
			mended = true
			break
		for kj in range(ki + 1, n):
			var a_i := s.particle(i, W_AMOUNT)
			if a_i == 0 or a_i >= SIZE_MIN:
				break
			var j := members[kj]
			var a_j := s.particle(j, W_AMOUNT)
			if a_j == 0 or a_j > SIZE_MAX - a_i or not same_key(s, i, j):
				continue
			join(s, i, j)
			mended = true
	return mended


static func carried_below(s: LiquidState, i: int) -> bool:
	## carried_below of the grid include (liquid_grid.glslinc under
	## LIQUID_GRID_SUPPORT; LiqBuoyancy.carried_below): the cell below
	## particle i's is off the grid or an obstacle, or the particle does
	## not fit it, fill_all[below] > FRAC_ONE - amount, and its majority
	## is not lighter than the particle.
	## The include reads the majority through its clamp, dominant_of
	## (dominant[c] held to 0 .. sub_cap - 1), and this form reads the
	## word bare, as the twin does: the clamp is the shader include's,
	## for a stage run alone on an uploaded state, and on a state whose
	## word is an id the two read the same. Neither side is to be
	## "corrected" to the other (Task F8 ports the stage text with the
	## include's carried_below as it stands). The line is held by
	## LiquidApplyStates.laid_lone_over's two states.
	var below := s.cell_of_particle(i) + s.width
	if below >= s.width * s.height or s.obstacle[below] == 1:
		return true
	if s.fill_all[below] <= FixedMath.FRAC_ONE - s.particle(i, W_AMOUNT):
		return false
	return s.substance_density[s.dominant[below]] >= s.substance_density[s.particle(i, W_SUBSTANCE)]


static func in_flight(s: LiquidState, i: int) -> bool:
	## in_flight of spike 8's stage text (S4's flight test,
	## LiqSettlePair.in_flight, on stage 3's buffers as the last substep
	## left them): the particle's cell is typed AIR, the cell below does
	## not carry it, and the cell below is not typed FLUID.
	var cell := s.cell_of_particle(i)
	if s.type[cell] != LiquidConstants.TYPE_AIR or carried_below(s, i):
		return false
	return s.type[cell + s.width] != LiquidConstants.TYPE_FLUID


static func lone_divides(s: LiquidState, i: int, members: PackedInt32Array, held: int) -> bool:
	## lone_divides of spike 8's stage text (S33): live particle i of the
	## cell's run is divided when it is liquid, no other live particle of
	## the run has its key, it holds two slivers or more, the cell with
	## the divisions made here holds fewer than MERGE_ABOVE (held), and
	## it is not in flight; asked in the text's order: the amount, the
	## count and the kind in one test, the walk of the run, the flight
	## last. Reads only.
	if s.particle(i, W_AMOUNT) < 2 * SIZE_MIN or held >= LiquidConstants.MERGE_ABOVE or s.particle(i, W_KIND) != LiquidConstants.KIND_LIQUID:
		return false
	for j in members:
		if j != i and s.particle(j, W_AMOUNT) > 0 and same_key(s, i, j):
			return false
	return not in_flight(s, i)


static func split_clause(s: LiquidState, i: int, members: PackedInt32Array, held: int) -> bool:
	## split_clause of spike 8's stage text: the split pass's clauses for
	## particle i of the run, the two of the size rule (divides) and then
	## S33 (lone_divides).
	return divides(s.particle(i, W_AMOUNT), held) or lone_divides(s, i, members, held)


static func divides(amount: int, held: int) -> bool:
	## The size rule's two clauses of the split pass on a particle of `amount` in a
	## cell that holds `held` live particles, the pass's splits so far
	## among them: above SIZE_MAX_Q whatever the cell holds, or above the
	## spawn amount in a cell under SPLIT_BELOW (the clause in force).
	## liq_merge_split.glsl spells it divides_at: Metal's library holds a
	## function object `divides`, and the driver refused a stage function
	## of that name (ruling R301).
	return amount > SIZE_MAX or (amount > SPAWN and held < LiquidConstants.SPLIT_BELOW)


static func splits_due(s: LiquidState, members: PackedInt32Array, count: int) -> int:
	## The splits a cell of `count` live particles is due, the pool
	## apart: the particles of its list a clause takes (split_clause), in
	## list order, each split counted into what the clause in force and
	## the lone clause read, SPLITS_PER_CELL at the most (the cover's
	## three a cell).
	var due := 0
	for i in members:
		if due >= LiquidApplyLayout.SPLITS_PER_CELL:
			break
		if split_clause(s, i, members, count + due):
			due += 1
	return due


static func sum_splits(s: LiquidState, splits: PackedInt32Array) -> void:
	## sum_splits: each cell's word takes the splits due in the cells
	## before it; the header takes the slot of the walk's first half and
	## the slots the pool has free; `live` moves on by the splits that
	## happen, the lesser of the sum and the free slots.
	var running := 0
	for c in range(s.cell_count):
		var at := LiquidApplyLayout.SL_HEADER_WORDS + c
		var before := running
		running += splits[at]
		splits[at] = before
	var first := s.live
	var free_slots := s.capacity - first
	splits[LiquidApplyLayout.SL_FIRST] = first
	splits[LiquidApplyLayout.SL_FREE] = free_slots
	s.live = first + mini(running, free_slots)
	s.particles.resize(s.live * WORDS)


static func split_run(s: LiquidState, cell: int, members: PackedInt32Array, count: int, before: int, first: int, free_slots: int,
		tick: int, run_seed: int) -> bool:
	## split_run: the walk splits_due counted, made.
	## The cell's t-th split is split number before + t of the whole
	## walk, happens while that number is under the free slots and lands
	## in the slot first + before + t; a particle is considered once, as
	## it stood before the pass (a half joins no list of this walk).
	var pos_word := axis_word(cell, tick, run_seed)
	var made := 0
	for i in members:
		if made >= LiquidApplyLayout.SPLITS_PER_CELL or before + made >= free_slots:
			break
		if not split_clause(s, i, members, count + made):
			continue
		split_to(s, i, (first + before + made) * WORDS, pos_word)
		made += 1
	return made > 0
