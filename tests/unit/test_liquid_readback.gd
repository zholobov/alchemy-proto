class_name TestLiquidReadback
extends RefCounted
## Unit tests for the GPU solver's readback, the parts that need no device
## (liquids design 2026-11-02, sections 3 step 1, 6.4, 7.2 and 10.3; exact
## P3, S1, S4, T8; rulings R9, R29, R31, R88 and R108; plan Task 21a):
## the layout of the one buffer the readback is read from
## (LiquidReadbackLayout) and its unpacking; the states laid by hand for
## the merge's laws (LiquidReadbackStates), with what the twin's merge
## makes of each derived by hand; the device's road through the readback
## written out in GDScript (LiquidReadbackPack), pass by pass as the
## stages are, held to the twin's merge on those states and on two of the
## parity's, with the invocations of every pass run forwards and
## backwards; and the rule by which the solver hands a held readback back
## (LiquidReadbackHold). The device itself is held to the twin in
## tests/integration/liquids/test_liquid_parity_readback.gd, windowed.
## Every expected value is an integer or a string compared by equality
## and derived by hand in its test's comment (exact T1).

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")
const B := preload("res://src/liquids/liquid_readback_layout.gd")

const I32_MAX := 2_147_483_647
const I32_MIN := -2_147_483_648
const SLOTS := LiquidConstants.MERGE_SLOTS
## The driver's eight words the packed fixtures carry: asleep, not woken,
## no fault, no mark, 5 substeps run and 7 skipped.
const DRIVER: Array[int] = [1, 0, 0, 0, 5, 0, 7, 0]


static func run_tests() -> Array:
	return [
		_test_layout_places(),
		_test_unpack_reads_every_field(),
		_test_states_twin_values(),
		_test_pack_is_the_twins_merge(),
		_test_pack_not_whole_keeps_the_sums(),
		_test_hold_rule(),
		_test_hold_hands_back_and_takes(),
		_test_hold_marks_by_event(),
		_test_hold_holds_nothing_behind_a_failed_read(),
		_test_seal_enters_no_readback(),
		_test_compare_readbacks_first_difference(),
	]


static func _case(case_name: String) -> LiquidState:
	## The state of the named case of LiquidReadbackStates; null when there
	## is none.
	for row in LiquidReadbackStates.cases():
		if row["name"] == case_name:
			var s: LiquidState = row["state"]
			return s
	return null


static func _twin_readback(s: LiquidState) -> BridgeReadback:
	## The twin's readback of s as its solver builds one: LiqMerge.run,
	## then the sums it copied cleared (LiquidState.clear_escaped).
	var r := LiqMerge.run(s)
	s.clear_escaped()
	return r


static func _packed(s: LiquidState, spawns_taken: int, backwards: bool) -> PackedByteArray:
	## The bytes of the readback buffer after the device's road over s
	## (LiquidReadbackPack.run with every slot covered), as a read hands
	## them.
	return LiquidReadbackPack.run(s, PackedInt32Array(DRIVER), spawns_taken, s.capacity, backwards).to_byte_array()


static func _test_layout_places() -> Dictionary:
	## The buffer's places (LiquidReadbackLayout), for a 3x2 grid: 6 cells,
	## 6 * MERGE_SLOTS = 24 slots, lists of 6 entries. The header is 32
	## words. The slot columns follow, 24 words a region: the substance at
	## 32, the kind at 56, the count at 80, then the two-word columns, the
	## amount at 32 + 3 * 24 = 104, the energy at 32 + 5 * 24 = 152, the
	## four solute columns at 200, 248, 296 and 344: 15 regions, to 32 +
	## 15 * 24 = 392. The velocity field: vel_x at 392, vel_y 6 on, 398.
	## The escaped list, regions of 6 entries from 392 + 12 = 404: the cell
	## at 404, the substance at 410, the amount (two words an entry) at
	## 416 and the energy at 404 + 4 * 6 = 428: 6 regions, to 440. The
	## overflow list, 6 entries of 11 words: 440 to 506, which is what a
	## read takes (read_words). The rows' scratch, a word a row, from 506:
	## the buffer is 508 words. At the sandbox's 96 by 72: 6912 cells,
	## 27_648 slots: 32 + 15 * 27_648 + 2 * 6912 + 6 * 6912 + 11 * 6912 =
	## 32 + 414_720 + 13_824 + 41_472 + 76_032 = 546_080 words read,
	## 2_184_320 bytes, and 72 more words of scratch. The header's ten
	## named words are distinct and under RB_DRIVER, 16, the word of the
	## seal among them (RB_NONCE, 9: ruling R140 of 2026-11-12; the read's
	## size is as it was), and the driver's eight end inside the header.
	## Break: let a two-word column take one region (the energy's high
	## words land in the next column), or read the rows' scratch with the
	## rest.
	var cells := 6
	var got: Array[int] = [B.slots_of(cells), B.list_room(cells), B.slot_base(cells, B.RB_SLOT_SUBSTANCE), B.slot_base(cells, B.RB_SLOT_KIND),
		B.slot_base(cells, B.RB_SLOT_COUNT), B.slot_base(cells, B.RB_SLOT_AMOUNT), B.slot_base(cells, B.RB_SLOT_ENERGY),
		B.slot_base(cells, B.RB_SLOT_SOLUTE_A), B.slot_base(cells, B.RB_SLOT_SOLUTE_AMT_A), B.slot_base(cells, B.RB_SLOT_SOLUTE_B),
		B.slot_base(cells, B.RB_SLOT_SOLUTE_AMT_B), B.vel_base(cells), B.escaped_base(cells, B.RB_ESCAPED_CELL),
		B.escaped_base(cells, B.RB_ESCAPED_SUBSTANCE), B.escaped_base(cells, B.RB_ESCAPED_AMOUNT), B.escaped_base(cells, B.RB_ESCAPED_ENERGY),
		B.overflow_base(cells), B.read_words(cells), B.row_base(cells), B.buffer_words(3, 2), B.read_words(96 * 72), B.buffer_words(96, 72)]
	var expected: Array[int] = [24, 6, 32, 56, 80, 104, 152, 200, 248, 296, 344, 392, 404, 410, 416, 428, 440, 506, 506, 508, 546_080, 546_152]
	var head: Array[int] = [B.RB_LIVE, B.RB_CHANGED, B.RB_SPIGOT_SUBSTANCE, B.RB_SPIGOT_AMOUNT, B.RB_SPIGOT_ENERGY, B.RB_SPAWNS_TAKEN,
		B.RB_OVERFLOW_COUNT, B.RB_ESCAPED_COUNT, B.RB_WHOLE, B.RB_NONCE]
	var distinct := {}
	for word in head:
		distinct[word] = true
	var last: int = head.max()
	var ok := (got == expected and distinct.size() == 10 and last < B.RB_DRIVER and B.RB_DRIVER + LiquidSubstepDriver.WORDS <= B.RB_HEADER_WORDS
		and B.RB_HEADER_WORDS == 32 and B.RB_SLOT_REGIONS == 15 and B.RB_ESCAPED_REGIONS == 6 and B.RB_OVERFLOW_WORDS == 11
		and B.RB_NONE == I32_MAX and B.read_words(96 * 72) * B.WORD_BYTES == 2_184_320)
	var msg := "expected [slots, list room, the nine slot columns, vel_x, the escaped list's four columns, the overflow list, the words read, the rows' scratch, the buffer's words of a 3x2 grid; the words read and the buffer's words at 96x72] = %s, ten distinct header words under the driver's 16 and the driver's eight inside the header's 32; got %s, header words %s" % [
		str(expected), str(got), str(head)]
	return H.result("readback_layout_places", ok, msg)


static func _put(words: PackedInt32Array, at: int, values: Array[int]) -> void:
	## Lays the values into the words from `at` on.
	for k in range(values.size()):
		words[at + k] = values[k]


static func _test_unpack_reads_every_field() -> Dictionary:
	## unpack on words laid by hand for a 2x1 grid (2 cells, 8 slots, lists
	## of 2 entries, a pool of 32 slots). The header: live 7, changed 1,
	## the spigot's substance 4 and sums 300 and 400, 3 spawn entries
	## taken, 2 overflow entries, 2 escaped entries, whole, and the
	## driver's words 1, 0, 0, 0, 5, 0, 7, 0 from word 16. Slot 1 (cell 0's
	## second) and slot 4 (cell 1's first) are laid, each column its own
	## values; the two-word columns hold the low word first: an amount of
	## (-5, -1) is -5, an energy of (2, 3) is 3 * 2^32 + 2 =
	## 12_884_901_890, and a low word of -1 under a high word of 0 is 2^32
	## - 1 = 4_294_967_295 (the low word is read unsigned). vel_x is (11,
	## -12) and vel_y (-13, 14). The escaped list: (cell 0, substance 5,
	## amount 100, energy 7) and (cell 1, substance 8, amount -7, energy 2^32
	## + 9). The overflow list as the device left it, out of order: first a
	## fifth key (key 32 + 13: at or above the pool's 32 slots), of cell 1,
	## substance 6, kind 2, amount 60, energy (1, 0); then a logged
	## particle (key 3), of cell 0, substance 4, kind 0, amount 40, energy
	## (4, 0), solutes (9, 91, 5, 52). unpack orders them by key: the
	## particle first, with its four solute words, then the fifth key,
	## without. is_whole reads the header's word and driver_words the
	## eight. Break: read a two-word column high word first, leave the
	## overflow list in the device's order, or give a fifth key solute
	## words.
	var cells := 2
	var words := PackedInt32Array()
	words.resize(B.buffer_words(2, 1))
	_put(words, B.RB_LIVE, [7, 1, 4, 300, 400, 3, 2, 2, 1])
	_put(words, B.RB_DRIVER, DRIVER)
	for slot: int in [1, 4]:
		words[B.slot_base(cells, B.RB_SLOT_SUBSTANCE) + slot] = 4 + slot
		words[B.slot_base(cells, B.RB_SLOT_KIND) + slot] = slot % 3
		words[B.slot_base(cells, B.RB_SLOT_COUNT) + slot] = 10 + slot
	_put(words, B.slot_base(cells, B.RB_SLOT_AMOUNT) + 2, [-5, -1])
	_put(words, B.slot_base(cells, B.RB_SLOT_AMOUNT) + 8, [77, 0])
	_put(words, B.slot_base(cells, B.RB_SLOT_ENERGY) + 2, [2, 3])
	_put(words, B.slot_base(cells, B.RB_SLOT_ENERGY) + 8, [-1, 0])
	_put(words, B.slot_base(cells, B.RB_SLOT_SOLUTE_A) + 2, [5, 0])
	_put(words, B.slot_base(cells, B.RB_SLOT_SOLUTE_AMT_A) + 2, [50, 0])
	_put(words, B.slot_base(cells, B.RB_SLOT_SOLUTE_B) + 2, [7, 0])
	_put(words, B.slot_base(cells, B.RB_SLOT_SOLUTE_AMT_B) + 2, [70, 0])
	_put(words, B.vel_base(cells), [11, -12, -13, 14])
	_put(words, B.escaped_base(cells, B.RB_ESCAPED_CELL), [0, 1])
	_put(words, B.escaped_base(cells, B.RB_ESCAPED_SUBSTANCE), [5, 8])
	_put(words, B.escaped_base(cells, B.RB_ESCAPED_AMOUNT), [100, 0, -7, -1])
	_put(words, B.escaped_base(cells, B.RB_ESCAPED_ENERGY), [7, 0, 9, 1])
	_put(words, B.overflow_base(cells), [32 + 13, 1, 6, 2, 60, 1, 0, 0, 0, 0, 0])
	_put(words, B.overflow_base(cells) + B.RB_OVERFLOW_WORDS, [3, 0, 4, 0, 40, 4, 0, 9, 91, 5, 52])
	var bytes := words.to_byte_array().slice(0, B.read_words(cells) * B.WORD_BYTES)
	var r := B.unpack(bytes, 2, 1, 32)
	var scalars: Array[int] = [r.width, r.height, r.live, 1 if r.changed else 0, r.spigot_substance, r.spigot_amount, r.spigot_energy, r.spawns_taken]
	var slots_ok := (r.slot_substance == PackedInt32Array([0, 5, 0, 0, 8, 0, 0, 0]) and r.slot_kind == PackedInt32Array([0, 1, 0, 0, 1, 0, 0, 0])
		and r.slot_count == PackedInt32Array([0, 11, 0, 0, 14, 0, 0, 0])
		and r.slot_amount == PackedInt64Array([0, -5, 0, 0, 77, 0, 0, 0])
		and r.slot_energy == PackedInt64Array([0, 12_884_901_890, 0, 0, 4_294_967_295, 0, 0, 0])
		and r.slot_solute_a == PackedInt64Array([0, 5, 0, 0, 0, 0, 0, 0]) and r.slot_solute_amt_a == PackedInt64Array([0, 50, 0, 0, 0, 0, 0, 0])
		and r.slot_solute_b == PackedInt64Array([0, 7, 0, 0, 0, 0, 0, 0]) and r.slot_solute_amt_b == PackedInt64Array([0, 70, 0, 0, 0, 0, 0, 0]))
	var lists_ok := (r.vel_x == PackedInt32Array([11, -12]) and r.vel_y == PackedInt32Array([-13, 14])
		and r.escaped_cell == PackedInt32Array([0, 1]) and r.escaped_substance == PackedInt32Array([5, 8])
		and r.escaped_amount == PackedInt64Array([100, -7]) and r.escaped_energy == PackedInt64Array([7, 4_294_967_305]))
	var expected_overflow: Array[Dictionary] = [
		{"cell": 0, "substance": 4, "kind": 0, "amount": 40, "energy": 4, "solute_a": 9, "solute_amt_a": 91, "solute_b": 5, "solute_amt_b": 52},
		{"cell": 1, "substance": 6, "kind": 2, "amount": 60, "energy": 1}]
	var ok := (scalars == [2, 1, 7, 1, 4, 300, 400, 3] and slots_ok and lists_ok and r.overflow == expected_overflow and B.is_whole(bytes)
		and B.driver_words(bytes) == PackedInt32Array(DRIVER) and bytes.size() == B.read_words(cells) * 4)
	var msg := "expected [width, height, live, changed, the spigot's substance and sums, the spawns taken] = [2, 1, 7, 1, 4, 300, 400, 3], the slot columns, the velocity field and the escaped list as laid, the overflow list %s, the buffer whole and the driver's words %s; got %s, slots %s, lists %s (vel %s %s, escaped %s %s %s %s), overflow %s, whole %s, driver %s" % [
		str(expected_overflow), str(DRIVER), str(scalars), str(slots_ok), str(lists_ok), str(r.vel_x), str(r.vel_y), str(r.escaped_cell),
		str(r.escaped_substance), str(r.escaped_amount), str(r.escaped_energy), str(r.overflow), str(B.is_whole(bytes)), str(B.driver_words(bytes))]
	return H.result("readback_unpack_reads_every_field", ok, msg)


static func _slot(r: BridgeReadback, slot: int) -> Array[int]:
	## A slot's words: [substance, kind, count, amount, energy, solute a,
	## its amount, solute b, its amount].
	return [r.slot_substance[slot], r.slot_kind[slot], r.slot_count[slot], r.slot_amount[slot], r.slot_energy[slot], r.slot_solute_a[slot],
		r.slot_solute_amt_a[slot], r.slot_solute_b[slot], r.slot_solute_amt_b[slot]]


static func _logged(cell: int, sub: int, amount: int, energy: int, solutes: Array[int]) -> Dictionary:
	## A logged particle's overflow entry, a liquid's.
	return {"cell": cell, "substance": sub, "kind": 0, "amount": amount, "energy": energy,
		"solute_a": solutes[0], "solute_amt_a": solutes[1], "solute_b": solutes[2], "solute_amt_b": solutes[3]}


static func _test_states_twin_values() -> Dictionary:
	## What the twin's merge makes of the states laid for it
	## (LiquidReadbackStates), by hand; the ids are the fixture's (sand 2,
	## ash 3, water 4, steam 5, iron 6, gravel 7, mercury 8) and the kinds
	## liquid 0, gas 1, sediment 2. A slot reads [substance, kind, count,
	## amount, energy, solute a, its amount, solute b, its amount], cell
	## c's slots standing at 4 * c.
	## keys_past_the_slots. Cell 4's six keys in substance order then kind
	## order: (2, 2) 30 of energy 3; (3, 2) 60 of 6; (4, 0) twice, 40 + 41
	## = 81 of 4 + 7 = 11; (4, 1) 20 of 2: the four slots, at 16 to 19.
	## Then (5, 1) 50 of 5 and (8, 0) 10 of 1: the overflow list. Cell 7's
	## liquids 2 to 5 take its slots and iron, 106 of 206, is logged after
	## cell 4's two. Cell 8's water stands as liquid, gas, sediment, 1, 2
	## and 3, and its fourth slot is empty. 19 particles.
	## escaped_in_many_cells. The seven entries, cell ascending then
	## substance ascending: (0, 5) 100 of 7; (0, 8) 0 of 3 * 2^32 =
	## 12_884_901_888; (3, 0) 5 of 0; (4, 5) 2^31 - 1 of (2^31 - 1) * 2^32
	## + 2^32 - 1 = 2^63 - 1; (5, 2) -7 of 0; (8, 1) 0 of 9; (8, 8) 1 of 1.
	## The flag is 0 and changed[1] is 1: changed.
	## spigot_sums_and_flag. The spigot's substance 8 and sums 123_456 and
	## 789; the flag is 1 and changed[0] is 0: not changed; one slot of
	## two mercury particles, 131_072 of 267_328.
	## two_solute_ids. Water as liquid in cell 4, the six live particles:
	## 10 + 11 + 12 + 13 + 14 + 15 = 75 of energy 6. The first id is 7
	## (particle 2's second slot), its sum 70 + 71 + 72 = 213; the second
	## is 5, its sum 50 + 51 + 52 + 53 + 54 = 260. The slot ranks them by
	## id: (5, 260, 7, 213); the scratch keeps the order they were claimed
	## in, 7 then 5. Mercury: 41 of 4, the ids 3 (30) and 6 (60 + 61 =
	## 121). Water as gas in cell 0: 61 of 6, the one id 2 with 9 + 1 + 2
	## = 12. Nothing is logged.
	## three_solute_ids. Cell 4: particles 0, 2, 3, 5 and 7 are scattered,
	## 100 + 102 + 103 + 105 + 107 = 517 of 10 + 12 + 13 + 15 + 17 = 67,
	## the id 5 with 50 + 51 = 101 and 7 with 71 + 72 + 73 + 74 = 290;
	## particles 1, 4 and 6 are logged. Cell 2: particles 8 and 10, 402 of
	## 42, 3 with 30 + 31 = 61 and 6 with 60 + 61 = 121; particle 9 is
	## logged. Cell 6: particle 11 alone, 300 of 30, 5 with 53 and no
	## second id; 12 and 13 are logged. Cell 8's mercury, 408 of 48, is the
	## fifth key, after the six particles.
	## sums_past_a_word. Cell 4: 5 * 400_000_000 = 2_000_000_000 of 5 *
	## (2^31 - 1) = 10_737_418_235. Cell 7's fifth key: 21 of 3 * (2^31 -
	## 1) = 6_442_450_941.
	## lists_at_their_room. Cell 0's eight liquids: ids 1 to 4 take the
	## slots (the fourth, water, 40 of 4) and ids 5 to 8 are the four
	## overflow entries, 10 * id of energy id each; the four escaped
	## entries stand at (0, 2), (1, 4), (3, 1) and (3, 8) with 10, 20, 30
	## and 40.
	## logged_at_the_room. Cell 1's water: particles 0 and 1 are
	## scattered, 50 + 51 = 101 of 5 + 6 = 11, the ids 5 (55) and 7 (77),
	## in the cell's first slot, 4; particles 2 to 5 are the four entries
	## of the overflow list.
	## velocity_at_a_words_ends. vel_x by row: (2^32 - 2) / 2 = 2^31 - 1,
	## -1 / 2 = 0, -2^32 / 2 = -2^31; -1 / 2 = 0, -7 / 2 = -3, 4 / 2 = 2;
	## 3 / 2 = 1, -3 / 2 = -1, -11 / 2 = -5. vel_y holds the same means
	## down each column: cell (x, y) has column x's y-th mean.
	## claims_at_their_edges (Task 21a's fix round 1). Cell 4's water: the
	## first id is 5 with 50; particle 1 carries 7 in both slots, one id
	## other than the first, so it makes the second claim and both of its
	## amounts are that sum's, 70 + 71 = 141: 100 + 101 = 201 of 21, (5, 50,
	## 7, 141). Cell 2's mercury: the dead particle's 7 claims nothing, so
	## the second id is particle 4's 9 with 90, and nothing is logged: 200
	## + 202 = 402 of 20 + 22 = 42, (5, 50, 9, 90). Cell 6's steam as gas:
	## the id of the empty first slot is 0 and its amount word, 9, is added
	## to no sum; the first id is the second slot's 5 with 50: 300 of 30,
	## (5, 50, 0, 0). Six particles, none logged.
	## signs_below_zero. Cell 7's water: -900 + 5 - 3 = -898 of 10 + 11 +
	## 12 = 33; the first id is -5 (particle 0) with -40 + 12 = -28, the
	## second -7 (particle 1) with -30 + 4 = -26, and the 99 of particle
	## 2's empty slot is added nowhere; ranked by id, -7 before -5: (-7,
	## -26, -5, -28). Its mercury: the first id is 2^31 - 1 with -1 + (2^31
	## - 1 - 3) = 2^31 - 5, the second -2^31 with -2 + (-2^31 + 5) = -2^31 +
	## 3; ranked: (-2^31, -2^31 + 3, 2^31 - 1, 2^31 - 5), 41 of 5. Cell 2's
	## steam: the ids 3 and 8 with sums of 0, the amounts 55 and 66 of the
	## empty slots added nowhere: 93 of 15, (3, 0, 8, 0).
	## Break: walk a cell's keys in kind order first, log a fifth key
	## before the scattered particles, key the two sums by id and not by
	## the order met, drop the carry of an energy sum, or halve a negative
	## sum toward the floor.
	var keys := _twin_readback(_case("keys_past_the_slots"))
	var escaped := _twin_readback(_case("escaped_in_many_cells"))
	var spigot := _twin_readback(_case("spigot_sums_and_flag"))
	var two_state := _case("two_solute_ids")
	var two := _twin_readback(two_state)
	var three := _twin_readback(_case("three_solute_ids"))
	var sums := _twin_readback(_case("sums_past_a_word"))
	var velocity := _twin_readback(_case("velocity_at_a_words_ends"))
	var wrong := PackedStringArray()
	var keys_slots: Array[Array] = []
	for slot: int in [0, 1, 2, 3, 16, 17, 18, 19, 28, 29, 30, 31, 32, 33, 34, 35]:
		keys_slots.append(_slot(keys, slot))
	var keys_expected: Array[Array] = [
		[1, 0, 1, 301, 401, 0, 0, 0, 0], [2, 0, 1, 302, 402, 0, 0, 0, 0], [7, 0, 1, 307, 407, 0, 0, 0, 0], [8, 0, 1, 308, 408, 0, 0, 0, 0],
		[2, 2, 1, 30, 3, 0, 0, 0, 0], [3, 2, 1, 60, 6, 0, 0, 0, 0], [4, 0, 2, 81, 11, 0, 0, 0, 0], [4, 1, 1, 20, 2, 0, 0, 0, 0],
		[2, 0, 1, 102, 202, 0, 0, 0, 0], [3, 0, 1, 103, 203, 0, 0, 0, 0], [4, 0, 1, 104, 204, 0, 0, 0, 0], [5, 0, 1, 105, 205, 0, 0, 0, 0],
		[4, 0, 1, 1, 10, 0, 0, 0, 0], [4, 1, 1, 2, 20, 0, 0, 0, 0], [4, 2, 1, 3, 30, 0, 0, 0, 0], [0, 0, 0, 0, 0, 0, 0, 0, 0]]
	var keys_overflow: Array[Dictionary] = [{"cell": 4, "substance": 5, "kind": 1, "amount": 50, "energy": 5},
		{"cell": 4, "substance": 8, "kind": 0, "amount": 10, "energy": 1}, {"cell": 7, "substance": 6, "kind": 0, "amount": 106, "energy": 206}]
	if keys_slots != keys_expected or keys.overflow != keys_overflow or keys.live != 19:
		wrong.append("keys_past_the_slots: slots %s, overflow %s, live %d" % [str(keys_slots), str(keys.overflow), keys.live])
	if (escaped.escaped_cell != PackedInt32Array([0, 0, 3, 4, 5, 8, 8]) or escaped.escaped_substance != PackedInt32Array([5, 8, 0, 5, 2, 1, 8])
			or escaped.escaped_amount != PackedInt64Array([100, 0, 5, I32_MAX, -7, 0, 1])
			or escaped.escaped_energy != PackedInt64Array([7, 12_884_901_888, 0, 9_223_372_036_854_775_807, 0, 9, 1]) or not escaped.changed):
		wrong.append("escaped_in_many_cells: %s %s %s %s, changed %s" % [str(escaped.escaped_cell), str(escaped.escaped_substance),
			str(escaped.escaped_amount), str(escaped.escaped_energy), str(escaped.changed)])
	if (spigot.spigot_substance != 8 or spigot.spigot_amount != 123_456 or spigot.spigot_energy != 789 or spigot.changed or spigot.live != 2
			or _slot(spigot, 16) != [8, 0, 2, 131_072, 267_328, 0, 0, 0, 0]):
		wrong.append("spigot_sums_and_flag: [%d, %d, %d], changed %s, live %d, slot %s" % [spigot.spigot_substance, spigot.spigot_amount,
			spigot.spigot_energy, str(spigot.changed), spigot.live, str(_slot(spigot, 16))])
	var water := two_state.merge_index(4, H.WATER, 0)
	var claimed: Array[int] = [two_state.merge_solute_a[water], two_state.merge_solute_amt_a[water], two_state.merge_solute_b[water],
		two_state.merge_solute_amt_b[water]]
	if (_slot(two, 16) != [4, 0, 6, 75, 6, 5, 260, 7, 213] or _slot(two, 17) != [8, 0, 2, 41, 4, 3, 30, 6, 121]
			or _slot(two, 0) != [4, 1, 2, 61, 6, 2, 12, 0, 0] or not two.overflow.is_empty() or claimed != [7, 213, 5, 260] or two.live != 11):
		wrong.append("two_solute_ids: slots %s %s %s, overflow %s, the scratch %s" % [str(_slot(two, 16)), str(_slot(two, 17)), str(_slot(two, 0)),
			str(two.overflow), str(claimed)])
	var three_overflow: Array[Dictionary] = [_logged(4, 4, 101, 11, [7, 70, 9, 90]), _logged(4, 4, 104, 14, [9, 91, 0, 0]),
		_logged(4, 4, 106, 16, [9, 92, 5, 52]), _logged(2, 8, 201, 21, [8, 80, 0, 0]), _logged(6, 4, 301, 31, [7, 75, 9, 93]),
		_logged(6, 4, 302, 32, [9, 94, 7, 76]), {"cell": 8, "substance": 8, "kind": 0, "amount": 408, "energy": 48}]
	if (_slot(three, 16) != [4, 0, 5, 517, 67, 5, 101, 7, 290] or _slot(three, 8) != [8, 0, 2, 402, 42, 3, 61, 6, 121]
			or _slot(three, 24) != [4, 0, 1, 300, 30, 5, 53, 0, 0] or _slot(three, 35) != [5, 0, 1, 405, 45, 0, 0, 0, 0]
			or three.overflow != three_overflow):
		wrong.append("three_solute_ids: slots %s %s %s %s, overflow %s" % [str(_slot(three, 16)), str(_slot(three, 8)), str(_slot(three, 24)),
			str(_slot(three, 35)), str(three.overflow)])
	if (_slot(sums, 16) != [4, 0, 5, 2_000_000_000, 10_737_418_235, 0, 0, 0, 0]
			or sums.overflow != [{"cell": 7, "substance": 8, "kind": 0, "amount": 21, "energy": 6_442_450_941}]):
		wrong.append("sums_past_a_word: slot %s, overflow %s" % [str(_slot(sums, 16)), str(sums.overflow)])
	if (velocity.vel_x != PackedInt32Array([I32_MAX, 0, I32_MIN, 0, -3, 2, 1, -1, -5])
			or velocity.vel_y != PackedInt32Array([I32_MAX, 0, 1, 0, -3, -1, I32_MIN, 2, -5])):
		wrong.append("velocity_at_a_words_ends: vel_x %s, vel_y %s" % [str(velocity.vel_x), str(velocity.vel_y)])
	var full := _twin_readback(_case("lists_at_their_room"))
	var full_overflow: Array[Dictionary] = []
	for sub in range(5, 9):
		full_overflow.append({"cell": 0, "substance": sub, "kind": 0, "amount": 10 * sub, "energy": sub})
	if (full.overflow != full_overflow or full.escaped_cell != PackedInt32Array([0, 1, 3, 3]) or full.escaped_substance != PackedInt32Array([2, 4, 1, 8])
			or full.escaped_amount != PackedInt64Array([10, 20, 30, 40]) or _slot(full, 3) != [4, 0, 1, 40, 4, 0, 0, 0, 0]):
		wrong.append("lists_at_their_room: overflow %s, escaped %s %s %s, slot %s" % [str(full.overflow), str(full.escaped_cell),
			str(full.escaped_substance), str(full.escaped_amount), str(_slot(full, 3))])
	var logged := _twin_readback(_case("logged_at_the_room"))
	var logged_overflow: Array[Dictionary] = [_logged(1, 4, 52, 7, [9, 91, 0, 0]), _logged(1, 4, 53, 8, [9, 92, 5, 56]),
		_logged(1, 4, 54, 9, [8, 81, 0, 0]), _logged(1, 4, 55, 10, [6, 61, 7, 78])]
	if logged.overflow != logged_overflow or _slot(logged, 4) != [4, 0, 2, 101, 11, 5, 55, 7, 77]:
		wrong.append("logged_at_the_room: overflow %s, slot %s" % [str(logged.overflow), str(_slot(logged, 4))])
	var edges_state := _case("claims_at_their_edges")
	var edges := _twin_readback(edges_state)
	var edge_water := edges_state.merge_index(4, H.WATER, 0)
	var edge_claimed: Array[int] = [edges_state.merge_solute_a[edge_water], edges_state.merge_solute_amt_a[edge_water],
		edges_state.merge_solute_b[edge_water], edges_state.merge_solute_amt_b[edge_water]]
	if (_slot(edges, 16) != [4, 0, 2, 201, 21, 5, 50, 7, 141] or _slot(edges, 8) != [8, 0, 2, 402, 42, 5, 50, 9, 90]
			or _slot(edges, 24) != [5, 1, 1, 300, 30, 5, 50, 0, 0] or not edges.overflow.is_empty() or edges.live != 6
			or edge_claimed != [5, 50, 7, 141]):
		wrong.append("claims_at_their_edges: slots %s %s %s, overflow %s, live %d, the scratch %s" % [str(_slot(edges, 16)), str(_slot(edges, 8)),
			str(_slot(edges, 24)), str(edges.overflow), edges.live, str(edge_claimed)])
	var signs := _twin_readback(_case("signs_below_zero"))
	if (_slot(signs, 28) != [4, 0, 3, -898, 33, -7, -26, -5, -28] or _slot(signs, 29) != [8, 0, 2, 41, 5, I32_MIN, I32_MIN + 3, I32_MAX, I32_MAX - 4]
			or _slot(signs, 8) != [5, 1, 3, 93, 15, 3, 0, 8, 0] or not signs.overflow.is_empty()):
		wrong.append("signs_below_zero: slots %s %s %s, overflow %s" % [str(_slot(signs, 28)), str(_slot(signs, 29)), str(_slot(signs, 8)),
			str(signs.overflow)])
	var ok := wrong.is_empty() and LiquidReadbackStates.cases().size() == 14
	var msg := "expected the twin's merge of the eleven states derived by hand (the slots and the overflow of the keys past the slots, the escaped list of seven entries and its changed flag, the spigot's sums, the two solute ids' sums ranked in the slot and as claimed in the scratch, the six logged particles and the fifth key after them, the sums past a word, the velocity field's means by orientation, the two lists of four entries each that fill their room, the four logged particles that fill it, the three keys at the edges of the solute claims, the sums and ids below zero) and fourteen cases in the fixture; got %d cases, wrong %s" % [
		LiquidReadbackStates.cases().size(), str(wrong)]
	return H.result("readback_states_twin_values", ok, msg)


static func _test_pack_is_the_twins_merge() -> Dictionary:
	## The order-free form of the readback, as LiquidReadbackPack writes it
	## out pass by pass (the clear, the two claims by a minimum over the
	## particle index, the scatter, the compaction, the velocity field, the
	## rows' counts and the escaped list with the header), is the twin's:
	## on every state the buffer holds whole, unpack(the buffer) equals
	## LiqMerge.run in every field, and the state the form leaves equals
	## the twin's after LiquidState.clear_escaped, array for array, the
	## merge's scratch included. What this holds is the form and not the
	## stages (Task 21a's fix round 1, the review's M6): the fixture is a
	## second transcription by hand of what the GLSL does, without the
	## GLSL's holds of an index, and nothing but the windowed parity ties a
	## stage's text to it; a change of a stage that is not repeated in the
	## fixture leaves this test as it was. The states: the twelve whole
	## cases of LiquidReadbackStates, the parity's crowded state, and its
	## gas pocket after two substeps of the twin (bubbles have left through
	## the surface: escaped sums the substeps made, and faces stage 12
	## left). Each is run twice, the invocations of every pass in index
	## order and from the last to the first: the result is the same (exact
	## S1), which is what lets a dispatch stand for the twin's loop. The
	## count of spawn entries taken and the driver's words ride through as
	## given, 3 and DRIVER. And the crowded cell's alive particles are all
	## accounted for: 4_096 less the 81 dead ones (n % 50 == 49, from 49 to
	## 4_049) is 4_015, the scratch's counts and the logged particles
	## together. Break: judge a particle on the claims of the particles
	## before it in the pass's own order, take the first id from the
	## lowest-index particle of the key whether it carries one or not, or
	## let the second claim go to a particle that brings two new ids.
	var states: Array[Dictionary] = []
	for row in LiquidReadbackStates.cases():
		var case_name: String = row["name"]
		if not LiquidReadbackStates.NOT_WHOLE.has(case_name):
			states.append(row)
	states.append({"name": "crowded", "state": LiquidParityScenes.crowded_state()})
	var pocket := LiquidParity.twin_over(LiquidParityScenes.gas_pocket_state(), L.props(), LiquidParityScenes.HAND_SEED, 0)
	pocket.run_substeps(0, 2)
	states.append({"name": "gas_pocket after two substeps", "state": pocket.state})
	var wrong := PackedStringArray()
	var compared := 0
	var escaped_seen := 0
	var crowd_counted := -1
	for row in states:
		var state_name: String = row["name"]
		var s: LiquidState = row["state"]
		var twin_state := LiquidParity.copy_of(s)
		var expected := _twin_readback(twin_state)
		expected.spawns_taken = 3
		escaped_seen += expected.escaped_cell.size()
		for backwards: bool in [false, true]:
			var device_state := LiquidParity.copy_of(s)
			var bytes := _packed(device_state, 3, backwards)
			if not B.is_whole(bytes):
				wrong.append("%s%s: the buffer is not whole" % [state_name, ", backwards" if backwards else ""])
				continue
			var got := B.unpack(bytes, s.width, s.height, s.capacity)
			var difference := LiquidParity.compare_readbacks(expected, got)
			var left := LiquidParity.compare(twin_state, device_state)
			compared += 1
			if difference != "equal" or left != "equal" or B.driver_words(bytes) != PackedInt32Array(DRIVER):
				wrong.append("%s%s: the readback %s, the state %s" % [state_name, ", backwards" if backwards else "", difference, left])
			if state_name == "a_crowded_cell" and not backwards:
				crowd_counted = L.sum_of(device_state.merge_count)
				for entry in got.overflow:
					if entry.has("solute_a"):
						crowd_counted += 1
	var ok := wrong.is_empty() and compared == 28 and escaped_seen > 11 and crowd_counted == 4015
	var msg := "expected the order-free form of the readback (LiquidReadbackPack: the form, not the stages) to equal the twin's merge and to leave the twin's state on 14 states, each run forwards and backwards (28 comparisons), escaped entries beyond the hand states' eleven among them and the crowded cell's 4015 alive particles all counted or logged; got %d comparisons, %d escaped entries, %d counted, wrong %s" % [
		compared, escaped_seen, crowd_counted, str(wrong)]
	return H.result("readback_pack_is_the_twins_merge", ok, msg)


static func _test_pack_not_whole_keeps_the_sums() -> Dictionary:
	## A readback the buffer does not hold whole clears nothing, so that
	## the solver can read the state back and run the twin's merge over
	## it. escaped_past_the_room, 2x2 with lists of four entries: five
	## escaped entries, counted by row as 3 (cell 0's two and cell 1's
	## one) and 2: the header says 5 escaped entries and not whole, the
	## escaped sums and the spigot sums (77 and 88) stand as they were.
	## overflow_past_the_room: nine keys in cell 0, five past the slots:
	## the header counts 5 overflow entries, of which the list holds four,
	## and not whole; its one escaped entry stands. And a state the buffer
	## would hold, the two solute ids', is not whole when the particle
	## dispatches cover fewer slots than the device holds (10 of its 11),
	## and whole when they cover more (16: a cover above the count costs
	## nothing, the passes being bound by the device's own count).
	## In all three the merge's scratch is the twin's all the same: the
	## scatter and the compaction ran. Break: clear the sums before the
	## lists are known to fit, or call the buffer whole when the last
	## entries were dropped.
	var wrong := PackedStringArray()
	var got: Array[int] = []
	for case_name in LiquidReadbackStates.NOT_WHOLE:
		var s := _case(case_name)
		var twin_state := LiquidParity.copy_of(s)
		LiqMerge.run(twin_state)
		var device_state := LiquidParity.copy_of(s)
		var bytes := _packed(device_state, 0, false)
		got.append_array([1 if B.is_whole(bytes) else 0, B.word(bytes, B.RB_ESCAPED_COUNT), B.word(bytes, B.RB_OVERFLOW_COUNT)])
		var left := LiquidParity.compare(twin_state, device_state)
		if left != "equal":
			wrong.append("%s: the state is not the twin's after its merge with the sums kept: %s" % [case_name, left])
	var short := _case("two_solute_ids")
	var short_twin := LiquidParity.copy_of(short)
	LiqMerge.run(short_twin)
	var covered := LiquidReadbackPack.run(short, PackedInt32Array(DRIVER), 0, short.live - 1).to_byte_array()
	got.append_array([1 if B.is_whole(covered) else 0, short.live])
	var above := LiquidReadbackPack.run(_case("two_solute_ids"), PackedInt32Array(DRIVER), 0, short.live + 5).to_byte_array()
	got.append_array([1 if B.is_whole(above) else 0, B.word(above, B.RB_LIVE)])
	var ok := wrong.is_empty() and got == [0, 5, 0, 0, 1, 5, 0, 11, 1, 11] and short.escaped_amount == short_twin.escaped_amount
	var msg := "expected [whole, escaped entries, overflow entries] = [0, 5, 0] and [0, 1, 5] of the two states past their lists' room with their sums kept and their scratch the twin's, [whole, live] = [0, 11] of a state whose dispatches cover 10 slots and [1, 11] when they cover 16; got %s, wrong %s" % [
		str(got), str(wrong)]
	return H.result("readback_pack_not_whole_keeps_the_sums", ok, msg)


static func _driver(known: bool, asleep: bool, woken: bool, on: bool) -> LiquidSubstepDriver:
	## A substep driver's CPU side with the given verdict, wake and spigot.
	var drv := LiquidSubstepDriver.new()
	drv.asleep_known = known
	drv.asleep = asleep
	drv.woken = woken
	drv.spigot_on = on
	return drv


static func _test_hold_rule() -> Dictionary:
	## The rule by which a held readback is handed back
	## (LiquidReadbackHold; the twin's: `_held != null and
	## _ran_since_readback == 0 and _asleep and not _woken and not _edited
	## and not on`), read at its two moments. Before anything is touched
	## (holds): true in the one combination of a readback held, no call
	## recorded since it was built, the verdict known and asleep, not
	## woken, not edited, the spigot off; false when any one of the seven
	## is otherwise: no readback held, a call recorded, the verdict
	## unknown, awake, woken, edited, the spigot on. After the read
	## (holds_after_read, the driver holding the words just read): true
	## when a readback is held, the device's count of substeps run is the
	## count it had when the held one was built (40), the words say asleep
	## and not woken, nothing was edited and the spigot is off, whether a
	## call was recorded or not (that is how it got here); false when the
	## count moved on (41), or the words say awake or woken, or an edit
	## was applied, or the spigot is on, or none is held. Break: hand the
	## held readback back on a verdict the CPU has not read (a call was
	## recorded and its substeps may have run), ignore an edit (an energy
	## edit changes the merge and wakes nothing), or compare the count of
	## substeps with 0 instead of the mark.
	var held := BridgeReadback.new()
	# [held, dispatched, known, asleep, woken, edited, on]
	var rows: Array[Array] = [
		[true, false, true, true, false, false, false],
		[false, false, true, true, false, false, false],
		[true, true, true, true, false, false, false],
		[true, false, false, true, false, false, false],
		[true, false, true, false, false, false, false],
		[true, false, true, true, true, false, false],
		[true, false, true, true, false, true, false],
		[true, false, true, true, false, false, true],
	]
	var before: Array[bool] = []
	for row in rows:
		var flags: Array[bool] = []
		flags.assign(row)
		var hold := LiquidReadbackHold.new()
		hold.held = held if flags[0] else null
		hold.dispatched = flags[1]
		hold.edited = flags[5]
		before.append(hold.holds(_driver(flags[2], flags[3], flags[4], flags[6])))
	# [held, the count read is the mark, asleep, woken, edited, on]
	var after_rows: Array[Array] = [
		[true, true, true, false, false, false],
		[true, false, true, false, false, false],
		[true, true, false, false, false, false],
		[true, true, true, true, false, false],
		[true, true, true, false, true, false],
		[true, true, true, false, false, true],
		[false, true, true, false, false, false],
	]
	var after: Array[bool] = []
	for row in after_rows:
		var flags: Array[bool] = []
		flags.assign(row)
		var hold := LiquidReadbackHold.new()
		hold.held = held if flags[0] else null
		hold.run_mark = 40
		hold.dispatched = true
		hold.edited = flags[4]
		after.append(hold.holds_after_read(_driver(true, flags[2], flags[3], flags[5]), 40 if flags[1] else 41))
	var expected_before: Array[bool] = [true, false, false, false, false, false, false, false]
	var expected_after: Array[bool] = [true, false, false, false, false, false, false]
	var ok := before == expected_before and after == expected_after
	var msg := "expected holds %s over [the one combination that holds, then none held, a call recorded, the verdict unknown, awake, woken, edited, the spigot on] and holds_after_read %s over [the count at the mark, the count moved on, awake, woken, edited, the spigot on, none held]; got %s and %s" % [
		str(expected_before), str(expected_after), str(before), str(after)]
	return H.result("readback_hold_rule", ok, msg)


static func _test_hold_hands_back_and_takes() -> Dictionary:
	## What the hold does with a readback (rulings R31 and R108; the
	## twin's readback()). take(r, 40): r is held and counted (built 1),
	## the edit it covered is consumed, no call is recorded since, the
	## mark is the device's count of substeps run, 40, and the count of
	## spawn entries taken is r's, 3. again(9), the held readback handed
	## back: its flows emptied (the escaped list and the spigot sums: the
	## tick's flows are carried once), its merge, its velocity field and
	## the spigot's substance kept, its live count the one given, 9, and
	## its count of spawn entries the hold's, refreshed to 0 by an apply
	## that handed none; no readback is counted for it. drop (a load): none
	## is held, nothing is marked, and the count of readbacks built stays.
	## Break: hand the flows out again (the bridge would book them twice),
	## keep the held readback's live count (the bridge reads it for the
	## pool's room), or count a held return.
	var r := BridgeReadback.new()
	r.live = 5
	r.spawns_taken = 3
	r.slot_substance = PackedInt32Array([4, 0, 0, 0])
	r.vel_x = PackedInt32Array([7])
	r.escaped_cell = PackedInt32Array([0])
	r.escaped_substance = PackedInt32Array([5])
	r.escaped_amount = PackedInt64Array([100])
	r.escaped_energy = PackedInt64Array([7])
	r.spigot_substance = 8
	r.spigot_amount = 11
	r.spigot_energy = 12
	var hold := LiquidReadbackHold.new()
	hold.edited = true
	hold.dispatched = true
	hold.take(r, 40)
	var taken: Array[int] = [hold.built, 1 if hold.edited else 0, 1 if hold.dispatched else 0, hold.run_mark, hold.spawns_taken,
		1 if hold.held == r else 0]
	hold.spawns_taken = 0
	var back := hold.again(9)
	var again: Array[int] = [1 if back == r else 0, back.live, back.spawns_taken, back.escaped_cell.size(), back.escaped_substance.size(),
		back.escaped_amount.size(), back.escaped_energy.size(), back.spigot_amount, back.spigot_energy, back.spigot_substance,
		back.slot_substance[0], back.vel_x[0], hold.built]
	hold.edited = true
	hold.dispatched = true
	hold.drop()
	var dropped: Array[int] = [1 if hold.held == null else 0, 1 if hold.edited else 0, 1 if hold.dispatched else 0, hold.run_mark, hold.built]
	var ok := taken == [1, 0, 0, 40, 3, 1] and again == [1, 9, 0, 0, 0, 0, 0, 0, 0, 8, 4, 7, 1] and dropped == [1, 0, 0, 0, 1]
	var msg := "expected [built, edited, dispatched, mark, spawns taken, held] = [1, 0, 0, 40, 3, 1] after a take, [the same readback, live, spawns taken, the four escaped sizes, the spigot sums, its substance, a slot, a velocity, built] = [1, 9, 0, 0, 0, 0, 0, 0, 0, 8, 4, 7, 1] of a held return and [none held, edited, dispatched, mark, built] = [1, 0, 0, 0, 1] after a drop; got %s, %s, %s" % [
		str(taken), str(again), str(dropped)]
	return H.result("readback_hold_hands_back_and_takes", ok, msg)


static func _marks(hold: LiquidReadbackHold) -> Array[int]:
	## A hold's marks: [edited, a call recorded, the count of spawn entries
	## taken, a readback held, the mark of substeps run, readbacks built].
	return [1 if hold.edited else 0, 1 if hold.dispatched else 0, hold.spawns_taken, 1 if hold.held != null else 0, hold.run_mark, hold.built]


static func _test_hold_marks_by_event() -> Dictionary:
	## The hold's marks are set by the event that leaves them, each through
	## its method and nowhere else (Task 21a's fix round 1, the review's M8
	## and M1: the solver set them by assignment from five places, and no
	## one place said what a read that held leaves). On a hold that has
	## taken a readback at a count of 40 substeps run with 3 spawn entries,
	## [edited, recorded, spawns taken, held, mark, built] = [0, 0, 3, 1,
	## 40, 1], each event alone:
	##   - uploaded(): a state replaced the one the held readback is the
	##     merge of: edited, [1, 0, 3, 1, 40, 1];
	##   - recorded(): a call, a stage alone or a solve alone was recorded:
	##     [0, 1, 3, 1, 40, 1];
	##   - applied(true, 5): what an apply leaves (plan Task 21b; the
	##     twin's `if edits.size() > 0 or reshaped: _edited = true` and its
	##     _spawns_taken), an edit and five spawn entries handed: the edit
	##     is marked and the count stays as it stood, 3, the count the
	##     pool took of the five being the device's word until a readback
	##     reads it: [1, 0, 3, 1, 40, 1]; applied(false, 0) after it leaves
	##     the edit, which only a readback built consumes, and takes the
	##     count of an apply that handed none, 0: [1, 0, 0, 1, 40, 1]; and
	##     applied(false, 0) alone, an apply that handed nothing: [0, 0, 0,
	##     1, 40, 1];
	##   - read_held(9, 4) after recorded(): the read has shown that nothing
	##     ran, so the mark of a recorded call is cleared and the held
	##     readback handed back with the live count 9 and the count of
	##     spawn entries the bytes just read hold, 4 (the review of Task
	##     21a's M9: the device's word, not what the hold last knew): [0,
	##     0, 4, 1, 40, 1], and holds() is true again on a driver known
	##     asleep, where it was false while the call stood recorded;
	##   - loaded(7): none held, nothing marked, the save's count: [0, 0,
	##     7, 0, 0, 1].
	## Break: leave the recorded call's mark after a read that held (every
	## later readback of a pool at rest goes to the device), let an apply
	## that carried no edit take back the mark of one that did (the twin
	## builds, the device holds), take the count of an apply that handed
	## entries for none, hand a held readback back with the count the hold
	## knew before the read, or let a load keep the held readback.
	var got: Array[Array] = []
	var asleep := _driver(true, true, false, false)
	var held_again: Array[bool] = []
	for event: String in ["uploaded", "recorded", "applied", "applied twice", "applied nothing", "read_held", "loaded"]:
		var r := BridgeReadback.new()
		r.spawns_taken = 3
		var hold := LiquidReadbackHold.new()
		hold.take(r, 40)
		match event:
			"uploaded":
				hold.uploaded()
			"recorded":
				hold.recorded()
			"applied":
				hold.applied(true, 5)
			"applied twice":
				hold.applied(true, 5)
				hold.applied(false, 0)
			"applied nothing":
				hold.applied(false, 0)
			"read_held":
				hold.recorded()
				held_again.append(hold.holds(asleep))
				var back := hold.read_held(9, 4)
				held_again.append(hold.holds(asleep) and back == r and back.live == 9 and back.spawns_taken == 4)
			"loaded":
				hold.loaded(7)
		got.append(_marks(hold))
	var expected: Array[Array] = [[1, 0, 3, 1, 40, 1], [0, 1, 3, 1, 40, 1], [1, 0, 3, 1, 40, 1], [1, 0, 0, 1, 40, 1], [0, 0, 0, 1, 40, 1],
		[0, 0, 4, 1, 40, 1], [0, 0, 7, 0, 0, 1]]
	var ok := got == expected and held_again == [false, true]
	var msg := "expected [edited, recorded, spawns taken, held, mark, built] = %s after uploaded, recorded, applied(true, 5), applied(false, 0) after it, applied(false, 0) alone, read_held(9, 4) after recorded and loaded(7), and holds() false while the call stands recorded and true after the read that held, which hands back the count read; got %s, %s" % [
		str(expected), str(got), str(held_again)]
	return H.result("readback_hold_marks_by_event", ok, msg)


static func _test_hold_holds_nothing_behind_a_failed_read() -> Dictionary:
	## A read the device failed leaves no readback held (ruling R140 of
	## 2026-11-12: nothing a failed read brought is held, and nothing held
	## before it is handed back behind it). A hold that has taken a
	## readback at 40 substeps run with 3 spawn entries, on a driver known
	## asleep, not woken, the spigot off: holds() is true and
	## holds_after_read at the mark is true. lost(): both are false, the
	## readback is no longer held, and the marks that are not the held
	## readback stay, [edited, recorded, spawns taken, held, mark, built] =
	## [0, 0, 3, 0, 40, 1] (the solver runs nothing until a state goes up,
	## which marks an edit, or a load, which drops everything). A hold with
	## a call recorded and an edit marked keeps both through the loss: [1,
	## 1, 3, 0, 40, 1]. And the hold takes a readback again as it always
	## did: take(r, 52) holds it, counted, [0, 0, 5, 1, 52, 2]. Break: keep
	## the readback through the loss (a solver that knows the pool asleep
	## hands it back with no read, behind a device it could not read).
	var asleep := _driver(true, true, false, false)
	var r := BridgeReadback.new()
	r.spawns_taken = 3
	var hold := LiquidReadbackHold.new()
	hold.take(r, 40)
	var before: Array[bool] = [hold.holds(asleep), hold.holds_after_read(asleep, 40)]
	hold.lost()
	var after: Array[bool] = [hold.holds(asleep), hold.holds_after_read(asleep, 40)]
	var marks := _marks(hold)
	var marked := LiquidReadbackHold.new()
	marked.take(r, 40)
	marked.recorded()
	marked.uploaded()
	marked.lost()
	var kept := _marks(marked)
	var next := BridgeReadback.new()
	next.spawns_taken = 5
	hold.take(next, 52)
	var again := _marks(hold)
	var ok := (before == [true, true] and after == [false, false] and marks == [0, 0, 3, 0, 40, 1] and kept == [1, 1, 3, 0, 40, 1]
		and again == [0, 0, 5, 1, 52, 2] and hold.holds(asleep))
	var msg := "expected [holds, holds_after_read] = [true, true] before the loss and [false, false] after it, the marks [edited, recorded, spawns taken, held, mark, built] = [0, 0, 3, 0, 40, 1] after it, [1, 1, 3, 0, 40, 1] for a hold with a call recorded and an edit marked, and [0, 0, 5, 1, 52, 2] with holds() true after the next take; got %s, %s, %s, %s, %s" % [
		str(before), str(after), str(marks), str(kept), str(again)]
	return H.result("readback_hold_holds_nothing_behind_a_failed_read", ok, msg)


static func _test_seal_enters_no_readback() -> Dictionary:
	## The seal's word is the frame's alone (ruling R140; constraint: it
	## enters no BridgeReadback), and the count of spawn entries taken is
	## read through the word a halted apply leaves. The buffer of the case
	## two_solute_ids packed by the device's road (LiquidReadbackPack.run)
	## with the word 5 stamped and again with 6: the header's word RB_NONCE
	## is 5 and then 6, every other word of the two buffers is the same,
	## and the two unpack to readbacks equal in every field
	## (LiquidParity.compare_readbacks): no field of BridgeReadback holds
	## the word. And LiquidReadbackLayout.taken_of, the count a word of
	## RB_SPAWNS_TAKEN stands for: 0 is 0, 5 is 5, and RB_NOT_TAKEN, -1,
	## the word an apply that hands spawn entries writes before its
	## dispatches and that stands when a fault halted it, is 0: that apply
	## took none; spawns_taken reads it off the bytes, and unpack hands it
	## on (the buffer with -1 laid in the word unpacks to a count of 0,
	## with 4 laid to 4). Break: read the stamp into a field (the two
	## readbacks differ), or hand the word on as a count (the bridge is
	## told -1 entries were taken).
	var first := LiquidReadbackPack.run(_case("two_solute_ids"), PackedInt32Array(DRIVER), 2, 4096, false, 5)
	var second := LiquidReadbackPack.run(_case("two_solute_ids"), PackedInt32Array(DRIVER), 2, 4096, false, 6)
	var stamps: Array[int] = [first[B.RB_NONCE], second[B.RB_NONCE]]
	var differing := 0
	for at in range(first.size()):
		if first[at] != second[at]:
			differing += 1
	var s := _case("two_solute_ids")
	var capacity := LiquidState.capacity_of(s.width, s.height)
	var unpacked := LiquidParity.compare_readbacks(B.unpack(first.to_byte_array(), s.width, s.height, capacity),
		B.unpack(second.to_byte_array(), s.width, s.height, capacity))
	var counts: Array[int] = [B.taken_of(0), B.taken_of(5), B.taken_of(B.RB_NOT_TAKEN), B.RB_NOT_TAKEN]
	var halted := first.duplicate()
	halted[B.RB_SPAWNS_TAKEN] = B.RB_NOT_TAKEN
	var ran := first.duplicate()
	ran[B.RB_SPAWNS_TAKEN] = 4
	var read: Array[int] = [B.spawns_taken(halted.to_byte_array()), B.unpack(halted.to_byte_array(), s.width, s.height, capacity).spawns_taken,
		B.spawns_taken(ran.to_byte_array()), B.unpack(ran.to_byte_array(), s.width, s.height, capacity).spawns_taken]
	var ok := stamps == [5, 6] and differing == 1 and unpacked == "equal" and counts == [0, 5, 0, -1] and read == [0, 0, 4, 4]
	var msg := "expected the stamps [5, 6] in the header's word RB_NONCE, one word differing between the two buffers, the two unpacked readbacks equal, taken_of of 0, 5 and RB_NOT_TAKEN = [0, 5, 0] with RB_NOT_TAKEN -1, and [spawns_taken, unpack's count] of a buffer a halted apply left and of one with 4 = [0, 0, 4, 4]; got %s, %d, %s, %s, %s" % [
		str(stamps), differing, unpacked, str(counts), str(read)]
	return H.result("readback_seal_enters_no_readback", ok, msg)


static func _test_compare_readbacks_first_difference() -> Dictionary:
	## The harness's comparison of two readbacks (LiquidParity.
	## compare_readbacks) proves itself, as compare does for two states:
	## two readbacks of one state read "equal"; a readback against one
	## that differs in one field names that field, for a scalar (live 19
	## against 20), a flag, a word of a slot column, a 64-bit column, a
	## velocity, an escaped entry, the spigot's sums, the count of spawn
	## entries, an overflow entry and the length of a list; a missing
	## readback is named. The fields are the class's own, so none can be
	## left out: 24 of them. Break: compare the sizes alone, or skip the
	## overflow list.
	var s := _case("three_solute_ids")
	var base := LiqMerge.run(LiquidParity.copy_of(s))
	var same := LiqMerge.run(LiquidParity.copy_of(s))
	var fields := 0
	for property in base.get_property_list():
		var usage: int = property["usage"]
		if usage & PROPERTY_USAGE_SCRIPT_VARIABLE != 0:
			fields += 1
	var got := PackedStringArray([LiquidParity.compare_readbacks(base, same), LiquidParity.compare_readbacks(null, same),
		LiquidParity.compare_readbacks(base, null)])
	var edits: Array[Callable] = [
		func(r: BridgeReadback) -> void: r.live = 20,
		func(r: BridgeReadback) -> void: r.changed = true,
		func(r: BridgeReadback) -> void: r.slot_kind[16] = 2,
		func(r: BridgeReadback) -> void: r.slot_energy[16] = 68,
		func(r: BridgeReadback) -> void: r.vel_y[3] = -1,
		func(r: BridgeReadback) -> void: r.escaped_cell.append(0),
		func(r: BridgeReadback) -> void: r.spigot_energy = 5,
		func(r: BridgeReadback) -> void: r.spawns_taken = 2,
		func(r: BridgeReadback) -> void: r.overflow[6]["amount"] = 409,
		func(r: BridgeReadback) -> void: r.overflow.pop_back(),
	]
	for edit in edits:
		var other := LiqMerge.run(LiquidParity.copy_of(s))
		edit.call(other)
		got.append(LiquidParity.compare_readbacks(base, other))
	var expected := PackedStringArray(["equal", "twin: no readback", "gpu: no readback", "live: twin 19, gpu 20", "changed: twin false, gpu true",
		"slot_kind[16]: twin 0, gpu 2", "slot_energy[16]: twin 67, gpu 68", "vel_y[3]: twin 0, gpu -1", "escaped_cell: size twin 0, gpu 1",
		"spigot_energy: twin 0, gpu 5", "spawns_taken: twin 0, gpu 2",
		"overflow[6]: twin { \"cell\": 8, \"substance\": 8, \"kind\": 0, \"amount\": 408, \"energy\": 48 }, gpu { \"cell\": 8, \"substance\": 8, \"kind\": 0, \"amount\": 409, \"energy\": 48 }",
		"overflow: size twin 7, gpu 6"])
	var ok := got == expected and fields == 24
	var msg := "expected %s over a readback against itself, a missing one on each side and ten readbacks that differ in one field each, and 24 fields compared; got %s, %d fields" % [
		str(expected), str(got), fields]
	return H.result("readback_compare_first_difference", ok, msg)
