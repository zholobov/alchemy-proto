class_name LiquidReadbackPack
extends RefCounted
## The device's road through the readback, in GDScript (liquids design
## 2026-11-02, section 7.2; exact S1, S4, P3; plan Task 21a): what the
## boundary's stages (liq_merge_scatter, liq_merge_compact,
## liq_velocity_field, liq_merge_escaped) write into the readback buffer
## and leave in the state, pass by pass and helper by helper under the
## GLSL's names (liquid_readback.glslinc), so that the order-free
## formulation the stages are written in can be held to the twin's merge
## without a device. It holds the form and not the stages (Task 21a's fix
## round 1, the review's M6): it is a second transcription by hand, it
## lacks the holds the GLSL puts on an index it forms from a buffer word
## (merge_entry's clamps, the claims' clamp, the reserved entry's range),
## and nothing but the windowed parity ties a stage's text to it, so a
## change of a stage wants the same change here. Not a test and not the
## solver's code: no test_ prefix, and nothing in src reads it.
## tests/unit/test_liquid_readback.gd holds unpack(run(s)) to
## LiqMerge.run(s) with LiquidState.clear_escaped, field for field and
## array for array, on states laid for each law (LiquidReadbackStates);
## the windowed parity (test_liquid_parity_readback.gd) holds the device
## to the twin on the same states and more.
##
## The formulation, where it is not the twin's line for line:
##   - the scatter. The twin walks the particles in index order and an
##     entry's two solute sums are keyed by the first two ids its
##     particles bring, a particle whose ids fit neither being logged
##     whole. Threads have no index order, so the two ids are found as two
##     minima over the particle index, each an atomic min on the device.
##     The first claim is the lowest-index live particle of the entry
##     that carries a solute id: the entry's first id is its solute_a, or
##     its solute_b when its solute_a is 0 (first_of). The second claim
##     is the lowest-index live particle that carries exactly one id
##     other than the first (other_id), which is the first claimer itself
##     when it carries two ids that differ, no particle before it
##     carrying any; a particle that carries two others is logged whole
##     and claims nothing, as in the twin. With both claims known every
##     particle is judged alone: it is scattered when each of its ids is
##     the entry's first or second, else logged. A particle is judged in
##     the twin on the claims made before it; a particle whose ids are
##     among the final two fits at its turn too (were a sum of its id
##     still free then, it would itself have claimed it), and one that
##     does not fit the final two did not fit at its turn (the claims
##     only grow), so the two judgements agree. Between the passes the entry's two id words hold
##     the claiming particles' indices (RB_NONE where no particle
##     claimed); the compaction stores the ids in their place, which is
##     what the twin's scratch holds.
##   - the lists. The overflow entries are reserved by a counter (an
##     atomic add on the device) and carry a key; unpack orders them. The
##     escaped list is written in the twin's order: each row of the grid
##     counts its entries, and a row's first entry stands after those of
##     the rows above it.
##   - the clearing. The sums are cleared by the pass that copied them,
##     and only when the buffer holds the whole readback (RB_WHOLE).
##   - the head. The header's words are the first row's to write, with
##     the spigot sums it copies and clears: every word has one writer.

const B := preload("res://src/liquids/liquid_readback_layout.gd")
const WORDS := LiquidConstants.PARTICLE_WORDS
const KINDS := LiquidState.MERGE_KINDS
const SLOTS := LiquidConstants.MERGE_SLOTS


static func run(s: LiquidState, driver: PackedInt32Array, spawns_taken: int, covered: int, backwards: bool = false, nonce: int = 0) -> PackedInt32Array:
	## The readback buffer's words after the boundary's dispatches on the
	## state s, whose particle dispatches cover `covered` slots, with the
	## driver's eight words and the count of spawn entries the last apply
	## took as the device holds them, and with the word the build's push
	## blocks carry, `nonce`, stamped in the header (RB_NONCE: the seal;
	## ruling R140); s is left as the device's state is.
	## Within a dispatch the invocations run in index order, or from the
	## last to the first when `backwards` is set: a dispatch's result does
	## not depend on the order its invocations run in (exact S1), which
	## the unit suite holds by running both.
	var cells := s.cell_count
	var rb := PackedInt32Array()
	rb.resize(B.buffer_words(s.width, s.height))
	rb[B.RB_SPAWNS_TAKEN] = spawns_taken
	var slots_covered := mini(s.live, covered)
	for c in _order(cells, backwards):
		_clear(s, rb, c)
	for i in _order(slots_covered, backwards):
		_first_claim(s, i)
	for i in _order(slots_covered, backwards):
		_second_claim(s, i)
	for i in _order(slots_covered, backwards):
		_scatter(s, rb, i)
	for c in _order(cells, backwards):
		_compact(s, rb, c)
	for c in _order(cells, backwards):
		_velocity(s, rb, c)
	for y in _order(s.height, backwards):
		_count_row(s, rb, y)
	for y in _order(s.height, backwards):
		_write_row(s, rb, driver, y, covered, nonce)
	return rb


static func _order(count: int, backwards: bool) -> PackedInt32Array:
	## The indices 0 to count - 1, ascending or descending.
	var order := PackedInt32Array()
	order.resize(count)
	for n in range(count):
		order[n] = count - 1 - n if backwards else n
	return order


static func sign_word(v: int) -> int:
	## The high word of a signed word widened to 64 bits: -1 for a
	## negative word, else 0.
	return -1 if v < 0 else 0


static func _entry_of(s: LiquidState, i: int) -> int:
	## The merge scratch's entry of particle i's key in its cell.
	return s.merge_index(s.cell_of_particle(i), s.particle(i, LiquidConstants.W_SUBSTANCE), s.particle(i, LiquidConstants.W_KIND))


static func _first_of(s: LiquidState, i: int) -> int:
	## first_of: the id particle i claims first, its solute_a, or its
	## solute_b when its solute_a is 0.
	var id_a := s.particle(i, LiquidConstants.W_SOLUTE_A)
	return id_a if id_a != 0 else s.particle(i, LiquidConstants.W_SOLUTE_B)


static func _other_id(s: LiquidState, i: int, first: int) -> int:
	## other_id: the one id particle i carries besides `first`, 0 when it
	## carries none or two.
	var id_a := s.particle(i, LiquidConstants.W_SOLUTE_A)
	var id_b := s.particle(i, LiquidConstants.W_SOLUTE_B)
	var new_a := id_a != 0 and id_a != first
	var new_b := id_b != 0 and id_b != first
	if new_a and new_b:
		return id_a if id_a == id_b else 0
	if new_a:
		return id_a
	if new_b:
		return id_b
	return 0


static func _first_id(s: LiquidState, at: int) -> int:
	## first_id: the entry's first solute id, by its first claim; 0 when
	## no particle claimed.
	var p1 := s.merge_solute_a[at]
	return 0 if p1 == B.RB_NONE else _first_of(s, p1)


static func _second_id(s: LiquidState, at: int, first: int) -> int:
	## second_id: the entry's second solute id, the second claimer's id
	## other than the first; 0 when no particle claimed.
	var p2 := s.merge_solute_b[at]
	return 0 if p2 == B.RB_NONE else _other_id(s, p2, first)


static func _clear(s: LiquidState, rb: PackedInt32Array, c: int) -> void:
	## liq_merge_scatter part 0, one invocation a cell: the scratch of the
	## cell's entries zeroed, the two claims set to none; the invocation of
	## cell 0 zeroes the overflow count.
	for sub in range(s.sub_cap):
		for kind in range(KINDS):
			var at := s.merge_index(c, sub, kind)
			s.merge_amount[at] = 0
			s.merge_energy_lo[at] = 0
			s.merge_energy_hi[at] = 0
			s.merge_count[at] = 0
			s.merge_solute_a[at] = B.RB_NONE
			s.merge_solute_amt_a[at] = 0
			s.merge_solute_b[at] = B.RB_NONE
			s.merge_solute_amt_b[at] = 0
	if c == 0:
		rb[B.RB_OVERFLOW_COUNT] = 0


static func _first_claim(s: LiquidState, i: int) -> void:
	## Part 1, one invocation a particle: a live particle that carries a
	## solute id offers its index as its entry's first claim (atomic min).
	if s.particle(i, LiquidConstants.W_AMOUNT) == 0:
		return
	if s.particle(i, LiquidConstants.W_SOLUTE_A) == 0 and s.particle(i, LiquidConstants.W_SOLUTE_B) == 0:
		return
	var at := _entry_of(s, i)
	s.merge_solute_a[at] = mini(s.merge_solute_a[at], i)


static func _second_claim(s: LiquidState, i: int) -> void:
	## Part 2, one invocation a particle: a live particle that carries
	## exactly one id other than its entry's first offers its index as the
	## second claim (atomic min).
	if s.particle(i, LiquidConstants.W_AMOUNT) == 0:
		return
	var at := _entry_of(s, i)
	var first := _first_id(s, at)
	if first == 0:
		return
	if _other_id(s, i, first) != 0:
		s.merge_solute_b[at] = mini(s.merge_solute_b[at], i)


static func _scatter(s: LiquidState, rb: PackedInt32Array, i: int) -> void:
	## Part 3, one invocation a particle: a live particle whose ids are
	## the entry's adds its amount, its energy and 1 to its entry and each
	## solute amount to the sum of its id; one whose ids are not is logged
	## whole to the overflow list.
	var base := i * WORDS
	var amount := s.particles[base + LiquidConstants.W_AMOUNT]
	if amount == 0:
		return
	var at := _entry_of(s, i)
	var first := _first_id(s, at)
	var second := _second_id(s, at, first)
	var id_a := s.particles[base + LiquidConstants.W_SOLUTE_A]
	var id_b := s.particles[base + LiquidConstants.W_SOLUTE_B]
	var energy := s.particles[base + LiquidConstants.W_ENERGY]
	var fits_a := id_a == 0 or id_a == first or id_a == second
	var fits_b := id_b == 0 or id_b == first or id_b == second
	if not (fits_a and fits_b):
		var n := rb[B.RB_OVERFLOW_COUNT]
		rb[B.RB_OVERFLOW_COUNT] = n + 1
		if n < B.list_room(s.cell_count):
			var o := B.overflow_base(s.cell_count) + n * B.RB_OVERFLOW_WORDS
			rb[o + B.RB_O_KEY] = i
			rb[o + B.RB_O_CELL] = s.cell_of_particle(i)
			rb[o + B.RB_O_SUBSTANCE] = s.particles[base + LiquidConstants.W_SUBSTANCE]
			rb[o + B.RB_O_KIND] = s.particles[base + LiquidConstants.W_KIND]
			rb[o + B.RB_O_AMOUNT] = amount
			rb[o + B.RB_O_ENERGY_LO] = energy
			rb[o + B.RB_O_ENERGY_HI] = sign_word(energy)
			rb[o + B.RB_O_SOLUTE_A] = id_a
			rb[o + B.RB_O_SOLUTE_AMT_A] = s.particles[base + LiquidConstants.W_SOLUTE_AMT_A]
			rb[o + B.RB_O_SOLUTE_B] = id_b
			rb[o + B.RB_O_SOLUTE_AMT_B] = s.particles[base + LiquidConstants.W_SOLUTE_AMT_B]
		return
	s.merge_amount[at] += amount
	var was := s.merge_energy_lo[at]
	s.merge_energy_lo[at] = was + energy
	s.merge_energy_hi[at] += LiquidMath.carry_of(was, energy)
	s.merge_count[at] += 1
	_add_solute(s, at, id_a, s.particles[base + LiquidConstants.W_SOLUTE_AMT_A], first)
	_add_solute(s, at, id_b, s.particles[base + LiquidConstants.W_SOLUTE_AMT_B], first)


static func _add_solute(s: LiquidState, at: int, id: int, amount: int, first: int) -> void:
	## A solute slot's amount added to the entry's sum of its id: the
	## first sum for the first id, else the second.
	if id == 0:
		return
	if id == first:
		s.merge_solute_amt_a[at] += amount
	else:
		s.merge_solute_amt_b[at] += amount


static func _compact(s: LiquidState, rb: PackedInt32Array, c: int) -> void:
	## liq_merge_compact, one invocation a cell: the keys with a count
	## above 0 in id order then kind order into the cell's slots, the fifth
	## and later into the overflow list, the claims of each of the cell's
	## entries replaced by the ids they stand for, behind the entry's slot
	## or key as the stage stores them (the ids are read from the claims'
	## words: the stage's header), and the slots left over zeroed.
	var cells := s.cell_count
	var n := 0
	for sub in range(s.sub_cap):
		for kind in range(KINDS):
			var at := s.merge_index(c, sub, kind)
			var first := _first_id(s, at)
			var second := _second_id(s, at, first)
			if sub != 0 and s.merge_count[at] != 0:
				if n >= SLOTS:
					var k := rb[B.RB_OVERFLOW_COUNT]
					rb[B.RB_OVERFLOW_COUNT] = k + 1
					if k < B.list_room(cells):
						var o := B.overflow_base(cells) + k * B.RB_OVERFLOW_WORDS
						rb[o + B.RB_O_KEY] = s.capacity + at
						rb[o + B.RB_O_CELL] = c
						rb[o + B.RB_O_SUBSTANCE] = sub
						rb[o + B.RB_O_KIND] = kind
						rb[o + B.RB_O_AMOUNT] = s.merge_amount[at]
						rb[o + B.RB_O_ENERGY_LO] = s.merge_energy_lo[at]
						rb[o + B.RB_O_ENERGY_HI] = s.merge_energy_hi[at]
						rb[o + B.RB_O_SOLUTE_A] = 0
						rb[o + B.RB_O_SOLUTE_AMT_A] = 0
						rb[o + B.RB_O_SOLUTE_B] = 0
						rb[o + B.RB_O_SOLUTE_AMT_B] = 0
				else:
					var slot := c * SLOTS + n
					var id_a := first
					var amt_a := s.merge_solute_amt_a[at]
					var id_b := second
					var amt_b := s.merge_solute_amt_b[at]
					if id_b != 0 and (id_a == 0 or id_b < id_a):
						var id_low := id_b
						var amt_low := amt_b
						id_b = id_a
						amt_b = amt_a
						id_a = id_low
						amt_a = amt_low
					rb[B.slot_base(cells, B.RB_SLOT_SUBSTANCE) + slot] = sub
					rb[B.slot_base(cells, B.RB_SLOT_KIND) + slot] = kind
					rb[B.slot_base(cells, B.RB_SLOT_COUNT) + slot] = s.merge_count[at]
					_put_pair(rb, B.slot_base(cells, B.RB_SLOT_AMOUNT), slot, s.merge_amount[at], sign_word(s.merge_amount[at]))
					_put_pair(rb, B.slot_base(cells, B.RB_SLOT_ENERGY), slot, s.merge_energy_lo[at], s.merge_energy_hi[at])
					_put_pair(rb, B.slot_base(cells, B.RB_SLOT_SOLUTE_A), slot, id_a, sign_word(id_a))
					_put_pair(rb, B.slot_base(cells, B.RB_SLOT_SOLUTE_AMT_A), slot, amt_a, sign_word(amt_a))
					_put_pair(rb, B.slot_base(cells, B.RB_SLOT_SOLUTE_B), slot, id_b, sign_word(id_b))
					_put_pair(rb, B.slot_base(cells, B.RB_SLOT_SOLUTE_AMT_B), slot, amt_b, sign_word(amt_b))
					n += 1
			s.merge_solute_b[at] = second
			s.merge_solute_a[at] = first
	for k in range(n, SLOTS):
		var slot := c * SLOTS + k
		rb[B.slot_base(cells, B.RB_SLOT_SUBSTANCE) + slot] = 0
		rb[B.slot_base(cells, B.RB_SLOT_KIND) + slot] = 0
		rb[B.slot_base(cells, B.RB_SLOT_COUNT) + slot] = 0
		for region: int in [B.RB_SLOT_AMOUNT, B.RB_SLOT_ENERGY, B.RB_SLOT_SOLUTE_A, B.RB_SLOT_SOLUTE_AMT_A, B.RB_SLOT_SOLUTE_B,
				B.RB_SLOT_SOLUTE_AMT_B]:
			_put_pair(rb, B.slot_base(cells, region), slot, 0, 0)


static func _put_pair(rb: PackedInt32Array, base: int, n: int, lo: int, hi: int) -> void:
	## The two words of entry n of a 64-bit column, the low word first.
	rb[base + 2 * n] = lo
	rb[base + 2 * n + 1] = hi


static func _velocity(s: LiquidState, rb: PackedInt32Array, c: int) -> void:
	## liq_velocity_field, one invocation a cell: the oriented mean of the
	## cell's two u faces and of its two v faces, each sum formed in two
	## words (add64) and halved by orientation (div_oriented64).
	var x := c % s.width
	var y := c / s.width
	var cells := s.cell_count
	rb[B.vel_base(cells) + c] = _half_sum(s.u[s.u_index(x, y)], s.u[s.u_index(x + 1, y)])
	rb[B.vel_base(cells) + cells + c] = _half_sum(s.v[s.v_index(x, y)], s.v[s.v_index(x, y + 1)])


static func _half_sum(a: int, b: int) -> int:
	## sign(a + b) * (|a + b| / 2) for two signed words.
	var sum := LiquidMath.add64(sign_word(a), a, sign_word(b), b)
	return LiquidMath.div_oriented64(sum[0], sum[1], 2)


static func _escaped_at(s: LiquidState, at: int) -> bool:
	## Whether the escaped sums hold anything for the entry.
	return s.escaped_amount[at] != 0 or s.escaped_energy_hi[at] != 0 or s.escaped_energy_lo[at] != 0


static func _count_row(s: LiquidState, rb: PackedInt32Array, y: int) -> void:
	## liq_merge_escaped part 0, one invocation a row: the row's escaped
	## entries counted into the row's scratch word.
	var count := 0
	for x in range(s.width):
		for sub in range(s.sub_cap):
			if _escaped_at(s, (y * s.width + x) * s.sub_cap + sub):
				count += 1
	rb[B.row_base(s.cell_count) + y] = count


static func _is_whole(s: LiquidState, rb: PackedInt32Array, covered: int) -> bool:
	## Whether the buffer holds the whole readback: the dispatches covered
	## every slot the device holds and both lists fit their room.
	var cells := s.cell_count
	var escaped := 0
	for y in range(s.height):
		escaped += rb[B.row_base(cells) + y]
	return s.live <= covered and escaped <= B.list_room(cells) and rb[B.RB_OVERFLOW_COUNT] <= B.list_room(cells)


static func _write_row(s: LiquidState, rb: PackedInt32Array, driver: PackedInt32Array, y: int, covered: int, nonce: int) -> void:
	## Part 1, one invocation a row: the first row writes the header, with
	## the word the build's push blocks carry (`nonce`); and
	## when the readback is whole, the row's escaped entries are written
	## from the place the rows above leave, cell ascending then substance
	## ascending, and the sums it copied cleared.
	var whole := _is_whole(s, rb, covered)
	if y == 0:
		_head(s, rb, driver, whole, nonce)
	if not whole:
		return
	var cells := s.cell_count
	var n := 0
	for above in range(y):
		n += rb[B.row_base(cells) + above]
	for x in range(s.width):
		var c := y * s.width + x
		for sub in range(s.sub_cap):
			var at := c * s.sub_cap + sub
			if not _escaped_at(s, at):
				continue
			rb[B.escaped_base(cells, B.RB_ESCAPED_CELL) + n] = c
			rb[B.escaped_base(cells, B.RB_ESCAPED_SUBSTANCE) + n] = sub
			_put_pair(rb, B.escaped_base(cells, B.RB_ESCAPED_AMOUNT), n, s.escaped_amount[at], sign_word(s.escaped_amount[at]))
			_put_pair(rb, B.escaped_base(cells, B.RB_ESCAPED_ENERGY), n, s.escaped_energy_lo[at], s.escaped_energy_hi[at])
			s.escaped_amount[at] = 0
			s.escaped_energy_lo[at] = 0
			s.escaped_energy_hi[at] = 0
			n += 1


static func _head(s: LiquidState, rb: PackedInt32Array, driver: PackedInt32Array, whole: bool, nonce: int) -> void:
	## The header's words, the first row's to write, the word chosen for
	## the build among them (build_nonce), and the spigot sums cleared when
	## the readback is whole. The count of spawn entries taken is left as
	## it stands.
	var cells := s.cell_count
	var escaped := 0
	for y in range(s.height):
		escaped += rb[B.row_base(cells) + y]
	rb[B.RB_LIVE] = s.live
	rb[B.RB_CHANGED] = s.changed[1 - (s.flag & 1)]
	rb[B.RB_SPIGOT_SUBSTANCE] = s.spigot["substance"]
	rb[B.RB_SPIGOT_AMOUNT] = s.spigot_amount
	rb[B.RB_SPIGOT_ENERGY] = s.spigot_energy
	rb[B.RB_ESCAPED_COUNT] = escaped
	rb[B.RB_WHOLE] = 1 if whole else 0
	rb[B.RB_NONCE] = nonce
	for k in range(LiquidSubstepDriver.WORDS):
		rb[B.RB_DRIVER + k] = driver[k]
	if whole:
		s.spigot_amount = 0
		s.spigot_energy = 0
