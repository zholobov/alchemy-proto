class_name TestLiquidSubstepDriver
extends RefCounted
## Unit tests for LiquidSubstepDriver, the CPU's side of the GPU solver's
## substep driver (liquids design 2026-11-02, sections 5, 6.4 and 6.7;
## exact P5; plan Task 20, the review of Task 18's M2): the law by which
## the CPU keeps its copy of the live count through a call that spawns,
## held to the twin's spigot stage; the rule by which a call is skipped
## without a dispatch; the words an upload gives the device's driver and
## what the CPU reads back from them, the counters and a fault among it.
## No device: what the device makes of the words is
## tests/integration/liquids/test_liquid_parity_tick.gd, windowed. Every
## expected value is an integer or a string, compared by equality and
## derived by hand in its test's comment (exact T1).

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")
const D := preload("res://src/liquids/liquid_substep_driver.gd")

const SUBSTEPS := LiquidConstants.SUBSTEPS_PER_TICK
const SPAWN := LiquidConstants.SPAWN_AMOUNT_Q
const ONE := FixedMath.FRAC_ONE


static func run_tests() -> Array:
	return [
		_test_spawn_law_matches_twin(),
		_test_lives_of_call(),
		_test_skips_call_only_when_known_asleep(),
		_test_words_up_and_back(),
		_test_cover_and_event(),
		_test_first_opening_check_is_kept(),
		_test_failed_check_of_a_span(),
		_test_halted_line_figures(),
	]


static func _pouring(rate: int, carry: int) -> LiquidState:
	## A 10x10 state with the fixture's table whose spigot is on: water
	## from the middle of cell (1, 1), aimed down at a cell a tick, at the
	## given rate and carry. Its particle pool is 100 cells at 16 slots,
	## 1600: the largest rate a word holds appends 1366 particles in one
	## substep, and nothing appends past the pool (ruling R108 of
	## 2026-11-11: the spigot's stage asserts its substep's particles fit;
	## the grid was 4x4, 256 slots, until then).
	var s := L.state(10, 10)
	s.spigot = {"on": true, "x_q": FixedMath.POS_ONE + FixedMath.POS_ONE / 2, "y_q": FixedMath.POS_ONE + FixedMath.POS_ONE / 2,
		"vel_x_q": 0, "vel_y_q": FixedMath.POS_ONE, "substance": H.WATER, "rate_q": rate, "carry": carry}
	return s


static func _test_spawn_law_matches_twin() -> Dictionary:
	## The live count's law (design 6.7; plan Task 20, the review's M2: a
	## count that is too small leaves particles out, so the CPU's copy must
	## follow the device's through a call that spawns, without a readback).
	## LiquidSubstepDriver.spawned(rate, carry) is what one substep of the
	## spigot appends and the carry it leaves, [count, carry], by the twin's
	## law (LiqSpigot.run): total = rate + carry, amount = total / 12, the
	## carry total - 12 * amount, full = amount / SPAWN_AMOUNT_Q particles
	## of 131_072 and one more when a remainder is left. By hand: the
	## scenes' rate 524_288 (half a cell a tick) with carry 0 is 43_690 a
	## substep, under a particle's 131_072: one particle and the carry 8;
	## with carry 8, 524_296 / 12 = 43_691 and the carry 4; a cell a tick,
	## 1_048_576, is 87_381 and the carry 4, one particle; three cells a
	## tick, 3_145_728, is 262_144 = 2 * 131_072 exactly: two full
	## particles, no remainder, carry 0; 3_145_740 is 262_145: two full
	## and a remainder of 1, three particles; a rate of 0 appends nothing
	## and leaves the carry (7); a rate of 11 with carry 0 is an amount of
	## 0 and the carry 11, nothing appended, and with carry 11 the total 22
	## is an amount of 1 and the carry 10: one particle of one quantum; the
	## largest rate a word holds, 2^31 - 1, with carry 11 is 2_147_483_658
	## / 12 = 178_956_971 and the carry 6, 1365 full particles
	## (178_913_280) and a remainder of 43_691: 1366. Then against the
	## twin's stage itself: for these rates and 64 hashed ones up to eight
	## cells a tick, at every carry 0 to 11, LiqSpigot.run on a state
	## appends `count` particles and leaves `carry`. Break: floor the
	## amount before the carry is added, count a remainder of 0 as a
	## particle, or forget the remainder.
	var by_hand: Array[PackedInt32Array] = [
		LiquidSubstepDriver.spawned(524_288, 0), LiquidSubstepDriver.spawned(524_288, 8), LiquidSubstepDriver.spawned(ONE, 0),
		LiquidSubstepDriver.spawned(3 * ONE, 0), LiquidSubstepDriver.spawned(3 * ONE + 12, 0), LiquidSubstepDriver.spawned(0, 7),
		LiquidSubstepDriver.spawned(11, 0), LiquidSubstepDriver.spawned(11, 11), LiquidSubstepDriver.spawned(2_147_483_647, 11),
	]
	var expected: Array[PackedInt32Array] = [
		PackedInt32Array([1, 8]), PackedInt32Array([1, 4]), PackedInt32Array([1, 4]), PackedInt32Array([2, 0]), PackedInt32Array([3, 0]),
		PackedInt32Array([0, 7]), PackedInt32Array([0, 11]), PackedInt32Array([1, 10]), PackedInt32Array([1366, 6]),
	]
	var rates: Array[int] = [524_288, ONE, 3 * ONE, 3 * ONE + 12, 0, 11, 1, 12 * SPAWN, 12 * SPAWN - 1, 12 * SPAWN + 1, 2_147_483_647]
	for i in range(64):
		rates.append(FixedMath.hash32(59, i, 0, 0) % (8 * ONE + 1))
	var mismatches := 0
	var first := ""
	var compared := 0
	for rate in rates:
		for carry in range(SUBSTEPS):
			var s := _pouring(rate, carry)
			LiqSpigot.run(s, 3, 5, 42)
			var law := LiquidSubstepDriver.spawned(rate, carry)
			var carry_after: int = s.spigot["carry"]
			compared += 1
			if law != PackedInt32Array([s.live, carry_after]):
				mismatches += 1
				if first.is_empty():
					first = " (first: the rate %d with the carry %d: the law %s, the twin's stage appended %d and left %d)" % [
						rate, carry, str(law), s.live, carry_after]
	var ok := by_hand == expected and mismatches == 0 and compared == 75 * 12
	var msg := "expected spawned of (524288, 0), (524288, 8), (2^20, 0), (3 * 2^20, 0), (3 * 2^20 + 12, 0), (0, 7), (11, 0), (11, 11) and (2^31 - 1, 11) = %s, and the law equal to what LiqSpigot.run appends and leaves at 75 rates and every carry; got %s, %d mismatch(es) in %d rows%s" % [
		str(expected), str(by_hand), mismatches, compared, first]
	return H.result("driver_spawn_law_matches_twin", ok, msg)


static func _test_lives_of_call() -> Dictionary:
	## The live count through a call (plan Task 20): lives_of_call(count)
	## is the count of particle slots after the spawn of each substep of a
	## call that runs them all, the count the dispatches of that substep
	## cover; call_recorded(count) then makes it the driver's. With the
	## spigot off the count stands, whatever rate and carry the spigot
	## keeps: from 61, at the scenes' rate with a carry of 8, three
	## substeps cover 61, 61, 61 and leave 61 and the carry 8. With the
	## scenes' spigot on (524_288 a tick, carry 0, one particle a substep:
	## the carries go 8, 4, 0 and round again), from 61: the twelve
	## substeps of a tick cover 62 to 73, and the driver then holds 73
	## particles and the carry 0, having spawned 524_288 in all; a call of
	## two covers 62, 63 and leaves the carry 4, and the next call of two
	## 64, 65 and the carry 8: two calls are one call of four. With three
	## cells a tick (3_145_728 / 12 = 262_144, two particles of 131_072 a
	## substep and no carry) from 0: 2, 4, 6. With a rate whose carry
	## decides the count, 12 * 131_072 + 4 = 1_572_868 a tick from 0:
	## 1_572_868 / 12 = 131_072 and a carry of 4, one particle; 1_572_872 /
	## 12 = 131_072 and 8, one; 1_572_876 / 12 = 131_073 and 0, a full
	## particle and a remainder of 1, two; and round again: 1, 2, 4, 5, 6,
	## 8 over six substeps, and the call recorded leaves the driver at 8
	## particles and the carry 0: what is committed is what was forecast,
	## the law being stepped in one place (_stepped; Task 20's fix round
	## 1). The twin agrees: a LiqSpigot run from the same state has the
	## same counts after each substep, at the scenes' rate and at that one.
	## A call that is recorded leaves the driver not woken and its verdict
	## unknown (the device ran substeps the CPU has not read). Break: cover
	## the count before the spawn (the new particles are left out of their
	## own substep), keep the carry between calls at the call's first, take
	## every substep of a call at the call's first carry, or let an off
	## spigot spawn.
	var off := LiquidSubstepDriver.new()
	var off_state := _pouring(524_288, 8)
	off_state.spigot["on"] = false
	off.take_state(off_state, false, false)
	off.live = 61
	var off_lives := off.lives_of_call(3)
	off.call_recorded(3)
	var on := LiquidSubstepDriver.new()
	var state := _pouring(524_288, 0)
	on.take_state(state, false, false)
	on.live = 61
	var tick_lives := on.lives_of_call(SUBSTEPS)
	on.call_recorded(SUBSTEPS)
	var after_tick: Array[int] = [on.live, on.spigot_carry]
	var split := LiquidSubstepDriver.new()
	split.take_state(state, false, false)
	split.live = 61
	var first_two := split.lives_of_call(2)
	split.call_recorded(2)
	var carry_between := split.spigot_carry
	var next_two := split.lives_of_call(2)
	split.call_recorded(2)
	var fast := LiquidSubstepDriver.new()
	fast.take_state(_pouring(3 * ONE, 0), false, false)
	var fast_lives := fast.lives_of_call(3)
	var uneven := LiquidSubstepDriver.new()
	uneven.take_state(_pouring(SUBSTEPS * SPAWN + 4, 0), false, false)
	var uneven_lives := uneven.lives_of_call(6)
	uneven.call_recorded(6)
	var uneven_after: Array[int] = [uneven.live, uneven.spigot_carry]
	uneven.spawn_recorded(0)
	uneven_after.append_array([uneven.live, uneven.spigot_carry])
	var twin := _pouring(524_288, 0)
	var twin_lives := PackedInt32Array()
	for k in range(SUBSTEPS):
		LiqSpigot.run(twin, 0, k, 42)
		twin_lives.append(61 + twin.live)
	var twin_uneven := _pouring(SUBSTEPS * SPAWN + 4, 0)
	var twin_uneven_lives := PackedInt32Array()
	for k in range(6):
		LiqSpigot.run(twin_uneven, 0, k, 42)
		twin_uneven_lives.append(twin_uneven.live)
	var woken := LiquidSubstepDriver.new()
	woken.wake()
	woken.take_verdict(true)
	var before: Array[bool] = [woken.woken, woken.asleep_known]
	woken.call_recorded(1)
	var after: Array[bool] = [woken.woken, woken.asleep_known]
	var expected_tick := PackedInt32Array([62, 63, 64, 65, 66, 67, 68, 69, 70, 71, 72, 73])
	var expected_uneven := PackedInt32Array([1, 2, 4, 5, 6, 8])
	var ok := (off_lives == PackedInt32Array([61, 61, 61]) and off.live == 61 and off.spigot_carry == 8 and tick_lives == expected_tick
		and after_tick == [73, 0]
		and first_two == PackedInt32Array([62, 63]) and carry_between == 4 and next_two == PackedInt32Array([64, 65]) and split.spigot_carry == 8
		and fast_lives == PackedInt32Array([2, 4, 6]) and uneven_lives == expected_uneven and twin_uneven_lives == expected_uneven
		and uneven_after == [8, 0, 8, 0]
		and twin_lives == expected_tick and before == [true, true] and after == [false, false])
	var msg := "expected the counts [61, 61, 61] of three substeps with the spigot off and the carry 8 kept, %s of a tick at half a cell a tick from 61 (73 particles and the carry 0 after it, as the twin's stage counts), [62, 63] then [64, 65] of two calls of two with the carry 4 between and 8 after, [2, 4, 6] at three cells a tick, %s at 1_572_868 a tick (the twin's stage the same; [live, carry] = [8, 0] once the call is recorded and after a spawn of no substep), and a recorded call to leave a woken driver not woken and its verdict unknown; got %s (%d, carry %d), %s (%s), %s then %s (carries %d, %d), %s, %s (the twin %s; %s), the twin %s, [woken, verdict known] %s then %s" % [
		str(expected_tick), str(expected_uneven), str(off_lives), off.live, off.spigot_carry, str(tick_lives), str(after_tick), str(first_two),
		str(next_two), carry_between, split.spigot_carry, str(fast_lives), str(uneven_lives), str(twin_uneven_lives), str(uneven_after), str(twin_lives),
		str(before), str(after)]
	return H.result("driver_lives_of_call", ok, msg)


static func _test_skips_call_only_when_known_asleep() -> Dictionary:
	## The skip across calls (design 6.4, exact P5; plan Task 20): the CPU
	## dispatches nothing for a call when it knows the solver is asleep,
	## not woken and the spigot off, and the skip is switched on; what it
	## knows of the verdict comes from the last time it read it. The twin's
	## rule is `skip_enabled and _asleep and not _woken and not on`; the
	## CPU's adds "and the verdict is known", since a call it dispatched
	## ran substeps whose verdict it has not read. The switch is the
	## solver's, handed to skips_call (Task 20's fix round 1: it was held
	## on the driver too and copied in at every call). All 32 combinations
	## of [skip enabled, verdict known, asleep, woken, spigot on]: the call
	## is skipped in exactly one, [true, true, true, false, false]. A fresh
	## driver is awake and its verdict known (a fresh twin's _asleep is
	## false): no skip. skip_call(count) counts the substeps of a skipped
	## call: 12, then 2 more, 14 in all, and changes nothing else. Break:
	## skip on an unknown verdict (substeps that would have run are lost),
	## skip while woken or while the spigot is on, or ignore the switch.
	var skipped := PackedStringArray()
	for bits in range(32):
		var d := LiquidSubstepDriver.new()
		var enabled := bits & 1 == 1
		d.asleep_known = bits & 2 == 2
		d.asleep = bits & 4 == 4
		d.woken = bits & 8 == 8
		d.spigot_on = bits & 16 == 16
		if d.skips_call(enabled):
			skipped.append(str([enabled, d.asleep_known, d.asleep, d.woken, d.spigot_on]))
	var fresh := LiquidSubstepDriver.new()
	var fresh_state: Array[bool] = [fresh.asleep_known, fresh.asleep, fresh.woken, fresh.spigot_on, fresh.skips_call(true)]
	var counted := LiquidSubstepDriver.new()
	counted.take_verdict(true)
	counted.skip_call(12)
	counted.skip_call(2)
	var after: Array[int] = [counted.skipped_here, 1 if counted.skips_call(true) else 0, counted.live]
	var ok := (skipped == PackedStringArray(["[true, true, true, false, false]"]) and fresh_state == [true, false, false, false, false]
		and after == [14, 1, 0])
	var msg := "expected a call to be skipped in the one combination [true, true, true, false, false] of [skip enabled, verdict known, asleep, woken, spigot on], a fresh driver [verdict known, asleep, woken, spigot on] = [true, false, false, false] and not skipping with the switch on, and two skipped calls of 12 and 2 to count 14 with the driver still asleep; got %s, %s, %s" % [
		str(skipped), str(fresh_state), str(after)]
	return H.result("driver_skips_call_only_when_known_asleep", ok, msg)


static func _test_words_up_and_back() -> Dictionary:
	## The driver's words on the device (plan Task 20; Task 19's review:
	## the device's skip reads the driver's verdict, never a word of an
	## uploaded state): a buffer of WORDS = 8 int32 words, [asleep, woken,
	## fault, the spigot's mark, run low, run high, skipped low, skipped
	## high].
	## An upload sets the first four and leaves the counters, which count
	## since setup: upload_words() of a driver that took a state as a fresh
	## twin's (asleep false, woken false) is [0, 0, 0, 0], of one taken
	## asleep [1, 0, 0, 0] and of one asleep and woken [1, 1, 0, 0]; a
	## state taken with its spigot on gives the driver the spigot's on,
	## rate and carry and the state's live count. Read back: take_words
	## makes the device's verdict and wake the driver's and returns the
	## fault in words, "" for none: a driver that was not woken reads the
	## device's wake as set, and one that was woken reads it as consumed.
	## The counters are two words each, the
	## low word an unsigned word read back signed: substeps_run of the
	## words [.., 5, 0, ..] is 5; of low -1 and high 0, 2^32 - 1 =
	## 4_294_967_295; of low 3 and high 2, 2 * 2^32 + 3 = 8_589_934_595;
	## substeps_skipped adds the calls the CPU skipped: the device's 7 and
	## the CPU's 14 are 21. The faults: bit 1 (FAULT_LIVE) reads "the
	## device holds more particles than the dispatches covered", bit 2
	## (FAULT_SPAWN) "the spigot would have appended more particles than
	## the dispatches covered", bit 4 (FAULT_UNRECORDED; ruling R112 of
	## 2026-11-11, Task 20's fix round 1) "the device's spigot is on and
	## the substep's dispatches held no spigot stage", the first two bits
	## their two sentences and all three the three. The spigot's mark is
	## MARK_RAN = 1 when its stage ran and MARK_REFUSED = 2 when it refused
	## a spawn, 0 until then, in the word D_SPIGOT_MARK = 3. Break: let an
	## upload write eight words (the counters go back to 0), join a
	## counter's words signed (2^32 - 1 reads -1), or drop a fault's bit.
	var fresh := LiquidSubstepDriver.new()
	var state := _pouring(524_288, 8)
	L.add(state, 100_000, 100_000, 0, 0, H.WATER, LiquidConstants.KIND_LIQUID, SPAWN, 600_064)
	fresh.take_state(state, false, false)
	var words_fresh := fresh.upload_words()
	var mirror: Array[int] = [1 if fresh.spigot_on else 0, fresh.spigot_rate, fresh.spigot_carry, fresh.live]
	var asleep := LiquidSubstepDriver.new()
	asleep.take_state(LiquidState.new(4, 4, 9), true, false)
	var both := LiquidSubstepDriver.new()
	both.take_state(LiquidState.new(4, 4, 9), true, true)
	var back := LiquidSubstepDriver.new()
	back.call_recorded(1)
	var none := back.take_words(PackedInt32Array([1, 0, 0, 0, 5, 0, 7, 0]))
	var read: Array[bool] = [back.asleep_known, back.asleep, back.woken]
	var waking := LiquidSubstepDriver.new()
	waking.take_words(PackedInt32Array([0, 1, 0, 0, 0, 0, 0, 0]))
	var consumed := LiquidSubstepDriver.new()
	consumed.wake()
	consumed.take_words(PackedInt32Array([1, 0, 0, 0, 0, 0, 0, 0]))
	var wakes: Array[bool] = [waking.woken, waking.asleep, consumed.woken, consumed.asleep]
	back.skip_call(14)
	var counts: Array[int] = [
		LiquidSubstepDriver.substeps_run(PackedInt32Array([1, 0, 0, 0, 5, 0, 7, 0])),
		LiquidSubstepDriver.substeps_run(PackedInt32Array([0, 0, 0, 0, -1, 0, 0, 0])),
		LiquidSubstepDriver.substeps_run(PackedInt32Array([0, 0, 0, 0, 3, 2, 0, 0])),
		back.substeps_skipped(PackedInt32Array([1, 0, 0, 0, 5, 0, 7, 0])),
		back.substeps_skipped(PackedInt32Array([1, 0, 0, 0, 5, 0, -1, 1])),
	]
	var faults: PackedStringArray = [
		LiquidSubstepDriver.new().take_words(PackedInt32Array([0, 0, 1, 0, 0, 0, 0, 0])),
		LiquidSubstepDriver.new().take_words(PackedInt32Array([0, 0, 2, 0, 0, 0, 0, 0])),
		LiquidSubstepDriver.new().take_words(PackedInt32Array([0, 1, 3, 0, 0, 0, 0, 0])),
		LiquidSubstepDriver.new().take_words(PackedInt32Array([0, 0, 4, 0, 0, 0, 0, 0])),
		LiquidSubstepDriver.new().take_words(PackedInt32Array([0, 0, 7, 0, 0, 0, 0, 0])),
	]
	var live_fault := "the device holds more particles than the dispatches covered"
	var spawn_fault := "the spigot would have appended more particles than the dispatches covered"
	var unrecorded_fault := "the device's spigot is on and the substep's dispatches held no spigot stage"
	var expected_faults: PackedStringArray = [live_fault, spawn_fault, live_fault + "; " + spawn_fault, unrecorded_fault,
		live_fault + "; " + spawn_fault + "; " + unrecorded_fault]
	var marks: Array[int] = [LiquidSubstepDriver.D_SPIGOT_MARK, LiquidSubstepDriver.MARK_RAN, LiquidSubstepDriver.MARK_REFUSED,
		LiquidSubstepDriver.FAULT_LIVE, LiquidSubstepDriver.FAULT_SPAWN, LiquidSubstepDriver.FAULT_UNRECORDED]
	var ok := (LiquidSubstepDriver.WORDS == 8 and marks == [3, 1, 2, 1, 2, 4] and words_fresh == PackedInt32Array([0, 0, 0, 0]) and mirror == [1, 524_288, 8, 1]
		and asleep.upload_words() == PackedInt32Array([1, 0, 0, 0]) and both.upload_words() == PackedInt32Array([1, 1, 0, 0])
		and none == "" and read == [true, true, false] and wakes == [true, false, false, true]
		and counts == [5, 4_294_967_295, 8_589_934_595, 21, 8_589_934_605] and faults == expected_faults)
	var msg := "expected the upload's words [0, 0, 0, 0], [1, 0, 0, 0] and [1, 1, 0, 0] of a driver taken fresh, asleep, and asleep and woken, the spigot's [on, rate, carry] and the live count [1, 524288, 8, 1] taken from the state, no fault and [verdict known, asleep, woken] = [true, true, false] read back from [1, 0, 0, 0, 5, 0, 7, 0], [woken, asleep] = [true, false] read back from a device woken and awake and [false, true] by a woken driver from a device asleep with its wake consumed, the counters [5, 4294967295, 8589934595, 21, 8589934605], the faults %s and [the mark's word, ran, refused, the three fault bits] = [3, 1, 2, 1, 2, 4]; got %s, %s, %s, %s, `%s` and %s, %s, %s, %s, %s" % [
		str(expected_faults), str(words_fresh), str(asleep.upload_words()), str(both.upload_words()), str(mirror), none, str(read),
		str(wakes), str(counts), str(faults), str(marks)]
	return H.result("driver_words_up_and_back", ok, msg)


static func _test_cover_and_event() -> Dictionary:
	## What an apply leaves the driver (plan Task 21b; ruling R120 (2) and
	## the re-review of Task 20's third observation). After an apply the
	## live count is the device's to know: the driver holds a cover, a
	## count never below it, and says so (live_is_cover), until a read
	## gives it the count. From a state of 61 particles with the scenes'
	## spigot on (524_288 a tick, one particle a substep):
	##   - cover(109): live 109, a cover; a call of two substeps then
	##     moves it on by the law as it moves a count, to 111, and it is
	##     still a cover: what the call's dispatches cover is the cover and
	##     the spawns;
	##   - take_live(70), a readback's count: live 70 and no cover;
	##   - cover(109) again and take_scalars(64, ...), the scalars read
	##     back: live 64 and no cover; cover(109) and take_state, an
	##     upload: the state's 61 and no cover.
	## apply_recorded(): an apply was dispatched, and a merge or a split
	## may have woken the device, so the verdict is unknown until the
	## words are read (skips_call is false on a driver that was known
	## asleep), and the wake the CPU holds stays as the CPU set it.
	## take_event(on, rate): the spigot's `on` and rate become the
	## event's, the two words of an event the spawn law reads; the carry
	## is the solver's own and stays: an event that is off at rate 7 over
	## a driver on at 524_288 with a carry of 8 leaves [off, 7, 8], and the
	## call of two then appends nothing. Break: let a count taken from the
	## device stay marked a cover (live_count() would read the device at
	## every call), let the law's step clear the mark, keep the verdict
	## known across an apply (a pool a split woke is slept through on the
	## CPU), or let an event move the carry.
	var got: Array[int] = []
	var drv := LiquidSubstepDriver.new()
	drv.take_state(_pouring(524_288, 0), false, false)
	drv.live = 61
	got.append_array([drv.live, 1 if drv.live_is_cover else 0])
	drv.cover(109)
	got.append_array([drv.live, 1 if drv.live_is_cover else 0])
	drv.call_recorded(2)
	got.append_array([drv.live, 1 if drv.live_is_cover else 0])
	drv.take_live(70)
	got.append_array([drv.live, 1 if drv.live_is_cover else 0])
	drv.cover(109)
	drv.take_scalars(64, true, 524_288, 4)
	got.append_array([drv.live, 1 if drv.live_is_cover else 0])
	drv.cover(109)
	var state := _pouring(524_288, 0)
	for _n in range(61):
		L.add(state, FixedMath.POS_ONE + 100, FixedMath.POS_ONE + 100, 0, 0, H.WATER, LiquidConstants.KIND_LIQUID, 1000, 0)
	drv.take_state(state, false, false)
	got.append_array([drv.live, 1 if drv.live_is_cover else 0])
	var resting := LiquidSubstepDriver.new()
	var off_state := _pouring(524_288, 8)
	off_state.spigot["on"] = false
	resting.take_state(off_state, true, false)
	var verdicts: Array[bool] = [resting.skips_call(true)]
	resting.wake()
	resting.apply_recorded()
	verdicts.append_array([resting.skips_call(true), resting.asleep_known, resting.woken])
	resting.take_verdict(true)
	resting.woken = false
	verdicts.append(resting.skips_call(true))
	var event := LiquidSubstepDriver.new()
	event.take_state(_pouring(524_288, 8), false, false)
	event.take_event(false, 7)
	var words: Array[int] = [1 if event.spigot_on else 0, event.spigot_rate, event.spigot_carry]
	words.append_array(event.lives_of_call(2))
	event.take_event(true, 524_288)
	words.append_array([1 if event.spigot_on else 0, event.spigot_rate, event.spigot_carry])
	var ok := (got == [61, 0, 109, 1, 111, 1, 70, 0, 64, 0, 61, 0] and verdicts == [true, false, false, true, true]
		and words == [0, 7, 8, 0, 0, 1, 524_288, 8])
	var msg := "expected [live, a cover] at the state's count, after cover(109), a call of two, take_live(70), the scalars read back and an upload = [61, 0, 109, 1, 111, 1, 70, 0, 64, 0, 61, 0]; skips_call on a driver known asleep, then after a wake and an apply recorded [skips, the verdict known, woken], then with the verdict read again = [true, false, false, true, true]; and [on, rate, carry] after an event off at 7, the two counts of a call of two, and after an event on at 524288 = [0, 7, 8, 0, 0, 1, 524288, 8]; got %s, %s, %s" % [
		str(got), str(verdicts), str(words)]
	return H.result("driver_cover_and_event", ok, msg)


static func _test_first_opening_check_is_kept() -> Dictionary:
	## The opening check a fault of the live count is the mark of (ruling
	## R140 of 2026-11-12; LiquidSubstepDriver's header): the driver keeps
	## the first check recorded since the device's fault word was last
	## known clear, the count it was recorded with and what it opened. As
	## [opened, opened_live]:
	##   1. a fresh driver: [OPENED_NOTHING, 0];
	##   2. a tick's own calls behind a read: the apply's check at a count
	##      of 1, then six calls' checks at the cover the apply left, 49:
	##      [OPENED_APPLY, 1]. The apply's check is the one that failed
	##      (every check behind it compares a cover), and until the ruling
	##      the error named the last figure, 49, as "the solver counted";
	##   3. the words read (checks_clean): [OPENED_NOTHING, 0]; then a
	##      call at 49: [OPENED_CALL, 49];
	##   4. the words taken (take_words) do not clear the record by
	##      themselves, so that the solver forms the fault's line from it
	##      first: [OPENED_CALL, 49] still;
	##   5. an upload (take_state) clears it, the fault word being cleared
	##      on the device with it: [OPENED_NOTHING, 0]; an opening check
	##      run alone at 7: [OPENED_ALONE, 7].
	## Break: keep the last check (the apply's fault is named as the last
	## call's, with the cover), or keep the record through a read (a fault
	## of the next span is named by a check of this one).
	var got: Array = []
	var drv := LiquidSubstepDriver.new()
	got.append([drv.opened, drv.opened_live])
	drv.opening_recorded(1, LiquidSubstepDriver.OPENED_APPLY)
	for _k in range(6):
		drv.opening_recorded(49, LiquidSubstepDriver.OPENED_CALL)
	got.append([drv.opened, drv.opened_live])
	drv.checks_clean()
	got.append([drv.opened, drv.opened_live])
	drv.opening_recorded(49, LiquidSubstepDriver.OPENED_CALL)
	got.append([drv.opened, drv.opened_live])
	var words := PackedInt32Array()
	words.resize(LiquidSubstepDriver.WORDS)
	words[LiquidSubstepDriver.D_FAULT] = LiquidSubstepDriver.FAULT_LIVE
	var fault := drv.take_words(words)
	got.append([drv.opened, drv.opened_live])
	drv.take_state(_pouring(0, 0), false, false)
	got.append([drv.opened, drv.opened_live])
	drv.opening_recorded(7, LiquidSubstepDriver.OPENED_ALONE)
	got.append([drv.opened, drv.opened_live])
	var expected := [[0, 0], [2, 1], [0, 0], [1, 49], [1, 49], [0, 0], [3, 7]]
	var ok := (got == expected and fault == "the device holds more particles than the dispatches covered"
		and [LiquidSubstepDriver.OPENED_NOTHING, LiquidSubstepDriver.OPENED_CALL, LiquidSubstepDriver.OPENED_APPLY, LiquidSubstepDriver.OPENED_ALONE] == [0, 1, 2, 3])
	var msg := "expected [opened, opened_live] after each event of the five lines = %s (OPENED_NOTHING 0, OPENED_CALL 1, OPENED_APPLY 2, OPENED_ALONE 3) and the fault's sentence; got %s and `%s`" % [
		str(expected), str(got), fault]
	return H.result("driver_first_opening_check_is_kept", ok, msg)


static func _test_failed_check_of_a_span() -> Dictionary:
	## The check a fault of the live count is the mark of, among the
	## checks of a span (ruling R154 (5) of 2026-11-15; the source
	## review's Minor 3; LiquidSubstepDriver's header on the fault's
	## line). A check fails when the device holds more than its count, and
	## nothing runs behind it, so the device's count read with the fault
	## is the count that check met: a check whose count is not under it
	## passed, and failed_check(device_live, apply_ran) is the first of
	## the span whose count is under it, as [what it opened, its count].
	## Where several are, a count stored by the span's last apply (the
	## readback's header brings it: apply_ran) says that apply and every
	## check before it passed, and the search starts behind it. By hand:
	##   1. no check recorded: [OPENED_NOTHING, 0];
	##   2. the review's span, an apply recorded at 100 and six calls at
	##      the cover it left, 140:
	##      a. the device at 104, read with the driver's words alone: the
	##         apply's check, [OPENED_APPLY, 100] (the calls' 140 is not
	##         under 104);
	##      b. the device at 150, the same read: the apply's and the
	##         calls' counts are both under it and nothing tells them
	##         apart: the first, [OPENED_APPLY, 100];
	##      c. the device at 150 and the apply known to have run: the
	##         first check behind it, [OPENED_CALL, 140]: the apply left
	##         more than its cover and the first call's check failed;
	##      d. the device at 104 and the apply known to have run: no check
	##         behind it is under 104, and the span's first stands,
	##         [OPENED_APPLY, 100];
	##      e. the device's count not read (-1): the span's first;
	##      and the line of c names the call: "a call of substeps was
	##      halted ... (its opening check covered 140 particles, the
	##      device holds 150)", where the span's first gave "an apply ...
	##      covered 100";
	##   3. a span whose counts go down (the solver's count read between
	##      two calls: live_count does not read the driver's words): calls
	##      at 200, 120 and 120; the device at 150: the second, [OPENED_CALL,
	##      120], since the first, at 200, passed; at 250: the first,
	##      [OPENED_CALL, 200]; and at 200 the second again: a check
	##      passes a device that holds as many as it covered, and fails
	##      one that holds more;
	##   4. two applies in one span (the harness's): an apply at 10, a
	##      call at 20, an apply at 30, a call at 40; the device at 45:
	##      [OPENED_APPLY, 10] by the words alone, and [OPENED_CALL, 40]
	##      with the last apply known to have run;
	##   5. the words read clean (checks_clean): the record is empty, 0
	##      checks, and the answer [OPENED_NOTHING, 0] again.
	## Break: name the span's first whatever its count (3 names a check
	## that covered 200 beside a device of 150), or start behind the last
	## apply without knowing that it ran (2a names a call for an apply
	## that was halted).
	var got: Array = []
	var drv := LiquidSubstepDriver.new()
	got.append(Array(drv.failed_check(5, false)))
	drv.opening_recorded(100, LiquidSubstepDriver.OPENED_APPLY)
	for _k in range(6):
		drv.opening_recorded(140, LiquidSubstepDriver.OPENED_CALL)
	got.append(Array(drv.failed_check(104, false)))
	got.append(Array(drv.failed_check(150, false)))
	var behind := drv.failed_check(150, true)
	got.append(Array(behind))
	got.append(Array(drv.failed_check(104, true)))
	got.append(Array(drv.failed_check(-1, true)))
	var line := LiquidSubstepDriver.halted_line(LiquidSubstepDriver.FAULT_LIVE, behind[0], behind[1], 140, true, 150)
	drv.checks_clean()
	for count: int in [200, 120, 120]:
		drv.opening_recorded(count, LiquidSubstepDriver.OPENED_CALL)
	got.append(Array(drv.failed_check(150, false)))
	got.append(Array(drv.failed_check(250, false)))
	got.append(Array(drv.failed_check(200, false)))
	drv.checks_clean()
	drv.opening_recorded(10, LiquidSubstepDriver.OPENED_APPLY)
	drv.opening_recorded(20, LiquidSubstepDriver.OPENED_CALL)
	drv.opening_recorded(30, LiquidSubstepDriver.OPENED_APPLY)
	drv.opening_recorded(40, LiquidSubstepDriver.OPENED_CALL)
	got.append(Array(drv.failed_check(45, false)))
	got.append(Array(drv.failed_check(45, true)))
	var kept := drv.span_live.size()
	drv.checks_clean()
	got.append(Array(drv.failed_check(45, true)))
	var expected := [[0, 0], [2, 100], [2, 100], [1, 140], [2, 100], [2, 100], [1, 120], [1, 200], [1, 120], [2, 10], [1, 40], [0, 0]]
	var wanted := "LiquidGpuSolver: a call of substeps was halted: the device holds more particles than the dispatches covered (its opening check covered 140 particles, the device holds 150); no stage ran from the fault on"
	var ok := got == expected and line == wanted and kept == 4 and drv.span_live.size() == 0 and drv.span_opened.size() == 0
	var msg := "expected failed_check of the twelve rows = %s, the line of row 2c `%s`, four checks kept in the last span and none behind a clean read; got %s, `%s`, %d kept and %d behind the read" % [
		str(expected), wanted, str(got), line, kept, drv.span_live.size()]
	return H.result("driver_failed_check_of_a_span", ok, msg)


static func _test_halted_line_figures() -> Dictionary:
	## The fault's error line, its figures and what it says was halted
	## (ruling R140; LiquidSubstepDriver.halted_line(fault, what, covered,
	## counted, counted_is_cover, device_live)). A fault of the live count
	## alone is an opening check's: the line names what the check opened
	## and the count it covered beside the device's. A fault a substep's
	## turn made, alone or with the other, is the substeps': the line names
	## the solver's count as it stands, as a cover when it is one. The
	## device's count is left out, in words, when its read failed (-1).
	##   1. an apply's check at 1 over a device that holds 4, the solver's
	##      count by then the cover 49: "an apply was halted ... (its
	##      opening check covered 1 particles, the device holds 4)"; the
	##      line the reviewer of Task 21b's fix round read as "the
	##      substeps were halted ... (the solver counted 49 particles, the
	##      device holds 4)";
	##   2. a call's check at 10 over 11: "a call of substeps was halted
	##      ... (its opening check covered 10 particles, the device holds
	##      11)";
	##   3. an opening check run alone at 2 over 5;
	##   4. a spawn the spigot's stage refused (FAULT_SPAWN), the solver's
	##      count 5, the device's 3: "the substeps were halted ... (the
	##      solver counts 5 particles, the device holds 3)";
	##   5. a spawn no dispatch recorded (FAULT_UNRECORDED) behind an
	##      apply, the solver's count the cover 55, the device's 9: "(the
	##      solver covers 55 particles, the device holds 9)";
	##   6. both a turn's fault and the live count's: the substeps', with
	##      the two sentences joined by "; ";
	##   7. the apply's check of line 1 with the device's count not read:
	##      "(its opening check covered 1 particles, the device's count was
	##      not read)";
	##   8. no check recorded (a fault laid behind the solver's back): "a
	##      dispatch was halted".
	## Break: name the solver's count for an opening check's fault (49
	## over 4, a figure the check never compared), say the substeps were
	## halted of an apply, or name a cover as a count.
	var live := "the device holds more particles than the dispatches covered"
	var spawn := "the spigot would have appended more particles than the dispatches covered"
	var unrecorded := "the device's spigot is on and the substep's dispatches held no spigot stage"
	var tail := "; no stage ran from the fault on"
	var got := PackedStringArray([
		D.halted_line(D.FAULT_LIVE, D.OPENED_APPLY, 1, 49, true, 4),
		D.halted_line(D.FAULT_LIVE, D.OPENED_CALL, 10, 10, false, 11),
		D.halted_line(D.FAULT_LIVE, D.OPENED_ALONE, 2, 2, false, 5),
		D.halted_line(D.FAULT_SPAWN, D.OPENED_CALL, 3, 5, false, 3),
		D.halted_line(D.FAULT_UNRECORDED, D.OPENED_APPLY, 7, 55, true, 9),
		D.halted_line(D.FAULT_LIVE | D.FAULT_SPAWN, D.OPENED_CALL, 3, 5, false, 6),
		D.halted_line(D.FAULT_LIVE, D.OPENED_APPLY, 1, 49, true, -1),
		D.halted_line(D.FAULT_LIVE, D.OPENED_NOTHING, 0, 4, false, 6),
	])
	var expected := PackedStringArray([
		"LiquidGpuSolver: an apply was halted: " + live + " (its opening check covered 1 particles, the device holds 4)" + tail,
		"LiquidGpuSolver: a call of substeps was halted: " + live + " (its opening check covered 10 particles, the device holds 11)" + tail,
		"LiquidGpuSolver: an opening check run alone was halted: " + live + " (its opening check covered 2 particles, the device holds 5)" + tail,
		"LiquidGpuSolver: the substeps were halted: " + spawn + " (the solver counts 5 particles, the device holds 3)" + tail,
		"LiquidGpuSolver: the substeps were halted: " + unrecorded + " (the solver covers 55 particles, the device holds 9)" + tail,
		"LiquidGpuSolver: the substeps were halted: " + live + "; " + spawn + " (the solver counts 5 particles, the device holds 6)" + tail,
		"LiquidGpuSolver: an apply was halted: " + live + " (its opening check covered 1 particles, the device's count was not read)" + tail,
		"LiquidGpuSolver: a dispatch was halted: " + live + " (its opening check covered 0 particles, the device holds 6)" + tail,
	])
	var wrong := PackedStringArray()
	for k in range(expected.size()):
		if k >= got.size() or got[k] != expected[k]:
			wrong.append("line %d: `%s`, not `%s`" % [k + 1, got[k] if k < got.size() else "", expected[k]])
	var ok := wrong.is_empty() and got.size() == expected.size()
	var msg := "expected the eight lines of halted_line as derived; got %d wrong: %s" % [wrong.size(), "; ".join(wrong)]
	return H.result("driver_halted_line_figures", ok, msg)
