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


static func run_tests() -> Array:
	return [
		_test_bound_at_the_bound_is_silent(),
		_test_bound_reports_the_largest_once(),
		_test_bound_sky_and_refused_portions_are_counted(),
		_test_bound_portion_joined_by_an_overflow_entry(),
		_test_bound_sealed_cell_over_the_bound_keeps_the_books(),
		_test_bound_dense_cell_shares_past_63_bits(),
	]


static func _ring(width: int, height: int, p: CellProps) -> CellWorld:
	## A width by height world with an iron wall on its outer ring and air
	## ONE at ambient (energy 1378) in every open cell.
	var w := CellWorld.new(width, height)
	for cell in range(w.cell_count):
		var x := w.cell_x(cell)
		var y := w.cell_y(cell)
		if x == 0 or y == 0 or x == width - 1 or y == height - 1:
			w.mask[cell] = CellWorld.MASK_WALL
			w.wall_substance[cell] = H.IRON
	H.fill_air(w, p)
	return w


static func _tick_over(w: CellWorld, p: CellProps) -> CellTick:
	## A CellTick over the world with a bare vessel and a twin solver whose
	## obstacle mask is the world's walls (a sky cell is open to it), run
	## seed 42, no particle.
	var solver := LiquidTwinSolver.new()
	solver.setup(w.width, w.height, p, 42)
	var mask := PackedInt32Array()
	mask.resize(w.cell_count)
	for cell in range(w.cell_count):
		mask[cell] = 1 if w.mask[cell] == CellWorld.MASK_WALL else 0
	solver.set_obstacles(mask)
	var t := CellTick.new(w, p, Vessel.new())
	t.solver = solver
	return t


static func _lay(t: CellTick, cell: int, count: int, sub: int, kind: int, amount: int, energy: int) -> int:
	## `count` particles of the substance and kind at rest one quantum
	## above the floor of the cell, at its centre column, each of `amount`
	## at `energy`; returns the index of the first.
	var s := (t.solver as LiquidTwinSolver).state
	var first := s.live
	for _k in range(count):
		L.add(s, t.world.cell_x(cell) * POS_ONE + HALF, (t.world.cell_y(cell) + 1) * POS_ONE - 1, 0, 0, sub, kind, amount, energy)
	return first


static func _build(t: CellTick) -> PackedStringArray:
	## The first half of a boundary by hand, as run_tick makes it: the
	## world's begin, the ledger's clear and the bridge's build; returns
	## the build's messages.
	var messages := PackedStringArray()
	t.world.begin_tick()
	t.bridge.ledger.clear()
	t.bridge.build(t.solver, t.sleep, messages)
	return messages


static func _bound_lines(messages: PackedStringArray) -> PackedStringArray:
	## The messages that name the portion's bound.
	var lines := PackedStringArray()
	for line in messages:
		if line.contains("above the bound"):
			lines.append(line)
	return lines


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
	var at := _tick_over(_ring(8, 8, p), p)
	_lay(at, MID, 32, H.WATER, KIND_LIQUID, ONE, E_WATER)
	var at_lines := _bound_lines(_build(at))
	var over := _tick_over(_ring(8, 8, p), p)
	_lay(over, MID, 32, H.WATER, KIND_LIQUID, ONE, E_WATER)
	_lay(over, MID, 1, H.WATER, KIND_LIQUID, 1, 0)
	var over_lines := _bound_lines(_build(over))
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
	var three := _tick_over(_ring(8, 8, p), p)
	_lay(three, MID, 33, H.WATER, KIND_LIQUID, ONE, E_WATER)
	_lay(three, MID, 40, H.MERCURY, KIND_LIQUID, ONE, 0)
	_lay(three, RIGHT, 32, H.WATER, KIND_LIQUID, ONE, E_WATER)
	_lay(three, RIGHT, 1, H.WATER, KIND_LIQUID, 5, 0)
	var three_lines := _bound_lines(_build(three))
	var held: Array[int] = [_liquid_of(three.world, MID, H.WATER), _liquid_of(three.world, MID, H.MERCURY), _liquid_of(three.world, RIGHT, H.WATER)]
	var s := (three.solver as LiquidTwinSolver).state
	for i in range(s.live):
		if s.particle(i, LiquidConstants.W_SUBSTANCE) == H.MERCURY:
			s.particles[i * LiquidConstants.PARTICLE_WORDS + W_AMOUNT] = 0
	var again_lines := _bound_lines(_build(three))
	var apart := _tick_over(_ring(8, 8, p), p)
	_lay(apart, RIGHT, 33, H.MERCURY, KIND_LIQUID, ONE, 0)
	_lay(apart, LEFT, 33, H.WATER, KIND_LIQUID, ONE, E_WATER)
	var apart_lines := _bound_lines(_build(apart))
	var together := _tick_over(_ring(8, 8, p), p)
	_lay(together, MID, 33, H.MERCURY, KIND_LIQUID, ONE, 0)
	_lay(together, MID, 33, H.WATER, KIND_LIQUID, ONE, E_WATER)
	var together_lines := _bound_lines(_build(together))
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
	## 36700160 of Sand (kind 2) in cell 3". (b) Cell (2, 2) = 18 of the
	## ring world holds six portions and no gas (its air taken out: a
	## closing cell would give its gas away and free the slot): sand, ash,
	## gravel and iron ONE / 8 each as powder and iron ONE / 8 as each of
	## two bodies'; the twin holds water 33 cells there: the add is refused
	## ("tick build: cell 18 has no slot for Water"), the water is booked
	## as handed, 34_603_008, and the bound's message follows it: "... the
	## largest 34603008 of Water (kind 0) in cell 18". Break: measure only
	## what enters the world.
	var p := L.props()
	var w := _ring(8, 8, p)
	for x in range(1, 7):
		w.mask[x] = CellWorld.MASK_SKY
		w.wall_substance[x] = 0
		w.add_portion(x, H.AIR, ONE, GAS)
		w.set_ambient(x, p)
	var sky := _tick_over(w, p)
	_lay(sky, SKY, 35, H.SAND, KIND_SEDIMENT, ONE, 0)
	var sky_lines := _bound_lines(_build(sky))
	var edits := sky.bridge.edits
	var sky_facts: Array[int] = [int(sky.bridge.ledger.sky_out.get(H.SAND, 0)), _liquid_of(sky.world, SKY, H.SAND), edits.size()]
	if edits.size() == 1:
		sky_facts.append_array([edits.cell[0], edits.kind[0], edits.a[0], edits.b[0], edits.c[0], edits.d[0]])
	var full_world := _ring(8, 8, p)
	full_world.amount[HIGH * CellWorld.SLOTS] = 0
	full_world.compact(HIGH)
	var powders: Array[int] = [H.SAND, H.ASH, H.GRAVEL, H.IRON]
	for sub in powders:
		full_world.add_portion(HIGH, sub, ONE / 8, POWDER)
	full_world.add_portion(HIGH, H.IRON, ONE / 8, CellWorld.OWNER_BODY_BASE)
	full_world.add_portion(HIGH, H.IRON, ONE / 8, CellWorld.OWNER_BODY_BASE + 1)
	full_world.set_ambient(HIGH, p)
	var full := _tick_over(full_world, p)
	_lay(full, HIGH, 33, H.WATER, KIND_LIQUID, ONE, E_WATER)
	var full_messages := _build(full)
	var full_facts: Array[int] = [int(full.bridge.ledger.handed.get(H.WATER, 0)), _liquid_of(full.world, HIGH, H.WATER), full.world.count[HIGH]]
	var want_sky := PackedStringArray(["tick build: 1 liquid portion(s) above the bound of 33554432 quanta, the largest 36700160 of Sand (kind 2) in cell 3"])
	var want_full := PackedStringArray(["tick build: cell 18 has no slot for Water",
		"tick build: 1 liquid portion(s) above the bound of 33554432 quanta, the largest 34603008 of Water (kind 0) in cell 18"])
	var ok := (sky_lines == want_sky and sky_facts == [36_700_160, 0, 1, SKY, LiquidEdits.REMOVE, H.SAND, KIND_SEDIMENT, 36_700_160, 36_700_160]
		and full_messages == want_full and full_facts == [34_603_008, 0, 6])
	var msg := "expected in the sky cell %s with [sky_out, the cell's sand, edits, the remove's row] = [36700160, 0, 1, 3, 0, 2, 2, 36700160, 36700160], and in the full cell the messages %s with [handed water, the cell's water, its slots] = [34603008, 0, 6]; got %s with %s, and %s with %s" % [
		str(want_sky), str(want_full), str(sky_lines), str(sky_facts), str(full_messages), str(full_facts)]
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
	## build also logs the entry as a fifth key, as any overflow entry is.
	## Break: count the portion at each row that finds it above the bound
	## (2 in (b)), keep the first figure read (34_603_008 in (b)), read
	## the rows alone (nothing in (a)), or pass over a portion that stood
	## at the bound itself before the row that took it across (nothing in
	## (c)).
	var p := L.props()
	var under := _tick_over(_ring(8, 8, p), p)
	_lay_with_solutes(under, MID, 29, ONE / 2)
	var under_messages := _build(under)
	var over := _tick_over(_ring(8, 8, p), p)
	_lay_with_solutes(over, MID, 31, 0)
	var over_messages := _build(over)
	var at := _tick_over(_ring(8, 8, p), p)
	_lay_with_solutes(at, MID, 30, 0)
	var at_messages := _build(at)
	var fifth := "tick build: cell 51 holds a fifth substance, raise MERGE_SLOTS"
	var want_under := PackedStringArray([fifth, "tick build: 1 liquid portion(s) above the bound of 33554432 quanta, the largest 34078720 of Water (kind 0) in cell 51"])
	var want_over := PackedStringArray([fifth, "tick build: 1 liquid portion(s) above the bound of 33554432 quanta, the largest 35651584 of Water (kind 0) in cell 51"])
	var want_at := PackedStringArray([fifth, "tick build: 1 liquid portion(s) above the bound of 33554432 quanta, the largest 34603008 of Water (kind 0) in cell 51"])
	var facts: Array[int] = [under.bridge.readback.slot_amount[MID * LiquidConstants.MERGE_SLOTS], under.bridge.readback.overflow.size(),
		_liquid_of(under.world, MID, H.WATER), over.bridge.readback.slot_amount[MID * LiquidConstants.MERGE_SLOTS],
		over.bridge.readback.overflow.size(), _liquid_of(over.world, MID, H.WATER), at.bridge.readback.slot_amount[MID * LiquidConstants.MERGE_SLOTS],
		at.bridge.readback.overflow.size(), _liquid_of(at.world, MID, H.WATER)]
	var ok := (under_messages == want_under and over_messages == want_over and at_messages == want_at
		and facts == [33_030_144, 1, 34_078_720, 34_603_008, 1, 35_651_584, 33_554_432, 1, 34_603_008])
	var msg := "expected [the slot, the overflow entries, the world's portion] = [33030144, 1, 34078720] with the messages %s, [34603008, 1, 35651584] with %s and [33554432, 1, 34603008] with %s; got %s, %s, %s and %s" % [
		str(want_under), str(want_over), str(want_at), str(facts), str(under_messages), str(over_messages), str(at_messages)]
	return H.result("bound_portion_joined_by_an_overflow_entry", ok, msg)


static func _sealed_rows(t: CellTick, ticks: int, sub: int) -> Array:
	## Runs `ticks` ticks of a sealed-cell scene by the sequence of
	## LiquidTestHelpers.run_to_hash_point with the T2 identity chained
	## from the scene's start (tick_booked) and returns, per tick, [the
	## messages that name the bound, the cell's liquid portion of `sub`,
	## the cell's energy, the edits the apply sent as [kind, a] pairs, the
	## tick's spawn requests as [cell, substance, kind, amount, energy]
	## rows, the substeps the tick before ran, the mirror law's line, the
	## state hash], and after them the failed identities.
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
			L.mirror_off(t), t.state_hash()])
	rows.append(books)
	return rows


static func _test_bound_sealed_cell_over_the_bound_keeps_the_books() -> Dictionary:
	## A state laid over the bound by hand runs the whole tick with its
	## books kept and nothing cut (rulings R65 and R135). The 3x3 ring
	## world: one open cell, (1, 1) = 4, air ONE at 1378, sealed by iron.
	## The twin holds thirty-three water particles of FRAC_ONE there at
	## 4_800_512 each: 34_603_008 quanta, a cell over the bound, at
	## 158_416_896. Four ticks.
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
	##   4_800_511 each and the remainder 29 to index 0, 4_800_540.
	## tick 1. One substep runs and the pool rests (nothing can move in a
	##   sealed cell). The build drops the liquid's share, the whole
	##   energy, and enters the merge: the bubble's air and the water, the
	##   same portion, 34_603_008, the same message, the cell at
	##   158_418_274 again; no edit and no request.
	## ticks 2 and 3. No substep runs; the held readback gives the same
	##   build, the same message once and the same state hash as tick 1's.
	## At every hash point the T2 identity holds, chained from the laid
	## scene, and the mirror law holds (the particles are the cell's
	## liquid portions and the tick's requests, amounts and energies).
	## Break: cut the portion to the bound (the books fail by 1_048_576),
	## report once a run, or form the fine thermal mass in 64 bits (the
	## trap's 45_600).
	var p := L.props()
	var t := _tick_over(_ring(3, 3, p), p)
	_lay(t, SEALED, 33, H.WATER, KIND_LIQUID, ONE, E_WATER)
	var rows := _sealed_rows(t, 4, H.WATER)
	var twin := t.solver as LiquidTwinSolver
	var energies: Array[int] = []
	for i in range(twin.state.live):
		energies.append(twin.state.particle(i, W_ENERGY))
	var line := PackedStringArray(["tick build: 1 liquid portion(s) above the bound of 33554432 quanta, the largest 34603008 of Water (kind 0) in cell 4"])
	var hash_1: int = rows[1][7] if rows.size() > 2 else 0
	var want := [
		[line, 34_603_008, 158_416_892, [LiquidEdits.SET_ENERGY, 158_416_892], [SEALED, H.AIR, KIND_GAS, ONE, 1382], 0, "", rows[0][7]],
		[line, 34_603_008, 158_418_274, [], [], 1, "", hash_1],
		[line, 34_603_008, 158_418_274, [], [], 0, "", hash_1],
		[line, 34_603_008, 158_418_274, [], [], 0, "", hash_1],
		PackedStringArray(),
	]
	var want_energies: Array[int] = [4_800_540]
	for _k in range(32):
		want_energies.append(4_800_511)
	want_energies.append(1382)
	var fine := t.world.thermal_mass_fine(SEALED, p)
	var ok: bool = rows == want and energies == want_energies and fine == 35_433_789_357 and rows[0][7] != hash_1
	var msg := "expected the four ticks' rows [the bound's messages, the cell's water, its energy, the edits sent as [kind, a], the requests, the substeps run before, the mirror law, the hash] = %s then no failed identity, the particles' energies 4800540, thirty-two of 4800511 and the bubble's 1382, the cell's fine thermal mass 35433789357 and tick 0's hash apart from the one ticks 1 to 3 share; got %s, energies %s, fine %d" % [
		str(want), str(rows), str(energies), fine]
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
	## 141_733_785_600. Three ticks.
	## tick 0. The build enters the portion ("... the largest 34603008 of
	##   Dense (kind 0) in cell 4"): the cell holds 600_059 + 633_666_957 =
	##   634_267_016 over a fine mass of 141_868_003_200. The sand rests and
	##   settles; the heat pass moves nothing. The apply's figure is the
	##   liquid's share, floor(634_267_016 * 141_733_785_600 /
	##   141_868_003_200), a product of 67 bits: 633_666_952 (the model's
	##   figure: the sand keeps 600_064). It is not the merge's
	##   633_666_957, so SET_ENERGY [1, 633_666_952] goes out: 19_202_028 a
	##   particle and the remainder 28 to index 0, 19_202_056.
	## ticks 1 and 2. The build drops that share, formed by the same
	##   function on the same state, and enters what the solver was given:
	##   the cell is at 634_267_016 again, the figure equals the merge's
	##   energy and no edit follows; the message stands at each tick.
	## The share is put to the independent big-number model
	## (BigIntHelpers.floors_to), the T2 identity and the mirror law hold
	## at every hash point. Break: FixedMath.mul_div in
	## CellWorld.energy_share (the share wraps and the mirror law fails).
	var p := L.props()
	var dense := p.add_ppm("Dense", SubstanceDef.Phase.LIQUID, 1_999_999, 2_000_000, 600_000, 1_000_000, Color.WHITE, 1_000_000, 300_000)
	var w := _ring(3, 3, p)
	w.amount[SEALED * CellWorld.SLOTS] = 0
	w.compact(SEALED)
	w.add_portion(SEALED, H.SAND, ONE / 4, POWDER)
	w.set_ambient(SEALED, p)
	var sand_energy := w.energy[SEALED]
	var t := _tick_over(w, p)
	var each := w.ambient_energy_of(ONE, dense, p)
	_lay(t, SEALED, 33, dense, KIND_LIQUID, ONE, each)
	var rows := _sealed_rows(t, 3, dense)
	var twin := t.solver as LiquidTwinSolver
	var energies: Array[int] = []
	for i in range(twin.state.live):
		energies.append(twin.state.particle(i, W_ENERGY))
	var line := PackedStringArray(["tick build: 1 liquid portion(s) above the bound of 33554432 quanta, the largest 34603008 of Dense (kind 0) in cell 4"])
	var hash_1: int = rows[1][7] if rows.size() > 2 else 0
	var want := [
		[line, 34_603_008, 634_267_016, [LiquidEdits.SET_ENERGY, 633_666_952], [], 0, "", rows[0][7]],
		[line, 34_603_008, 634_267_016, [], [], 1, "", hash_1],
		[line, 34_603_008, 634_267_016, [], [], 0, "", hash_1],
		PackedStringArray(),
	]
	var want_energies: Array[int] = [19_202_056]
	for _k in range(32):
		want_energies.append(19_202_028)
	var figures: Array[int] = [dense, sand_energy, each, t.world.thermal_mass_fine(SEALED, p), t.world.liquid_energy_share(SEALED, p),
		t.world.powder_amount(SEALED), t.world.settled[SEALED]]
	var want_figures: Array[int] = [9, 600_059, 19_202_029, 141_868_003_200, 633_666_952, 262_144, 1]
	var modelled := BigIntHelpers.floors_to([634_267_016, 141_733_785_600], 141_868_003_200, 633_666_952)
	var ok: bool = rows == want and energies == want_energies and figures == want_figures and modelled
	var msg := "expected the three ticks' rows [the bound's messages, the cell's Dense, its energy, the edits sent as [kind, a], the requests, the substeps run before, the mirror law, the hash] = %s then no failed identity, the particles' energies 19202056 and thirty-two of 19202028, [Dense's id, the sand's energy, a particle's, the cell's fine mass, the liquid's share, the powder, settled] = %s and the share held by the big-number model; got %s, energies %s, %s, modelled %s" % [
		str(want), str(want_figures), str(rows), str(energies), str(figures), str(modelled)]
	return H.result("bound_dense_cell_shares_past_63_bits", ok, msg)
