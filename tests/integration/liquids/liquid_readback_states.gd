class_name LiquidReadbackStates
extends RefCounted
## States laid by hand for the boundary's readback (liquids design
## 2026-11-02, sections 3 step 1, 6.4 and 7.2; bounds B1, B3 and B5; exact
## P3, S1 and S4; plan Task 21a), one for each law of the twin's merge
## (LiqMerge) that no scene of LiquidParityScenes stands on: a scene's
## cells hold a key or two, no solute and no overflow, and its faces are
## capped. Each case is a state the twin's merge takes, so that the
## device's readback can be held to the twin's on it:
##   keys_past_the_slots     a cell of six keys and one of five, laid out
##                           of order: the slots in substance order then
##                           kind order, the fifth and later keys to the
##                           overflow list, cell by cell; a cell of
##                           exactly four keys, and a substance in all
##                           three kinds;
##   escaped_in_many_cells   the escaped sums in several cells and several
##                           substances, among them the first and the last
##                           entry of the grid, an entry whose high energy
##                           word alone is not 0, one at the ends of a
##                           word and one whose amount is negative: the
##                           list, cell ascending then substance ascending;
##                           and the changed word behind the flag set;
##   spigot_sums_and_flag    the spigot's sums and its substance with the
##                           spigot off, the flag at 1 and the changed
##                           word of the flag itself set: the readback's
##                           changed is the other word, clear;
##   two_solute_ids          keys whose particles bring two solute ids in
##                           every order, the first id through a second
##                           slot, the second through a later particle and
##                           through the first claimer itself, one id
##                           alone, and a dead particle whose ids claim
##                           nothing: the two sums, and the slot's ranking
##                           by id;
##   three_solute_ids        a third id in a key: the particle that brings
##                           it is logged whole, and so is one that brings
##                           two new ids while one sum is free; a key
##                           whose second sum is never claimed; the
##                           overflow list in particle order with a fifth
##                           key after it;
##   sums_past_a_word        an energy sum of a slot and of a fifth key
##                           past 2^32, and an amount sum near 2^31;
##   velocity_at_a_words_ends
##                           faces at both ends of a word and odd sums of
##                           both signs: the mean in two words, by
##                           orientation;
##   lists_at_their_room     both lists filled to their last entry, the
##                           overflow list by fifth keys: a readback the
##                           buffer still holds whole;
##   logged_at_the_room      the overflow list filled to its last entry
##                           by logged particles;
##   escaped_past_the_room   more escaped entries than the list holds;
##   overflow_past_the_room  more overflow entries than the list holds:
##                           the readback that is not whole;
##   a_crowded_cell          the 4_096 particles of a 16 by 16 pool in one
##                           cell, of five keys with solutes on some and a
##                           third id on a few;
##   claims_at_their_edges   three keys, each for one line of the solute
##                           claims (Task 21a's fix round 1, the review's
##                           I1): a particle whose two slots carry one id
##                           other than the first makes the second claim; a
##                           dead particle that would make it is passed
##                           over; an empty slot adds nothing whatever its
##                           amount word holds;
##   signs_below_zero        amount sums, solute sums and solute ids below
##                           0 and at a word's ends: the high word of each
##                           two-word column of a slot is its sign (the
##                           review's M3; the twin takes such a state, it
##                           asserts only that a sum fits a word).
## Not a test: no test_ prefix. cases() builds them; the unit suite
## (tests/unit/test_liquid_readback.gd) derives what the twin makes of
## each by hand and holds the device's road, written out in GDScript
## (LiquidReadbackPack), to the twin on every one, and the windowed parity
## (test_liquid_parity_readback.gd) holds the device to the twin on them.

const L := preload("res://tests/unit/liquid_test_helpers.gd")
const H := preload("res://tests/unit/cell_test_helpers.gd")

const POS_ONE := FixedMath.POS_ONE
const HALF := FixedMath.POS_ONE / 2
const LIQUID := LiquidConstants.KIND_LIQUID
const GAS := LiquidConstants.KIND_GAS
const SEDIMENT := LiquidConstants.KIND_SEDIMENT
const I32_MAX := LiquidMath.I32_MAX
const I32_MIN := LiquidMath.I32_MIN
## The cases whose lists pass their room: the readback buffer does not
## hold them whole.
const NOT_WHOLE: PackedStringArray = ["escaped_past_the_room", "overflow_past_the_room"]
## The crowded cell's grid and its keys, [substance, kind] each, a
## particle's key by its index modulo five.
const CROWD := 16
const CROWD_KEYS: Array[Array] = [[H.WATER, LIQUID], [H.MERCURY, LIQUID], [H.STEAM, GAS], [H.SAND, SEDIMENT], [H.ASH, SEDIMENT]]


static func cases() -> Array[Dictionary]:
	## The cases, {name, state} each.
	return [
		{"name": "keys_past_the_slots", "state": keys_past_the_slots()},
		{"name": "escaped_in_many_cells", "state": escaped_in_many_cells()},
		{"name": "spigot_sums_and_flag", "state": spigot_sums_and_flag()},
		{"name": "two_solute_ids", "state": two_solute_ids()},
		{"name": "three_solute_ids", "state": three_solute_ids()},
		{"name": "sums_past_a_word", "state": sums_past_a_word()},
		{"name": "velocity_at_a_words_ends", "state": velocity_at_a_words_ends()},
		{"name": "lists_at_their_room", "state": lists_at_their_room()},
		{"name": "logged_at_the_room", "state": logged_at_the_room()},
		{"name": "escaped_past_the_room", "state": escaped_past_the_room()},
		{"name": "overflow_past_the_room", "state": overflow_past_the_room()},
		{"name": "a_crowded_cell", "state": a_crowded_cell()},
		{"name": "claims_at_their_edges", "state": claims_at_their_edges()},
		{"name": "signs_below_zero", "state": signs_below_zero()},
	]


static func blank(width: int, height: int) -> LiquidState:
	## A width by height state with the fixture's substance table (nine
	## ids) and nothing else: no obstacle, no particle.
	var s := LiquidState.new(width, height, L.props().size())
	s.set_substance_table(L.props())
	return s


static func put(s: LiquidState, cell: int, sub: int, kind: int, amount: int, energy: int, solutes: Array[int] = []) -> int:
	## Appends a particle at the middle of `cell`, at rest, with the given
	## key, amount and energy and, when four words are given, its solute
	## words [id a, amount a, id b, amount b]; returns its index.
	var i := L.add(s, (cell % s.width) * POS_ONE + HALF, (cell / s.width) * POS_ONE + HALF, 0, 0, sub, kind, amount, energy)
	if solutes.size() == 4:
		var base := i * LiquidConstants.PARTICLE_WORDS
		s.particles[base + LiquidConstants.W_SOLUTE_A] = solutes[0]
		s.particles[base + LiquidConstants.W_SOLUTE_AMT_A] = solutes[1]
		s.particles[base + LiquidConstants.W_SOLUTE_B] = solutes[2]
		s.particles[base + LiquidConstants.W_SOLUTE_AMT_B] = solutes[3]
	return i


static func raw(s: LiquidState, cell: int, sub: int, kind: int, amount: int, energy: int, solutes: Array[int]) -> int:
	## A particle as put appends it, with an amount word set behind the
	## append, whose assert holds an amount to a cell: an uploaded amount
	## is any word, a negative one too.
	var i := put(s, cell, sub, kind, 1, energy, solutes)
	s.particles[i * LiquidConstants.PARTICLE_WORDS + LiquidConstants.W_AMOUNT] = amount
	return i


static func escape(s: LiquidState, cell: int, sub: int, amount: int, energy_hi: int, energy_lo: int) -> void:
	## Sets the escaped sums of (cell, sub) to the given words.
	var at := cell * s.sub_cap + sub
	s.escaped_amount[at] = amount
	s.escaped_energy_hi[at] = energy_hi
	s.escaped_energy_lo[at] = energy_lo


static func keys_past_the_slots() -> LiquidState:
	## 3x3. Cell 4 holds six keys, laid out of order with water as a liquid
	## twice: sorted by substance then kind they are sand as sediment (2,
	## 2), ash as sediment (3, 2), water as liquid (4, 0), water as gas (4,
	## 1), steam as gas (5, 1) and mercury as liquid (8, 0): the first four
	## take the slots and the last two go to the overflow list. Cell 7
	## holds five liquids, ids 2 to 6: iron, id 6, is its fifth key. Cell 0
	## holds exactly four keys and cell 8 water in all three kinds, laid as
	## sediment, liquid, gas.
	var s := blank(3, 3)
	put(s, 4, H.MERCURY, LIQUID, 10, 1)
	put(s, 4, H.WATER, GAS, 20, 2)
	put(s, 4, H.SAND, SEDIMENT, 30, 3)
	put(s, 4, H.WATER, LIQUID, 40, 4)
	put(s, 4, H.STEAM, GAS, 50, 5)
	put(s, 4, H.ASH, SEDIMENT, 60, 6)
	put(s, 4, H.WATER, LIQUID, 41, 7)
	for sub: int in [H.IRON, H.STEAM, H.SAND, H.WATER, H.ASH]:
		put(s, 7, sub, LIQUID, 100 + sub, 200 + sub)
	for sub: int in [H.MERCURY, H.AIR, H.GRAVEL, H.SAND]:
		put(s, 0, sub, LIQUID, 300 + sub, 400 + sub)
	put(s, 8, H.WATER, SEDIMENT, 3, 30)
	put(s, 8, H.WATER, LIQUID, 1, 10)
	put(s, 8, H.WATER, GAS, 2, 20)
	return s


static func escaped_in_many_cells() -> LiquidState:
	## 3x3 with one particle and seven escaped entries, set out of order:
	## the grid's first cell with steam and, high word alone, mercury; cell
	## 3 at the empty id 0; cell 4 with steam at the ends of a word (an
	## amount of 2^31 - 1, an energy of (2^31 - 1) * 2^32 + (2^32 - 1));
	## cell 5 with a negative amount; and the grid's last cell with air,
	## whose amount is 0 and low energy word 9, and with the last id,
	## mercury. The flag is 0 and the changed word behind it, changed[1],
	## is set: the previous substep moved something.
	var s := blank(3, 3)
	put(s, 1, H.WATER, LIQUID, 131_072, 600_064)
	escape(s, 8, H.MERCURY, 1, 0, 1)
	escape(s, 4, H.STEAM, I32_MAX, I32_MAX, -1)
	escape(s, 0, H.MERCURY, 0, 3, 0)
	escape(s, 8, H.AIR, 0, 0, 9)
	escape(s, 3, 0, 5, 0, 0)
	escape(s, 5, H.SAND, -7, 0, 0)
	escape(s, 0, H.STEAM, 100, 0, 7)
	s.changed = PackedInt32Array([0, 1])
	return s


static func spigot_sums_and_flag() -> LiquidState:
	## 3x3 with two particles in one cell, the spigot off with mercury as
	## its substance and the tick's sums 123_456 of amount and 789 of
	## energy. The flag is 1 and the changed word of the flag itself,
	## changed[1], is set: the readback's changed is changed[1 - flag] =
	## changed[0], clear.
	var s := blank(3, 3)
	put(s, 4, H.MERCURY, LIQUID, 65_536, 133_664)
	put(s, 4, H.MERCURY, LIQUID, 65_536, 133_664)
	s.spigot["substance"] = H.MERCURY
	s.spigot_amount = 123_456
	s.spigot_energy = 789
	s.flag = 1
	s.changed = PackedInt32Array([0, 1])
	return s


static func two_solute_ids() -> LiquidState:
	## 3x3, three keys with solutes, no third id anywhere.
	## Cell 4, water as liquid, particles 0 to 6: a dead one with the ids
	## (9, 8), which claims nothing; a live one with no solute; (0, 7): the
	## key's first id is 7, through its second slot; (5, 0): its second id
	## is 5; then (7, 5), (5, 5) and (5, 7), each fitting the two.
	## Cell 4, mercury as liquid, particles 7 and 8: (3, 6), the first
	## claimer bringing both ids, then (6, 0).
	## Cell 0, water as gas, particles 9 and 10: (2, 0) and (2, 2), one id
	## alone.
	var s := blank(3, 3)
	put(s, 4, H.WATER, LIQUID, 0, 999, [9, 90, 8, 80])
	put(s, 4, H.WATER, LIQUID, 10, 1)
	put(s, 4, H.WATER, LIQUID, 11, 1, [0, 0, 7, 70])
	put(s, 4, H.WATER, LIQUID, 12, 1, [5, 50, 0, 0])
	put(s, 4, H.WATER, LIQUID, 13, 1, [7, 71, 5, 51])
	put(s, 4, H.WATER, LIQUID, 14, 1, [5, 52, 5, 53])
	put(s, 4, H.WATER, LIQUID, 15, 1, [5, 54, 7, 72])
	put(s, 4, H.MERCURY, LIQUID, 20, 2, [3, 30, 6, 60])
	put(s, 4, H.MERCURY, LIQUID, 21, 2, [6, 61, 0, 0])
	put(s, 0, H.WATER, GAS, 30, 3, [2, 9, 0, 0])
	put(s, 0, H.WATER, GAS, 31, 3, [2, 1, 2, 2])
	return s


static func three_solute_ids() -> LiquidState:
	## 3x3, three keys in which a third id shows, and a cell of five keys.
	## Cell 4, water as liquid, particles 0 to 7: (5, 0), the first id;
	## (7, 9), two new ids while one sum is free: logged whole, claiming
	## nothing; a plain one; (7, 0): the second id is 7; (9, 0): a third
	## id, logged; (5, 7); (9, 5): logged; (7, 7).
	## Cell 2, mercury as liquid, particles 8 to 10: (3, 6), both ids from
	## the first claimer; (8, 0): logged; (6, 3).
	## Cell 6, water as liquid, particles 11 to 13: (5, 0); (7, 9) and (9,
	## 7), each two new ids: both logged, and the second sum is never
	## claimed.
	## Cell 8, particles 14 to 18: five liquids, ids 2, 3, 4, 5 and 8: the
	## fifth key, mercury, follows the six logged particles in the
	## overflow list.
	var s := blank(3, 3)
	put(s, 4, H.WATER, LIQUID, 100, 10, [5, 50, 0, 0])
	put(s, 4, H.WATER, LIQUID, 101, 11, [7, 70, 9, 90])
	put(s, 4, H.WATER, LIQUID, 102, 12)
	put(s, 4, H.WATER, LIQUID, 103, 13, [7, 71, 0, 0])
	put(s, 4, H.WATER, LIQUID, 104, 14, [9, 91, 0, 0])
	put(s, 4, H.WATER, LIQUID, 105, 15, [5, 51, 7, 72])
	put(s, 4, H.WATER, LIQUID, 106, 16, [9, 92, 5, 52])
	put(s, 4, H.WATER, LIQUID, 107, 17, [7, 73, 7, 74])
	put(s, 2, H.MERCURY, LIQUID, 200, 20, [3, 30, 6, 60])
	put(s, 2, H.MERCURY, LIQUID, 201, 21, [8, 80, 0, 0])
	put(s, 2, H.MERCURY, LIQUID, 202, 22, [6, 61, 3, 31])
	put(s, 6, H.WATER, LIQUID, 300, 30, [5, 53, 0, 0])
	put(s, 6, H.WATER, LIQUID, 301, 31, [7, 75, 9, 93])
	put(s, 6, H.WATER, LIQUID, 302, 32, [9, 94, 7, 76])
	for sub: int in [H.MERCURY, H.SAND, H.ASH, H.WATER, H.STEAM]:
		put(s, 8, sub, LIQUID, 400 + sub, 40 + sub)
	return s


static func sums_past_a_word() -> LiquidState:
	## 3x3. Cell 4, water as liquid: five particles of an energy of 2^31 -
	## 1 each, 10_737_418_235 in all, two words (2, 2_147_483_643), and of
	## an amount of 400_000_000 each, 2_000_000_000 in all, near the top
	## of a word (an amount no stage stores, set behind the append, whose
	## assert holds a particle to a cell: an uploaded amount is any word,
	## and the merge's own bound is on the sum). Cell 7: four liquids, ids
	## 2 to 5, and as the fifth key three mercury particles of an energy
	## of 2^31 - 1 each, 6_442_450_941 in all, the words (1,
	## 2_147_483_645).
	var s := blank(3, 3)
	for n in range(5):
		var i := put(s, 4, H.WATER, LIQUID, 1, I32_MAX)
		s.particles[i * LiquidConstants.PARTICLE_WORDS + LiquidConstants.W_AMOUNT] = 400_000_000
	for sub: int in [H.SAND, H.ASH, H.WATER, H.STEAM]:
		put(s, 7, sub, LIQUID, 1000, 50)
	for n in range(3):
		put(s, 7, H.MERCURY, LIQUID, 7, I32_MAX)
	return s


static func velocity_at_a_words_ends() -> LiquidState:
	## 3x3 with one particle. A row of u faces holds four words and a
	## cell's two faces are neighbours in it; a column of v faces the same.
	## The u rows: (2^31 - 1, 2^31 - 1, -2^31, -2^31), whose three cells'
	## sums are 2^32 - 2, -1 and -2^32; (3, -4, -3, 7): -1, -7 and 4; (1,
	## 2, -5, -6): 3, -3 and -11. The v columns hold the same words down
	## each column. An odd sum under 0 halves toward 0.
	var s := blank(3, 3)
	put(s, 4, H.WATER, LIQUID, 131_072, 600_064)
	var words: Array[Array] = [[I32_MAX, I32_MAX, I32_MIN, I32_MIN], [3, -4, -3, 7], [1, 2, -5, -6]]
	for line in range(3):
		for k in range(4):
			var word: int = words[line][k]
			s.u[s.u_index(k, line)] = word
			s.v[s.v_index(line, k)] = word
	return s


static func lists_at_their_room() -> LiquidState:
	## 2x2, whose lists hold four entries, both filled to the last: cell 0
	## holds all eight substances as liquids, eight keys, four of them
	## past the slots (ids 5 to 8), and four escaped entries stand in
	## cells 0, 1 and 3 (twice): the buffer holds the readback whole.
	var s := blank(2, 2)
	for sub in range(8, 0, -1):
		put(s, 0, sub, LIQUID, 10 * sub, sub)
	escape(s, 3, H.MERCURY, 40, 0, 4)
	escape(s, 1, H.WATER, 20, 0, 2)
	escape(s, 0, H.SAND, 10, 0, 1)
	escape(s, 3, H.AIR, 30, 0, 3)
	return s


static func logged_at_the_room() -> LiquidState:
	## 2x2, whose lists hold four entries. Cell 1, water as liquid,
	## particles 0 to 5: (5, 0) and (7, 0) claim the key's two sums, and
	## the four that follow each bring a third id, (9, 0), (9, 5), (8, 0)
	## and (6, 7): four logged particles, the list's whole room, and no
	## fifth key.
	var s := blank(2, 2)
	put(s, 1, H.WATER, LIQUID, 50, 5, [5, 55, 0, 0])
	put(s, 1, H.WATER, LIQUID, 51, 6, [7, 77, 0, 0])
	put(s, 1, H.WATER, LIQUID, 52, 7, [9, 91, 0, 0])
	put(s, 1, H.WATER, LIQUID, 53, 8, [9, 92, 5, 56])
	put(s, 1, H.WATER, LIQUID, 54, 9, [8, 81, 0, 0])
	put(s, 1, H.WATER, LIQUID, 55, 10, [6, 61, 7, 78])
	return s


static func escaped_past_the_room() -> LiquidState:
	## 2x2, whose lists hold four entries: one particle, and five escaped
	## entries, cell 0 with ids 2 and 5, cell 1 with id 4 and cell 3 with
	## ids 1 and 8.
	var s := blank(2, 2)
	put(s, 0, H.WATER, LIQUID, 131_072, 600_064)
	escape(s, 3, H.MERCURY, 50, 0, 5)
	escape(s, 0, H.STEAM, 20, 0, 2)
	escape(s, 1, H.WATER, 30, 0, 3)
	escape(s, 3, H.AIR, 40, 0, 4)
	escape(s, 0, H.SAND, 10, 0, 1)
	s.spigot_amount = 77
	s.spigot_energy = 88
	return s


static func overflow_past_the_room() -> LiquidState:
	## 2x2, whose lists hold four entries: cell 0 with all eight substances
	## as liquids and water as a gas, nine keys, five of them past the
	## slots; and an escaped entry, which stays as it is while the buffer
	## is not whole.
	var s := blank(2, 2)
	for sub in range(1, 9):
		put(s, 0, sub, LIQUID, 10 * sub, sub)
	put(s, 0, H.WATER, GAS, 5, 9)
	escape(s, 2, H.STEAM, 20, 0, 2)
	return s


static func a_crowded_cell() -> LiquidState:
	## 16x16 with no obstacle and every one of its 256 * 16 = 4_096
	## particle slots in the cell (8, 8), at drawn places in it. Particle n
	## has the key CROWD_KEYS[n % 5] (five keys: ash as sediment is the
	## fifth), an amount of 1000 + n % 7 and an energy of 2^20 + n. Every
	## third carries the solute id 5 and every fourth the id 7 in its
	## second slot, and every 97th a third id, 9, in its first: those are
	## logged whole wherever the key's two sums are 5 and 7. Every 50th is
	## dead.
	var s := blank(CROWD, CROWD)
	var cell := 8 * CROWD + 8
	for n in range(LiquidGpuFrame.capacity_of(CROWD, CROWD)):
		var key: Array = CROWD_KEYS[n % CROWD_KEYS.size()]
		var amount := 0 if n % 50 == 49 else 1000 + n % 7
		var i := put(s, cell, key[0], key[1], amount, (1 << 20) + n)
		var base := i * LiquidConstants.PARTICLE_WORDS
		s.particles[base + LiquidConstants.W_POS_X] = 8 * POS_ONE + LiquidParityScenes.draw(21, n, POS_ONE)
		s.particles[base + LiquidConstants.W_POS_Y] = 8 * POS_ONE + LiquidParityScenes.draw(22, n, POS_ONE)
		if n % 3 == 0:
			s.particles[base + LiquidConstants.W_SOLUTE_A] = 5
			s.particles[base + LiquidConstants.W_SOLUTE_AMT_A] = 10 + n % 11
		if n % 4 == 0:
			s.particles[base + LiquidConstants.W_SOLUTE_B] = 7
			s.particles[base + LiquidConstants.W_SOLUTE_AMT_B] = 20 + n % 13
		if n % 97 == 96:
			s.particles[base + LiquidConstants.W_SOLUTE_A] = 9
			s.particles[base + LiquidConstants.W_SOLUTE_AMT_A] = 3
	return s


static func claims_at_their_edges() -> LiquidState:
	## 3x3, three keys, one for each of three lines of the solute claims.
	## Cell 4, water as liquid, particles 0 and 1: (5, 0), the first id;
	## then (7, 7), both slots carrying the one id that is not the first:
	## it makes the second claim, and both of its amounts go to that sum.
	## Cell 2, mercury as liquid, particles 2 to 4: (5, 0); a dead particle
	## with (7, 0), the lowest index that carries one id other than the
	## first, which is absent and claims nothing; then (9, 0): the second
	## id is 9, and nothing is logged.
	## Cell 6, steam as gas, particle 5: (0, 5) with an amount word of 9 in
	## its empty first slot: the first id is 5 and the 9 is added nowhere.
	var s := blank(3, 3)
	put(s, 4, H.WATER, LIQUID, 100, 10, [5, 50, 0, 0])
	put(s, 4, H.WATER, LIQUID, 101, 11, [7, 70, 7, 71])
	put(s, 2, H.MERCURY, LIQUID, 200, 20, [5, 50, 0, 0])
	put(s, 2, H.MERCURY, LIQUID, 0, 21, [7, 70, 0, 0])
	put(s, 2, H.MERCURY, LIQUID, 202, 22, [9, 90, 0, 0])
	put(s, 6, H.STEAM, GAS, 300, 30, [0, 9, 5, 50])
	return s


static func signs_below_zero() -> LiquidState:
	## 5x3 (the state the review of Task 21a's readback called `signs`).
	## Cell 7, water as liquid, particles 0 to 2: amounts of -900, 5 and -3,
	## a sum below 0; the ids -5 and -7, with solute amounts of both signs,
	## and an empty second slot with an amount word. Cell 7, mercury as
	## liquid, particles 3 and 4: the ids at a word's two ends, met in both
	## orders, their sums near the ends. Cell 2, steam as gas, particles 5
	## to 7: ids whose amounts are 0, and empty slots that hold amounts.
	var s := blank(5, 3)
	raw(s, 7, H.WATER, LIQUID, -900, 10, [-5, -40, 0, 0])
	raw(s, 7, H.WATER, LIQUID, 5, 11, [-7, -30, -5, 12])
	raw(s, 7, H.WATER, LIQUID, -3, 12, [-7, 4, 0, 99])
	raw(s, 7, H.MERCURY, LIQUID, 20, 2, [I32_MAX, -1, I32_MIN, -2])
	raw(s, 7, H.MERCURY, LIQUID, 21, 3, [I32_MIN, I32_MIN + 5, I32_MAX, I32_MAX - 3])
	raw(s, 2, H.STEAM, GAS, 30, 4, [3, 0, 0, 55])
	raw(s, 2, H.STEAM, GAS, 31, 5, [0, 66, 8, 0])
	raw(s, 2, H.STEAM, GAS, 32, 6, [8, 0, 3, 0])
	return s
