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
##   - the merge and split. A cell's merge scans on from where it stood
##     (liq_merge_split.glsl's header gives the proof that the joins are
##     the twin's) and passes over a particle too large for any partner;
##     the splits are counted a cell, summed over the cells before, and
##     made by each cell into the slots its sum names, the first `free` of
##     them.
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


static func merge_split(s: LiquidState, tick: int, run_seed: int, ascending: bool) -> bool:
	## liq_merge_split's three parts, the cells of parts 0 and 2 in the
	## order given; returns whether a cell merged or split (the wake).
	var cells := s.cell_count
	var due := PackedInt32Array()
	due.resize(cells)
	var woken := false
	for n in range(cells):
		var c := n if ascending else cells - 1 - n
		var figures := _count(s, c)
		due[c] = 0
		if figures[0] > LiquidConstants.MERGE_ABOVE:
			woken = merge_run(s, run_of(s, c), figures[0], figures[1]) or woken
		elif figures[0] > 0 and figures[0] < LiquidConstants.SPLIT_BELOW:
			due[c] = mini(figures[2], LiquidConstants.SPLIT_BELOW - figures[0])
	var running := 0
	for c in range(cells):
		var before := running
		running += due[c]
		due[c] = before
	var first := s.live
	var free_slots := s.capacity - first
	s.live = first + mini(running, free_slots)
	s.particles.resize(s.live * WORDS)
	for n in range(cells):
		var c := n if ascending else cells - 1 - n
		var figures := _count(s, c)
		if figures[0] > 0 and figures[0] < LiquidConstants.SPLIT_BELOW:
			woken = split_run(s, c, run_of(s, c), figures[0], due[c], first, free_slots, tick, run_seed) or woken
	return woken


static func _count(s: LiquidState, c: int) -> PackedInt32Array:
	## A cell's count pass: [its live particles, the least live amount,
	## the particles above the spawn amount].
	var count := 0
	var least := FixedMath.FRAC_ONE
	var large := 0
	for i in run_of(s, c):
		var amount := s.particle(i, W_AMOUNT)
		if amount > 0:
			count += 1
			least = mini(least, amount)
		if amount > SPAWN:
			large += 1
	return PackedInt32Array([count, least, large])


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
	## join: the weighted means, the sums, j dead.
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


static func split_run(s: LiquidState, cell: int, members: PackedInt32Array, count: int, before: int, first: int, free_slots: int,
		tick: int, run_seed: int) -> bool:
	## split_run: the cell's t-th split is split number before + t of the
	## walk, happens while that number is under the free slots and lands
	## in the slot first + before + t.
	var draw := LiquidMath.hash32((run_seed >> 32) & MASK32, run_seed & MASK32, (tick >> 32) & MASK32, tick & MASK32, 0, cell, 0,
		LiquidApplyLayout.SPLIT_AXIS_SALT)
	var pos_word := LiquidConstants.W_POS_X if draw & 1 == 0 else LiquidConstants.W_POS_Y
	var made := 0
	for i in members:
		if count + made >= LiquidConstants.SPLIT_BELOW or before + made >= free_slots:
			break
		if s.particle(i, W_AMOUNT) <= SPAWN:
			continue
		var to := (first + before + made) * WORDS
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
		made += 1
	return made > 0
