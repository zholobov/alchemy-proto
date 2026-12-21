class_name TestLiquidPortionBound
extends RefCounted
## Unit tests for the bound on a liquid portion where a portion is formed
## and handed on (liquids design 2026-11-02, sections 4 and 7.4; exact
## arithmetic design 2026-10-20, 4.3 and 4.4; rulings R65, R135 and R137
## of the plan's ledger): CellWorld.PORTION_MAX_Q, 2^25 quanta, is the
## amount up to which every line that takes a liquid portion is exact; a
## portion above it is not cut and not lost: the bridge's build says so
## once a tick, with the cell, the key and the amount of the largest, and
## the books, the mirror law and the arithmetic hold as they do under it.
## The build measures each open cell's whole liquid fill against the
## same bound as well (ruling R147: the solver's cell mass leans on the
## fill, every key together, and on no one portion) and says, in a line
## of its own, how many cells stand above it, the fullest and its cell.
## The twin's own road cannot pile thirty-two cells into one in a test's
## time, so every state here is laid by hand: particles of FRAC_ONE at
## rest, the most a particle holds. The first tests read one build; the
## last two run the whole tick on a cell sealed by walls, where nothing
## can move and every figure is derived by hand in the test's comment
## (exact T1). Every assertion is an integer or a text equality.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const ONE := FixedMath.FRAC_ONE
const POS_ONE := FixedMath.POS_ONE
const HALF := FixedMath.POS_ONE / 2
const BOUND := CellWorld.PORTION_MAX_Q
const GAS := CellWorld.OWNER_GAS
const POWDER := CellWorld.OWNER_POWDER
const LIQUID := CellWorld.OWNER_LIQUID
const KIND_LIQUID := LiquidConstants.KIND_LIQUID
const KIND_GAS := LiquidConstants.KIND_GAS
const KIND_SEDIMENT := LiquidConstants.KIND_SEDIMENT
const W_AMOUNT := LiquidConstants.W_AMOUNT
const W_ENERGY := LiquidConstants.W_ENERGY
const W_SOLUTE_A := LiquidConstants.W_SOLUTE_A
const W_SOLUTE_AMT_A := LiquidConstants.W_SOLUTE_AMT_A
## The 8x8 ring world's cells the builds name: three cells of its bottom
## open row, (2, 6), (3, 6) and (4, 6), a cell of its top open row and the
## sky cell (3, 0) of the world with a sky row.
const LEFT := 50
const MID := 51
const RIGHT := 52
const HIGH := 18
const SKY := 3
## The one open cell of the 3x3 ring world.
const SEALED := 4
## ambient_energy_of(ONE, water): a full cell of water at ambient.
const E_WATER := 4_800_512
## The state hashes of the two sealed-cell scenes, pinned by replay as
## figures (exact T1, T4: they detect a change and do not prove the
## number): each scene's at tick 0's hash point, and the one it holds at
## every hash point from the tick its size rule's last split is made
## (the water's from tick 33, the Dense scene's from tick 32), where it
## is still; between them the hash is new at every tick (a split moves
## the state), which the tests assert without pinning the figures.
const SEALED_WATER_HASH_0 := 2891375174846638845
const SEALED_WATER_HASH := -1816818545034277218
const SEALED_DENSE_HASH_0 := -6227362414573587459
const SEALED_DENSE_HASH := 2181208001863832037
## The size rule's walk on a cell laid with particles of FRAC_ONE: the
## ticks of the two sealed scenes the tests run, through three ticks past
## the last split (the split's tick, the tick its substep runs, and two
## ticks with none).
const SEALED_WATER_TICKS := 37
const SEALED_DENSE_TICKS := 36


static func run_tests() -> Array:
	return [
		_test_bound_at_the_bound_is_silent(),
		_test_bound_reports_the_largest_once(),
		_test_bound_sky_and_refused_portions_are_counted(),
		_test_bound_portion_joined_by_an_overflow_entry(),
		_test_bound_sky_key_in_two_places_is_measured_row_by_row(),
		_test_bound_cell_fill_is_measured(),
		_test_bound_cell_fill_at_the_bound_is_silent(),
		_test_bound_portion_and_fill_each_say_theirs(),
		_test_bound_sealed_cell_over_the_bound_keeps_the_books(),
		_test_bound_dense_cell_shares_past_63_bits(),
	]


static func _lay(t: CellTick, cell: int, count: int, sub: int, kind: int, amount: int, energy: int) -> int:
	## `count` particles of the substance and kind at rest one quantum
	## above the floor of the cell, at its centre column, each of `amount`
	## at `energy`; returns the index of the first.
	var s := (t.solver as LiquidTwinSolver).state
	var first := s.live
	for _k in range(count):
		L.add(s, t.world.cell_x(cell) * POS_ONE + HALF, (t.world.cell_y(cell) + 1) * POS_ONE - 1, 0, 0, sub, kind, amount, energy)
	return first


static func _bound_lines(messages: PackedStringArray) -> PackedStringArray:
	## The messages that name the portion's bound.
	var lines := PackedStringArray()
	for line in messages:
		if line.contains("above the bound"):
			lines.append(line)
	return lines


static func _fill_lines(messages: PackedStringArray) -> PackedStringArray:
	## The messages that name a cell's whole fill against the bound.
	var lines := PackedStringArray()
	for line in messages:
		if line.contains("more liquid than the bound"):
			lines.append(line)
	return lines


static func _fill_line(cells: int, fullest: int, cell: int) -> String:
	## The build's message of the cells whose whole liquid fill is above
	## the bound (ruling R147).
	return "tick build: %d cell(s) hold more liquid than the bound of 33554432 quanta, every key together, the fullest %d in cell %d" % [
		cells, fullest, cell]


static func _kill(t: CellTick, first: int, count: int) -> void:
	## Sets `count` particles from index `first` on dead (amount 0), as a
	## remove leaves them.
	var s := (t.solver as LiquidTwinSolver).state
	for i in range(first, first + count):
		s.particles[i * LiquidConstants.PARTICLE_WORDS + W_AMOUNT] = 0


static func _held(t: CellTick) -> Array[int]:
	## [the twin's live count, the sum of its particles' amounts].
	var s := (t.solver as LiquidTwinSolver).state
	var sum := 0
	for i in range(s.live):
		sum += s.particle(i, W_AMOUNT)
	return [s.live, sum]


static func _liquid_of(w: CellWorld, cell: int, sub: int) -> int:
	## The amount of the cell's liquid-owned portion of the substance, 0
	## when it holds none.
	var s := w.find_portion(cell, sub, LIQUID)
	return 0 if s < 0 else w.amount[cell * CellWorld.SLOTS + s]


static func _test_bound_at_the_bound_is_silent() -> Dictionary:
	## The bound is the last amount that says nothing (rulings R65 and
	## R135): a portion of exactly CellWorld.PORTION_MAX_Q = 33_554_432
	## quanta enters as any other, and one quantum more is reported. Two
	## builds on the 8x8 ring world, the water laid in cell (3, 6) = 51:
	## thirty-two particles of FRAC_ONE, 2^25 exactly: no message names the
	## bound and the cell's liquid portion is 33_554_432; then the same and
	## a thirty-third particle of one quantum, 33_554_433: one message,
	## "tick build: 1 liquid portion(s) above the bound of 33554432 quanta,
	## the largest 33554433 of Water (kind 0) in cell 51", and the portion
	## is 33_554_433, nothing cut. Break: report from the bound on (>=), or
	## cut the portion to the bound.
	var p := L.props()
	var at := L.tick_over(L.ring_world(8, 8, p), p)
	_lay(at, MID, 32, H.WATER, KIND_LIQUID, ONE, E_WATER)
	var at_lines := _bound_lines(L.build(at))
	var over := L.tick_over(L.ring_world(8, 8, p), p)
	_lay(over, MID, 32, H.WATER, KIND_LIQUID, ONE, E_WATER)
	_lay(over, MID, 1, H.WATER, KIND_LIQUID, 1, 0)
	var over_lines := _bound_lines(L.build(over))
	var want := PackedStringArray(["tick build: 1 liquid portion(s) above the bound of 33554432 quanta, the largest 33554433 of Water (kind 0) in cell 51"])
	var amounts: Array[int] = [_liquid_of(at.world, MID, H.WATER), _liquid_of(over.world, MID, H.WATER)]
	var ok := at_lines.is_empty() and over_lines == want and amounts == [BOUND, BOUND + 1] and BOUND == 33_554_432
	var msg := "expected no message at 33554432 quanta and %s at 33554433, the portions [33554432, 33554433]; got %s and %s, portions %s" % [
		str(want), str(at_lines), str(over_lines), str(amounts)]
	return H.result("bound_at_the_bound_is_silent", ok, msg)


static func _test_bound_reports_the_largest_once() -> Dictionary:
	## One message a tick, whatever the count, with the largest (rulings
	## R65 and R135; the tick's message road): the 8x8 ring world, water
	## 33 cells (34_603_008) and mercury 40 cells (41_943_040) in cell 51,
	## two keys of one cell, and water 2^25 + 5 in cell 52: three portions
	## above the bound, the largest the mercury's: "tick build: 3 liquid
	## portion(s) above the bound of 33554432 quanta, the largest 41943040
	## of Mercury (kind 0) in cell 51", once. A tie is the first the build
	## meets, cells ascending and a cell's slots in substance order: water
	## 33 cells in cell 50 and mercury 33 cells in cell 52 name the water of
	## cell 50; water and mercury 33 cells each in one cell name the water
	## (id 4 before id 8). Every portion stands in the world whole. And the
	## measure is the tick's own: the first scene built again with its
	## mercury gone (the forty particles dead) counts two and names the
	## water of cell 51, 34_603_008, not the mercury the build before saw.
	## Break: a message a portion, the last one met as the largest, a count
	## of one, or a count or a largest kept from the build before.
	var p := L.props()
	var three := L.tick_over(L.ring_world(8, 8, p), p)
	_lay(three, MID, 33, H.WATER, KIND_LIQUID, ONE, E_WATER)
	_lay(three, MID, 40, H.MERCURY, KIND_LIQUID, ONE, 0)
	_lay(three, RIGHT, 32, H.WATER, KIND_LIQUID, ONE, E_WATER)
	_lay(three, RIGHT, 1, H.WATER, KIND_LIQUID, 5, 0)
	var three_lines := _bound_lines(L.build(three))
	var held: Array[int] = [_liquid_of(three.world, MID, H.WATER), _liquid_of(three.world, MID, H.MERCURY), _liquid_of(three.world, RIGHT, H.WATER)]
	var s := (three.solver as LiquidTwinSolver).state
	for i in range(s.live):
		if s.particle(i, LiquidConstants.W_SUBSTANCE) == H.MERCURY:
			s.particles[i * LiquidConstants.PARTICLE_WORDS + W_AMOUNT] = 0
	var again_lines := _bound_lines(L.build(three))
	var apart := L.tick_over(L.ring_world(8, 8, p), p)
	_lay(apart, RIGHT, 33, H.MERCURY, KIND_LIQUID, ONE, 0)
	_lay(apart, LEFT, 33, H.WATER, KIND_LIQUID, ONE, E_WATER)
	var apart_lines := _bound_lines(L.build(apart))
	var together := L.tick_over(L.ring_world(8, 8, p), p)
	_lay(together, MID, 33, H.MERCURY, KIND_LIQUID, ONE, 0)
	_lay(together, MID, 33, H.WATER, KIND_LIQUID, ONE, E_WATER)
	var together_lines := _bound_lines(L.build(together))
	var want := [
		PackedStringArray(["tick build: 3 liquid portion(s) above the bound of 33554432 quanta, the largest 41943040 of Mercury (kind 0) in cell 51"]),
		PackedStringArray(["tick build: 2 liquid portion(s) above the bound of 33554432 quanta, the largest 34603008 of Water (kind 0) in cell 50"]),
		PackedStringArray(["tick build: 2 liquid portion(s) above the bound of 33554432 quanta, the largest 34603008 of Water (kind 0) in cell 51"]),
		PackedStringArray(["tick build: 2 liquid portion(s) above the bound of 33554432 quanta, the largest 34603008 of Water (kind 0) in cell 51"]),
	]
	var got := [three_lines, apart_lines, together_lines, again_lines]
	var ok := got == want and held == [34_603_008, 41_943_040, 33_554_437]
	var msg := "expected the messages %s and the three portions [34603008, 41943040, 33554437] whole in the world; got %s and %s" % [
		str(want), str(got), str(held)]
	return H.result("bound_reports_the_largest_once", ok, msg)


static func _test_bound_sky_and_refused_portions_are_counted() -> Dictionary:
	## Every merge portion the build hands on is measured, whichever way it
	## goes (rulings R65, R76 and R135): one that leaves by a sky cell and
	## one a full cell refuses are no portions of the world, and the figure
	## read for each is the merge's own. (a) The 8x8 ring world with its
	## top row open to the sky from x 1 to 6; sand as sediment, 35
	## particles of FRAC_ONE, 36_700_160, in the sky cell (3, 0) = 3: the
	## build books it out by the sky (sky_out 36_700_160), queues its
	## remove [3, REMOVE, sand, KIND_SEDIMENT, 36_700_160, 36_700_160], the
	## cell holds no liquid portion, and the message names it: "tick build:
	## 1 liquid portion(s) above the bound of 33554432 quanta, the largest
	## 36700160 of Sand (kind 2) in cell 3"; a sky cell's whole fill is
	## not measured (its liquid leaves), so no line names it. The apply
	## that follows takes the remove: the thirty-five particles are dead
	## and the compaction drops them, the twin holds nothing (a remove of
	## the key's whole takes every quantum whatever its shares give, by
	## its remainder walk: the share itself is held at the bound by
	## apply_remove_share_at_the_portion_bound). (b) Cell (2, 2) = 18 of the
	## ring world holds six portions and no gas (its air taken out: a
	## closing cell would give its gas away and free the slot): sand, ash,
	## gravel and iron ONE / 8 each as powder and iron ONE / 8 as each of
	## two bodies'; the twin holds water 33 cells there: the add is refused
	## ("tick build: cell 18 has no slot for Water"), the water is booked
	## as handed, 34_603_008, and the bound's message follows it: "... the
	## largest 34603008 of Water (kind 0) in cell 18", and then the fill's
	## (ruling R147: an open cell's whole fill counts what the cell
	## refused too, since the solver holds those particles there): "1
	## cell(s) hold more liquid than the bound ..., the fullest 34603008 in
	## cell 18". Break: measure only what enters the world.
	var p := L.props()
	var w := L.ring_world(8, 8, p)
	for x in range(1, 7):
		w.mask[x] = CellWorld.MASK_SKY
		w.wall_substance[x] = 0
		w.add_portion(x, H.AIR, ONE, GAS)
		w.set_ambient(x, p)
	var sky := L.tick_over(w, p)
	_lay(sky, SKY, 35, H.SAND, KIND_SEDIMENT, ONE, 0)
	var sky_messages := L.build(sky)
	var sky_lines := _bound_lines(sky_messages)
	var edits := sky.bridge.edits
	var sky_facts: Array[int] = [int(sky.bridge.ledger.sky_out.get(H.SAND, 0)), _liquid_of(sky.world, SKY, H.SAND), edits.size()]
	if edits.size() == 1:
		sky_facts.append_array([edits.cell[0], edits.kind[0], edits.a[0], edits.b[0], edits.c[0], edits.d[0]])
	var held_before := _held(sky)
	sky.bridge.apply(sky.solver, 0, CellTick.spigot_off())
	var applied: Array[int] = [held_before[0], held_before[1], _held(sky)[0], _held(sky)[1], _fill_lines(sky_messages).size()]
	var full_world := L.ring_world(8, 8, p)
	full_world.amount[HIGH * CellWorld.SLOTS] = 0
	full_world.compact(HIGH)
	var powders: Array[int] = [H.SAND, H.ASH, H.GRAVEL, H.IRON]
	for sub in powders:
		full_world.add_portion(HIGH, sub, ONE / 8, POWDER)
	full_world.add_portion(HIGH, H.IRON, ONE / 8, CellWorld.OWNER_BODY_BASE)
	full_world.add_portion(HIGH, H.IRON, ONE / 8, CellWorld.OWNER_BODY_BASE + 1)
	full_world.set_ambient(HIGH, p)
	var full := L.tick_over(full_world, p)
	_lay(full, HIGH, 33, H.WATER, KIND_LIQUID, ONE, E_WATER)
	var full_messages := L.build(full)
	var full_facts: Array[int] = [int(full.bridge.ledger.handed.get(H.WATER, 0)), _liquid_of(full.world, HIGH, H.WATER), full.world.count[HIGH]]
	var want_sky := PackedStringArray(["tick build: 1 liquid portion(s) above the bound of 33554432 quanta, the largest 36700160 of Sand (kind 2) in cell 3"])
	var want_full := PackedStringArray(["tick build: cell 18 has no slot for Water",
		"tick build: 1 liquid portion(s) above the bound of 33554432 quanta, the largest 34603008 of Water (kind 0) in cell 18",
		_fill_line(1, 34_603_008, HIGH)])
	var ok := (sky_lines == want_sky and sky_facts == [36_700_160, 0, 1, SKY, LiquidEdits.REMOVE, H.SAND, KIND_SEDIMENT, 36_700_160, 36_700_160]
		and applied == [35, 36_700_160, 0, 0, 0] and full_messages == want_full and full_facts == [34_603_008, 0, 6])
	var msg := "expected in the sky cell %s with [sky_out, the cell's sand, edits, the remove's row] = [36700160, 0, 1, 3, 0, 2, 2, 36700160, 36700160] and [live and held before the apply, after it, the fill's lines] = [35, 36700160, 0, 0, 0], and in the full cell the messages %s with [handed water, the cell's water, its slots] = [34603008, 0, 6]; got %s with %s and %s, and %s with %s" % [
		str(want_sky), str(want_full), str(sky_lines), str(sky_facts), str(applied), str(full_messages), str(full_facts)]
	return H.result("bound_sky_and_refused_portions_are_counted", ok, msg)


static func _lay_with_solutes(t: CellTick, cell: int, plain: int, last_amount: int) -> void:
	## Water in the cell as the merge reports it in two places: a particle
	## of FRAC_ONE carrying sand as its solute and one carrying ash, which
	## claim the key's two solute sums; `plain` particles of FRAC_ONE
	## without a solute and, when it is above 0, one of `last_amount`; and
	## a last particle of FRAC_ONE carrying gravel, a third solute id, which
	## fits neither sum and is logged apart as an overflow entry of the
	## same key (LiqMerge). Each solute amount is 5.
	var s := (t.solver as LiquidTwinSolver).state
	var carriers: Array[int] = [H.SAND, H.ASH]
	for solute in carriers:
		var i := _lay(t, cell, 1, H.WATER, KIND_LIQUID, ONE, E_WATER)
		s.particles[i * LiquidConstants.PARTICLE_WORDS + W_SOLUTE_A] = solute
		s.particles[i * LiquidConstants.PARTICLE_WORDS + W_SOLUTE_AMT_A] = 5
	_lay(t, cell, plain, H.WATER, KIND_LIQUID, ONE, E_WATER)
	if last_amount > 0:
		_lay(t, cell, 1, H.WATER, KIND_LIQUID, last_amount, 0)
	var apart := _lay(t, cell, 1, H.WATER, KIND_LIQUID, ONE, E_WATER)
	s.particles[apart * LiquidConstants.PARTICLE_WORDS + W_SOLUTE_A] = H.GRAVEL
	s.particles[apart * LiquidConstants.PARTICLE_WORDS + W_SOLUTE_AMT_A] = 5


static func _test_bound_portion_joined_by_an_overflow_entry() -> Dictionary:
	## The figure measured is the cell's portion, not the merge's row
	## (rulings R65 and R135): a key the merge reports in two places, its
	## slot and an overflow entry (a particle whose solute fits neither of
	## the key's two sums), enters the world as one portion, and it is that
	## portion the bound is read on, once. Cell 51 of the 8x8 ring world
	## (_lay_with_solutes). (a) The slot holds 31 particles of FRAC_ONE and
	## one of FRAC_ONE / 2, 33_030_144, under the bound, and the entry
	## FRAC_ONE: the portion they join is 34_078_720, above it: one
	## portion, "the largest 34078720 of Water (kind 0) in cell 51". (b)
	## The slot holds 33 of FRAC_ONE, 34_603_008, above the bound by
	## itself, and the entry FRAC_ONE: still one portion, and the figure is
	## the whole of it, 35_651_584. (c) The slot holds 32 of FRAC_ONE, the
	## bound itself, 33_554_432, which says nothing alone, and the entry
	## FRAC_ONE takes the portion across: one portion, 34_603_008. Every
	## build also logs the entry as a fifth key, as any overflow entry is,
	## and, behind the portion's line, the fill's (ruling R147: the cell's
	## whole fill is the one portion here, so the fullest is the portion's
	## own figure).
	## Break: count the portion at each row that finds it above the bound
	## (2 in (b)), keep the first figure read (34_603_008 in (b)), read
	## the rows alone (nothing in (a)), or pass over a portion that stood
	## at the bound itself before the row that took it across (nothing in
	## (c)).
	var p := L.props()
	var under := L.tick_over(L.ring_world(8, 8, p), p)
	_lay_with_solutes(under, MID, 29, ONE / 2)
	var under_messages := L.build(under)
	var over := L.tick_over(L.ring_world(8, 8, p), p)
	_lay_with_solutes(over, MID, 31, 0)
	var over_messages := L.build(over)
	var at := L.tick_over(L.ring_world(8, 8, p), p)
	_lay_with_solutes(at, MID, 30, 0)
	var at_messages := L.build(at)
	var fifth := "tick build: cell 51 holds a fifth substance, raise MERGE_SLOTS"
	var want_under := PackedStringArray([fifth, "tick build: 1 liquid portion(s) above the bound of 33554432 quanta, the largest 34078720 of Water (kind 0) in cell 51",
		_fill_line(1, 34_078_720, MID)])
	var want_over := PackedStringArray([fifth, "tick build: 1 liquid portion(s) above the bound of 33554432 quanta, the largest 35651584 of Water (kind 0) in cell 51",
		_fill_line(1, 35_651_584, MID)])
	var want_at := PackedStringArray([fifth, "tick build: 1 liquid portion(s) above the bound of 33554432 quanta, the largest 34603008 of Water (kind 0) in cell 51",
		_fill_line(1, 34_603_008, MID)])
	var facts: Array[int] = [under.bridge.readback.slot_amount[MID * LiquidConstants.MERGE_SLOTS], under.bridge.readback.overflow.size(),
		_liquid_of(under.world, MID, H.WATER), over.bridge.readback.slot_amount[MID * LiquidConstants.MERGE_SLOTS],
		over.bridge.readback.overflow.size(), _liquid_of(over.world, MID, H.WATER), at.bridge.readback.slot_amount[MID * LiquidConstants.MERGE_SLOTS],
		at.bridge.readback.overflow.size(), _liquid_of(at.world, MID, H.WATER)]
	var ok := (under_messages == want_under and over_messages == want_over and at_messages == want_at
		and facts == [33_030_144, 1, 34_078_720, 34_603_008, 1, 35_651_584, 33_554_432, 1, 34_603_008])
	var msg := "expected [the slot, the overflow entries, the world's portion] = [33030144, 1, 34078720] with the messages %s, [34603008, 1, 35651584] with %s and [33554432, 1, 34603008] with %s; got %s, %s, %s and %s" % [
		str(want_under), str(want_over), str(want_at), str(facts), str(under_messages), str(over_messages), str(at_messages)]
	return H.result("bound_portion_joined_by_an_overflow_entry", ok, msg)


static func _test_bound_sky_key_in_two_places_is_measured_row_by_row() -> Dictionary:
	## What the measure says of a sky key the merge reports in two places
	## (rulings R65, R76 and R135; the bridge's header): a portion that
	## leaves by the sky is measured by its own merge row, since each row
	## is booked out and removed by itself and nothing joins them, where
	## an open cell's rows of one key are one portion of the world. The
	## 8x8 ring world with its top row open to the sky; water in the sky
	## cell (3, 0) = 3, laid as _lay_with_solutes lays it. (a) The slot
	## holds 32 of FRAC_ONE, the bound itself, 33_554_432, and the entry
	## FRAC_ONE: neither row is above the bound, though the key's whole,
	## 34_603_008, is: no line names the bound. The build books the two
	## out (sky_out 34_603_008) and queues their removes, [3, REMOVE,
	## water, KIND_LIQUID, 33_554_432, 34_603_008] and [3, REMOVE, water,
	## KIND_LIQUID, 1_048_576, 34_603_008], each over the key's whole. (b)
	## The slot holds 33 of FRAC_ONE, 34_603_008, and the entry FRAC_ONE:
	## one portion above the bound, the slot's row at its own amount, "1
	## liquid portion(s) ..., the largest 34603008 of Water (kind 0) in
	## cell 3", not the key's 35_651_584. Neither build names a cell's
	## fill: a sky cell's liquid leaves, and its whole fill is not
	## measured (ruling R147: open cells). Each build logs the entry as a
	## fifth key. The apply that follows takes the two removes: the twin
	## holds nothing after either. Break: read the key's whole amount for
	## a row of a sky cell (two portions of 34_603_008 in (a), the largest
	## 35_651_584 in (b)), or measure a sky cell's fill.
	var p := L.props()
	var fifth := "tick build: cell 3 holds a fifth substance, raise MERGE_SLOTS"
	var remove := LiquidEdits.REMOVE
	var got := []
	for plain: int in [30, 31]:
		var t := L.tick_over(L.ring_world(8, 8, p, true), p)
		_lay_with_solutes(t, SKY, plain, 0)
		var messages := L.build(t)
		var edits := t.bridge.edits
		var rows: Array[int] = []
		for e in range(edits.size()):
			rows.append_array([edits.cell[e], edits.kind[e], edits.a[e], edits.b[e], edits.c[e], edits.d[e]])
		var before := _held(t)
		t.bridge.apply(t.solver, 0, CellTick.spigot_off())
		got.append([messages, int(t.bridge.ledger.sky_out.get(H.WATER, 0)), t.bridge.readback.overflow.size(), rows, before, _held(t)])
	var want := [
		[PackedStringArray([fifth]), 34_603_008, 1,
			[SKY, remove, H.WATER, KIND_LIQUID, 33_554_432, 34_603_008, SKY, remove, H.WATER, KIND_LIQUID, 1_048_576, 34_603_008],
			[33, 34_603_008], [0, 0]],
		[PackedStringArray([fifth, "tick build: 1 liquid portion(s) above the bound of 33554432 quanta, the largest 34603008 of Water (kind 0) in cell 3"]),
			35_651_584, 1,
			[SKY, remove, H.WATER, KIND_LIQUID, 34_603_008, 35_651_584, SKY, remove, H.WATER, KIND_LIQUID, 1_048_576, 35_651_584],
			[34, 35_651_584], [0, 0]],
	]
	var msg := "expected, for the slot at the bound and for the slot above it, [the build's messages, sky_out, the overflow entries, the removes' rows, live and held before the apply, after it] = %s; got %s" % [
		str(want), str(got)]
	return H.result("bound_sky_key_in_two_places_is_measured_row_by_row", got == want, msg)


static func _test_bound_cell_fill_is_measured() -> Dictionary:
	## The build measures a cell's whole liquid fill as well as each
	## portion (ruling R147 of 2026-11-12): the solver weighs a cell by all
	## of its particles, a supported or majority one at the cell's
	## dominant density (LiqMass, ruling R24), so the cell's mass word
	## leans on the cell's whole fill, every key together, and no portion
	## need be above the bound for it to pass. Each open cell's merge
	## portions are summed as they are handed on, and the cells whose sum
	## is above CellWorld.PORTION_MAX_Q are said once a build: how many,
	## the largest fill and its cell (the first met of equal ones, cells
	## ascending). The 8x8 ring world, three cells of its bottom row, no
	## portion above the bound anywhere:
	##   cell 50  water 16 * 2^20 + 1 = 16_777_217 and mercury 16 * 2^20 =
	##            16_777_216: 33_554_433, one quantum above the bound
	##   cell 51  mercury 32 * 2^20 = 33_554_432, the bound itself, and
	##            water 31 * 2^20 + 1_048_575 = 33_554_431: 67_108_863
	##   cell 52  the same two as cell 51: 67_108_863
	## One line and no other: "tick build: 3 cell(s) hold more liquid than
	## the bound of 33554432 quanta, every key together, the fullest
	## 67108863 in cell 51". Nothing is cut: the world's portions are the
	## six amounts. Then the 128 particles of cells 51 and 52 are set dead
	## and the build runs again: "1 cell(s) ..., the fullest 33554433 in
	## cell 50": the count and the fullest are each build's own. Break:
	## sum nothing (no line), count a cell at each of its portions (4 to 6
	## cells), keep the last of equal fills (cell 52), or keep the count or
	## the fullest from the build before.
	var p := L.props()
	var t := L.tick_over(L.ring_world(8, 8, p), p)
	_lay(t, LEFT, 16, H.WATER, KIND_LIQUID, ONE, E_WATER)
	_lay(t, LEFT, 1, H.WATER, KIND_LIQUID, 1, 0)
	_lay(t, LEFT, 16, H.MERCURY, KIND_LIQUID, ONE, 0)
	var first := _lay(t, MID, 32, H.MERCURY, KIND_LIQUID, ONE, 0)
	_lay(t, MID, 31, H.WATER, KIND_LIQUID, ONE, E_WATER)
	_lay(t, MID, 1, H.WATER, KIND_LIQUID, ONE - 1, 0)
	_lay(t, RIGHT, 32, H.MERCURY, KIND_LIQUID, ONE, 0)
	_lay(t, RIGHT, 31, H.WATER, KIND_LIQUID, ONE, E_WATER)
	_lay(t, RIGHT, 1, H.WATER, KIND_LIQUID, ONE - 1, 0)
	var messages := L.build(t)
	var portions: Array[int] = [_liquid_of(t.world, LEFT, H.WATER), _liquid_of(t.world, LEFT, H.MERCURY), _liquid_of(t.world, MID, H.WATER),
		_liquid_of(t.world, MID, H.MERCURY), _liquid_of(t.world, RIGHT, H.WATER), _liquid_of(t.world, RIGHT, H.MERCURY)]
	_kill(t, first, 128)
	var again := L.build(t)
	var want := PackedStringArray([_fill_line(3, 67_108_863, MID)])
	var want_again := PackedStringArray([_fill_line(1, 33_554_433, LEFT)])
	var ok := (messages == want and again == want_again and first == 33
		and portions == [16_777_217, 16_777_216, 33_554_431, 33_554_432, 33_554_431, 33_554_432])
	var msg := "expected the build's messages %s with the six portions [16777217, 16777216, 33554431, 33554432, 33554431, 33554432] whole, and after the particles of cells 51 and 52 are dead %s; got %s, portions %s, then %s" % [
		str(want), str(want_again), str(messages), str(portions), str(again)]
	return H.result("bound_cell_fill_is_measured", ok, msg)


static func _test_bound_cell_fill_at_the_bound_is_silent() -> Dictionary:
	## The bound is the last fill that says nothing, and every kind is in
	## the fill (ruling R147): a cell's fill is every merge portion handed
	## on in it, liquid, sediment and bubble alike, as the solver's fill
	## and its mass count every particle. Cell 51 of the 8x8 ring world:
	## water 16 * 2^20, sand as sediment 8 * 2^20 and steam as a bubble 8 *
	## 2^20: 33_554_432, the bound exactly, in three keys of three kinds:
	## the build says nothing at all. One quantum of water more,
	## 33_554_433: "tick build: 1 cell(s) hold more liquid than the bound
	## of 33554432 quanta, every key together, the fullest 33554433 in
	## cell 51", and no portion's line (the largest portion is the water's
	## 16_777_217). And a cell that stands at the bound itself before the
	## portion that takes it across is counted: water 32 * 2^20, the bound,
	## then one quantum of mercury: the same line, 33_554_433 in cell 51.
	## Break: report from the bound on (>=), leave a kind out of the sum
	## (no line at 33_554_433), or pass over a cell whose sum stood at the
	## bound before it crossed.
	var p := L.props()
	var got := []
	for extra: int in [0, 1]:
		var t := L.tick_over(L.ring_world(8, 8, p), p)
		_lay(t, MID, 16, H.WATER, KIND_LIQUID, ONE, E_WATER)
		_lay(t, MID, 8, H.SAND, KIND_SEDIMENT, ONE, 0)
		_lay(t, MID, 8, H.STEAM, KIND_GAS, ONE, 0)
		if extra > 0:
			_lay(t, MID, 1, H.WATER, KIND_LIQUID, extra, 0)
		got.append([L.build(t), _liquid_of(t.world, MID, H.WATER), _liquid_of(t.world, MID, H.SAND), _liquid_of(t.world, MID, H.STEAM)])
	var across := L.tick_over(L.ring_world(8, 8, p), p)
	_lay(across, MID, 32, H.WATER, KIND_LIQUID, ONE, E_WATER)
	_lay(across, MID, 1, H.MERCURY, KIND_LIQUID, 1, 0)
	got.append([L.build(across), _liquid_of(across.world, MID, H.WATER), _liquid_of(across.world, MID, H.MERCURY)])
	var want := [
		[PackedStringArray(), 16_777_216, 8_388_608, 8_388_608],
		[PackedStringArray([_fill_line(1, 33_554_433, MID)]), 16_777_217, 8_388_608, 8_388_608],
		[PackedStringArray([_fill_line(1, 33_554_433, MID)]), 33_554_432, 1],
	]
	var msg := "expected [the build's messages, the cell's water, sand and steam] at the bound and one quantum past it, and [the messages, the water, the mercury] where a quantum of mercury takes a cell at the bound across = %s; got %s" % [str(want), str(got)]
	return H.result("bound_cell_fill_at_the_bound_is_silent", got == want, msg)


static func _test_bound_portion_and_fill_each_say_theirs() -> Dictionary:
	## A portion above the bound still gives its own figure, and the
	## cell's fill gives its own behind it (rulings R65, R135 and R147):
	## cell 51 holds water 33 * 2^20 = 34_603_008 and mercury 2^20. Two
	## lines, the portion's first: "tick build: 1 liquid portion(s) above
	## the bound of 33554432 quanta, the largest 34603008 of Water (kind
	## 0) in cell 51" and "tick build: 1 cell(s) hold more liquid than the
	## bound of 33554432 quanta, every key together, the fullest 35651584
	## in cell 51". A second build of the same readback says the same two
	## lines (a cell's sum begins anew at every build). Break: say one line
	## for the two (a figure is lost), give the fill the portion's amount,
	## or carry a cell's sum from one build into the next.
	var p := L.props()
	var t := L.tick_over(L.ring_world(8, 8, p), p)
	_lay(t, MID, 33, H.WATER, KIND_LIQUID, ONE, E_WATER)
	_lay(t, MID, 1, H.MERCURY, KIND_LIQUID, ONE, 0)
	var messages := L.build(t)
	var want := PackedStringArray(["tick build: 1 liquid portion(s) above the bound of 33554432 quanta, the largest 34603008 of Water (kind 0) in cell 51",
		_fill_line(1, 35_651_584, MID)])
	var held: Array[int] = [_liquid_of(t.world, MID, H.WATER), _liquid_of(t.world, MID, H.MERCURY)]
	var again := L.build(t)
	var msg := "expected the build's messages %s with the portions [34603008, 1048576], and the same messages at a second build; got %s and %s, then %s" % [
		str(want), str(messages), str(held), str(again)]
	return H.result("bound_portion_and_fill_each_say_theirs", messages == want and again == want and held == [34_603_008, 1_048_576], msg)


static func _sealed_rows(t: CellTick, ticks: int, sub: int) -> Array:
	## Runs `ticks` ticks of a sealed-cell scene by the sequence of
	## LiquidTestHelpers.run_to_hash_point with the T2 identity chained
	## from the scene's start (tick_booked) and returns, per tick, [the
	## messages that name the bound, the cell's liquid portion of `sub`,
	## the cell's energy, the edits the apply sent as [kind, a] pairs, the
	## tick's spawn requests as [cell, substance, kind, amount, energy]
	## rows, the substeps the tick before ran, the mirror law's line, the
	## state hash, the twin's live count], and after them the failed
	## identities.
	var twin := t.solver as LiquidTwinSolver
	var books := PackedStringArray()
	var point := L.scene_point(t)
	var rows := []
	var ran := 0
	for tick in range(ticks):
		if tick > 0:
			t.run_substeps()
		var ran_now := twin.substeps_run() - ran
		ran = twin.substeps_run()
		point = L.tick_booked(t, point, books)
		var sent: Array[int] = []
		for i in range(t.bridge.sent.size()):
			sent.append_array([t.bridge.sent.kind[i], t.bridge.sent.a[i]])
		var requests: Array[int] = []
		for r in t.world.spawn_requests:
			requests.append_array([int(r["cell"]), int(r["substance"]), int(r["kind"]), int(r["amount"]), int(r["energy"])])
		rows.append([_bound_lines(t.messages), _liquid_of(t.world, SEALED, sub), t.world.energy[SEALED], sent, requests, ran_now,
			L.mirror_off(t), t.state_hash(), twin.state.live])
	rows.append(books)
	return rows


static func _hashes_marked(rows: Array, still: int) -> Array:
	## The rows of _sealed_rows with the hash of each tick from 1 to
	## still - 1 put as "new" where no earlier tick's hash equals it: those
	## hashes are not pinned, only their being new is (a split moves the
	## state at each of those ticks). Tick 0's hash and the hashes from
	## `still` on stay figures; so does any hash of a tick between that
	## repeats an earlier one.
	var seen := {}
	var marked := []
	for tick in range(rows.size() - 1):
		var row: Array = (rows[tick] as Array).duplicate()
		var hash_now: int = row[7]
		if tick > 0 and tick < still and not seen.has(hash_now):
			row[7] = "new"
		seen[hash_now] = true
		marked.append(row)
	marked.append(rows[rows.size() - 1])
	return marked


static func _sealed_want(ticks: int, still: int, first: Array, later: Array, hash_0: int, hash_still: int, live_0: int) -> Array:
	## The rows a sealed scene's derivation gives (the tests' comments):
	## tick 0's row `first` (the build's message, the portion, the
	## energy, the edits, the requests) with no substep before it, hash_0
	## and live_0 particles; from tick 1 the row `later`, three splits a
	## boundary to tick `still` (live_0 + 3 * tick live), one substep
	## before each of ticks 1 to still + 1 (the split of the tick before
	## woke the solver, R29) and none after, the hash new at each tick
	## before `still` and hash_still from it on; then no failed identity.
	var want := []
	want.append(first + [0, "", hash_0, live_0])
	for tick in range(1, ticks):
		var ran_now := 1 if tick <= still + 1 else 0
		var hash_now: Variant = hash_still
		if tick < still:
			hash_now = "new"
		want.append(later + [ran_now, "", hash_now, live_0 + 3 * mini(tick, still)])
	want.append(PackedStringArray())
	return want


static func _sorted_words(t: CellTick, word: int) -> Array[int]:
	## One word of every live particle of the twin, sorted ascending.
	var s := (t.solver as LiquidTwinSolver).state
	var values: Array[int] = []
	for i in range(s.live):
		values.append(s.particle(i, word))
	values.sort()
	return values


static func _repeat(value: int, count: int) -> Array[int]:
	## `count` copies of value.
	var values: Array[int] = []
	for _k in range(count):
		values.append(value)
	return values


static func _test_bound_sealed_cell_over_the_bound_keeps_the_books() -> Dictionary:
	## A state laid over the bound by hand runs the whole tick with its
	## books kept and nothing cut (rulings R65 and R135). The 3x3 ring
	## world: one open cell, (1, 1) = 4, air ONE at 1378, sealed by iron.
	## The twin holds thirty-three water particles of FRAC_ONE there at
	## 4_800_512 each: 34_603_008 quanta, a cell over the bound, at
	## 158_416_896. Thirty-seven ticks.
	## tick 0. The build enters the portion whole and says so: "tick
	##   build: 1 liquid portion(s) above the bound of 33554432 quanta, the
	##   largest 34603008 of Water (kind 0) in cell 4". The cell closes with
	##   no way out for its air, which stays: energy 1378 + 158_416_896 =
	##   158_418_274, fine thermal mass 33 * 2^30 + 309_165 =
	##   35_433_789_357. The heat pass moves nothing (the cell reads
	##   19_202_047 and its walls 19_202_046: one quantum apart). The gas
	##   pass traps the air of the closed cell with its share by fine mass,
	##   floor(158_418_274 * 309_165 / 35_433_789_357) = floor(1382.2) =
	##   1382: the request [4, air, KIND_GAS, 1_048_576, 1382]. The chain
	##   that wrapped read the water's fine mass as 2^30, one cell's, and
	##   the share as 45_600. The apply's figure is the liquid's share of a
	##   cell that now holds liquid alone, all of 158_418_274 - 1382 =
	##   158_416_892, which is not the merge's 158_416_896: SET_ENERGY [1,
	##   158_416_892], partitioned among thirty-three equal masses as
	##   4_800_511 each and the remainder 29 to index 0, 4_800_540. The
	##   apply then spawns the request, a thirty-fourth particle of
	##   FRAC_ONE (index 33, at 1382), and walks the cell by the size rule
	##   (settling design 6.11, LiqMergeSplit.run): no sliver, so no mend;
	##   no two particles within the spawn amount, so no merge; the size
	##   clause halves a particle above SIZE_MAX_Q = 2^18 whatever the
	##   cell's count, the first ones of the list (index order), at most
	##   SPLIT_BELOW - 1 = 3 a cell a boundary: particles 0, 1 and 2, the
	##   halves appended at 34 to 36 and the odd quantum of each sum kept
	##   by the original. 37 live.
	## The walk to the size. A particle of FRAC_ONE comes to SIZE_MAX_Q
	##   in three halvings (2^20 into two of 2^19, each of those into two
	##   of 2^18): thirty-four of them need 102, three a boundary, the
	##   boundaries of ticks 0 to 33, so 37 + 3k live at tick k and 136 of
	##   2^18 from tick 33. Each boundary finds three to halve until the
	##   last: the list is in index order, so the laid particles go first,
	##   particles 3j to 3j + 2 at ticks 2j and 2j + 1 (j = 0 to 10, a half
	##   of 2^19 left of each), the air at ticks 22 and 23, then the halves
	##   of 2^19 (34 of them, the air's among them) one halving each, three
	##   a tick through tick 33. The pool's 144 slots (nine cells of
	##   POOL_SLOTS_PER_CELL = 16) are never short. A split is new motion
	##   state and wakes the solver (ruling R29), so one substep runs
	##   before each of ticks 1 to 34; it moves nothing (every face of a
	##   sealed cell is a wall's: the grid gives every particle velocity 0,
	##   and the settle stage has no neighbour to move into) and the solver
	##   rests after it. A split moves the state: the hash is new at every
	##   tick from 1 to 33.
	## ticks 1 to 36. The build drops the liquid's share, the whole
	##   energy, and enters the merge: the bubble's air and the water, the
	##   same portion, 34_603_008, the same message, the cell at
	##   158_418_274 again; no edit and no request.
	## tick 34. The substep the last split woke stores nothing; the hash
	##   is tick 33's. ticks 35 and 36. No substep runs (the solver rests
	##   and nothing wakes it); the hash stands: the cell is still from
	##   tick 33.
	## At the end the 136 particles hold 2^18 each, and their energies are
	##   the halvings of tick 0's partition: 4_800_540 halves to 2_400_270
	##   twice and to 1_200_135 four times; 4_800_511 to 2_400_256 (kept)
	##   and 2_400_255, then to 1_200_128 and 1_200_128, 1_200_128 (kept)
	##   and 1_200_127; the air's 1382 to 691 twice, then 346 (kept) and
	##   345 twice. Sorted: 345 x 2, 346 x 2, 1_200_127 x 32, 1_200_128 x
	##   96, 1_200_135 x 4, a sum of 158_418_274.
	## At every hash point the T2 identity holds, chained from the laid
	## scene, and the mirror law holds (the particles are the cell's
	## liquid portions and the tick's requests, amounts and energies).
	## Pinned by replay: the state hash at tick 0 and the one hash of ticks
	## 33 to 36; every other figure is derived above.
	## Break: cut the portion to the bound (the books fail by 1_048_576),
	## report once a run, or form the fine thermal mass in 64 bits (the
	## trap's 45_600).
	var p := L.props()
	var t := L.tick_over(L.ring_world(3, 3, p), p)
	_lay(t, SEALED, 33, H.WATER, KIND_LIQUID, ONE, E_WATER)
	var rows := _hashes_marked(_sealed_rows(t, SEALED_WATER_TICKS, H.WATER), 33)
	var line := PackedStringArray(["tick build: 1 liquid portion(s) above the bound of 33554432 quanta, the largest 34603008 of Water (kind 0) in cell 4"])
	var want := _sealed_want(SEALED_WATER_TICKS, 33,
		[line, 34_603_008, 158_416_892, [LiquidEdits.SET_ENERGY, 158_416_892], [SEALED, H.AIR, KIND_GAS, ONE, 1382]],
		[line, 34_603_008, 158_418_274, [], []], SEALED_WATER_HASH_0, SEALED_WATER_HASH, 37)
	var energies := _sorted_words(t, W_ENERGY)
	var amounts := _sorted_words(t, W_AMOUNT)
	var want_energies: Array[int] = _repeat(345, 2) + _repeat(346, 2) + _repeat(1_200_127, 32) + _repeat(1_200_128, 96) + _repeat(1_200_135, 4)
	var fine := t.world.thermal_mass_fine(SEALED, p)
	var ok: bool = rows == want and energies == want_energies and amounts == _repeat(262_144, 136) and fine == 35_433_789_357
	var msg := "expected the thirty-seven ticks' rows [the bound's messages, the cell's water, its energy, the edits sent as [kind, a], the requests, the substeps run before, the mirror law, the hash (\"new\" where a tick's is new), the live count] = %s then no failed identity, the particles' energies sorted 345 x 2, 346 x 2, 1200127 x 32, 1200128 x 96, 1200135 x 4, their amounts 262144 x 136, the cell's fine thermal mass 35433789357; got %s, energies %s, amounts %s, fine %d" % [
		str(want), str(rows), str(energies), str(amounts), fine]
	return H.result("bound_sealed_cell_over_the_bound_keeps_the_books", ok, msg)


static func _test_bound_dense_cell_shares_past_63_bits() -> Dictionary:
	## The energy's share by fine mass holds through the tick where its
	## product passes 63 bits (R2; rulings R65 and R135). The 3x3 ring
	## world over the fixture's substances and Dense (id 9, the registry's
	## ceiling: 1_999_999 by 2_000_000 ppm, quanta 2_097_150 and 2^21). The
	## sealed cell 4 holds, in place of its air, sand ONE / 4 as powder at
	## ambient: thermal mass (((262_144 * 2_621_440) >> 20) = 655_360, *
	## 209_715 >> 20) = 131_071, energy (131_071 * 19_202_048) >> 22 =
	## 600_059, fine mass 134_217_600. The twin holds thirty-three Dense
	## particles of FRAC_ONE at ambient, each a full cell's thermal mass
	## 4_194_300 at (4_194_300 * 19_202_048) >> 22 = 19_202_029:
	## 34_603_008 quanta at 633_666_957, fine mass 33 * 4_294_963_200 =
	## 141_733_785_600. Thirty-six ticks.
	## tick 0. The build enters the portion ("... the largest 34603008 of
	##   Dense (kind 0) in cell 4"): the cell holds 600_059 + 633_666_957 =
	##   634_267_016 over a fine mass of 141_868_003_200. The sand rests and
	##   settles; the heat pass moves nothing. The apply's figure is the
	##   liquid's share, floor(634_267_016 * 141_733_785_600 /
	##   141_868_003_200), a product of 67 bits: 633_666_952 (the model's
	##   figure: the sand keeps 600_064). It is not the merge's
	##   633_666_957, so SET_ENERGY [1, 633_666_952] goes out: 19_202_028 a
	##   particle and the remainder 28 to index 0, 19_202_056. The apply
	##   then walks the cell by the size rule (settling design 6.11) as in
	##   the sealed water's test: three particles above SIZE_MAX_Q halved,
	##   36 live.
	## The walk to the size. Thirty-three particles of FRAC_ONE need 99
	##   halvings, three a boundary: the boundaries of ticks 0 to 32, 36 +
	##   3k live at tick k and 132 of 2^18 from tick 32 (particles 3j to
	##   3j + 2 at ticks 2j and 2j + 1, j = 0 to 10, then their 33 halves
	##   of 2^19 three a tick at ticks 22 to 32). It is one boundary short
	##   of the water's: that cell traps its air at tick 0 and the request
	##   is a thirty-fourth particle of FRAC_ONE (102 halvings, ticks 0 to
	##   33, 136 particles); this cell holds sand in place of air and traps
	##   nothing. Each split wakes the solver (R29): one substep before
	##   each of ticks 1 to 33, which moves nothing (a sealed cell), and
	##   the hash is new at every tick from 1 to 31.
	## ticks 1 to 35. The build drops that share, formed by the same
	##   function on the same state, and enters what the solver was given:
	##   the cell is at 634_267_016 again, the figure equals the merge's
	##   energy and no edit follows; the message stands at each tick.
	## tick 33. The substep the last split woke stores nothing; the hash
	##   is tick 32's. ticks 34 and 35. No substep runs; the hash stands:
	##   the cell is still from tick 32.
	## At the end the 132 particles hold 2^18 each, their energies the
	##   halvings of tick 0's partition: 19_202_056 to 9_601_028 twice and
	##   4_800_514 four times; 19_202_028 to 9_601_014 twice and 4_800_507
	##   four times. Sorted: 4_800_507 x 128, 4_800_514 x 4, a sum of
	##   633_666_952.
	## The share is put to the independent big-number model
	## (BigIntHelpers.floors_to), the T2 identity and the mirror law hold
	## at every hash point. Pinned by replay: the state hash at tick 0 and
	## the one hash of ticks 32 to 35; every other figure is derived above.
	## Break: FixedMath.mul_div in CellWorld.energy_share (the share wraps
	## and the mirror law fails).
	var p := L.dense_props()
	var dense := L.DENSE
	var w := L.ring_world(3, 3, p)
	w.amount[SEALED * CellWorld.SLOTS] = 0
	w.compact(SEALED)
	w.add_portion(SEALED, H.SAND, ONE / 4, POWDER)
	w.set_ambient(SEALED, p)
	var sand_energy := w.energy[SEALED]
	var t := L.tick_over(w, p)
	var each := w.ambient_energy_of(ONE, dense, p)
	_lay(t, SEALED, 33, dense, KIND_LIQUID, ONE, each)
	var rows := _hashes_marked(_sealed_rows(t, SEALED_DENSE_TICKS, dense), 32)
	var line := PackedStringArray(["tick build: 1 liquid portion(s) above the bound of 33554432 quanta, the largest 34603008 of Dense (kind 0) in cell 4"])
	var want := _sealed_want(SEALED_DENSE_TICKS, 32,
		[line, 34_603_008, 634_267_016, [LiquidEdits.SET_ENERGY, 633_666_952], []],
		[line, 34_603_008, 634_267_016, [], []], SEALED_DENSE_HASH_0, SEALED_DENSE_HASH, 36)
	var energies := _sorted_words(t, W_ENERGY)
	var amounts := _sorted_words(t, W_AMOUNT)
	var want_energies: Array[int] = _repeat(4_800_507, 128) + _repeat(4_800_514, 4)
	var figures: Array[int] = [dense, sand_energy, each, t.world.thermal_mass_fine(SEALED, p), t.world.liquid_energy_share(SEALED, p),
		t.world.powder_amount(SEALED), t.world.settled[SEALED]]
	var want_figures: Array[int] = [9, 600_059, 19_202_029, 141_868_003_200, 633_666_952, 262_144, 1]
	var modelled := BigIntHelpers.floors_to([634_267_016, 141_733_785_600], 141_868_003_200, 633_666_952)
	var ok: bool = rows == want and energies == want_energies and amounts == _repeat(262_144, 132) and figures == want_figures and modelled
	var msg := "expected the thirty-six ticks' rows [the bound's messages, the cell's Dense, its energy, the edits sent as [kind, a], the requests, the substeps run before, the mirror law, the hash (\"new\" where a tick's is new), the live count] = %s then no failed identity, the particles' energies sorted 4800507 x 128 and 4800514 x 4, their amounts 262144 x 132, [Dense's id, the sand's energy, a particle's, the cell's fine mass, the liquid's share, the powder, settled] = %s and the share held by the big-number model; got %s, energies %s, amounts %s, %s, modelled %s" % [
		str(want), str(want_figures), str(rows), str(energies), str(amounts), str(figures), str(modelled)]
	return H.result("bound_dense_cell_shares_past_63_bits", ok, msg)
