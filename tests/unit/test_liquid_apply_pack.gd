class_name TestLiquidApplyPack
extends RefCounted
## Unit tests for the fixtures of the boundary's apply on the device
## (liquids design 2026-11-02, sections 3 step 4, 5 and 7.3; exact S1, P3;
## rulings R108 and R120; plan Task 21b): LiquidApplyStates, the states
## each stage of the apply is judged on, and LiquidApplyPack, the device's
## forms of those stages written out in GDScript. Headless there is no
## device: what is held here is that every state is one the solver takes
## and the twin runs without stopping, that the cases together show what
## they were laid for, and that the forms the stages are written in (the
## rows run as they stand, the two-word sums and their 96-round quotient,
## the compaction by blocks, the spawns by a count, the merge that scans
## on, the splits counted, summed and made) equal the twin's apply, in
## whichever order the cells or the items are taken, SET_ENERGY's
## quotient past 63 bits among them (a cell at the portion's bound;
## rulings R65 and R135 of 2026-11-12), and that the crowd's cases,
## which the windowed parity times, are what their names say; and the
## twin's half of that parity's clause of a list longer than the pool,
## whose tail is handed again in the bridge's order (the safety item's
## part 3, fix round 1). The stages themselves against the twin are the
## windowed parity's (tests/integration/liquids/
## test_liquid_parity_apply.gd). Every expected value is an integer, a
## bool or a string compared by equality, derived in its test's comment
## (exact T1).
##
## The size rule (settling design 2026-11-23, 6.11 and 6.9; the settling
## plan's Tasks 11 and 14): the three tests before the last hold the
## device's form of the boundary's walk, which takes the rule,
## LiquidApplyPack.merge_split
## (a cell mends, merges and counts the splits it is due; the serial sum;
## a cell splits into the slots its sum names), to the twin's
## LiqMergeSplit.run: the fixture's own proof on the size rule's cases
## (LiquidApplyStates.sized_cases), the equality on the fixture's states
## and on drawn ones, and the count of splits a cell is due, three at the
## most, with the pool that has fewer slots than splits. The last test is
## the fixture's proof of the width box's twelve dividing boundaries
## (LiquidApplyStates.box_cases, ruling R288), which the windowed parity
## runs as whole applies: the replay, its end, and the device's form of
## the apply equal to the twin's on each.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const TWO32 := LiquidMath.TWO32
const ONE := FixedMath.FRAC_ONE
const SPAWN := LiquidConstants.SPAWN_AMOUNT_Q
const LIQUID := LiquidConstants.KIND_LIQUID
## How many states the third test draws, and the seed of their draws.
const DRAWN := 160
const DRAW_SEED := 9173
## The sized walk's drawn states (LiquidApplyStates.drawn_sized, the
## fixture's, which the windowed parity runs too): how many. State n is a
## function of LiquidApplyStates.SIZED_SEED and n alone: a failing draw
## is named "sized drawn n" and LiquidApplyStates.drawn_sized(n) lays it
## again.
const SIZED_DRAWN := LiquidApplyStates.SIZED_DRAWN
const SIZE_MAX := LiquidConstants.SIZE_MAX_Q
const WORDS := LiquidConstants.PARTICLE_WORDS
const PER_CELL := LiquidApplyLayout.SPLITS_PER_CELL
## What the twin's sized walk leaves of sized_ceiling_on_either_side
## (apply_sized_states_run_on_the_twin, where it is derived): [amounts of
## the indices 0, 1, 6, 7, 12, 13, 18, 19; their energies; live; woken].
const CEILING: Array = [[262_144, 0, 10_000, 252_145, 262_144, 0, 252_145, 10_000], [3, 0, 1, 2, 3, 0, 2, 1], 24, true]
## What the twin makes of the two states of the majority below a lone
## particle (LiquidApplyStates.laid_lone_over; apply_sized_states_run_
## on_the_twin's comment), the lighter majority and then the denser:
## [the particle in flight before the walk, the amounts after it, woken].
const LONE_OVER: Array = [[true, [40_000], false], [false, [20_000, 20_000], true]]
## The particles of the cover's state the test's comment places, the
## crowd apart (apply_pack_sized_cover).
const COVER_LAID := 33

## The states the sized walk's two tests are held on, each with what the
## twin leaves of it (_sized_walks), kept from the first of them to ask
## to the second: laying the draws and the twin's search on the crowded
## states are most of what the two tests cost.
static var _walks_held: Array[Dictionary] = []


static func run_tests() -> Array:
	return [
		_test_wide_quotient(),
		_test_states_run_on_the_twin(),
		_test_pack_is_the_twins_apply(),
		_test_pack_set_energy_past_63_bits(),
		_test_pack_on_drawn_states(),
		_test_crowd_cases_shape(),
		_test_tail_in_the_bridges_order(),
		_test_sized_states_run_on_the_twin(),
		_test_pack_sized_equals_twin(),
		_test_pack_sized_cover(),
		_test_box_boundaries_replayed(),
	]


static func _wide(a: int, b: int, d: int) -> int:
	## mul_div_wide on the 64-bit values a and d and the word b.
	return LiquidApplyPack.mul_div_wide((a >> 32) & LiquidMath.MASK32, a & LiquidMath.MASK32, b, (d >> 32) & LiquidMath.MASK32,
		d & LiquidMath.MASK32)


static func _test_wide_quotient() -> Dictionary:
	## The quotient of a product of 96 bits by a divisor of 64, the form
	## liq_apply.glsl takes for the twin's FixedMath.mul_div where a sum
	## passes a word (LiquidApplyPack.mul_div_wide transcribes it). By
	## hand:
	##   - 77 * 299_999 / 749_999 = 23_099_923 / 749_999 = 30 (30 * 749_999
	##     = 22_499_970, 31 * 749_999 = 23_249_969): an add's share;
	##   - (2^32 + 7) * 2^30 / 2^42 = 2^20 + 7 / 4096, floored: 1_048_576,
	##     an energy past a word over a mass sum of two words (the crowded
	##     cell's share);
	##   - 3000 * (2^40 + 123) times 2^20, over 2^40 + 123: 3000 * 2^20 =
	##     3_145_728_000, exactly: a product past 2^64 (2^71) over a
	##     divisor of two words, and a quotient past 2^31;
	##   - the same less 1 in the dividend's first operand floors one
	##     under: 3000 * 2^20 - 1 = 3_145_727_999 (a * b falls short of the
	##     multiple by 2^20, less than the divisor);
	##   - (2^64 - 1) * 1 / 2^32 = 2^32 - 1; 0 * 5 / 9 = 0; 5 * 0 / 9 = 0;
	##     9 * 1 / 9 = 1; 8 * 1 / 9 = 0; (2^63 - 1) * 2 / (2^63 - 1) = 2;
	##   - the two carries, each by a value of its own (plan Task 21b's fix
	##     round 1, the tests review's Minor 2: no other value here reaches
	##     either; of the states the CPU's side packs none reaches the
	##     first carry below, and the dense cell's reach the second, the
	##     safety item's parts 1 and 3). The carry of the
	##     remainder's shift: 2^63 * 2 / (2^63 + 1), given as words, since
	##     neither fits a signed 64-bit integer. The product is 2^64 and
	##     twice the divisor is 2^64 + 2, so the quotient is 1. In the
	##     division the product's one bit comes into the remainder, 63
	##     shifts make it 2^63, one short of the divisor, and the last
	##     shift carries its top bit out of the two words, which then read
	##     0: the divisor is subtracted on the carry, or never. The carry
	##     into the product's third word: (2^33 - 1) * (2^32 - 1) / (2^33 -
	##     1) = 2^32 - 1 = 4_294_967_295, exactly. The first operand's low
	##     word times the second is (2^32 - 1)^2 = 2^64 - 2^33 + 1, whose
	##     high word is 2^32 - 2; its high word, 1, times the second is 2^32
	##     - 1; their sum, 2^33 - 3, passes a word, and the 1 it carries is
	##     the product's third word: without it the product reads 2^64
	##     less.
	## And against the 64-bit quotient itself wherever the product fits 63
	## bits: 600 triples drawn with operands of every width (a up to 2^40,
	## b up to 2^22, d from 1 up to 2^62), mul_div_wide equal to a * b / d
	## whenever that quotient fits a word. Break: drop the carry of the
	## remainder's shift (the divisor above 2^63 never subtracts), drop the
	## carry into the product's third word, compare the low words alone,
	## or lose the product's third word.
	var big := 3000 * ((1 << 40) + 123)
	var got: Array[int] = [_wide(77, 299_999, 749_999), _wide(TWO32 + 7, 1 << 30, 1 << 42), _wide(big, 1 << 20, (1 << 40) + 123),
		_wide(big - 1, 1 << 20, (1 << 40) + 123),
		LiquidApplyPack.mul_div_wide(LiquidMath.MASK32, LiquidMath.MASK32, 1, 1, 0), _wide(0, 5, 9), _wide(5, 0, 9), _wide(9, 1, 9),
		_wide(8, 1, 9), _wide(LiquidMath.I32_MAX * TWO32 + LiquidMath.MASK32, 2, LiquidMath.I32_MAX * TWO32 + LiquidMath.MASK32),
		LiquidApplyPack.mul_div_wide(LiquidMath.I32_MAX + 1, 0, 2, LiquidMath.I32_MAX + 1, 1),
		_wide(2 * TWO32 - 1, LiquidMath.MASK32, 2 * TWO32 - 1)]
	var expected: Array[int] = [30, 1_048_576, 3_145_728_000, 3_145_727_999, LiquidMath.MASK32, 0, 0, 1, 0, 2, 1, 4_294_967_295]
	var wrong := PackedStringArray()
	var compared := 0
	for n in range(600):
		var a := FixedMath.hash32(DRAW_SEED, n, 1, 0) >> (n % 32)
		if n % 3 == 0:
			a = a * 251 + n
		var b := FixedMath.hash32(DRAW_SEED, n, 2, 0) >> (10 + n % 22)
		var d := 1 + (FixedMath.hash32(DRAW_SEED, n, 3, 0) >> (n % 31))
		if n % 4 == 1:
			d = d * (FixedMath.hash32(DRAW_SEED, n, 4, 0) >> 2) + 1
		var quotient := a * b / d
		if quotient > LiquidMath.MASK32:
			continue
		compared += 1
		if _wide(a, b, d) != quotient:
			wrong.append("%d * %d / %d: %d, not %d" % [a, b, d, _wide(a, b, d), quotient])
	var ok := got == expected and wrong.is_empty() and compared > 400
	var msg := "expected the twelve quotients %s and the drawn triples whose quotient fits a word (more than 400 of 600) equal to a * b / d; got %s, %d compared, wrong %s" % [
		str(expected), str(got), compared, str(wrong.slice(0, 4))]
	return H.result("apply_pack_wide_quotient", ok, msg)


static func _copy(s: LiquidState) -> LiquidState:
	## A copy of a fixture's state that shares nothing with it.
	return LiquidParity.copy_of(s)


static func _test_states_run_on_the_twin() -> Dictionary:
	## The apply's fixture proves itself (LiquidApplyStates; the vacuity
	## guard of the windowed stage parity). Its thirty-four cases: each
	## state is one the solver takes (LiquidGpuFrame.upload_refusal reads
	## "" on a frame of its shape) with every word a stage indexes by in
	## range (LiquidStateRange.fault reads ""); its table is one both
	## solvers take (LiquidTableRange.fault reads "": the fixture's, and
	## for the two cases of the dense cell LiquidTestHelpers.dense_props');
	## its edits, its requests and
	## its event pass the apply's range checks; the twin's stage runs on
	## it with no line logged (an assert of the twin would log one); and
	## between them the cases show everything MUST_SEE names, the things
	## they were laid for (not every branch of the stages: a branch no
	## case meets is found by a mutant that survives the parity). What the
	## twin's stage leaves, [live, spawn entries taken, woken] by case, by
	## hand:
	##   - the edits change no count: 9, 6, 3, 11, 5 and 4096 particles
	##     stay, and edits_dense's 198 (six cells of thirty-three), none
	##     taken, nothing woken;
	##   - the compactions leave the survivors: 150 less 3, 150 less 3,
	##     230 less 100, 77, none of 130, 128 of 256, and none of none;
	##   - the spawns: six entries into the empty pool (three of the two
	##     and a half cells, the steam, the sand, the mercury); one of them
	##     into the one free slot of 255; none of two into the full pool;
	##     six beside nine; none of none (the state's two dead particles
	##     stay: a spawn compacts nothing); and of spawn_past_the_pool's
	##     301 entries the empty pool's 256, the two hundred of water and
	##     the first fifty-six of the mercury's hundred and one;
	##   - the merge and split, the walk with the size rule (settling
	##     design 6.11, folded into the one walk by the settling plan's
	##     Task 14; the amendment's Task A1 re-derived merge_cascade and
	##     split_axes): merge_blocked: 17 + 17 + 18 + 17 = 69 stay and
	##     nothing wakes; merge_cascade: cell 5's thirty of 5000 are
	##     slivers and the mend takes them all into its first (20_000
	##     after three joins, no sliver then, and the first stays every
	##     later sliver's lowest partner, 150_000 at the last, within
	##     262_144), which, alone in its cell and above the spawn amount,
	##     splits once; cell 10's twenty-four of 30_000 merge down to
	##     sixteen: the 57 slots and the half, 58, woken; merge_means: 21,
	##     woken;
	##   - split_axes: 40 particles and 32 + 2 + 3 + 1 + 1 = 39 halves (a
	##     cell of one splits once, of two twice, of three thrice, each
	##     of its 400_001 being above the size, of one large and one
	##     small once, the small one of 1000, a sliver, finding no
	##     partner within the size, and cell 35's one at the spawn amount
	##     once: no clause of the size rule divides it, and the lone
	##     clause of amendment 3, S33, halves it, liquid, alone of its
	##     key, of two slivers or more and carried, cell 35 being in the
	##     grid's last row with nothing under it), 79, and the same
	##     at the tick and the seed past a word (the draws choose the
	##     axes, not the count); split_pool_short: 253 and the 3
	##     halves the pool has room for; split_order: 4 and 4;
	##     merge_frees_no_slot: the full pool stays at 256, woken by its
	##     merge; reshape_crowded: 702 and the 2 halves of its two sparse
	##     cells;
	##   - the whole applies (LiquidTwinSolver.apply: the edits, a
	##     compaction, the spawns, the lists, the walk with the size rule,
	##     LiqMergeSplit.run, and a compaction). Per cell the walk mends
	##     (a sliver, under SIZE_MIN_Q = 16_384, joins its lowest partner
	##     of its key within SIZE_MAX_Q =
	##     262_144), merges above MERGE_ABOVE = 16 within the spawn amount
	##     and splits a particle above SIZE_MAX_Q whatever the count, or
	##     above the spawn amount while the count with the splits made is
	##     under SPLIT_BELOW = 4, at most 3 a cell and only while the pool
	##     has a free slot; a join's dead slot is in use until the last
	##     compaction;
	##   - apply_mixed: 254 in use; the edits kill the 4 grains (406 of
	##     406) and take 100_000 of cell 9's 500_000 of water by shares,
	##     60_000 and 40_000, leaving 240_000 and 160_000; the first
	##     compaction drops the grains with the 26 dead, 224; the 6
	##     entries are taken (32 slots free), 230: in cell 3 the water's
	##     three parts of 2_621_440 / 3 (873_814, 873_813, 873_813) and
	##     the steam's 5000, the sand's FRAC_ONE in cell 9, the mercury's
	##     quantum in cell 15. The walk: cell 3's steam is a sliver alone
	##     of its key and stays, and its three waters, each above the
	##     size, split, 3; cell 5's thirty of 5000 are slivers of one key
	##     and the mend takes them all into its first, 150_000 within the
	##     size (as in merge_cascade), 29 dead, and that one, alone and
	##     above the spawn amount, splits once, 1; cell 6's hundred and
	##     ninety of 70_000 have no pair within the spawn amount (140_000)
	##     and none is above it: nothing; cell 9 (three live) splits its
	##     240_000 by the clause in force (3 + 0 under 4), not its 160_000
	##     (3 + 1 is not under 4, and it is within the size), and its
	##     sand by the size clause, 2; cell 12's two of 400_001 are above
	##     the size, 2; cell 15's quantum is a sliver alone of its key.
	##     8 halves into 230 + 8 = 238 slots of 256; the last compaction
	##     drops the 29: 209, the 6 taken, woken;
	##   - apply_nothing: 57, less 3 dead, 54; cell 5's thirty of 5000 mend
	##     into one of 150_000 (29 dead), which splits once; cell 10's
	##     twenty-four of 30_000 (no sliver) merge 8 away (two absorbers
	##     fill at 120_000 and the third takes two) down to sixteen, none
	##     above the spawn amount; 54 + 1 = 55 in use, less the 37 dead:
	##     18, woken by the walk alone;
	##   - apply_full: 256 less 4 dead, 252; four of the six entries take
	##     the freed slots, all of cell 3 (the three parts of water and
	##     the steam), 256 in use and no slot free; every numbered
	##     particle, 2000 + n, is a sliver of one key (water, ASH and
	##     GRAVEL), and a cell's sixteen (cell 6's twelve) sum to at most
	##     16 * 2255 = 36_080, within the size, so the mend takes them all
	##     into the cell's first: one a cell, sixteen in all, none above
	##     the spawn amount; cell 3's spawned waters (solute ids 0, another
	##     key) are above the size but no slot is free, so nothing splits,
	##     and the steam is a sliver alone of its key; 256 less the 236
	##     dead: 16 + 3 + 1 = 20, woken;
	##   - apply_dense: no particle is dead; each cell holds thirty-three,
	##     above MERGE_ABOVE, and no two of them are within the spawn
	##     amount together (the least is FRAC_ONE / 2, four spawn amounts),
	##     so nothing merges; every one is above the size (FRAC_ONE,
	##     524_288 and 524_295 against 262_144), so each cell splits its
	##     first three, 18 halves into 198 + 18 = 216 slots of 320: 216,
	##     none taken, woken by the walk (an energy wakes nothing);
	##   - apply_past_the_pool: the empty pool takes 256 of the 301; cell
	##     3's two hundred of FRAC_ONE and cell 9's fifty-six of 1_038_194
	##     or 1_038_195 are each above the spawn amount alone, so nothing
	##     merges, and neither cell is under SPLIT_BELOW: 256, 256 taken,
	##     woken by the request handed (LiquidApplyLayout.wakes).
	## Break: lay a state the twin stops on, hand a case an edit its range
	## check refuses, or lose a branch the stages are judged on.
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	var rows := LiquidApplyStates.cases()
	var names := {}
	var faults := PackedStringArray()
	var seen := {}
	var got: Array[Array] = []
	for row in rows:
		var case_name: String = row["name"]
		var s: LiquidState = row["state"]
		var edits: LiquidEdits = row["edits"]
		var spawns: Array[Dictionary] = row["spawns"]
		names[case_name] = true
		var props: CellProps = row["props"]
		var frame := LiquidGpuFrame.new()
		frame.setup(s.width, s.height, s.sub_cap, 1)
		var refusal := frame.upload_refusal(s)
		if refusal == "" and props.size() != s.sub_cap:
			refusal = "its table holds %d ids and its state %d" % [props.size(), s.sub_cap]
		if refusal == "":
			refusal = LiquidTableRange.fault(props)
		if refusal == "":
			refusal = LiquidStateRange.fault(s)
		if refusal == "":
			refusal = LiquidApplyLayout.edit_fault(edits, s.cell_count)
		if refusal == "":
			refusal = LiquidApplyLayout.spawn_fault(spawns, s.cell_count, s.sub_cap)
		if refusal == "":
			refusal = LiquidApplyLayout.event_fault(LiquidApplyStates.event_of(row), s.width, s.height, s.sub_cap)
		if refusal != "":
			faults.append("%s: %s" % [case_name, refusal])
		var after := _copy(s)
		var result := LiquidApplyStates.run_twin(row, after)
		LiquidApplyStates.tally(row, s, after, result, seen)
		var woken: bool = result["woken"]
		got.append([after.live, int(result["taken"]), 1 if woken else 0])
	var logged := counter.logged()
	OS.remove_logger(counter)
	var unmet := PackedStringArray()
	for what in LiquidApplyStates.MUST_SEE:
		if int(seen.get(what, 0)) == 0:
			unmet.append(what)
	var expected: Array[Array] = [
		[9, 0, 0], [6, 0, 0], [3, 0, 0], [11, 0, 0], [5, 0, 0], [4096, 0, 0], [198, 0, 0],
		[147, 0, 0], [147, 0, 0], [130, 0, 0], [77, 0, 0], [0, 0, 0], [128, 0, 0], [0, 0, 0],
		[6, 6, 0], [256, 1, 0], [256, 0, 0], [15, 6, 0], [9, 0, 0], [256, 256, 0],
		[69, 0, 0], [58, 0, 1], [21, 0, 1], [79, 0, 1], [79, 0, 1], [256, 0, 1], [8, 0, 1], [256, 0, 1], [704, 0, 1],
		[209, 6, 1], [18, 0, 1], [20, 4, 1], [216, 0, 1], [256, 256, 1],
	]
	var ok := got == expected and names.size() == rows.size() and rows.size() == 34 and faults.is_empty() and unmet.is_empty() and logged.is_empty()
	var msg := "expected 34 cases with distinct names, none refused, [live, taken, woken] after the twin's stage = %s, everything MUST_SEE names (%d) shown and nothing logged; got %d cases (%d names), refused %s, %s, not met %s, logged %s" % [
		str(expected), LiquidApplyStates.MUST_SEE.size(), rows.size(), names.size(), str(faults), str(got), str(unmet), str(logged.slice(0, 3))]
	return H.result("apply_states_run_on_the_twin", ok, msg)


static func _pack_of(row: Dictionary, s: LiquidState, ascending: bool) -> Dictionary:
	## The device's form of the case's stage on s (LiquidApplyPack), the
	## cells or the items taken ascending or descending; returns {"taken",
	## "woken"} as LiquidApplyStates.run_twin does.
	var stage: String = row["stage"]
	var edits: LiquidEdits = row["edits"]
	var spawns: Array[Dictionary] = row["spawns"]
	var tick: int = row["tick"]
	var run_seed: int = row["seed"]
	var result := {"taken": 0, "woken": false}
	match stage:
		LiquidDispatchPlan.APPLY:
			for batch in LiquidApplyLayout.pack_edits(edits, s.cell_count):
				LiquidApplyPack.apply_edits(s, batch, ascending)
		LiquidDispatchPlan.COMPACT:
			LiquidApplyPack.compact(s)
		LiquidDispatchPlan.SPAWN:
			result["taken"] = LiquidApplyPack.spawn(s, LiqSpawn.expand(spawns, LiqSpawn.NO_LIMIT), tick, run_seed, ascending)
		LiquidDispatchPlan.MERGE_SPLIT:
			result["woken"] = LiquidApplyPack.merge_split(s, tick, run_seed, ascending)
		LiquidApplyStates.WHOLE:
			var event := LiquidApplyStates.event_of(row)
			result = LiquidApplyPack.run(s, edits, spawns, tick, run_seed, ascending)
			for key in LiquidTwinSolver.EVENT_KEYS:
				s.spigot[key] = event[key]
			result["woken"] = result["woken"] or LiquidApplyLayout.wakes(edits, spawns, event)
	return result


static func _test_pack_is_the_twins_apply() -> Dictionary:
	## The device's forms equal the twin's stages (exact S1, P3; ruling
	## R120 (5)). On every case of the fixture, the form of its stage
	## (LiquidApplyPack: the rows of a batch run as they stand, the
	## compaction by blocks, the spawns by a count, the merge that scans
	## on from where it stood and passes over a particle too large for a
	## partner, the splits counted, summed and made) leaves the state the
	## twin's stage leaves, array for array and scalar for scalar
	## (LiquidParity.compare), takes the entries the twin takes and wakes
	## when the twin wakes: 34 cases, each with its cells or items taken
	## ascending and descending, 68 comparisons. A whole apply's wake is
	## the stages' or the CPU's three terms (LiquidApplyLayout.wakes), and
	## its event is copied as the twin copies it. Break: restart the
	## merge's scan behind the absorber (a partner between it and the last
	## one taken is found twice), sum the splits in another order than the
	## cells', count a merged particle's slot as free, run a cell's energy
	## before its remove, leave the kind out of the merge's key, draw a
	## split's axis from the low words of the seed and the tick alone,
	## claim a slot for an add's share of nothing, or let an energy or a
	## scale touch a dead particle as it touches a live one.
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	var wrong := PackedStringArray()
	var compared := 0
	for row in LiquidApplyStates.cases():
		var case_name: String = row["name"]
		var s: LiquidState = row["state"]
		var twin := _copy(s)
		var expected := LiquidApplyStates.run_twin(row, twin)
		for ascending: bool in [true, false]:
			var packed := _copy(s)
			var result := _pack_of(row, packed, ascending)
			compared += 1
			var difference := LiquidParity.compare(twin, packed)
			if difference != "equal" or result["taken"] != expected["taken"] or result["woken"] != expected["woken"]:
				wrong.append("%s, %s: %s, taken %s for %s, woken %s for %s" % [case_name, "ascending" if ascending else "descending", difference,
					str(result["taken"]), str(expected["taken"]), str(result["woken"]), str(expected["woken"])])
	var logged := counter.logged()
	OS.remove_logger(counter)
	var ok := wrong.is_empty() and compared == 68 and logged.is_empty()
	var msg := "expected the device's form of each case's stage to leave the twin's state, count and wake, 68 comparisons, nothing logged; got %d compared, %d wrong%s%s, logged %s" % [
		compared, wrong.size(), "" if wrong.is_empty() else ": ", "; ".join(wrong.slice(0, 4)), str(logged.slice(0, 3))]
	return H.result("apply_pack_is_the_twins_apply", ok, msg)


static func _energies(s: LiquidState) -> Array[int]:
	## Every live particle's energy, in index order.
	var energies: Array[int] = []
	for i in range(s.live):
		energies.append(s.particle(i, LiquidConstants.W_ENERGY))
	return energies


static func _test_pack_set_energy_past_63_bits() -> Dictionary:
	## The device's form of SET_ENERGY and the twin's partition are one
	## where the figure times a particle's fine mass passes 63 bits
	## (design 7.3, exact R2; rulings R65 and R135 of 2026-11-12). The form
	## divides a two-word energy by the two-word mass sum in 96 rounds
	## (LiquidApplyPack.set_energy_edit: liq_apply.glsl's road, whose
	## header took the product to stay under 2^63); the twin divides by
	## FixedMath.mul_div_wide, where its 64-bit product wrapped. The cell
	## of LiquidTestHelpers.dense_cell: a full particle's fine mass is 4_294_963_200 (an
	## unsigned word, 4096 under 2^32), the half's 2_147_481_600, the
	## last's 2_147_510_271, their sum over the thirty-three
	## 137_438_851_071 (31 * 2^32 + 4_294_864_895, two words). Six
	## figures (LiquidTestHelpers.DENSE_PARTITIONS; the apply parity's dense
	## cases take the same six), each with [the energy of index 0, which
	## takes the remainder, of a full particle, of the half, of the last]:
	##   2_147_485_696   the last whose product with a full particle's
	##                   mass fits 63 bits: 67_108_915, 67_108_914,
	##                   33_554_457, 33_554_904 (remainder 1)
	##   2_147_485_697   the first past it: 67_108_915, 67_108_914,
	##                   33_554_457, 33_554_905 (remainder 1)
	##   4_194_312_345   a cell at the bound at 2000 degrees and 12_345
	##                   more: 131_072_248, 131_072_233, 65_536_116,
	##                   65_536_991 (remainder 15)
	##   20_971_500_000  the cell at the 10_000-degree ceiling, a figure
	##                   of two words (4 * 2^32 + 3_791_630_816) whose
	##                   product with a full particle's mass has 67 bits,
	##                   so the form's third word is in use: floors
	##                   655_359_238, 327_679_619 and 327_683_993, which
	##                   with thirty-one of the first leave 10, so
	##                   655_359_248, 655_359_238, 327_679_619, 327_683_993
	##   68_000_000_000  two words (15 * 2^32 + 3_575_490_560), a product
	##                   of 68 bits with a full particle's mass:
	##                   292_057_497_600_000_000_000 = 2_124_999_556 * M +
	##                   96_974_875_524 (M the mass sum), the half's
	##                   146_028_748_800_000_000_000 = 1_062_499_778 * M +
	##                   48_487_437_762, the last's
	##                   146_030_698_428_000_000_000 = 1_062_513_963 * M +
	##                   106_384_995_627, each remainder under M; thirty-one
	##                   of the first with the two leave 23, so
	##                   2_124_999_579, 2_124_999_556, 1_062_499_778,
	##                   1_062_513_963
	##   68_719_000_000  (15 * 2^32 + 4_294_490_560) near the top of what a
	##                   particle's energy word can then hold:
	##                   295_145_576_140_800_000_000 = 2_147_468_302 * M +
	##                   2_528_748_558, the half's
	##                   147_572_788_070_400_000_000 = 1_073_734_151 * M +
	##                   1_264_374_279, the last's
	##                   147_574_758_312_849_000_000 = 1_073_748_486 * M +
	##                   57_783_271_494; the remainder is 1, so
	##                   2_147_468_303 (15_345 under 2^31), 2_147_468_302,
	##                   1_073_734_151, 1_073_748_486
	## The first three rows are apply_set_energy_past_63_bits' by hand;
	## the floors of the last three are put to the independent big-number
	## model (BigIntHelpers.floors_to). For each figure the form's energies
	## equal the twin's, particle for particle, both sum to the figure,
	## and nothing is logged. Break: FixedMath.mul_div in the twin's share
	## (the five figures past 63 bits part from the form), a form that
	## drops the product's third word (the last three), or a share that
	## loses the bits a product of 68 bits has above 67 (the last two).
	var rows: Array[Array] = []
	for row: Array in L.DENSE_PARTITIONS:
		rows.append([row[0], int(row[1]) + int(row[4]), row[1], row[2], row[3]])
	var masses: Array[int] = L.DENSE_MASSES
	var total := 31 * masses[0] + masses[1] + masses[2]
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	var wrong := PackedStringArray()
	for row in rows:
		var figure: int = row[0]
		var twin := L.dense_cell()
		var edits := LiquidEdits.new()
		edits.add_set_energy(L.DENSE_CELL, figure)
		LiqApply.run(twin, edits)
		var packed := L.dense_cell()
		LiquidApplyPack.set_energy_edit(packed, LiquidApplyPack.run_of(packed, L.DENSE_CELL), figure & LiquidMath.MASK32, (figure >> 32) & LiquidMath.MASK32)
		var of_twin := _energies(twin)
		var of_form := _energies(packed)
		var read: Array[int] = [of_twin[0], of_twin[1], of_twin[31], of_twin[32]]
		var sum_twin := 0
		var sum_form := 0
		for k in range(of_twin.size()):
			sum_twin += of_twin[k]
			sum_form += of_form[k]
		if of_form != of_twin:
			wrong.append("figure %d: the form leaves %s, the twin %s" % [figure, str(of_form), str(of_twin)])
		if read != row.slice(1) or sum_twin != figure or sum_form != figure:
			wrong.append("figure %d: expected [index 0, a full particle, the half, the last] %s summing to the figure, got %s, sums %d and %d" % [
				figure, str(row.slice(1)), str(read), sum_twin, sum_form])
	var logged := counter.logged()
	OS.remove_logger(counter)
	var modelled := 0
	for row: Array in L.DENSE_PARTITIONS.slice(3):
		var figure: int = row[0]
		for k in range(3):
			var floor_k: int = row[1 + k]
			if BigIntHelpers.floors_to([figure, masses[k]], total, floor_k):
				modelled += 1
	var ok := (wrong.is_empty() and logged.is_empty() and modelled == 9 and rows.size() == 6 and total == 137_438_851_071
		and L.dense_cell().live == 33)
	var msg := "expected the device's form of SET_ENERGY and the twin's partition to leave the same energies over the 33 particles for the six figures [figure, index 0, a full particle, the half, the last] = %s, each summing to its figure, the nine floors of the last three held by the big-number model, nothing logged; got %d wrong: %s; modelled %d of 9; logged %s" % [
		str(rows), wrong.size(), "; ".join(wrong), modelled, str(logged.slice(0, 3))]
	return H.result("apply_pack_set_energy_past_63_bits", ok, msg)


static func _draw(n: int, k: int, modulus: int) -> int:
	## The k-th draw of the n-th drawn case, 0 to modulus - 1.
	return FixedMath.hash32(DRAW_SEED, n, k, 7) % modulus


static func _drawn(n: int) -> Dictionary:
	## The n-th drawn case, a whole apply on a 4x4 grid: particles of
	## water with one of three solute ids, laid a cell at a time, some
	## cells crowded with small ones (merges), some with one to three
	## above the spawn amount (splits), every ninth particle dead in two
	## states of three; edits the twin can run on it, a remove of a drawn
	## part of the water of up to three cells (each cell once, its total
	## the water it holds, as the merge would report it, the part short of
	## the whole so that a particle is left for the energy), a scale of a
	## solute and an energy for those cells and two more; and up to four
	## spawn requests. Every third state holds no dead particle and is
	## filled to within three slots of its pool's bound with particles that
	## merge with nothing, so that its pool has fewer free slots than the
	## entries or the splits want.
	var s := LiquidApplyStates.blank(4, 4)
	var at := 0
	for cell in range(16):
		var shape := _draw(n, 100 + cell, 5)
		var count := 0
		if shape == 0:
			count = 17 + _draw(n, 200 + cell, 12)
		elif shape == 1:
			count = 1 + _draw(n, 200 + cell, 3)
		elif shape == 2:
			count = 4 + _draw(n, 200 + cell, 12)
		for k in range(count):
			at += 1
			if s.live >= s.capacity - _draw(n, 1, 12):
				break
			var amount := 1 + _draw(n, 1000 + at, 30_000 if shape != 1 else 400_000)
			if at % 9 == 4 and n % 3 != 0:
				amount = 0
			LiquidApplyStates.put(s, cell, H.WATER, LIQUID, amount, at % 500, [1 + _draw(n, 2000 + at, 3), at % 11, 0, 0])
	if n % 3 == 0:
		# A pool at its bound: particles of 70_000 with a solute id of their own, which merge with nothing, up to a few slots short of the capacity.
		var crowd := _draw(n, 4, 16)
		while s.live < s.capacity - _draw(n, 3, 4):
			LiquidApplyStates.put(s, crowd, H.WATER, LIQUID, 70_000, 7, [8, 1, 0, 0])
	var edits := LiquidEdits.new()
	var removed := {}
	for k in range(5):
		var cell := _draw(n, 300 + k, 16)
		var total := 0
		var solute := 1 + _draw(n, 310 + k, 3)
		for i in range(s.live):
			if s.cell_of_particle(i) == cell:
				total += s.particle(i, LiquidConstants.W_AMOUNT)
		if k < 3 and total > 1 and total <= LiquidMath.I32_MAX and not removed.has(cell):
			removed[cell] = true
			edits.add_remove(cell, H.WATER, LIQUID, 1 + _draw(n, 320 + k, total - 1), total)
		if _draw(n, 330 + k, 2) == 0:
			edits.add_scale_solute(cell, solute, _draw(n, 340 + k, 4), 3)
		if total > 0:
			edits.add_set_energy(cell, _draw(n, 350 + k, 2_000_000_000))
	var spawns: Array[Dictionary] = []
	for k in range(_draw(n, 2, 5)):
		spawns.append({"cell": _draw(n, 400 + k, 16), "substance": H.WATER, "kind": LIQUID, "amount": 1 + _draw(n, 410 + k, 3 * ONE),
			"energy": _draw(n, 420 + k, 50_000)})
	spawns.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["cell"]) < int(b["cell"]))
	return {"name": "drawn %d" % n, "stage": LiquidApplyStates.WHOLE, "state": s, "edits": edits, "spawns": spawns, "tick": n, "seed": DRAW_SEED + n,
		"props": L.props()}


static func _test_pack_on_drawn_states() -> Dictionary:
	## The same equality on whole applies over drawn states (_drawn: 160
	## of them, each a 4x4 pool with crowded and sparse cells, dead
	## particles, removes of a part of a key, scales, energies and spawn
	## requests at a pool that may lack the room): the device's forms,
	## cells ascending and descending, against the twin's apply, 320
	## comparisons. The draws must reach what the forms are for: applies
	## that merge, applies that split, applies whose pool refuses an
	## entry, and no line logged (the draws lay nothing the twin stops
	## on). Break: as apply_pack_is_the_twins_apply; a form that is right
	## on the states laid by hand and wrong on a shape nobody laid shows
	## here.
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	var wrong := PackedStringArray()
	var compared := 0
	var reshaped := 0
	var refused := 0
	for n in range(DRAWN):
		var row := _drawn(n)
		var s: LiquidState = row["state"]
		var spawns: Array[Dictionary] = row["spawns"]
		var twin := _copy(s)
		var expected := LiquidApplyStates.run_twin(row, twin)
		if int(expected["taken"]) < LiqSpawn.entries_of(spawns):
			refused += 1
		var plain := LiquidApplyPack.run(_copy(s), row["edits"], spawns, row["tick"], row["seed"], true)
		if plain["woken"]:
			reshaped += 1
		for ascending: bool in [true, false]:
			var packed := _copy(s)
			var result := _pack_of(row, packed, ascending)
			compared += 1
			var difference := LiquidParity.compare(twin, packed)
			if difference != "equal" or result["taken"] != expected["taken"] or result["woken"] != expected["woken"]:
				wrong.append("%s, %s: %s, taken %s for %s, woken %s for %s" % [row["name"], "ascending" if ascending else "descending", difference,
					str(result["taken"]), str(expected["taken"]), str(result["woken"]), str(expected["woken"])])
	var logged := counter.logged()
	OS.remove_logger(counter)
	var ok := wrong.is_empty() and compared == 2 * DRAWN and reshaped > 20 and refused > 5 and logged.is_empty()
	var msg := "expected the device's forms to equal the twin's apply on %d drawn states, cells ascending and descending, with more than 20 applies that merge or split and more than 5 whose pool refuses an entry, nothing logged; got %d compared, %d reshaped, %d refusing, %d wrong%s%s, logged %s" % [
		DRAWN, compared, reshaped, refused, wrong.size(), "" if wrong.is_empty() else ": ", "; ".join(wrong.slice(0, 4)), str(logged.slice(0, 3))]
	return H.result("apply_pack_on_drawn_states", ok, msg)


static func _test_crowd_cases_shape() -> Dictionary:
	## The crowd's cases are what they are named for (LiquidApplyStates.
	## crowd_cases; ruling R120 (5): what each stage costs at 4096
	## particles in one cell). Nine cases on a 16x16 grid, whose pool is
	## 4096 slots, every particle in cell 37 and every state one the
	## solver takes, the edits and the requests in range:
	##   crowd_edits     4096 of water of 32, 131_072 in all, listed, with
	##                   four edits. The twin's remove of 50_000 takes a
	##                   share of 32 * 50_000 / 131_072 = 12 of each,
	##                   49_152, and the remainder 848 from the first
	##                   particles' 20 each: forty-two die and the next
	##                   gives 8, so 4054 live on;
	##   crowd_compact   every second one dead, 2048;
	##   crowd_spawn     no particle; eight requests of 512 cells, which
	##                   expand to 4096 entries;
	##   crowd_one_key   4096 of one key, 32 each, the spawn amount in all;
	##   crowd_at_spawn  4096 at the spawn amount;
	##   crowd_no_pair_512 and _1024
	##                   511 and 1023 of water of 65_537, two of which pass
	##                   the spawn amount by 2, and one of mercury of 1;
	##   crowd_keys_512 and _1024
	##                   512 and 1024 particles of 32, as many keys.
	## The merge's cases are not run here: the twin takes up to a second
	## on one (the windowed parity runs them once a process). Break: lay a
	## crowd in two cells, give two particles of crowd_keys one key, or
	## let a request's amount pass a word.
	var rows := LiquidApplyStates.crowd_cases()
	var names := PackedStringArray()
	var wrong := PackedStringArray()
	var by_name := {}
	for row in rows:
		var case_name: String = row["name"]
		var s: LiquidState = row["state"]
		var edits: LiquidEdits = row["edits"]
		var spawns: Array[Dictionary] = row["spawns"]
		names.append(case_name)
		by_name[case_name] = row
		if s.width != 16 or s.height != 16 or s.capacity != 4096:
			wrong.append("%s: not a 16x16 grid of 4096 slots" % case_name)
		var refusal := LiquidStateRange.fault(s) + LiquidApplyLayout.edit_fault(edits, s.cell_count) + LiquidApplyLayout.spawn_fault(spawns, s.cell_count, s.sub_cap)
		if refusal != "":
			wrong.append("%s: %s" % [case_name, refusal])
		for i in range(s.live):
			if s.cell_of_particle(i) != LiquidApplyStates.CROWD_CELL:
				wrong.append("%s: particle %d stands in cell %d" % [case_name, i, s.cell_of_particle(i)])
				break
	var expected_names := PackedStringArray(["crowd_edits", "crowd_compact", "crowd_spawn", "crowd_one_key", "crowd_at_spawn", "crowd_no_pair_512",
		"crowd_no_pair_1024", "crowd_keys_512", "crowd_keys_1024"])
	var figures: Array[int] = []
	if names == expected_names and wrong.is_empty():
		var edited: LiquidState = by_name["crowd_edits"]["state"]
		var after := _copy(edited)
		LiquidApplyStates.run_twin(by_name["crowd_edits"], after)
		var compact: LiquidState = by_name["crowd_compact"]["state"]
		var spawned: LiquidState = by_name["crowd_spawn"]["state"]
		var requests: Array[Dictionary] = by_name["crowd_spawn"]["spawns"]
		var one_key: LiquidState = by_name["crowd_one_key"]["state"]
		var at_spawn: LiquidState = by_name["crowd_at_spawn"]["state"]
		figures = [edited.live, _total(edited), _alive(after), compact.live, _alive(compact), spawned.live, LiqSpawn.expand(requests, LiqSpawn.NO_LIMIT).size(),
			one_key.live, _total(one_key), at_spawn.live, _word_of(at_spawn, 4095, LiquidConstants.W_AMOUNT),
			one_key.cell_start[LiquidApplyStates.CROWD_CELL + 1] - one_key.cell_start[LiquidApplyStates.CROWD_CELL]]
		for count: int in [512, 1024]:
			var no_pair: LiquidState = by_name["crowd_no_pair_%d" % count]["state"]
			var keyed: LiquidState = by_name["crowd_keys_%d" % count]["state"]
			var keys := {}
			for i in range(keyed.live):
				keys[[keyed.particle(i, LiquidConstants.W_SUBSTANCE), keyed.particle(i, LiquidConstants.W_KIND), keyed.particle(i, LiquidConstants.W_SOLUTE_A),
					keyed.particle(i, LiquidConstants.W_SOLUTE_B)]] = true
			figures.append_array([no_pair.live, _word_of(no_pair, 0, LiquidConstants.W_AMOUNT), _word_of(no_pair, count - 1, LiquidConstants.W_SUBSTANCE),
				_word_of(no_pair, count - 1, LiquidConstants.W_AMOUNT), keyed.live, keys.size(), _total(keyed)])
	var expected: Array[int] = [4096, 131_072, 4054, 4096, 2048, 0, 4096, 4096, 131_072, 4096, 131_072, 4096,
		512, 65_537, H.MERCURY, 1, 512, 512, 16_384, 1024, 65_537, H.MERCURY, 1, 1024, 1024, 32_768]
	var ok := names == expected_names and wrong.is_empty() and figures == expected
	var msg := ("expected the cases %s, each on a 16x16 grid with its particles in cell 37, a state the solver takes, and [crowd_edits' particles, their "
		+ "amount, the particles alive after the twin's edits, crowd_compact's particles and those alive, crowd_spawn's particles and its entries, "
		+ "crowd_one_key's particles and their amount, crowd_at_spawn's particles and its last one's amount, the run of cell 37 in crowd_one_key's lists, "
		+ "then at 512 and at 1024: crowd_no_pair's particles, its first one's amount, its last one's substance and amount, crowd_keys' particles, "
		+ "their keys and their amount] = %s; got %s, wrong %s, %s") % [str(expected_names), str(expected), str(names), str(wrong.slice(0, 4)), str(figures)]
	return H.result("apply_crowd_cases_shape", ok, msg)


static func _word_of(s: LiquidState, i: int, word: int) -> int:
	## The word `word` of particle i of s, -1 when s holds no particle i: a
	## figure of a state that came out short is a figure that fails, not an
	## index past the particle buffer, which stops the test with a script
	## error and, under -d, the suite with it (the tests review's Minor 5).
	return s.particle(i, word) if i >= 0 and i < s.live else -1


static func _alive(s: LiquidState) -> int:
	## The particles of s with an amount above 0.
	var count := 0
	for i in range(s.live):
		if s.particle(i, LiquidConstants.W_AMOUNT) > 0:
			count += 1
	return count


static func _total(s: LiquidState) -> int:
	## The sum of the amounts of s's particles.
	var sum := 0
	for i in range(s.live):
		sum += s.particle(i, LiquidConstants.W_AMOUNT)
	return sum


static func _test_tail_in_the_bridges_order() -> Dictionary:
	## The apply parity's clause of a list longer than the pool, the twin's
	## half, with no device (TestLiquidParityApply.tail_twin; the windowed
	## clause runs a device beside the same twin and holds it to the same
	## figures). The pool: 4x4, 256 slots, 250 water particles of 600_000
	## laid (cells 0 to 9 hold sixteen, cells 10 to 15 fifteen), six slots
	## free; no two particles of this test are within the spawn amount
	## together and no cell that holds one holds fewer than SPLIT_BELOW, so
	## nothing merges and nothing splits. The first apply removes cell 0's
	## sixteen and hands two requests of water: 29 * FRAC_ONE + 5 =
	## 30_408_709 at 99_999 into cell 3, 30 parts (30 * 1_013_623 + 19:
	## the ranks 0 to 18 hold 1_013_624, the rest 1_013_623; 30 * 3333 +
	## 9: the ranks 0 to 8 hold 3334, the rest 3333), and 270 * FRAC_ONE +
	## 7 = 283_115_527 at 1_000_003 into cell 5, 271 parts (271 *
	## 1_044_706 + 201: the ranks 0 to 200 hold 1_044_707, the rest
	## 1_044_706; 271 * 3690 + 13: the ranks 0 to 12 hold 3691, the rest
	## 3690). 301 entries; 6 + 16 = 22 slots are free behind the
	## compaction, so 22 are taken, cell 3's ranks 0 to 21. What the
	## bridge then hands (TestLiquidParityApply.tail_of: the rows it
	## keeps waiting, by LiqSpawn.expand_from and LiqSpawn.rest_of, from
	## the count on, in the order of CellWorld.sort_spawn_requests): of
	## the 256 entries within the pool's capacity the 250 from the sixth
	## on wait a row each, and behind them the rest of cell 5's request,
	## its ranks 226 to 270, 45 parts of 1_044_706 at 3690, one row of
	## 47_011_770 at 166_050; the count 22 takes the first 16 off: 235
	## rows. Sorted by cell, then amount, then energy (one substance, one
	## kind), as runs of equal rows [cell, amount, energy, rows]:
	##   [3, 1_013_623, 3333, 8]      cell 3's ranks 22 to 29
	##   [5, 1_044_706, 3690, 25]     cell 5's ranks 201 to 225
	##   [5, 1_044_707, 3690, 188]    its ranks 13 to 200
	##   [5, 1_044_707, 3691, 13]     its ranks 0 to 12
	##   [5, 47_011_770, 166_050, 1]  the rest row
	## The second apply removes cell 1's sixteen and takes 16 of that
	## list: cell 3's eight and the first eight of cell 5. They are the
	## state's last sixteen particles: 8 in cell 3, 8 * 1_013_623 =
	## 8_108_984 at 8 * 3333 = 26_664, and 8 in cell 5, 8 * 1_044_706 =
	## 8_357_648 at 8 * 3690 = 29_520 (TestLiquidParityApply.TAIL_SECOND);
	## the pool is full again, 256. Break: hand the tail in the order its
	## entries were formed (the runs come out as cell 3's, then cell 5's
	## 13, 188 and 25, and cell 5's eight are its ranks 0 to 7, 8_357_656
	## at 29_528), sort by amount downward, leave the rest of a request
	## out of what waits (234 rows), or form the waiting rows from the
	## first entry on (241 rows: the count then cuts them at cell 3's rank
	## 16, and the second apply takes fourteen of cell 3 and two of cell
	## 5).
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	var got := TestLiquidParityApply.tail_twin()
	var logged := counter.logged()
	OS.remove_logger(counter)
	var figures: Array = got["figures"]
	var runs: Array = got["runs"]
	var spawned: Array = got["spawned"]
	var want_runs := [[3, 1_013_623, 3333, 8], [5, 1_044_706, 3690, 25], [5, 1_044_707, 3690, 188], [5, 1_044_707, 3691, 13],
		[5, 47_011_770, 166_050, 1]]
	var by_hand := (29 * ONE + 5 == 30 * 1_013_623 + 19 and 99_999 == 30 * 3333 + 9 and 270 * ONE + 7 == 271 * 1_044_706 + 201
		and 1_000_003 == 271 * 3690 + 13 and 45 * 1_044_706 == 47_011_770 and 45 * 3690 == 166_050 and 8 + 25 + 188 + 13 + 1 == 235
		and 8 * 1_013_623 == 8_108_984 and 8 * 3333 == 26_664 and 8 * 1_044_706 == 8_357_648 and 8 * 3690 == 29_520)
	var ok := (figures == [22, 235, 16, 256] and runs == want_runs and spawned == TestLiquidParityApply.TAIL_SECOND and by_hand
		and logged.is_empty())
	var msg := "expected the twin's half of the tail's clause: [the entries the first apply took, the rows handed again, the entries the second apply took, the live count] = [22, 235, 16, 256], the list handed again as runs [cell, amount, energy, rows] = %s, the second apply's sixteen [in cell 3, their amounts, their energies, in cell 5, their amounts, their energies] = %s, the figures' arithmetic by hand and nothing logged; got %s, %s, %s, by hand %s, logged %s" % [
		str(want_runs), str(TestLiquidParityApply.TAIL_SECOND), str(figures), str(runs), str(spawned), str(by_hand), str(logged.slice(0, 3))]
	return H.result("apply_tail_in_the_bridges_order", ok, msg)


static func _test_sized_states_run_on_the_twin() -> Dictionary:
	## The size rule's fixture proves itself (LiquidApplyStates.
	## sized_cases; the vacuity guard of the two tests below and of the
	## windowed parity that runs the stage on them): sixty-five cases
	## with distinct names, every one of the stage MERGE_SPLIT; each state is
	## one the solver takes (LiquidGpuFrame.upload_refusal reads "" on a
	## frame of its shape) with every word a stage indexes by in range
	## (LiquidStateRange.fault reads ""); the twin's sized walk runs on it
	## with no line logged (an assert of the twin would log one); and
	## between them the cases show everything SIZED_MUST_SEE names
	## (LiquidApplyStates.tally_sized, whose comment says by what sign
	## each is known, and tally_lone for the lone clause's two, by the
	## twin's own counts). The count, by the tests the states are from: the
	## mend's eight cells 1; the division's edge and its next boundary 2;
	## the cap's three boundaries 3; the particle of a cell's three 3; the
	## cell of three acts 1; the count after the mend 1; the border 1;
	## the fifteen states on which the rule is silent, three of them walked
	## twice, 18; the mended cells 1, the dead slot's two boundaries 2,
	## the cells of one, two and three above the size 3 and their grid 1;
	## the four of the wake 4; the three credit scenes 3; the ceiling on
	## either side 1: 45; and the lone clause's (amendment 3, S33; ruling
	## R421), from its ten tests' builders: the lone particle divided and
	## its next boundary 2, the one under two slivers and its next
	## boundary 2, the second of a key 1, gas and sediment 1, the flight
	## test's cells 1, the same at the next boundary with the cell below
	## typed FLUID 1 and the drops 1, the cell
	## at MERGE_ABOVE 1, the cap's three boundaries 3, the full pool 1
	## and the pool with one slot 1, the halves and their next boundary
	## 2, the counts' cells 1: 18; and the two of the majority below a
	## lone particle (Task F6's review), laid in the fixture: 2, 65 in
	## all. Forty-eight
	## of them wake the solver, by their tests' own returns: 1; 1 of 2
	## (the edge's next boundary is at rest); 2 of 3 and 2 of 3 (each
	## third walk is at rest); 1; 1; 1; of the eighteen the twelve its
	## test names true ([true, false], false, true, false, true, true,
	## false, [true, false], true, [true, true], true, false, true, true,
	## true); 1, 2, 3 and 1; 2 of 4 (the mend alone and the division
	## alone); the three credit scenes; and the ceiling: 1 + 1 + 2 + 2 +
	## 1 + 1 + 1 + 12 + 7 + 2 + 3 + 1 = 34; of the lone clause's
	## eighteen: 1 of 2 and 1 of 2 (each next boundary is at rest), 1, 1,
	## 1, 1 and 1 (the flight scene's later state divides the particle
	## the first walk left), 1, 2 of 3 (the cap's third walk is at rest), 0
	## (the full pool) and 1, 1 of 2, 1: 13; and of the two of the
	## majority below the denser one: 1, 48 in all. What each leaves is its own
	## test's, by hand there (TestLiquidSizeRule, TestLiquidBoundary): no
	## figure of a law is pinned again here, but those of the three
	## states laid in the fixture for the device's form. The two of the
	## majority below (LiquidApplyStates.laid_lone_over, whose comment
	## derives them): a lone water of 40_000 in a cell typed AIR over a
	## cell it does not fit by one quantum and that is not typed FLUID.
	## With steam the majority below, lighter than water, the cell below
	## does not carry it: the twin reads it in flight
	## (LiqSettlePair.in_flight) and the walk leaves one particle of
	## 40_000 and does not wake; with mercury it is carried, not in
	## flight, and the walk leaves two of 20_000 and wakes: [in flight
	## before, the amounts after, woken] = LONE_OVER. They are the
	## fixture's only states on the lighter side of carried_below's
	## density test: a device form that read "carried" wherever the
	## particle does not fit divides the first, and
	## apply_pack_sized_equals_twin reads it unequal. The ceiling's
	## (LiquidApplyStates.laid_ceiling: a
	## sliver of 10_000 with energy 1, a particle of its key with energy
	## 2 and four mercuries that keep the cell at SPLIT_BELOW or more, in
	## four cells). The twin's sized walk at tick 2, seed 1, leaves of
	## it: in cell 5 the sliver (index 0) takes the particle behind it,
	## 10_000 + 252_144 = 262_144 = SIZE_MAX_Q, which is within the size:
	## index 0 holds 262_144 with energy 1 + 2 = 3 and index 1 is dead
	## with energy 0; in cell 6 the sum is 10_000 + 252_145 = 262_145,
	## past the size: indices 6 and 7 stand at 10_000 and 252_145 with
	## energies 1 and 2; in cell 9 the sliver (13) joins the particle
	## before it (12), the lower index: 262_144 with energy 3, index 13
	## dead; in cell 10 nothing joins: 252_145 and 10_000, energies 2
	## and 1. Nothing splits: 262_144 is not above the size and each
	## cell holds five or six, not under SPLIT_BELOW = 4; so 24 live and
	## the walk returns true. [amounts of 0, 1, 6, 7, 12, 13, 18, 19;
	## their energies; live; woken] = CEILING. Break: lay a state the
	## twin stops on or
	## the solver refuses, lose a case, or lose what a case was laid to
	## show (a state on which the two forms could agree by doing
	## nothing).
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	var rows := LiquidApplyStates.sized_cases()
	var names := {}
	var faults := PackedStringArray()
	var seen := {}
	var woken := 0
	var ceiling: Array = []
	var lone_over: Array = []
	for row in rows:
		var case_name: String = row["name"]
		var s: LiquidState = row["state"]
		names[case_name] = true
		var frame := LiquidGpuFrame.new()
		frame.setup(s.width, s.height, s.sub_cap, 1)
		var refusal := frame.upload_refusal(s)
		if refusal == "":
			refusal = LiquidStateRange.fault(s)
		if refusal == "" and row["stage"] != LiquidDispatchPlan.MERGE_SPLIT:
			refusal = "its stage is %s" % str(row["stage"])
		if refusal != "":
			faults.append("%s: %s" % [case_name, refusal])
		var after := _copy(s)
		var result := LiquidApplyStates.run_twin(row, after)
		LiquidApplyStates.tally_sized(s, after, seen)
		LiquidApplyStates.tally_lone(row, seen)
		if result["woken"]:
			woken += 1
		if case_name == "sized_ceiling_on_either_side":
			var amounts: Array[int] = []
			var energies: Array[int] = []
			for i: int in [0, 1, 6, 7, 12, 13, 18, 19]:
				amounts.append(after.particle(i, LiquidConstants.W_AMOUNT))
				energies.append(after.particle(i, LiquidConstants.W_ENERGY))
			ceiling = [amounts, energies, after.live, result["woken"]]
		if case_name == "sized_lone_over_a_lighter_majority" or case_name == "sized_lone_over_a_denser_majority":
			var left: Array[int] = []
			for i in range(after.live):
				left.append(after.particle(i, LiquidConstants.W_AMOUNT))
			lone_over.append([LiqSettlePair.in_flight(s, 0), left, result["woken"]])
	var logged := counter.logged()
	OS.remove_logger(counter)
	var unmet := PackedStringArray()
	for what in LiquidApplyStates.SIZED_MUST_SEE:
		if int(seen.get(what, 0)) == 0:
			unmet.append(what)
	var ok := (rows.size() == 65 and names.size() == 65 and faults.is_empty() and unmet.is_empty() and woken == 48 and ceiling == CEILING
		and lone_over == LONE_OVER and logged.is_empty())
	var msg := "expected 65 cases of the sized walk with distinct names, none refused, 48 of them waking the solver, everything SIZED_MUST_SEE names (%d) shown, the ceiling's [amounts, energies, live, woken] = %s, of the lone water over a lighter majority and over a denser one [in flight before, the amounts after, woken] = %s and nothing logged; got %d cases (%d names), refused %s, %d waking, not met %s, the ceiling's %s, the lone water's %s, logged %s" % [
		LiquidApplyStates.SIZED_MUST_SEE.size(), str(CEILING), str(LONE_OVER), rows.size(), names.size(), str(faults), woken, str(unmet), str(ceiling),
		str(lone_over), str(logged.slice(0, 3))]
	return H.result("apply_sized_states_run_on_the_twin", ok, msg)


static func _sized_rows() -> Array[Dictionary]:
	## The fixture's states the sized walk is held on, as cases of the
	## stage MERGE_SPLIT: the size rule's own (sized_cases) and, with the cell
	## lists built on it as the apply builds them before the walk, the
	## state of every case of cases(), whatever stage it was laid for (the
	## merge and split's nine among them), at its tick and seed.
	## edits_crowded is the dearest of them, a 16x16 pool's 4096
	## particles of a cell each in one cell, where nothing is a sliver,
	## nothing pairs and no slot is free: the twin's merge weighs its
	## 8_386_560 pairs to find that, a second and a fifth as measured,
	## once a run (_sized_walks). The crowd's nine
	## (LiquidApplyStates.crowd_cases) are no rows of the headless sized
	## walk: the twin's searches on them are dear in GDScript, and they
	## are held on the stage by the windowed parity's clause 7, which
	## compares each with the twin's sized walk and times it.
	var rows: Array[Dictionary] = []
	for row in LiquidApplyStates.cases():
		var s := _copy(row["state"])
		LiqCellLists.run(s)
		rows.append(_sized_row("%s, sized" % str(row["name"]), s, row["tick"], row["seed"]))
	rows.append_array(LiquidApplyStates.sized_cases())
	return rows


static func _sized_row(case_name: String, s: LiquidState, tick: int, run_seed: int) -> Dictionary:
	## A case of the stage MERGE_SPLIT on s, in the fixture's form: no edit and
	## no request.
	var none: Array[Dictionary] = []
	return {"name": case_name, "stage": LiquidDispatchPlan.MERGE_SPLIT, "state": s, "edits": LiquidEdits.new(), "spawns": none, "tick": tick,
		"seed": run_seed, "props": L.props()}


static func _sized_walks() -> Array[Dictionary]:
	## The states the sized walk is held on, the fixture's (_sized_rows)
	## and then the SIZED_DRAWN drawn ones (LiquidApplyStates.
	## drawn_sized), each case with
	## two keys more: "twin", the state the twin's sized walk
	## (LiqMergeSplit.run) leaves of a copy of its state at its tick
	## and seed, and "woken", what that walk returned. Built once a run
	## (_walks_held); no caller writes to a row or to its states.
	if _walks_held.is_empty():
		var rows := _sized_rows()
		for n in range(SIZED_DRAWN):
			rows.append(LiquidApplyStates.drawn_sized(n))
		for row in rows:
			var twin := _copy(row["state"])
			row["woken"] = LiqMergeSplit.run(twin, row["tick"], row["seed"])
			row["twin"] = twin
		_walks_held = rows
	return _walks_held


static func _test_pack_sized_equals_twin() -> Dictionary:
	## The device's form of the walk with the size rule equals the twin's
	## (settling design 6.11 and 6.9; exact S1, P3; the settling plan's
	## Task 11; ruling R190). LiquidApplyPack.merge_split is the
	## road liq_merge_split.glsl takes (since the settling plan's Task
	## 17): part 0, a cell an invocation,
	## mends by a scan that goes on from where it stood (a sliver looks
	## for its lowest partner before it, and when it has none takes its
	## partners behind it in turn while it is a sliver; the pack's header
	## has the argument that these are the twin's joins, which searches
	## again from the list's first particle after every join), merges by
	## the scan in force, counts its live particles again behind both and
	## counts the splits it is due by the pass's clauses (the size rule's
	## two and, in the form of spike 8's measured stage text, the lone
	## clause of amendment 3, S33: LiquidApplyPack.split_clause,
	## lone_divides and in_flight; ruling R421), three at the most;
	## part 1 sums them over the cells before; part 2, a cell an
	## invocation, makes each cell's splits into the slots its sum names;
	## and a join takes the sink credit among its means, two products of
	## a credit and an amount in two words (each passes a word wherever a
	## credit of 2^15 or more meets an amount of 2^16 or more). It is
	## held to leave the words LiqMergeSplit.run leaves, array for
	## array and scalar for scalar (LiquidParity.compare), and to wake
	## when the twin wakes, the cells taken ascending and descending:
	##   - on every state of the fixture (_sized_rows): the sixty-five
	##     of the size rule, each but three from the builder of the
	##     unit test that derives its figures by hand (the cell of four
	##     that the mend takes to three and the clause in force then
	##     halves, ruling R190's, among them; the ceiling on
	##     either side of a sliver, an edge of each of the form's two
	##     scans; and the eighteen states of the lone clause's ten tests,
	##     which hold each condition of S33 on both its sides, the
	##     flight test's with their fields laid by hand; and the two of
	##     the majority below a lone particle that does not fit the cell
	##     under it, lighter and denser, which hold the density test of
	##     the form's carried_below), and the states
	##     of the thirty-four cases of cases(), lists built: 99 states,
	##     198 comparisons;
	##   - on SIZED_DRAWN = 400 states drawn by a seeded integer
	##     generator (LiquidApplyStates.drawn_sized: slivers, particles
	##     above SIZE_MAX_Q,
	##     amounts at the edges of the rule's figures, credits across
	##     their range and at both its ends, crowds, dead particles, and
	##     a pool short of slots in every fourth): 800 comparisons. State
	##     n is a function of LiquidApplyStates.SIZED_SEED = 31_117 and n
	##     alone: a failing line names "sized drawn n", and
	##     LiquidApplyStates.drawn_sized(n) lays that state again, the
	##     state the windowed parity's clause 1 runs on the stage under
	##     the same name.
	## The draws must reach what the form is for: each thing
	## SIZED_MUST_SEE names is shown by at least fifty of the draws'
	## cells or particles (the counts are in the message, the least of
	## them 110 as the draws stand; the floor is no law's figure, only a
	## guard that the draws stay what they were laid to be; a draw's
	## fields are not built, so its lone particles are carried in the
	## grid's last row and in flight above it), and nothing
	## is logged (the draws lay nothing the twin stops on: a credit
	## outside its range would be an assert's line).
	## Break: take the cell's count for the clause in force before the
	## mend, or once for both parts; start the mend's scan behind the
	## sliver alone (a partner before it is missed), or go on scanning
	## when the sliver has grown to SIZE_MIN_Q; join into the sliver's
	## index whichever is lower; test a partner by the spawn amount; mend
	## behind the merge; count a merged cell no split; let the size
	## clause wait for a cell under SPLIT_BELOW; leave the cap of three
	## out of the count or out of the splitting; halve the credit with
	## the sums or leave it out of the means; form the credit's mean
	## in one word; or, of the lone clause: leave it out of the count or
	## out of the splitting, drop one of its conditions (the two
	## slivers, MERGE_ABOVE, the kind, the key, the flight), or read the
	## flight test without one of its three parts.
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	var rows := _sized_walks()
	var laid := rows.size() - SIZED_DRAWN
	var wrong := PackedStringArray()
	var seen := {}
	for k in range(rows.size()):
		var row := rows[k]
		var s: LiquidState = row["state"]
		var twin: LiquidState = row["twin"]
		var expected: bool = row["woken"]
		if k >= laid:
			LiquidApplyStates.tally_sized(s, twin, seen)
			LiquidApplyStates.tally_lone(row, seen)
		for ascending: bool in [true, false]:
			var packed := _copy(s)
			var woken := LiquidApplyPack.merge_split(packed, row["tick"], row["seed"], ascending)
			var difference := LiquidParity.compare(twin, packed)
			if difference != "equal" or woken != expected:
				wrong.append("%s, %s: %s, woken %s for %s" % [row["name"], "ascending" if ascending else "descending", difference, str(woken),
					str(expected)])
	var logged := counter.logged()
	OS.remove_logger(counter)
	var shown: Array[int] = []
	var thin := PackedStringArray()
	for what in LiquidApplyStates.SIZED_MUST_SEE:
		var times := int(seen.get(what, 0))
		shown.append(times)
		if times < 50:
			thin.append(what)
	var ok := wrong.is_empty() and laid == 99 and rows.size() == 99 + SIZED_DRAWN and thin.is_empty() and logged.is_empty()
	var msg := "expected the device's form of the sized walk to leave the twin's state and wake on the fixture's 99 states and on %d drawn ones, cells ascending and descending, each thing SIZED_MUST_SEE names shown at least 50 times by the draws, nothing logged; got %d laid states, %d wrong%s%s, shown %s (thin: %s), logged %s" % [
		SIZED_DRAWN, laid, wrong.size(), "" if wrong.is_empty() else ": ", "; ".join(wrong.slice(0, 4)), str(shown), str(thin),
		str(logged.slice(0, 3))]
	return H.result("apply_pack_sized_equals_twin", ok, msg)


static func _cover_state(free: int) -> LiquidState:
	## The state of apply_pack_sized_cover with `free` slots of its pool
	## free, the lists built: a 4x4 grid, whose pool is 256 slots, with
	## the thirty-three particles that test's comment places in the cells
	## 1, 2, 6, 9 and 12, and a crowd of waters of 70_000 in cell 5 that
	## fills the pool to `free` short.
	var s := LiquidApplyStates.blank(4, 4)
	for k in range(5):
		LiquidApplyStates.put(s, 1, H.WATER, LIQUID, 300_000, 10 * (k + 1))
	LiquidApplyStates.put(s, 2, H.WATER, LIQUID, 300_000, 60)
	LiquidApplyStates.put(s, 6, H.WATER, LIQUID, 140_000, 7)
	LiquidApplyStates.put(s, 6, H.WATER, LIQUID, 140_000, 9)
	LiquidApplyStates.put(s, 6, H.MERCURY, LIQUID, 70_000, 1)
	LiquidApplyStates.put(s, 9, H.WATER, LIQUID, 300_000, 100)
	LiquidApplyStates.put(s, 9, H.WATER, LIQUID, 300_000, 200)
	LiquidApplyStates.put(s, 9, H.WATER, LIQUID, 140_000, 3)
	LiquidApplyStates.put(s, 12, H.WATER, LIQUID, 300_000, 1000)
	for _k in range(20):
		LiquidApplyStates.put(s, 12, H.WATER, LIQUID, 30_000, 2)
	while s.live < s.capacity - free:
		LiquidApplyStates.put(s, 5, H.WATER, LIQUID, 70_000, 700)
	LiqCellLists.run(s)
	return s


static func _due_of(s: LiquidState, tick: int, run_seed: int, ascending: bool) -> PackedInt32Array:
	## The splits' buffer after part 0 of the sized form on s, the cells
	## in the order given: behind the header, the splits each cell is
	## due.
	var splits := PackedInt32Array()
	splits.resize(LiquidApplyLayout.splits_words(s.cell_count))
	splits.fill(0)
	for n in range(s.cell_count):
		LiquidApplyPack.reshape_cell(s, splits, n if ascending else s.cell_count - 1 - n, 0, tick, run_seed)
	return splits


static func _halves_of(s: LiquidState, first: int) -> Array:
	## The particles of s from index `first` on as rows [cell, amount,
	## energy]: the halves a walk appended behind `first` particles.
	var rows: Array = []
	for i in range(first, s.live):
		rows.append([s.cell_of_particle(i), s.particle(i, LiquidConstants.W_AMOUNT), s.particle(i, LiquidConstants.W_ENERGY)])
	return rows


static func _test_pack_sized_cover() -> Dictionary:
	## The splits a cell is counted, and the pool that has fewer slots
	## than splits (settling design 6.11: "a cell splits at most
	## SPLIT_BELOW - 1 = 3 particles a boundary by the two clauses
	## together, so the pool's reserve of liquids 6.7 (R123) and the
	## GPU's cover stand as they are"; rulings R108 and R120 (2)). Part 0
	## of the device's form counts what the twin's split pass would make
	## of the cell with slots to spare; part 1 sums the counts over the
	## cells before and reads the pool; part 2 makes a cell's t-th split
	## when its number in the walk, the sum before the cell and t, is
	## under the free slots, into the slot that number names. A 4x4 grid,
	## 256 slots, run seed 2111 at tick 5:
	##   cell 1   indices 0 to 4, five waters of 300_000 at the energies
	##            10, 20, 30, 40 and 50, each above SIZE_MAX_Q = 262_144:
	##            counted 3, the cap, not 5;
	##   cell 2   index 5, a water of 300_000 at energy 60, alone: 1;
	##   cell 6   indices 6 and 7, waters of 140_000 at the energies 7
	##            and 9, and index 8, a mercury of 70_000: three live, so
	##            index 6, above the spawn amount, is due by the clause
	##            in force, and the cell then holds four: index 7 is
	##            not. 1;
	##   cell 9   indices 9 and 10, waters of 300_000 at the energies 100
	##            and 200, and index 11, a water of 140_000: 9 and 10 by
	##            their size, and with them the cell holds five, so 11 is
	##            not. 2;
	##   cell 12  index 12, a water of 300_000, and indices 13 to 32,
	##            twenty of 30_000 (no slivers): twenty-one live, above
	##            MERGE_ABOVE. The merge: 13 takes 14, 15 and 16 (120_000;
	##            a fifth would pass the spawn amount), 17 takes 18 and
	##            19 (90_000), and sixteen are left. Index 12 is above
	##            the size whatever the count: 1, in a cell that merged
	##            (the form before the rule counted such a cell none);
	##   cell 5   the crowd, waters of 70_000, no two within the spawn
	##            amount and none above it: 0.
	## The lone clause of amendment 3 (S33) counts nothing here: the one
	## particle alone of its key that the size rule leaves, cell 6's
	## mercury, stands over a cell that reads empty (no field is built
	## on this state), so it is in flight; cell 12, in the last row,
	## holds seventeen.
	## The counts by cell [0, 3, 1, 0, 0, 0, 1, 0, 0, 2, 0, 0, 1, 0, 0,
	## 0], eight in all, whichever way the cells are taken; the sums
	## before each cell [0, 0, 3, 4, 4, 4, 4, 5, 5, 5, 7, 7, 7, 8, 8, 8].
	## With six slots free (a crowd of 217, 250 live): the header reads
	## the first slot 250 and 6 free, and live moves on to 256. The
	## walk's splits 0 to 5 happen and 6 and 7 do not: cell 1's three
	## (the halves of the indices 0, 1 and 2: 150_000 at the energies 5,
	## 10 and 15, in the slots 250 to 252), cell 2's (150_000 at 30, slot
	## 253), cell 6's (70_000 at 7 / 2 = 3, slot 254) and the first of
	## cell 9's two (index 9's: 150_000 at 50, slot 255); index 10, cell
	## 9's second, and index 12 keep 300_000, as the indices 3 and 4 do
	## for the cap. Those are the first six of the twin's walk, in its
	## order: the state equals the twin's, cells ascending and
	## descending, and so it does at every other pool tried. By the
	## slots free, [live before, the halves made, their cells in slot
	## order]: 0 free [256, 0, none]; 3 [253, 3, cell 1's]; 6 [250, 6,
	## 1, 1, 1, 2, 6, 9]; 8 [248, 8, and 9 and 12]; 11 [245, 8, the
	## same].
	## And on every state of the equality's test, laid and drawn: no cell
	## is counted more than three, the count is the pool's to ignore (it
	## is what the twin makes of the cell wherever the pool had a slot
	## left at the walk's end), cells that hold more than three particles
	## above the size are counted three (507 of them as the draws stand;
	## the test asks for fifty), and the live count after the walk
	## stays within the apply's last cover, the count before and three a
	## cell (LiquidApplyLayout.covers), the reserve the bridge keeps.
	## Break: count every particle above the size (cell 1 is counted 5,
	## past the reserve of three a cell, and every sum behind it names
	## slots the twin's splits do not have), count a merged cell none,
	## count by the clause in force alone (cells 1 and 12 read 0, and cell
	## 9, which holds three, 1), leave a pass's splits out of the count
	## its clause reads (cell 6 reads 2), sum in another order than the
	## cells', let a cell short of slots make its last splits for its
	## first, or read the free
	## slots behind the merge's dead (cell 12's five dead slots are in
	## use until the compaction).
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	var tick := 5
	var run_seed := LiquidApplyStates.SEED
	var s := _cover_state(6)
	var crowd := s.live - COVER_LAID
	var above := 0
	for i in LiquidApplyPack.run_of(s, 1):
		if s.particle(i, LiquidConstants.W_AMOUNT) > SIZE_MAX:
			above += 1
	var due := _due_of(_copy(s), tick, run_seed, true)
	var due_descending := _due_of(_copy(s), tick, run_seed, false)
	var parted := _copy(s)
	var splits := _due_of(parted, tick, run_seed, true)
	LiquidApplyPack.sum_splits(parted, splits)
	var summed := splits.duplicate()
	var live_summed := parted.live
	for cell in range(parted.cell_count):
		LiquidApplyPack.reshape_cell(parted, splits, cell, 2, tick, run_seed)
	var waiting: Array[int] = []
	for i: int in [3, 4, 10, 12]:
		waiting.append(parted.particle(i, LiquidConstants.W_AMOUNT))
	var pools: Array = []
	var unequal := PackedStringArray()
	for free: int in [0, 3, 6, 8, 11]:
		var laid := _cover_state(free)
		var twin := _copy(laid)
		var expected := LiqMergeSplit.run(twin, tick, run_seed)
		var cells: Array[int] = []
		for row: Array in _halves_of(twin, laid.live):
			cells.append(row[0])
		pools.append([laid.live, twin.live - laid.live, cells])
		for ascending: bool in [true, false]:
			var packed := _copy(laid)
			var woken := LiquidApplyPack.merge_split(packed, tick, run_seed, ascending)
			var difference := LiquidParity.compare(twin, packed)
			if difference != "equal" or woken != expected:
				unequal.append("%d free, %s: %s" % [free, "ascending" if ascending else "descending", difference])
	var rows := _sized_walks()
	var most := 0
	var capped := 0
	var faults := PackedStringArray()
	for row in rows:
		var before: LiquidState = row["state"]
		var counted := _due_of(_copy(before), row["tick"], row["seed"], true)
		var twin: LiquidState = row["twin"]
		var made := PackedInt32Array()
		made.resize(before.cell_count)
		made.fill(0)
		for i in range(before.live, twin.live):
			made[twin.cell_of_particle(i)] += 1
		var cover := LiquidApplyLayout.covers(before.live, 0, before.cell_count, before.capacity)[2]
		if twin.live > cover:
			faults.append("%s: %d live past the cover %d" % [row["name"], twin.live, cover])
		for cell in range(before.cell_count):
			var count := counted[LiquidApplyLayout.SL_HEADER_WORDS + cell]
			most = maxi(most, count)
			if twin.live < twin.capacity and count != made[cell]:
				faults.append("%s: cell %d counted %d, the twin made %d" % [row["name"], cell, count, made[cell]])
			var above_size := 0
			for i in LiquidApplyPack.run_of(before, cell):
				if before.particle(i, LiquidConstants.W_AMOUNT) > SIZE_MAX:
					above_size += 1
			if count == PER_CELL and above_size > PER_CELL:
				capped += 1
	var logged := counter.logged()
	OS.remove_logger(counter)
	var want_due := PackedInt32Array([0, 0, 0, 0, 0, 3, 1, 0, 0, 0, 1, 0, 0, 2, 0, 0, 1, 0, 0, 0])
	var want_summed := PackedInt32Array([250, 6, 0, 0, 0, 0, 3, 4, 4, 4, 4, 5, 5, 5, 7, 7, 7, 8, 8, 8])
	var want_halves := [[1, 150_000, 5], [1, 150_000, 10], [1, 150_000, 15], [2, 150_000, 30], [6, 70_000, 3], [9, 150_000, 50]]
	var want_pools := [[256, 0, []], [253, 3, [1, 1, 1]], [250, 6, [1, 1, 1, 2, 6, 9]], [248, 8, [1, 1, 1, 2, 6, 9, 9, 12]],
		[245, 8, [1, 1, 1, 2, 6, 9, 9, 12]]]
	var facts: Array[int] = [crowd, s.live, above, live_summed, parted.live, PER_CELL, LiquidApplyLayout.SL_HEADER_WORDS,
		LiquidApplyLayout.SL_FIRST, LiquidApplyLayout.SL_FREE]
	var ok := (due == want_due and due_descending == want_due and summed == want_summed and _halves_of(parted, s.live) == want_halves
		and waiting == [300_000, 300_000, 300_000, 300_000] and facts == [217, 250, 5, 256, 256, 3, 4, 0, 1] and str(pools) == str(want_pools)
		and unequal.is_empty() and most == PER_CELL and capped >= 50 and faults.is_empty() and logged.is_empty())
	var msg := ("expected the splits' buffer after part 0 %s, cells ascending and descending, and after the sum %s; the halves [cell, amount, "
		+ "energy] %s with the indices 3, 4, 10 and 12 at 300000 each; [the crowd, live, cell 1's particles above the size, live after the "
		+ "sum, after part 2, SPLITS_PER_CELL, the header's words, SL_FIRST, SL_FREE] = [217, 250, 5, 256, 256, 3, 4, 0, 1]; by the slots "
		+ "free 0, 3, 6, 8 and 11 [live before, the halves, their cells] %s, each state the twin's; and over the %d laid and drawn states "
		+ "no cell counted more than 3, at least 50 cells of more than three particles above the size counted 3, every count the twin's "
		+ "where the pool had room, the last cover held, nothing logged; got %s and %s, %s, %s, waiting %s, %s, %s, unequal %s, the most %d, "
		+ "capped %d, faults %s, logged %s") % [
			str(want_due), str(want_summed), str(want_halves), str(want_pools), rows.size(), str(due), str(due_descending), str(summed),
			str(_halves_of(parted, s.live)), str(waiting), str(facts), str(pools), str(unequal.slice(0, 4)), most, capped,
			str(faults.slice(0, 4)), str(logged.slice(0, 3))]
	return H.result("apply_pack_sized_cover", ok, msg)


static func _test_box_boundaries_replayed() -> Dictionary:
	## The width box's boundaries the windowed parity runs (ruling R288;
	## the settling plan's Task 17; LiquidApplyStates.box_cases), the
	## fixture's own proof: not a failing-first test, it passes when the
	## fixture is right. LiquidApplyStates.box_replay runs the box
	## width:16:Oil as TestLiquidSettleScenes.front_box(true) runs it (a
	## tick: twelve substeps, then the twin's apply with nothing handed
	## and the spigot as the state holds it) and lays a WHOLE case of the
	## state copied before each apply that raises the live count. Pinned
	## by replay (exact T4), not derived, and taken again under the flat
	## settle law in amendment 3's Task F6 (2026-12-26), the replay run
	## twice: asleep at tick 69 with the hash 5251031294200673716 and 190
	## live from 176 laid, which TestLiquidSettleScenes.FRONT_BOUNDARY
	## holds as [tick, hash, ..., live], and nine boundaries that raise
	## the live count, at the ticks 1 to 6, 20, 24 and 25 (it falls
	## between: 190 after tick 6, 186 before tick 20; no particle above
	## SIZE_MAX_Q at any of the nine, a sliver at one, and at the ticks
	## 4, 5 and 6 two of the divisions are the lone clause's, S33).
	## Under the stage's first law the record's row was first sleep 67,
	## end hash 1433972325552695852, live 199, live_rises 12, live_falls
	## 0 (tests/perf/liquids/settling/logs/record_width/rows.md).
	## So: nine cases, named by nine distinct ticks under 69 + 1;
	## the replay stops at FRONT_BOUNDARY's tick with its hash and live
	## count; the event each apply was handed is CellTick.spigot_off()
	## (the box lays no spigot), the one a WHOLE case hands; every
	## state is one the solver takes and the range check passes (the
	## registry's table, an 18x6 grid with its wall ring); the twin's
	## apply on a fresh twin over each case (LiquidApplyStates.run_twin)
	## leaves the state the replay's apply left (a case is that
	## boundary, whatever the replay's solver held besides its state)
	## and a live count above the case's; and the device's form of the
	## apply (LiquidApplyPack.run, the walk with the size rule in it)
	## equals it word for word, with the twin's count taken and wake,
	## the cells and items taken ascending and descending: 18
	## comparisons. Nothing is logged. Break: lay a case of a boundary
	## that does not divide, copy the state behind its apply, hand the
	## case another event than the replay's, or replay the box another
	## way than front_box does.
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	var replay := LiquidApplyStates.box_replay()
	var rows: Array[Dictionary] = replay["cases"]
	var after: Array[LiquidState] = replay["after"]
	var spigots: Array[bool] = replay["spigots"]
	var figures: Array[int] = replay["figures"]
	var ticks := {}
	var faults := PackedStringArray()
	var wrong := PackedStringArray()
	var compared := 0
	for n in range(rows.size()):
		var row := rows[n]
		var case_name: String = row["name"]
		var s: LiquidState = row["state"]
		ticks[int(row["tick"])] = true
		if row["stage"] != LiquidApplyStates.WHOLE or row["seed"] != SettlingScenes.TWIN_SEED or not spigots[n]:
			faults.append("%s: stage %s, seed %d, spigot off %s" % [case_name, str(row["stage"]), int(row["seed"]), str(spigots[n])])
		var frame := LiquidGpuFrame.new()
		frame.setup(s.width, s.height, s.sub_cap, 1)
		var refusal := frame.upload_refusal(s)
		if refusal == "":
			refusal = LiquidStateRange.fault(s)
		if refusal != "":
			faults.append("%s: %s" % [case_name, refusal])
		var twin := _copy(s)
		var expected := LiquidApplyStates.run_twin(row, twin)
		var replayed := LiquidParity.compare(after[n], twin)
		if replayed != "equal" or twin.live <= s.live:
			faults.append("%s: the twin's apply on the case against the replay's: %s, live %d from %d" % [case_name, replayed, twin.live, s.live])
		for ascending: bool in [true, false]:
			var packed := _copy(s)
			var result := _pack_of(row, packed, ascending)
			compared += 1
			var difference := LiquidParity.compare(twin, packed)
			if difference != "equal" or result["taken"] != expected["taken"] or result["woken"] != expected["woken"]:
				wrong.append("%s, %s: %s, taken %s for %s, woken %s for %s" % [case_name, "ascending" if ascending else "descending", difference,
					str(result["taken"]), str(expected["taken"]), str(result["woken"]), str(expected["woken"])])
	var logged := counter.logged()
	OS.remove_logger(counter)
	var ends: Array[int] = [TestLiquidSettleScenes.FRONT_BOUNDARY[0], TestLiquidSettleScenes.FRONT_BOUNDARY[1], TestLiquidSettleScenes.FRONT_BOUNDARY[5]]
	var latest := 0
	for tick: int in ticks:
		latest = maxi(latest, tick)
	var ok := (rows.size() == 9 and ticks.size() == 9 and latest <= ends[0] and figures == ends and faults.is_empty() and wrong.is_empty()
		and compared == 18 and logged.is_empty())
	var msg := "expected the width box's replay to lay 9 dividing boundaries at distinct ticks up to %d, to end on [tick, hash, live] = %s, every case a WHOLE case at seed 1 with the spigot off that the solver takes and on which the twin's apply leaves the replay's state with more live, and the device's form of the apply equal to the twin's on each, 18 comparisons, nothing logged; got %d cases at %d ticks (the latest %d), ended on %s, faults %s, %d compared, %d wrong%s%s, logged %s" % [
		ends[0], str(ends), rows.size(), ticks.size(), latest, str(figures), str(faults.slice(0, 4)), compared, wrong.size(),
		"" if wrong.is_empty() else ": ", "; ".join(wrong.slice(0, 4)), str(logged.slice(0, 3))]
	return H.result("apply_box_boundaries_replayed", ok, msg)
