class_name TestLiquidSettlePair
extends RefCounted
## Unit tests for LiqSettlePair, one pair's view of its two cells in the
## settle stage, and for LiqBuoyancy.carried_below (settling design
## 2026-11-23, 6.1's fit test, 6.2, 6.3's S3 to S5, 6.5's S9, 6.6's S14
## and 7.3's N1; plan Task 3): the classes, the keys, a cell's order, who
## takes part, the quiet gate, the pair of gas alone, the mirror, the
## swap and the share's passing, each on a pair of a few particles laid
## by hand with every figure derived in its comment (exact T1). The
## fixture is LiquidTestHelpers' (settle_pair, lay, settle_fields): a
## walled state whose only open cells are the pair's, a = width + 1 and b
## beside or below it, on a floor, with this substep's stage 3 fields
## formed from the particles as laid. A failed assert cannot be caught,
## so where a law is an assert the test reads the asserting line in the
## function that holds it (the manner of the potential's range rows).

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const SOURCE := "res://src/liquids/twin/settle_pair.gd"
const FRAC_ONE := FixedMath.FRAC_ONE
const POS_ONE := FixedMath.POS_ONE
## An eighth of a cell, the spawned particle's amount, 131_072.
const EIGHTH := LiquidConstants.SPAWN_AMOUNT_Q
const LIQUID := LiquidConstants.KIND_LIQUID
const GAS := LiquidConstants.KIND_GAS
const SEDIMENT := LiquidConstants.KIND_SEDIMENT
const AIR := LiquidConstants.TYPE_AIR
const FLUID := LiquidConstants.TYPE_FLUID
const W_POS_X := LiquidConstants.W_POS_X
const W_POS_Y := LiquidConstants.W_POS_Y
const W_VEL_X := LiquidConstants.W_VEL_X
const W_VEL_Y := LiquidConstants.W_VEL_Y
const W_AMOUNT := LiquidConstants.W_AMOUNT
const W_ENERGY := LiquidConstants.W_ENERGY
const W_SOLUTE_A := LiquidConstants.W_SOLUTE_A
const W_SOLUTE_AMT_A := LiquidConstants.W_SOLUTE_AMT_A
const W_SOLUTE_B := LiquidConstants.W_SOLUTE_B
const W_SOLUTE_AMT_B := LiquidConstants.W_SOLUTE_AMT_B
const W_CARRY_X := LiquidConstants.W_CARRY_X
const W_CARRY_Y := LiquidConstants.W_CARRY_Y
const W_SINK_CREDIT := LiquidConstants.W_SINK_CREDIT
## The six motion words a crossing may touch, in the order the tests
## print them.
const MOVED: Array[int] = [W_POS_X, W_POS_Y, W_VEL_X, W_VEL_Y, W_CARRY_X, W_CARRY_Y]
## The largest positive signed word, a fill's top (N1).
const WORD_MAX := 2_147_483_647


static func run_tests() -> Array:
	return [
		_test_fixture_shape(),
		_test_classes_by_shift(),
		_test_keys_by_four_words(),
		_test_order_by_index_after_crossing(),
		_test_dead_particle_absent(),
		_test_out_particles_count(),
		_test_flight_clauses(),
		_test_gas_alone(),
		_test_quiet_gate_edge(),
		_test_mirror_both_axes(),
		_test_mirror_at_the_face_quantum(),
		_test_swap_positions(),
		_test_pass_amount_proportion(),
		_test_fill_is_a_word(),
		_test_carried_fit_edge(),
	]


static func _a(s: LiquidState) -> int:
	## Cell a of the fixture's pair, width + 1.
	return s.width + 1


static func _b(s: LiquidState, horizontal: bool) -> int:
	## Cell b of the fixture's pair: a's right neighbour or its lower one.
	return _a(s) + (1 if horizontal else s.width)


static func _pair(s: LiquidState, horizontal: bool) -> LiqSettlePair:
	## The fixture's pair over the state as it stands.
	return LiqSettlePair.new(s, _a(s), _b(s, horizontal), horizontal)


static func _open(w: int, h: int) -> LiquidState:
	## A w by h state over the fixture's table with no obstacle at all: a
	## grid with no wall ring (plan Review Focus).
	var pr := L.props()
	var s := LiquidState.new(w, h, pr.size())
	s.set_substance_table(pr)
	return s


static func _column(sub_a: int, amounts_a: Array[int], sub_b: int, amounts_b: Array[int]) -> LiquidState:
	## The vertical fixture with liquid particles of sub_a laid in a (the
	## upper cell, the first of them index 0) and of sub_b in b, and the
	## fields formed.
	var s := L.settle_pair(false)
	L.lay(s, _a(s), sub_a, LIQUID, amounts_a)
	L.lay(s, _b(s, false), sub_b, LIQUID, amounts_b)
	L.settle_fields(s)
	return s


static func _eighths(n: int, last: int = EIGHTH) -> Array[int]:
	## n amounts of an eighth of a cell, the last of them `last`.
	var amounts: Array[int] = []
	for _k in range(n):
		amounts.append(EIGHTH)
	if n > 0:
		amounts[n - 1] = last
	return amounts


static func _words(s: LiquidState, i: int, words: Array[int]) -> Array[int]:
	## The given words of particle i.
	var got: Array[int] = []
	for word in words:
		got.append(s.particle(i, word))
	return got


static func _all_words(s: LiquidState, i: int) -> Array[int]:
	## The sixteen words of particle i.
	var got: Array[int] = []
	for word in range(LiquidConstants.PARTICLE_WORDS):
		got.append(s.particle(i, word))
	return got


static func _view(pair: LiqSettlePair) -> Array:
	## What a pair holds of its two cells: [fill_a, fill_b, sums_a, sums_b,
	## members of a, members of b].
	return [pair.fill_a, pair.fill_b, Array(pair.sums_a), Array(pair.sums_b), Array(pair.members(0)), Array(pair.members(1))]


static func _lines(head: String, pattern: String) -> int:
	## The number of code lines of the function `head` of the source that
	## match the pattern, read with the static guards' scanner (comments
	## and messages left out).
	var text := FileAccess.get_file_as_string(SOURCE)
	return TestStaticGuards.findings(L.body_of(text, head), PackedStringArray([pattern]), head).size()


static func _test_fixture_shape() -> Dictionary:
	## The fixture every law test of the settle stage stands on
	## (LiquidTestHelpers.settle_pair, lay, settle_fields). settle_pair(true)
	## is a 4x3 walled state whose open cells are a = width + 1 = 5 and b =
	## 6; settle_pair(false) a 3x4 one with a = 4 and b = a + width = 7;
	## the ring's last row is the floor under them. lay puts a particle an
	## amount in the cell's sub-cell slots in order, slot k at (POS_ONE / 4
	## or 3 * POS_ONE / 4, (2 * (k / 2) + 1) * POS_ONE / 8) from the cell's
	## corner: in cell 5, corner (65_536, 65_536), slot 0 is (81_920,
	## 73_728), slot 1 (114_688, 73_728), slot 2 (81_920, 90_112); a second
	## lay goes on at slot 3, (114_688, 90_112); and in cell 6, corner
	## (131_072, 65_536), the eighth particle is in slot 7, (180_224,
	## 122_880), and the ninth in slot 0 again, (147_456, 73_728). The
	## indices come back in the order laid; velocity, energy, carries and
	## credit are 0 and an amount of 0 lays a dead particle. settle_fields
	## runs stages 1 to 3c: with a at 131_072 + 7 + 0 + 393_216 = 524_295
	## (at least FLUID_FILL_Q = 524_288) and b at nine quanta, a is FLUID
	## with water its dominant substance and b AIR with mercury, the two
	## cells' lists are the indices [0, 1, 2, 3] and [4 .. 12], and p is
	## left as the test set it (77). Break: open a third cell, start a
	## second lay at slot 0, walk the slots column by column, or let
	## settle_fields zero p.
	var wide := L.settle_pair(true)
	var tall := L.settle_pair(false)
	var open_wide: Array[int] = []
	for c in range(wide.cell_count):
		if wide.obstacle[c] == 0:
			open_wide.append(c)
	var open_tall: Array[int] = []
	for c in range(tall.cell_count):
		if tall.obstacle[c] == 0:
			open_tall.append(c)
	var open: Array = [[wide.width, wide.height], open_wide, [tall.width, tall.height], open_tall]
	var open_expected: Array = [[4, 3], [5, 6], [3, 4], [4, 7]]
	var first := L.lay(wide, 5, H.WATER, LIQUID, [EIGHTH, 7, 0])
	var second := L.lay(wide, 5, H.WATER, LIQUID, [393_216])
	var nine: Array[int] = [1, 1, 1, 1, 1, 1, 1, 1, 1]
	var third := L.lay(wide, 6, H.MERCURY, LIQUID, nine)
	var laid: Array = [Array(first), Array(second), Array(third)]
	var laid_expected: Array = [[0, 1, 2], [3], [4, 5, 6, 7, 8, 9, 10, 11, 12]]
	var places: Array = []
	for i: int in [0, 1, 2, 3, 11, 12]:
		places.append(_words(wide, i, [W_POS_X, W_POS_Y]))
	var places_expected: Array = [[81_920, 73_728], [114_688, 73_728], [81_920, 90_112], [114_688, 90_112], [180_224, 122_880], [147_456, 73_728]]
	var words: Array = [_all_words(wide, 1), _all_words(wide, 2), _all_words(wide, 12)]
	var words_expected: Array = [
		[114_688, 73_728, 0, 0, H.WATER, LIQUID, 7, 0, 0, 0, 0, 0, 0, 0, 0, 0],
		[81_920, 90_112, 0, 0, H.WATER, LIQUID, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
		[147_456, 73_728, 0, 0, H.MERCURY, LIQUID, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0],
	]
	wide.p[5] = 77
	L.settle_fields(wide)
	var fields: Array = [
		wide.fill_all[5], wide.fill_all[6], wide.type[5], wide.type[6], wide.type[1], wide.dominant[5], wide.dominant[6], wide.p[5],
		Array(wide.cell_particles.slice(wide.cell_start[5], wide.cell_start[6])),
		Array(wide.cell_particles.slice(wide.cell_start[6], wide.cell_start[7])),
	]
	var fields_expected: Array = [524_295, 9, FLUID, AIR, LiquidConstants.TYPE_WALL, H.WATER, H.MERCURY, 77, [0, 1, 2, 3], [4, 5, 6, 7, 8, 9, 10, 11, 12]]
	var ok := open == open_expected and laid == laid_expected and places == places_expected and words == words_expected and fields == fields_expected
	var msg := "expected [size, open cells] of the horizontal and the vertical fixture %s, the indices of three lays %s, the places of particles 0, 1, 2, 3, 11 and 12 %s, the words of 1, 2 and 12 %s, [fill_all a, b, type a, b, a wall's, dominant a, b, p of a, the list of a, of b] %s; got %s, %s, %s, %s, %s" % [
		str(open_expected), str(laid_expected), str(places_expected), str(words_expected), str(fields_expected),
		str(open), str(laid), str(places), str(words), str(fields)]
	return H.result("pair_fixture_shape", ok, msg)


static func _test_classes_by_shift() -> Dictionary:
	## S3 (design 6.3): a particle's class is its substance's density_q >>
	## 6, the pair's classes are the distinct values among its live
	## particles, densest first, and gas and sediment are classed as
	## liquids are. On the fixture's table, a horizontal pair with water
	## 300_000 q (index 0) and steam 1000 q (gas, 1) in a and sand 200_000
	## q (sediment, 2) and mercury 131_072 q (3) in b: mercury 14_155_776
	## >> 6 = 221_184, sand 2_621_440 >> 6 = 40_960, water 1_048_576 >> 6
	## = 16_384, steam 629 >> 6 = 9 (9 * 64 = 576), so rho = [221_184,
	## 40_960, 16_384, 9] and the particles' classes, as indices into it,
	## are [2, 3, 1, 0]. The sums are per cell per class over the live
	## particles, sums_a = [0, 0, 300_000, 1000] and sums_b = [131_072,
	## 200_000, 0, 0], and the fills their totals, 301_000 and 331_072.
	## Read once at the pair's start with them: a = 5, b = 6, horizontal,
	## hh_a = 0 (FRAC_ONE for a vertical pair: pair_mirror_both_axes), and
	## the weights of S6 from this substep's pressure, w = 256 * max(0, p):
	## p = 100 in a gives 25_600 and p = -5 in b gives 0. Two substances
	## whose density_q agree above their low 6 bits are one class: on a
	## table of three liquids at 1_048_576, 1_048_639 (63 over: 16_384
	## still) and 1_048_640 (64 over: 16_385), with 100 q of the first and
	## 300 q of the third in a and 200 q of the second in b, rho =
	## [16_385, 16_384], the classes are [1, 0, 1], sums_a = [300, 100]
	## and sums_b = [0, 200]; the first two are one class and two keys.
	## The table is set through set_substance_table, the three ids after
	## the empty id 0 with their quanta written as they are (the other
	## columns 0, as a fresh state holds them), so that the order of
	## slabs stage 3c walks is formed with it (S25 of the settling
	## design's amendment 1).
	## Break: shift by 5 or 7, order the classes lightest first or by
	## first appearance, class by substance id, leave the gas or the
	## sediment out of the classes, or read the pressure unclamped.
	var s := L.settle_pair(true)
	L.lay(s, 5, H.WATER, LIQUID, [300_000])
	L.lay(s, 5, H.STEAM, GAS, [1000])
	L.lay(s, 6, H.SAND, SEDIMENT, [200_000])
	L.lay(s, 6, H.MERCURY, LIQUID, [EIGHTH])
	L.settle_fields(s)
	s.p[5] = 100
	s.p[6] = -5
	var pair := _pair(s, true)
	var classes: Array[int] = []
	var amounts: Array[int] = []
	var sides: Array[int] = []
	for i in range(4):
		classes.append(pair.class_at(i))
		amounts.append(pair.amount_of(i))
		sides.append(pair.side_of(i))
	var got: Array = [
		Array(pair.rho), classes, Array(pair.sums_a), Array(pair.sums_b), pair.fill_a, pair.fill_b,
		pair.a, pair.b, pair.horizontal, pair.hh_a, pair.w_a, pair.w_b, amounts, sides,
	]
	var expected: Array = [
		[221_184, 40_960, 16_384, 9], [2, 3, 1, 0], [0, 0, 300_000, 1000], [131_072, 200_000, 0, 0], 301_000, 331_072,
		5, 6, true, 0, 25_600, 0, [300_000, 1000, 200_000, 131_072], [0, 0, 1, 1],
	]
	var t := LiquidState.new(4, 3, 4)
	t.obstacle = L.state(4, 3).obstacle
	var close_props := CellProps.new()
	for density_q: int in [1_048_576, 1_048_639, 1_048_640]:
		var close_id := close_props.add_ppm("", SubstanceDef.Phase.LIQUID, 0, 0, 0, 0, Color.WHITE, 0)
		close_props.density_q[close_id] = density_q
	t.set_substance_table(close_props)
	L.lay(t, 5, 1, LIQUID, [100])
	L.lay(t, 5, 3, LIQUID, [300])
	L.lay(t, 6, 2, LIQUID, [200])
	L.settle_fields(t)
	var close := _pair(t, true)
	var one: Array = [
		Array(close.rho), [close.class_at(0), close.class_at(1), close.class_at(2)], Array(close.sums_a), Array(close.sums_b),
		close.key_of(0) == close.key_of(2),
	]
	var one_expected: Array = [[16_385, 16_384], [1, 0, 1], [300, 100], [0, 200], false]
	var ok := got == expected and one == one_expected
	var msg := "expected [rho, the classes of particles 0 to 3, sums_a, sums_b, fill_a, fill_b, a, b, horizontal, hh_a, w_a, w_b, the amounts, the sides] = %s, and on the table of 1048576, 1048639 and 1048640 [rho, the classes, sums_a, sums_b, whether the two substances of one class are one key] = %s; got %s, %s" % [
		str(expected), str(one_expected), str(got), str(one)]
	return H.result("pair_classes_by_shift", ok, msg)


static func _test_keys_by_four_words() -> Dictionary:
	## S3 (design 6.3): a particle's key is the merge's, (substance, kind,
	## solute_a, solute_b), and key_of is equal exactly when the four words
	## are. Eight particles of a horizontal pair, each differing from
	## plain liquid water (index 0) as named: 1 the same four words with
	## another amount, energy and cell; 2 mercury (the substance); 3 water
	## as sediment (the kind); 4 water carrying iron in solute slot a; 5
	## water carrying iron in slot b (the slot is part of the key, as the
	## merge compares word by word); 6 as 4 with another solute amount; 7
	## as 4 with ash in slot b as well. Of the 28 pairs of particles
	## exactly two share a key: 0 with 1, and 4 with 6. The key is one
	## figure, the four words in mixed radix, which is one to one only
	## while each word is inside its radix: key_fits holds an id to 0
	## through the table's size less one (8 on the fixture's table of 9)
	## and the kind to the three, and _key_from asserts it where the
	## figure is formed. Break: leave a word out of the key (3, 5 or 7
	## joins another), add the four words (4 and 5 collide), put an amount
	## into it (1 or 6 parts from its partner), or drop the assert.
	var s := L.settle_pair(true)
	L.lay(s, 5, H.WATER, LIQUID, [EIGHTH])
	var other := L.lay(s, 6, H.WATER, LIQUID, [7])
	s.set_particle(other[0], W_ENERGY, 99)
	L.lay(s, 5, H.MERCURY, LIQUID, [EIGHTH])
	L.lay(s, 5, H.WATER, SEDIMENT, [EIGHTH])
	L.lay(s, 6, H.WATER, LIQUID, [EIGHTH, EIGHTH, EIGHTH, EIGHTH])
	var solutes: Array = [[4, H.IRON, 3, 0, 0], [5, 0, 0, H.IRON, 3], [6, H.IRON, 500, 0, 0], [7, H.IRON, 3, H.ASH, 2]]
	for row: Array in solutes:
		var i: int = row[0]
		s.set_particle(i, W_SOLUTE_A, row[1])
		s.set_particle(i, W_SOLUTE_AMT_A, row[2])
		s.set_particle(i, W_SOLUTE_B, row[3])
		s.set_particle(i, W_SOLUTE_AMT_B, row[4])
	L.settle_fields(s)
	var pair := _pair(s, true)
	var same: Array[String] = []
	for i in range(8):
		for j in range(i + 1, 8):
			if pair.key_of(i) == pair.key_of(j):
				same.append("%d=%d" % [i, j])
	var same_expected: Array[String] = ["0=1", "4=6"]
	var fits: Array[bool] = [
		LiqSettlePair.key_fits(4, 0, 0, 0, 9), LiqSettlePair.key_fits(8, 2, 8, 8, 9), LiqSettlePair.key_fits(9, 0, 0, 0, 9),
		LiqSettlePair.key_fits(4, 3, 0, 0, 9), LiqSettlePair.key_fits(4, 0, 9, 0, 9), LiqSettlePair.key_fits(4, 0, 0, 9, 9),
		LiqSettlePair.key_fits(-1, 0, 0, 0, 9), LiqSettlePair.key_fits(4, -1, 0, 0, 9),
	]
	var fits_expected: Array[bool] = [true, true, false, false, false, false, false, false]
	var asserted := _lines("func _key_from(", "\\bassert\\(.*\\bkey_fits\\(")
	var ok := same == same_expected and fits == fits_expected and asserted == 1
	var msg := "expected the pairs of particles of one key %s, key_fits of [(4, 0, 0, 0), (8, 2, 8, 8), a substance at the table's size, a fourth kind, a solute a at the size, a solute b at the size, a negative id, a negative kind] on a table of 9 = %s, one line of _key_from asserting it; got %s, %s, %d line(s)" % [
		str(same_expected), str(fits_expected), str(same), str(fits), asserted]
	return H.result("pair_keys_by_four_words", ok, msg)


static func _test_order_by_index_after_crossing() -> Dictionary:
	## S3's order (design 6.3; section 14, item 1): a cell's order is
	## ascending particle index over the particles in the cell now,
	## whatever crossed and when. A horizontal pair on its floor with
	## water eighths at indices 0 and 2 in a and 1 and 3 in b: members(0)
	## = [0, 2] and members(1) = [1, 3]. After cross(2) particle 2 is in b
	## and b's order is [1, 2, 3], not the arrival order [1, 3, 2] of the
	## spike's lists; a keeps [0]. After cross(1) a is [0, 1] and b [2,
	## 3]: a crossed particle takes its index's place on either side. The
	## sides follow: side_of(2) = 1 and side_of(1) = 0. Break: append a
	## particle that crossed to the end of its new cell's list, or keep
	## the lists read at the pair's start.
	var s := L.settle_pair(true)
	for k in range(4):
		L.lay(s, 5 + (k % 2), H.WATER, LIQUID, [EIGHTH])
	L.settle_fields(s)
	var pair := _pair(s, true)
	var got: Array = [Array(pair.members(0)), Array(pair.members(1))]
	pair.cross(2)
	got.append_array([Array(pair.members(0)), Array(pair.members(1)), pair.side_of(2)])
	pair.cross(1)
	got.append_array([Array(pair.members(0)), Array(pair.members(1)), pair.side_of(1)])
	var expected: Array = [[0, 2], [1, 3], [0], [1, 2, 3], 1, [0, 1], [2, 3], 0]
	var ok := got == expected
	var msg := "expected the members of a and of b at the start, then after cross(2) with the side of 2, then after cross(1) with the side of 1: %s; got %s" % [
		str(expected), str(got)]
	return H.result("pair_order_by_index_after_crossing", ok, msg)


static func _test_dead_particle_absent() -> Dictionary:
	## Plan Review Focus: a dead particle (amount 0: one a remove emptied
	## or stage 15 converted, waiting for the boundary's compaction) in a
	## pair's cell is absent to the stage. A horizontal pair with water
	## eighths at indices 0 and 2 in a and 3 in b, and between them in a,
	## at index 1, a dead particle of mercury moving at 100_000 on x, six
	## times the quiet speed. It is in no members ([0, 2] and [3]), no fill
	## (fill_a = 2 * 131_072 = 262_144) and no sum (sums_a = [262_144], one
	## class); it makes no class (rho = [16_384], no 221_184) and its speed
	## does not make the pair loud. Break: count a list's every particle,
	## class before the amount is read, or read the speeds of the dead.
	var s := L.settle_pair(true)
	L.lay(s, 5, H.WATER, LIQUID, [EIGHTH])
	var dead := L.lay(s, 5, H.MERCURY, LIQUID, [0])
	s.set_particle(dead[0], W_VEL_X, 100_000)
	L.lay(s, 5, H.WATER, LIQUID, [EIGHTH])
	L.lay(s, 6, H.WATER, LIQUID, [EIGHTH])
	L.settle_fields(s)
	var pair := _pair(s, true)
	var got: Array = [dead[0], _view(pair), Array(pair.rho), pair.loud, pair.gas_alone]
	var expected: Array = [1, [262_144, 131_072, [262_144], [131_072], [0, 2], [3]], [16_384], false, false]
	var ok := got == expected
	var msg := "expected [the dead particle's index, [fill_a, fill_b, sums_a, sums_b, members of a, of b], rho, loud, gas_alone] = %s; got %s" % [
		str(expected), str(got)]
	return H.result("settle_dead_particle_absent", ok, msg)


static func _test_out_particles_count() -> Dictionary:
	## S4 (design 6.3): a particle in flight, and a gas particle in a pair
	## that holds anything but gas, are out: no candidate, neither giver
	## nor receiver, and still counted in their cell's fill and class
	## sums. A vertical pair: in a, the upper cell, water 131_072 q (index
	## 0) and steam 1000 q (1); in b, on the floor, steam 2000 q (2) and
	## water 131_072 q (3). The fills are 132_072 and 133_072, both under
	## FLUID_FILL_Q = 524_288, so both cells are AIR. Particle 0 is in
	## flight: its cell is AIR, the cell below has room for it (133_072 +
	## 131_072 = 264_144, within a cell) and is not FLUID. Particle 1 is in
	## flight by the same clauses and gas beside liquid. Particle 2 is on
	## the floor, so not in flight, and is out for being gas alone.
	## Particle 3 takes part. Every one of them is in its cell's order
	## and in its fill and sums: rho = [16_384, 9], sums_a = [131_072,
	## 1000], sums_b = [131_072, 2000]. The three ways of applying each
	## assert that their particles take part, which is how an out particle
	## is never moved and never gives or receives. Break: leave an out
	## particle's amount out of the fill, drop either clause of
	## takes_part, or read a particle's flight after it crossed.
	var s := L.settle_pair(false)
	L.lay(s, 4, H.WATER, LIQUID, [EIGHTH])
	L.lay(s, 4, H.STEAM, GAS, [1000])
	L.lay(s, 7, H.STEAM, GAS, [2000])
	L.lay(s, 7, H.WATER, LIQUID, [EIGHTH])
	L.settle_fields(s)
	var pair := _pair(s, false)
	var part: Array[bool] = []
	var flying: Array[bool] = []
	for i in range(4):
		part.append(pair.takes_part(i))
		flying.append(LiqSettlePair.in_flight(s, i))
	var got: Array = [s.type[4], s.type[7], _view(pair), Array(pair.rho), part, flying, pair.gas_alone]
	var expected: Array = [
		AIR, AIR, [132_072, 133_072, [131_072, 1000], [131_072, 2000], [0, 1], [2, 3]], [16_384, 9],
		[false, false, false, true], [true, true, false, false], false,
	]
	var asserting: Array[int] = [
		_lines("func cross(", "\\bassert\\(.*\\btakes_part\\("), _lines("func swap(", "\\bassert\\(.*\\btakes_part\\("),
		_lines("func pass_amount(", "\\bassert\\(.*\\btakes_part\\("),
	]
	var asserting_expected: Array[int] = [1, 1, 1]
	var ok := got == expected and asserting == asserting_expected
	var msg := "expected [type of a, of b, [fill_a, fill_b, sums_a, sums_b, members of a, of b], rho, takes_part of 0 to 3, in_flight of 0 to 3, gas_alone] = %s and one line of cross, of swap and of pass_amount asserting takes_part %s; got %s, %s" % [
		str(expected), str(asserting_expected), str(got), str(asserting)]
	return H.result("pair_out_particles_count", ok, msg)


static func _test_flight_clauses() -> Dictionary:
	## S4's flight test (design 6.3), each clause on its own: a particle is
	## in flight when its cell is typed AIR, the cell below does not carry
	## it (LiqBuoyancy.carried_below) and the cell below is not typed FLUID.
	## The particle is index 0, an eighth (131_072 q) in a, the upper cell
	## of the vertical fixture, unless said; FLUID_FILL_Q is 524_288.
	##   0  over three eighths (393_216, AIR, room): in flight.
	##   1  one of four eighths in a (524_288: a is FLUID) over an empty
	##      cell: not, by the first clause alone; 2, with a's last particle
	##      a quantum less (524_287: AIR), in flight.
	##   3  over 917_505 q of water, which with it is a quantum over a
	##      cell, b typed AIR by hand (stage 3c cannot: the clause is read
	##      alone): not, carried; 4, over 917_504 q, which it fits exactly,
	##      b typed AIR by hand: in flight.
	##   5  mercury over the 917_505 q of water, b typed AIR by hand: in
	##      flight, since a lighter majority carries nothing; 6, the same
	##      as stage 3c types it (FLUID): not, by the third clause.
	##   7  in a of the horizontal fixture, over the floor: not (carried by
	##      an obstacle).
	##   8  in the last row of a 3x3 grid with no wall (cell 7): not
	##      (carried by the grid's end; no index leaves the grid).
	##   9  over four eighths (524_288: FLUID, with room for it): not, the
	##      film particle is seated by the stage; 10, over 524_287 q (AIR):
	##      in flight, the third clause alone.
	## The types the stages gave are held beside the verdicts, so that each
	## case is the case its line says. Break: drop a clause, test the
	## cell below for full in place of the fit (case 3 flies), or test the
	## particle's own cell for FLUID in place of the cell below.
	var cases: Array[LiquidState] = [
		_column(H.WATER, _eighths(1), H.WATER, _eighths(3)),
		_column(H.WATER, _eighths(4), H.WATER, []),
		_column(H.WATER, _eighths(4, EIGHTH - 1), H.WATER, []),
		_column(H.WATER, _eighths(1), H.WATER, _eighths(7, EIGHTH + 1)),
		_column(H.WATER, _eighths(1), H.WATER, _eighths(7)),
		_column(H.MERCURY, _eighths(1), H.WATER, _eighths(7, EIGHTH + 1)),
		_column(H.MERCURY, _eighths(1), H.WATER, _eighths(7, EIGHTH + 1)),
	]
	var floor_case := L.settle_pair(true)
	L.lay(floor_case, 5, H.WATER, LIQUID, [EIGHTH])
	L.settle_fields(floor_case)
	var edge_case := _open(3, 3)
	L.lay(edge_case, 7, H.WATER, LIQUID, [EIGHTH])
	L.settle_fields(edge_case)
	cases.append(floor_case)
	cases.append(edge_case)
	cases.append(_column(H.WATER, _eighths(1), H.WATER, _eighths(4)))
	cases.append(_column(H.WATER, _eighths(1), H.WATER, _eighths(4, EIGHTH - 1)))
	var types: Array = []
	for k: int in [0, 1, 2, 3, 6, 9, 10]:
		types.append([cases[k].type[4], cases[k].type[7]])
	types.append_array([floor_case.type[5], edge_case.type[7]])
	var types_expected: Array = [[AIR, AIR], [FLUID, AIR], [AIR, AIR], [AIR, FLUID], [AIR, FLUID], [AIR, FLUID], [AIR, AIR], AIR, AIR]
	for k: int in [3, 4, 5]:
		cases[k].type[7] = AIR
	var got: Array[bool] = []
	for state in cases:
		got.append(LiqSettlePair.in_flight(state, 0))
	var expected: Array[bool] = [true, false, true, false, true, true, false, false, false, false, true]
	var ok := got == expected and types == types_expected
	var msg := "expected in_flight of particle 0 in the eleven cases %s, and the types [a, b] the stages gave cases 0, 1, 2, 3, 6, 9 and 10, then a's of case 7 and the particle's of case 8, %s; got %s, %s" % [
		str(expected), str(types_expected), str(got), str(types)]
	return H.result("pair_flight_clauses", ok, msg)


static func _gas_pair(extra_cell: int, extra_sub: int, extra_kind: int, extra_amount: int) -> Array:
	## A horizontal pair of three steam eighths in a (indices 0 to 2) and
	## one in b (3), with one more particle (4) of the given substance,
	## kind and amount in extra_cell, or none when extra_cell is 0, as
	## [gas_alone, loud, takes_part of each particle].
	var s := L.settle_pair(true)
	L.lay(s, 5, H.STEAM, GAS, _eighths(3))
	L.lay(s, 6, H.STEAM, GAS, _eighths(1))
	if extra_cell > 0:
		L.lay(s, extra_cell, extra_sub, extra_kind, [extra_amount])
	L.settle_fields(s)
	var pair := _pair(s, true)
	var part: Array[bool] = []
	for i in range(s.live):
		if s.particle(i, W_AMOUNT) > 0:
			part.append(pair.takes_part(i))
	return [pair.gas_alone, pair.loud, part]


static func _test_gas_alone() -> Dictionary:
	## C11 in S4 and S5 (design 6.3; section 14, item 10): a pair whose
	## every live particle is gas is gas alone, read on the stage's own
	## lists as no live KIND_LIQUID or KIND_SEDIMENT particle in either
	## cell; its gas takes part, and it is run as a loud pair, so that
	## only what relieves a crowded cell is taken. Four steam eighths at
	## rest on the floor, three in a and one in b: gas_alone, loud (no
	## particle moves: the pair is loud for being gas alone), and all four
	## take part. With 1 q of water in a, or in b, or 1 q of sand as
	## sediment in b: not gas alone, not loud, the four gas particles out
	## and the fifth particle taking part. A dead water particle (amount
	## 0) in a is absent: the pair is gas alone still. Break: read gas
	## alone on the fills or on stage 3's dominant substance, count
	## sediment as gas, count a dead particle, or leave gas out whatever
	## the pair holds.
	var got: Array = [
		_gas_pair(0, 0, 0, 0), _gas_pair(5, H.WATER, LIQUID, 1), _gas_pair(6, H.WATER, LIQUID, 1),
		_gas_pair(6, H.SAND, SEDIMENT, 1), _gas_pair(5, H.WATER, LIQUID, 0),
	]
	var out: Array[bool] = [false, false, false, false, true]
	var expected: Array = [
		[true, true, [true, true, true, true]], [false, false, out], [false, false, out], [false, false, out],
		[true, true, [true, true, true, true]],
	]
	var ok := got == expected
	var msg := "expected [gas_alone, loud, takes_part of each live particle] for four steam particles alone, with 1 q of water in a, in b, with 1 q of sediment in b, with a dead water particle in a: %s; got %s" % [
		str(expected), str(got)]
	return H.result("pair_gas_alone", ok, msg)


static func _loud(horizontal: bool, gas_in_a: bool, speeds: Array) -> Array:
	## The fixture with a particle in a (index 0: steam as gas when
	## gas_in_a, else water) and a water eighth in b (1), and, when
	## gas_in_a, a water eighth in a as well (2); speeds is [vel_x, vel_y]
	## of particle 0 and of particle 1. Returns [loud, takes_part of
	## particle 0].
	var s := L.settle_pair(horizontal)
	L.lay(s, _a(s), H.STEAM if gas_in_a else H.WATER, GAS if gas_in_a else LIQUID, [EIGHTH])
	L.lay(s, _b(s, horizontal), H.WATER, LIQUID, [EIGHTH])
	if gas_in_a:
		L.lay(s, _a(s), H.WATER, LIQUID, [EIGHTH])
	for i in range(2):
		var speed: Array = speeds[i]
		var vel_x: int = speed[0]
		var vel_y: int = speed[1]
		s.set_particle(i, W_VEL_X, vel_x)
		s.set_particle(i, W_VEL_Y, vel_y)
	L.settle_fields(s)
	var pair := _pair(s, horizontal)
	return [pair.loud, pair.takes_part(0)]


static func _test_quiet_gate_edge() -> Dictionary:
	## S5 (design 6.3): a pair is loud when any live particle of its two
	## cells, the out ones included, has |vel_x| or |vel_y| at
	## QUIET_SPEED_Q = 16_384 (a quarter of a cell a tick) or more, read
	## once at the pair's start. Two water eighths on the floor of the
	## horizontal fixture, one in each cell:
	##   0  both at 16_383 on both axes, in every sign: quiet;
	##   1  a's at 16_384 on x: loud;  2  a's at 16_384 on y: loud;
	##   3  b's at -16_384 on x: loud (the magnitude);
	##   4  b's at -16_384 on y: loud.
	## An out particle's speed counts: with a's particle steam beside
	## water (out: gas in a pair that holds liquid), 5 at 16_384 on x is
	## loud and 6 at 16_383 on both axes is quiet; and in the vertical
	## fixture a water eighth falling at 16_384 (out: in flight, its cell
	## AIR over an AIR cell with room) makes the pair loud, 7, and at
	## 16_383 does not, 8. Break: compare with > (16_384 reads quiet),
	## read one axis, drop the magnitude, or skip the out particles.
	var q := LiquidConstants.QUIET_SPEED_Q
	var still: Array[int] = [0, 0]
	var got: Array = [
		_loud(true, false, [[q - 1, -(q - 1)], [-(q - 1), q - 1]]),
		_loud(true, false, [[q, 0], still]), _loud(true, false, [[0, q], still]),
		_loud(true, false, [still, [-q, 0]]), _loud(true, false, [still, [0, -q]]),
		_loud(true, true, [[q, 0], still]), _loud(true, true, [[q - 1, q - 1], still]),
		_loud(false, false, [[0, q], still]), _loud(false, false, [[0, q - 1], still]),
	]
	var expected: Array = [
		[false, true], [true, true], [true, true], [true, true], [true, true],
		[true, false], [false, false], [true, false], [false, false],
	]
	var ok := q == 16_384 and got == expected
	var msg := "expected QUIET_SPEED_Q 16384 and [loud, takes_part of a's particle] in the nine cases %s; got %d, %s" % [str(expected), q, str(got)]
	return H.result("pair_quiet_gate_edge", ok, msg)


static func _test_mirror_both_axes() -> Dictionary:
	## S9 (design 6.5): a particle that crosses lands at its mirror across
	## the shared face, pos = 2 * face - 1 - pos on the axis across the
	## face, face = b's column (or row) times POS_ONE; the other position
	## word stays; its velocity and its carry on that axis are zeroed (the
	## seat takes the momentum, as a wall takes it in stage 14's clamp)
	## and those of the other axis kept. The horizontal fixture, b in
	## column 2, face = 2 * 65_536 = 131_072: particle 0 at (100_000,
	## 90_000) in a, velocity (500, -700), carries (5, -7), energy 11, sink
	## credit 77, and a water eighth in b. cross(0): pos_x = 262_143 -
	## 100_000 = 162_143, in column 2; pos_y 90_000; vel_x and carry_x 0;
	## vel_y -700 and carry_y -7; the amount, the energy and the credit
	## untouched. The pair's view follows: fill_a 0 and fill_b 262_144,
	## the one class's sums the same, both particles in b. With vel_x and
	## carry_x set again, cross(0) brings it back to 262_143 - 162_143 =
	## 100_000 with both zeroed again, fills 131_072 each. The vertical
	## fixture, b in row 2, the same face on y: particle 0 at (90_000,
	## 100_000) in a over four water eighths (524_288 q: FLUID with room,
	## so the particle is seated, not in flight). cross(0): pos_y 162_143,
	## pos_x 90_000, vel_y and carry_y 0, vel_x 500 and carry_x 5 kept,
	## fills 0 and 655_360; and back to 100_000, fills 131_072 and
	## 524_288. hh_a is 0 for the horizontal pair and FRAC_ONE for the
	## vertical one. Break: mirror by 2 * face - pos (162_144), zero the
	## other axis or both, leave the carry, or leave the fills as read at
	## the start.
	var rest: Array[int] = [W_AMOUNT, W_ENERGY, W_SINK_CREDIT]
	var got: Array = []
	for horizontal: bool in [true, false]:
		var s := L.settle_pair(horizontal)
		var i := L.add(s, 100_000 if horizontal else 90_000, 90_000 if horizontal else 100_000, 500, -700, H.WATER, LIQUID, EIGHTH, 11)
		s.set_particle(i, W_CARRY_X, 5)
		s.set_particle(i, W_CARRY_Y, -7)
		s.set_particle(i, W_SINK_CREDIT, 77)
		L.lay(s, _b(s, horizontal), H.WATER, LIQUID, _eighths(1 if horizontal else 4))
		L.settle_fields(s)
		var pair := _pair(s, horizontal)
		var there: Array = [pair.hh_a, pair.takes_part(i)]
		pair.cross(i)
		there.append_array([_words(s, i, MOVED), _words(s, i, rest), pair.side_of(i), pair.fill_a, pair.fill_b, Array(pair.sums_a), Array(pair.sums_b)])
		s.set_particle(i, W_VEL_X, 500)
		s.set_particle(i, W_VEL_Y, -700)
		s.set_particle(i, W_CARRY_X, 5)
		s.set_particle(i, W_CARRY_Y, -7)
		pair.cross(i)
		there.append_array([_words(s, i, MOVED), pair.side_of(i), pair.fill_a, pair.fill_b])
		got.append(there)
	var expected: Array = [
		[0, true, [162_143, 90_000, 0, -700, 0, -7], [131_072, 11, 77], 1, 0, 262_144, [0], [262_144],
			[100_000, 90_000, 0, -700, 0, -7], 0, 131_072, 131_072],
		[FRAC_ONE, true, [90_000, 162_143, 500, 0, 5, 0], [131_072, 11, 77], 1, 0, 655_360, [0], [655_360],
			[90_000, 100_000, 500, 0, 5, 0], 0, 131_072, 524_288],
	]
	var ok := got == expected
	var msg := "expected, for the horizontal pair and then the vertical one, [hh_a, takes_part, the words pos_x, pos_y, vel_x, vel_y, carry_x, carry_y after a crossing, the amount, energy and credit, the side, fill_a, fill_b, sums_a, sums_b, the six words after crossing back, the side, fill_a, fill_b] = %s; got %s" % [
		str(expected), str(got)]
	return H.result("pair_mirror_both_axes", ok, msg)


static func _crossed(s: LiquidState, pair: LiqSettlePair, word: int, twice: bool) -> Array:
	## Every particle of the state crossed once in index order (and, with
	## twice, once more): [the word after the first crossings, the sides
	## then, the word after the second crossings].
	var once: Array[int] = []
	var sides: Array[int] = []
	var again: Array[int] = []
	for i in range(s.live):
		pair.cross(i)
		once.append(s.particle(i, word))
		sides.append(pair.side_of(i))
	if twice:
		for i in range(s.live):
			pair.cross(i)
			again.append(s.particle(i, word))
	return [once, sides, again]


static func _test_mirror_at_the_face_quantum() -> Dictionary:
	## Plan Review Focus (S9, design 6.5): the mirror of a place in one
	## cell of the pair is a place in the other, to the quantum, and the
	## pair asserts it; on a grid with no wall ring the far quantum is the
	## grid's own end. In the walled horizontal fixture (face = 131_072,
	## the pair spans x 65_536 to 196_607), four particles at 131_071
	## (face - 1, in a), 131_072 (face, in b), 65_536 (a's first quantum)
	## and 196_607 (b's last) cross to 262_143 less each: 131_072, 131_071,
	## 196_607 and 65_536, each in the other cell. In the walled vertical
	## fixture the same four on y, a quarter of a cell each so that a, at
	## 524_288 q, is FLUID and its two particles are not in flight: the
	## same figures. On a 2x1 grid with no wall (a = 0, b = 1, face =
	## 65_536, below every cell the grid's end): x = 0, the grid's first
	## quantum, crosses to 131_071, its last, and back; 65_535 to 65_536
	## and back. On a 1x2 grid with no wall (a = 0 over b = 1, face =
	## 65_536), two particles in b, which the grid's end carries: y =
	## 131_071 crosses to 0 and back, and 65_536 to 65_535 and back. No
	## crossing leaves the pair or the grid. Break: mirror by 2 * face -
	## pos (face - 1 lands on face + 1, and the grid's first quantum a
	## quantum past its end) or by 2 * face - 2 - pos (face - 1 stays
	## where it is).
	var wide := L.settle_pair(true)
	for x: int in [131_071, 131_072, 65_536, 196_607]:
		L.add(wide, x, 98_304, 0, 0, H.WATER, LIQUID, EIGHTH, 0)
	L.settle_fields(wide)
	var tall := L.settle_pair(false)
	for y: int in [131_071, 131_072, 65_536, 196_607]:
		L.add(tall, 98_304, y, 0, 0, H.WATER, LIQUID, 2 * EIGHTH, 0)
	L.settle_fields(tall)
	var row := _open(2, 1)
	for x: int in [0, 131_071, 65_535, 65_536]:
		L.add(row, x, 30_000, 0, 0, H.WATER, LIQUID, EIGHTH, 0)
	L.settle_fields(row)
	var column := _open(1, 2)
	for y: int in [131_071, 65_536]:
		L.add(column, 30_000, y, 0, 0, H.WATER, LIQUID, EIGHTH, 0)
	L.settle_fields(column)
	var got: Array = [
		_crossed(wide, _pair(wide, true), W_POS_X, false), _crossed(tall, _pair(tall, false), W_POS_Y, false),
		_crossed(row, LiqSettlePair.new(row, 0, 1, true), W_POS_X, true),
		_crossed(column, LiqSettlePair.new(column, 0, 1, false), W_POS_Y, true),
	]
	var expected: Array = [
		[[131_072, 131_071, 196_607, 65_536], [1, 0, 1, 0], []], [[131_072, 131_071, 196_607, 65_536], [1, 0, 1, 0], []],
		[[131_071, 0, 65_536, 65_535], [1, 0, 1, 0], [0, 131_071, 65_535, 65_536]],
		[[0, 65_535], [0, 0], [131_071, 65_536]],
	]
	var asserted := _lines("func cross(", "\\bassert\\(.*\\bcell_of_particle\\(")
	var ok := got == expected and asserted == 1
	var msg := "expected [the crossed word of each particle, its side, the word after crossing back] in the walled horizontal and vertical fixtures and on the open 2x1 and 1x2 grids %s, and one line of cross asserting the cell it lands in; got %s, %d line(s)" % [
		str(expected), str(got), asserted]
	return H.result("pair_mirror_at_the_face_quantum", ok, msg)


static func _test_swap_positions() -> Dictionary:
	## S9 (design 6.5): a swap exchanges the two particles' positions,
	## both words, and each has its velocity and its carry zeroed on the
	## axis across the face. The horizontal fixture: mercury 131_072 q
	## (index 0) at (70_000, 80_000) in a, velocity (300, -400), carries
	## (3, -4); water 100_000 q (1) at (150_000, 120_000) in b, velocity
	## (-600, 800), carries (-6, 8). swap(0, 1): particle 0 is at
	## (150_000, 120_000) and particle 1 at (70_000, 80_000), the y words
	## exchanged with the x (a mirror would keep them and land on 192_143
	## and 112_143); vel_x and carry_x are 0 on both, vel_y and carry_y
	## kept. The pair's view follows: rho = [221_184, 16_384], sums_a from
	## [131_072, 0] to [0, 100_000], sums_b from [0, 100_000] to [131_072,
	## 0], the fills 100_000 and 131_072, members [1] and [0]. swap(1, 0),
	## the particles named the other way round, exchanges them back, the
	## x words zeroed still. The vertical fixture: the mercury at (70_000,
	## 80_000) in a; the water at (120_000, 150_000) in b with four water
	## eighths beside it (624_288 q: FLUID with room, so the mercury is
	## seated). swap(0, 1): the places exchanged, vel_y and carry_y 0 on
	## both, vel_x and carry_x kept; fill_a 100_000, fill_b 624_288 -
	## 100_000 + 131_072 = 655_360, sums_b = [131_072, 524_288]. Break:
	## mirror the two in place of the exchange, exchange one word, seat
	## one particle of the two, or move one class's sum alone.
	var got: Array = []
	for horizontal: bool in [true, false]:
		var s := L.settle_pair(horizontal)
		var i := L.add(s, 70_000, 80_000, 300, -400, H.MERCURY, LIQUID, EIGHTH, 0)
		var j := L.add(s, 150_000 if horizontal else 120_000, 120_000 if horizontal else 150_000, -600, 800, H.WATER, LIQUID, 100_000, 0)
		s.set_particle(i, W_CARRY_X, 3)
		s.set_particle(i, W_CARRY_Y, -4)
		s.set_particle(j, W_CARRY_X, -6)
		s.set_particle(j, W_CARRY_Y, 8)
		if not horizontal:
			L.lay(s, _b(s, false), H.WATER, LIQUID, _eighths(4))
		L.settle_fields(s)
		var pair := _pair(s, horizontal)
		var there: Array = [Array(pair.rho), Array(pair.sums_a), Array(pair.sums_b)]
		pair.swap(i, j)
		there.append_array([_words(s, i, MOVED), _words(s, j, MOVED), pair.fill_a, pair.fill_b, Array(pair.sums_a), Array(pair.sums_b),
			pair.side_of(i), pair.side_of(j), Array(pair.members(0))])
		pair.swap(j, i)
		there.append_array([_words(s, i, MOVED), _words(s, j, MOVED), pair.fill_a, pair.fill_b])
		got.append(there)
	var expected: Array = [
		[[221_184, 16_384], [131_072, 0], [0, 100_000],
			[150_000, 120_000, 0, -400, 0, -4], [70_000, 80_000, 0, 800, 0, 8], 100_000, 131_072, [0, 100_000], [131_072, 0], 1, 0, [1],
			[70_000, 80_000, 0, -400, 0, -4], [150_000, 120_000, 0, 800, 0, 8], 131_072, 100_000],
		[[221_184, 16_384], [131_072, 0], [0, 624_288],
			[120_000, 150_000, 300, 0, 3, 0], [70_000, 80_000, -600, 0, -6, 0], 100_000, 655_360, [0, 100_000], [131_072, 524_288], 1, 0, [1],
			[70_000, 80_000, 300, 0, 3, 0], [120_000, 150_000, -600, 0, -6, 0], 131_072, 624_288],
	]
	var ok := got == expected
	var msg := "expected, for the horizontal pair and then the vertical one, [rho, sums_a, sums_b, then after swap(0, 1) the six motion words of 0 and of 1, fill_a, fill_b, sums_a, sums_b, the sides of 0 and 1, the members of a, then after swap(1, 0) the six words of each and the fills] = %s; got %s" % [
		str(expected), str(got)]
	return H.result("pair_swap_positions", ok, msg)


static func _test_pass_amount_proportion() -> Dictionary:
	## S14 (design 6.6; N6): d of the giver's amount passes to the
	## receiver with E * d / A of its energy and of each of its two solute
	## amounts, A its amount before, floored, the remainder staying with
	## the giver; no other word of either particle changes: a share moves
	## no particle. The horizontal fixture, both particles water carrying
	## iron in solute slot a (one key): the giver (index 0) in a at
	## (80_000, 80_000), velocity (100, -200), carries (1, -2), credit 300,
	## amount 200_000 q, energy 1001, solute amounts 7 and 0; the receiver
	## (1) in b at (150_000, 100_000), velocity (-300, 400), carries (-3,
	## 4), credit -500, amount 300_000 q, energy 40, solute amount 2.
	## pass_amount(0, 1, 50_000): 1001 * 50_000 / 200_000 = 250.25, so 250
	## of the energy passes and 751 stays; 7 * 50_000 / 200_000 = 1.75, so
	## 1 of the solute passes and 6 stays; the giver holds 150_000 q and
	## the receiver 350_000 q, energy 290, solute 3. The fills and the one
	## class's sums follow, 150_000 and 350_000. Then d the whole amount,
	## pass_amount(0, 1, 150_000): everything passes, 751 and 6, the
	## receiver holding 500_000 q, energy 1041 (1001 + 40: nothing lost)
	## and solute 9; the giver is dead, amount, energy and solute 0, its
	## other words as they were, and it is absent: a has no member and
	## fill_a is 0. Inside one cell (an exchange with change's receiver
	## may stand beside its giver when the remainder passes): the plain
	## fixture's a with water of 200_000 q, energy 999, ash in slot b at 5,
	## and water of 100_000 q of the same key, over 131_072 q in b;
	## pass_amount(0, 1, 60_000): 999 * 60_000 / 200_000 = 299.7, so 299
	## passes and 700 stays; 5 * 60_000 / 200_000 = 1.5, so 1 passes and 4
	## stays; the amounts are 140_000 and 160_000 and the fills stand at
	## 300_000 and 131_072. Break: round to the nearest (the solute passes
	## 2), divide by the receiver's amount, leave a solute slot behind,
	## move a position, a velocity or a credit with the share, or count
	## the dead giver.
	var s := L.settle_pair(true)
	var giver := L.add(s, 80_000, 80_000, 100, -200, H.WATER, LIQUID, 200_000, 1001)
	var receiver := L.add(s, 150_000, 100_000, -300, 400, H.WATER, LIQUID, 300_000, 40)
	var extra: Array = [[giver, 7, 1, -2, 300], [receiver, 2, -3, 4, -500]]
	for row: Array in extra:
		var i: int = row[0]
		s.set_particle(i, W_SOLUTE_A, H.IRON)
		s.set_particle(i, W_SOLUTE_AMT_A, row[1])
		s.set_particle(i, W_CARRY_X, row[2])
		s.set_particle(i, W_CARRY_Y, row[3])
		s.set_particle(i, W_SINK_CREDIT, row[4])
	L.settle_fields(s)
	var pair := _pair(s, true)
	var same_key := pair.key_of(giver) == pair.key_of(receiver)
	pair.pass_amount(giver, receiver, 50_000)
	var part: Array = [_all_words(s, giver), _all_words(s, receiver), _view(pair)]
	pair.pass_amount(giver, receiver, 150_000)
	var whole: Array = [_all_words(s, giver), _all_words(s, receiver), _view(pair)]
	var part_expected: Array = [
		[80_000, 80_000, 100, -200, H.WATER, LIQUID, 150_000, 751, H.IRON, 6, 0, 0, 1, -2, 300, 0],
		[150_000, 100_000, -300, 400, H.WATER, LIQUID, 350_000, 290, H.IRON, 3, 0, 0, -3, 4, -500, 0],
		[150_000, 350_000, [150_000], [350_000], [0], [1]],
	]
	var whole_expected: Array = [
		[80_000, 80_000, 100, -200, H.WATER, LIQUID, 0, 0, H.IRON, 0, 0, 0, 1, -2, 300, 0],
		[150_000, 100_000, -300, 400, H.WATER, LIQUID, 500_000, 1041, H.IRON, 9, 0, 0, -3, 4, -500, 0],
		[0, 500_000, [0], [500_000], [], [1]],
	]
	var t := L.settle_pair(true)
	L.lay(t, 5, H.WATER, LIQUID, [200_000, 100_000])
	L.lay(t, 6, H.WATER, LIQUID, [EIGHTH])
	t.set_particle(0, W_ENERGY, 999)
	for i in range(2):
		t.set_particle(i, W_SOLUTE_B, H.ASH)
	t.set_particle(0, W_SOLUTE_AMT_B, 5)
	L.settle_fields(t)
	var beside := _pair(t, true)
	beside.pass_amount(0, 1, 60_000)
	var shared: Array[int] = [W_AMOUNT, W_ENERGY, W_SOLUTE_AMT_A, W_SOLUTE_AMT_B]
	var inside: Array = [_words(t, 0, shared), _words(t, 1, shared), _view(beside)]
	var inside_expected: Array = [[140_000, 700, 0, 4], [160_000, 299, 0, 1], [300_000, 131_072, [300_000], [131_072], [0, 1], [2]]]
	var ok := same_key and part == part_expected and whole == whole_expected and inside == inside_expected
	var msg := "expected giver and receiver of one key, [the giver's sixteen words, the receiver's, [fill_a, fill_b, sums_a, sums_b, members of a, of b]] after 50000 of 200000 passed %s and after the remaining 150000 passed %s, and inside one cell [amount, energy and the two solute amounts of giver and of receiver, the pair's view] after 60000 of 200000 passed %s; got %s, %s, %s, %s" % [
		str(part_expected), str(whole_expected), str(inside_expected), str(same_key), str(part), str(whole), str(inside)]
	return H.result("pair_pass_amount_proportion", ok, msg)


static func _test_fill_is_a_word() -> Dictionary:
	## The range row of N1 (design 7.3; exact T3): a cell's fill, summed by
	## the stage over its list, fits a positive signed word, and the stage
	## asserts its own sums as stage 3 asserts fill_all. LiqSettlePotential.
	## fill_fits is the predicate, N1's one statement (ruling R181: the
	## gravity guard reads it too): 0 and 2^31 - 1 = 2_147_483_647 fit, 2^31
	## and -1 do not.
	## sums_fit holds a cell's class sums to it: each sum is 0 or more and
	## together they are the fill, a word, so each is a word (the premise
	## LiqSettlePotential.slope's bound N4 stands on); densest_first holds
	## the class densities strictly decreasing, the order slope reads them
	## in. _hold asserts sums_fit for each cell, and the pair calls it
	## where it forms the sums and the fills, at its start and at the end
	## of each way of applying; _init asserts densest_first where it forms
	## rho. The edge is driven on a pair: 2047 particles of a whole cell
	## (2^20 q) and one of 2^20 - 1 q in a give fill_a = 2047 * 1_048_576 +
	## 1_048_575 = 2_147_483_647 exactly, the largest fill a word holds,
	## and the pair is formed with every one of the 2048 a member; one
	## quantum more in a would stop it on the assert. (The fields are left
	## 0 here: the pair on the floor reads no fill of stage 3's.) Break:
	## let fill_fits take 2^31, sum a fill into a word that wraps, or drop
	## an assert.
	var fits: Array[bool] = [
		LiqSettlePotential.fill_fits(0), LiqSettlePotential.fill_fits(WORD_MAX), LiqSettlePotential.fill_fits(WORD_MAX + 1), LiqSettlePotential.fill_fits(-1),
		LiqSettlePair.sums_fit(PackedInt64Array([1, 2]), 3), LiqSettlePair.sums_fit(PackedInt64Array([1, 2]), 4),
		LiqSettlePair.sums_fit(PackedInt64Array([-1, 4]), 3), LiqSettlePair.sums_fit(PackedInt64Array([WORD_MAX]), WORD_MAX),
		LiqSettlePair.sums_fit(PackedInt64Array([WORD_MAX, 1]), WORD_MAX + 1), LiqSettlePair.sums_fit(PackedInt64Array(), 0),
		LiqSettlePair.densest_first(PackedInt64Array([3, 2, 1])), LiqSettlePair.densest_first(PackedInt64Array([3, 3, 1])),
		LiqSettlePair.densest_first(PackedInt64Array([1, 2])), LiqSettlePair.densest_first(PackedInt64Array([5])),
		LiqSettlePair.densest_first(PackedInt64Array()),
	]
	var fits_expected: Array[bool] = [true, true, false, false, true, false, false, true, false, true, true, false, false, true, true]
	var s := L.settle_pair(true)
	for k in range(2048):
		L.add(s, 98_304, 98_304, 0, 0, H.WATER, LIQUID, FRAC_ONE if k < 2047 else FRAC_ONE - 1, 0)
	L.add(s, 163_840, 98_304, 0, 0, H.WATER, LIQUID, 1, 0)
	LiqCellLists.run(s)
	var pair := _pair(s, true)
	var edge: Array = [pair.fill_a, Array(pair.sums_a), pair.fill_b, pair.members(0).size(), pair.takes_part(0)]
	var edge_expected: Array = [WORD_MAX, [WORD_MAX], 1, 2048, true]
	var asserting: Array[int] = [
		_lines("func _hold(", "\\bassert\\(.*\\bsums_fit\\("), _lines("static func sums_fit(", "\\bLiqSettlePotential\\.fill_fits\\("),
		_lines("func _init(", "\\b_hold\\(\\)"), _lines("func cross(", "\\b_hold\\(\\)"), _lines("func swap(", "\\b_hold\\(\\)"),
		_lines("func pass_amount(", "\\b_hold\\(\\)"), _lines("func _init(", "\\bassert\\(.*\\bdensest_first\\("),
	]
	var asserting_expected: Array[int] = [2, 1, 1, 1, 1, 1, 1]
	var ok := fits == fits_expected and edge == edge_expected and asserting == asserting_expected
	var msg := "expected fill_fits of [0, 2^31 - 1, 2^31, -1], sums_fit of [[1, 2] in 3, [1, 2] in 4, [-1, 4] in 3, [2^31 - 1] in it, [2^31 - 1, 1] in 2^31, none in 0] and densest_first of [[3, 2, 1], [3, 3, 1], [1, 2], [5], none] = %s, [fill_a, sums_a, fill_b, a's members, takes_part] at the edge %s, and the asserting lines [_hold's two of sums_fit, sums_fit's of fill_fits, _hold called by _init, cross, swap and pass_amount, _init's of densest_first] = %s; got %s, %s, %s" % [
		str(fits_expected), str(edge_expected), str(asserting_expected), str(fits), str(edge), str(asserting)]
	return H.result("pair_fill_is_a_word", ok, msg)


static func _test_carried_fit_edge() -> Dictionary:
	## The fit test is the support test (design 6.1; S16 of 6.10):
	## LiqBuoyancy.carried_below reads "the particle does not fit the
	## cell below", fill_all[below] + amount > FRAC_ONE, where until the
	## settling plan's wire-in it read "the cell below is full",
	## fill_all[below] >= FRAC_ONE; the other clauses stand. It is the
	## one source of the test: the settle stage's flight gate (S4), stage
	## 13 and stage 14 (R25), the sinking clause of the support rule and
	## through it stage 3b's mass all read it. The particle is index 0 in
	## a, the upper cell of the vertical fixture, an eighth (131_072 q)
	## unless said; each case reads carried_below:
	##   0  over 917_504 q of water, exactly its room (917_504 + 131_072 =
	##      1_048_576): not carried;
	##   1  over 917_505 q, one quantum less room: carried (the full test
	##      read it in free fall: the stage's own rest state, a pool's
	##      cells a fraction under a cell, 6.1);
	##   2  over a full cell, 1_048_576 q: carried;
	##   3  mercury over 917_505 q of water: not carried, a lighter
	##      majority carries nothing; 4, mercury over 917_505 q of mercury:
	##      carried (a majority as dense carries);
	##   5  a quarter of a cell, 262_144 q, over 786_432 q, exactly its
	##      room: not carried; 6, over 786_433 q: carried; 7, an eighth
	##      over the same 786_433 q: not carried (the amount read is the
	##      particle's own);
	##   8  in a of the horizontal fixture, over the floor: carried; 9,
	##      in the last row of a 3x3 grid with no wall: carried (the
	##      grid's end).
	## Break: compare with >= (case 0 reads carried), leave the amount out
	## (the full test: cases 1, 4 and 6 read not carried), read another
	## particle's amount (case 7), or drop the density clause (case 3).
	var cases: Array[LiquidState] = [
		_column(H.WATER, _eighths(1), H.WATER, _eighths(7)),
		_column(H.WATER, _eighths(1), H.WATER, _eighths(7, EIGHTH + 1)),
		_column(H.WATER, _eighths(1), H.WATER, _eighths(8)),
		_column(H.MERCURY, _eighths(1), H.WATER, _eighths(7, EIGHTH + 1)),
		_column(H.MERCURY, _eighths(1), H.MERCURY, _eighths(7, EIGHTH + 1)),
		_column(H.WATER, [2 * EIGHTH], H.WATER, _eighths(6)),
		_column(H.WATER, [2 * EIGHTH], H.WATER, _eighths(6, EIGHTH + 1)),
		_column(H.WATER, _eighths(1), H.WATER, _eighths(6, EIGHTH + 1)),
	]
	var floor_case := L.settle_pair(true)
	L.lay(floor_case, 5, H.WATER, LIQUID, [EIGHTH])
	L.settle_fields(floor_case)
	var edge_case := _open(3, 3)
	L.lay(edge_case, 7, H.WATER, LIQUID, [EIGHTH])
	L.settle_fields(edge_case)
	cases.append(floor_case)
	cases.append(edge_case)
	var fills: Array[int] = []
	for k in range(8):
		fills.append(cases[k].fill_all[7])
	var fills_expected: Array[int] = [917_504, 917_505, 1_048_576, 917_505, 917_505, 786_432, 786_433, 786_433]
	var got: Array[bool] = []
	for state in cases:
		got.append(LiqBuoyancy.carried_below(state, 0))
	var expected: Array[bool] = [false, true, true, false, true, false, true, false, true, true]
	var ok := got == expected and fills == fills_expected
	var msg := "expected carried_below of particle 0 in the ten cases %s over the fills %s of the first eight; got %s over %s" % [
		str(expected), str(fills_expected), str(got), str(fills)]
	return H.result("buoyancy_carried_fit_edge", ok, msg)
