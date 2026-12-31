class_name PowderSpeedWalks
extends RefCounted
## A test helper, not a suite (no test_ prefix): the bench of
## powder_speed_walk_is_the_speed_factor (tests/unit/test_powder_pass.gd),
## the test that holds form F12 (pass-speed design 2026-12-28, section
## 16.6), PowderPass._speed_walk, to the law it repeats,
## PowderPass._speed_factor, value for value. Nothing is run on the bench:
## it is a world laid by hand, each of its cells one state of a target
## cell, and the test asks both functions for the factor of every powder
## substance of the table toward every one of them.
##
## The table (props): CellTestHelpers.make_props and one more liquid, Syrup,
## authored at sand's density (2_500_000 ppm), so that a carrier as dense as
## a powder exists. density_q, FRAC: air 1258, sand 2_621_440, ash 524_288,
## water 1_048_576, steam 629, iron 8_252_293, gravel 2_306_867, mercury
## 14_155_776, syrup 2_621_440 (floor of ppm * 2^20 / 10^6). Its powders,
## in id order: sand, ash, gravel.
##
## The world (bench): 8 by 5 cells, all open but the two walls below, no
## energy laid (the factor reads none). Row 0 holds the sources: the n-th
## powder of the table, in id order, stands in (n, 0) as slot 1, ONE / 2 of
## it powder-owned, behind air ONE / 2 as gas in slot 0 (so the slot a
## source is weighed by is not the cell's first). The cases' cells follow
## from cell 8 on, in the order below; a case's rows are laid in the order
## written, so the first is slot 0.
##
## Units below: ONE = 2^20 = 1_048_576; BODY_SOLID_Q = ONE / 2 = 524_288;
## LIQ_MIN_Q = ONE / 8 = 131_072; a slot's mass is (amount * density_q) >>
## 20, floor, and d is their sum over the room-taking slots; S, A and G are
## the densities of sand, ash and gravel. A case's want is the law's factor
## for [sand, ash, gravel], derived here from _speed_factor's rules in
## their order: off the grid or a wall, 0; body coverage at or above
## BODY_SOLID_Q, 0; a carrier (the liquid-owned, undissolved portions of
## liquid-phase substances) at or above LIQ_MIN_Q and lighter than the
## powder, ONE; room above 0, ONE; else 0 when d >= rho or no powder
## lighter than rho stands there, else floor((rho - d) * ONE / rho).
##
## The cases, each with the branch it reaches:
## off_grid, cell -1: the head's first test. [0, 0, 0].
## first_cell, cell 0, the first source's cell (air ONE / 2 as gas, sand
##   ONE / 2 as powder): room ONE / 2, [ONE, ONE, ONE]. The one target at
##   index 0: the head's test is "below 0", not "at or below".
## wall, a wall holding nothing: the head's wall test, [0, 0, 0]; taken for
##   an open cell it would have room ONE.
## wall_holding_ash, a wall holding ash ONE as powder: [0, 0, 0]; taken for
##   an open cell it would be a full cell of lighter powder to sand and
##   gravel.
## body_at_solid, iron ONE / 2 as body 0's coverage: at BODY_SOLID_Q, [0,
##   0, 0], though the room is ONE / 2: the body's test stands before the
##   room's.
## body_under_solid, iron ONE / 2 - 1 as body 0's: one quantum under, room
##   ONE / 2 + 1: [ONE, ONE, ONE].
## two_bodies, iron ONE / 4 as body 0's and iron ONE / 4 as body 1's
##   (owner OWNER_BODY_BASE + 1): the coverage is the sum over every
##   body's slots, ONE / 2: [0, 0, 0].
## body_dissolved, iron ONE / 4 as body 0's and iron ONE / 4 as body 0's
##   with the solvent word 0: body_coverage reads no solvent word, so the
##   coverage is ONE / 2: [0, 0, 0]; without the dissolved slot it would
##   be ONE / 4 and the room 3 * ONE / 4.
## body_over_water, iron ONE / 2 as body 0's and water ONE / 2 as liquid:
##   blocked by the body, [0, 0, 0], though sand and gravel would sink
##   into the water: the body's test stands before the liquid rule.
## water_at_min, water ONE / 8 as liquid and sand 7 * ONE / 8 as sediment
##   (liquid-owned): the carrier is LIQ_MIN_Q itself, its density water's.
##   Sand and gravel are denser and sink: ONE. Ash is lighter than water;
##   room ONE - ONE is 0; d = 131_072 + (917_504 * 2_621_440 >> 20 =
##   2_293_760) = 2_424_832 >= A: 0. [ONE, 0, ONE].
## water_under_min, water ONE / 8 - 1 and sediment sand 7 * ONE / 8 + 1:
##   the carrier one quantum under LIQ_MIN_Q, so nothing sinks; room 0; d
##   = 131_071 + floor(917_505 * 2.5 = 2_293_762.5) = 2_424_833, under S
##   with no powder there, above G and A: [0, 0, 0].
## syrup_at_min, syrup ONE / 8 and sediment sand 7 * ONE / 8: the carrier
##   as dense as sand, which does not sink (strictly denser sinks), and
##   denser than gravel and ash; room 0; d = 327_680 + 2_293_760 =
##   2_621_440 = S: [0, 0, 0].
## syrup_under_min, syrup ONE / 8 - 1 and sediment sand 7 * ONE / 8 + 1:
##   d = floor(131_071 * 2.5 = 327_677.5) + 2_293_762 = 2_621_439, one
##   under S, and no powder there: [0, 0, 0].
## mercury_at_min, mercury ONE / 8 and sediment sand 7 * ONE / 8: the
##   carrier denser than every powder; room 0; d = 131_072 * 13.5 =
##   1_769_472, + 2_293_760 = 4_063_232: [0, 0, 0].
## mercury_under_min, mercury ONE / 8 - 1 and sediment sand 7 * ONE / 8 +
##   1: d = floor(131_071 * 13.5 = 1_769_458.5) + 2_293_762 = 4_063_220:
##   [0, 0, 0].
## water_then_mercury, water ONE / 2 then mercury ONE / 2, both liquid:
##   the carrier's density is the mean of both, (524_288 * 1_048_576 +
##   524_288 * 14_155_776) / 1_048_576 = 7_602_176, above S though the
##   first liquid alone is under it: nothing sinks; room 0; d = 524_288 +
##   7_077_888 = 7_602_176: [0, 0, 0].
## mercury_then_water, mercury ONE / 16 then water 15 * ONE / 16: the mean
##   (65_536 * 14_155_776 + 983_040 * 1_048_576) / 1_048_576 = 884_736 +
##   983_040 = 1_867_776, under S and G though the first liquid alone is
##   above them: sand and gravel sink. Ash does not; room 0; d =
##   1_867_776 >= A. [ONE, 0, ONE].
## sediment_alone, ash ONE liquid-owned: a liquid-owned portion whose
##   substance is no liquid is no carrier and no powder; room 0; d = A.
##   Sand and gravel are denser than d and find no powder: [0, 0, 0].
## bubble_alone, steam ONE liquid-owned (a bubble): room-taking by its
##   owner, no carrier by its phase; room 0; d = 629, and no powder: [0,
##   0, 0].
## water_in_a_body, water ONE / 4 as body 0's coverage and sediment sand 3
##   * ONE / 4: the body is under BODY_SOLID_Q; a liquid-phase portion
##   that is not liquid-owned is no carrier; room 0; d = 262_144 +
##   1_966_080 = 2_228_224, under S and G, and no powder: [0, 0, 0].
## dissolved_water, sediment sand ONE and water ONE / 2 liquid-owned with
##   the solvent word 0: a dissolved portion is no carrier and takes no
##   room; room 0; d = S: [0, 0, 0].
## dissolved_sand, air ONE / 2 as gas and sand ONE as powder with the
##   solvent word 0: neither takes room: room ONE, [ONE, ONE, ONE].
## gas_alone, air ONE as gas: gas takes no room: [ONE, ONE, ONE].
## empty, no slot: [ONE, ONE, ONE].
## full_sand, sand ONE as powder: room exactly 0; d = S, as dense as sand
##   and denser than gravel and ash: [0, 0, 0].
## one_quantum_of_room, sand ONE - 1 as powder: room 1: [ONE, ONE, ONE].
## over_full, ash ONE + 2 as powder: taken above ONE, room 0 (never
##   below); d = 1_048_578 * 524_288 >> 20 = 524_289; ash is lighter than
##   sand and gravel. Sand: floor(2_097_151 * 2^20 / 2_621_440 =
##   838_860.4) = 838_860. Gravel: floor(1_782_578 * 2^20 / 2_306_867 =
##   810_262.7) = 810_262. Ash: d >= A, 0. [838_860, 0, 810_262].
## full_ash, ash ONE as powder: room 0; d = A. Sand: floor(2_097_152 *
##   2^20 / 2_621_440 = 838_860.8) = 838_860. Gravel: floor(1_782_579 *
##   2^20 / 2_306_867 = 810_263.2) = 810_263. Ash: d >= A, 0. [838_860, 0,
##   810_263].
## sand_and_sediment, sand ONE / 2 as powder and ash ONE / 2 as sediment:
##   room 0; d = 1_310_720 + 262_144 = 1_572_864, under S and G; the one
##   powder there is as dense as sand and denser than gravel, so neither
##   has a lighter one to sink through: [0, 0, 0].
## lighter_of_no_amount, the same and ash of amount 0 as powder: a slot of
##   no amount is no powder: [0, 0, 0].
## lighter_dissolved, the same and ash ONE / 4 as powder with the solvent
##   word 1: a dissolved portion is no powder (and takes no room): [0, 0,
##   0].
## floors_differ, ash ONE / 2 - 1 as powder and ash ONE / 2 + 1 as
##   sediment: room 0; the masses are floored a slot, floor(524_287 / 2) +
##   floor(524_289 / 2) = 262_143 + 262_144 = 524_287, where the sum
##   floored once would be 524_288. Sand: floor(2_097_153 * 2^20 /
##   2_621_440 = 838_861.2) = 838_861 (838_860 by the other d). Gravel:
##   floor(1_782_580 * 2^20 / 2_306_867 = 810_263.7) = 810_263. Ash: d is
##   one under A and the powder there is ash itself, no lighter: 0.
##   [838_861, 0, 810_263].
##
## States outside the design (section 15 of the same design): the form is
## promised equal to its law on every state the types admit, so the bench
## lays states no tick makes as well, each for a branch only such a state
## reaches. Which they are, and why no tick makes them:
## - every body-owned slot (body_at_solid, body_under_solid, two_bodies,
##   body_dissolved, body_over_water, water_in_a_body): no statement under
##   src writes an owner at or above OWNER_BODY_BASE yet; the pass's body
##   threshold waits for the bodies, and powder_body_threshold lays its
##   coverage by hand as these do;
## - a solvent word other than -1 (body_dissolved, dissolved_water,
##   dissolved_sand, lighter_dissolved): no statement under src gives a
##   slot a word but -1 (BridgeBuildWalks' header, "States outside the
##   design");
## - a wall that holds a portion (wall_holding_ash): BridgeBlobWalks'
##   header, C_WALL;
## - a slot of amount 0 (lighter_of_no_amount): every statement under
##   src/cells that lowers an amount to 0 compacts the cell before its
##   pass returns, and the powder pass before it weighs another slot
##   (BridgeBuildWalks' header, [zero]).
## The other cases are laid by hand too, for the thresholds they stand on,
## and nothing is claimed of them: a tick may reach them (a readback may
## leave sediment, a bubble or a carrier of any amount in a cell, and what
## the solver hands back may fill a cell past ONE).

const H := preload("res://tests/unit/cell_test_helpers.gd")
const ONE := FixedMath.FRAC_ONE
const POWDER := CellWorld.OWNER_POWDER
const GAS := CellWorld.OWNER_GAS
const LIQUID := CellWorld.OWNER_LIQUID
const BODY := CellWorld.OWNER_BODY_BASE
const OPEN := CellWorld.MASK_OPEN
const WALL := CellWorld.MASK_WALL
## The bench's width and height: row 0 for the sources, rows 1 to 4 for the
## cases' cells.
const WIDTH := 8
const HEIGHT := 5
## Syrup's id in props(): the row behind mercury's, the fixture's last.
const SYRUP := H.MERCURY + 1


static func props() -> CellProps:
	## The bench's table: CellTestHelpers.make_props and Syrup (id SYRUP), a
	## liquid at sand's density, 2_500_000 ppm (density_q 2_621_440), the
	## other columns water's.
	var p := H.make_props()
	p.add_ppm("Syrup", SubstanceDef.Phase.LIQUID, 2_500_000, 1_000_000, 600_000, 1_000_000, Color(0.7, 0.5, 0.2),
		1_000_000, 300_000)
	return p


static func _table() -> Array:
	## The cases in their order, each [name, mask, rows, want, branch]: rows
	## are [substance, amount, owner, solvent word] in slot order, want is
	## the law's factor for [sand, ash, gravel] as the header derives it.
	## off_grid and first_cell lay nothing (rows empty): the first has no
	## cell and the second is the first source's.
	var syrup := SYRUP
	var eighth := ONE / 8
	var rest := 7 * ONE / 8
	return [
		["off_grid", OPEN, [], [0, 0, 0], "the head: off the grid"],
		["first_cell", OPEN, [], [ONE, ONE, ONE], "the head: cell 0 is on the grid; room"],
		["wall", WALL, [], [0, 0, 0], "the head: a wall"],
		["wall_holding_ash", WALL, [[H.ASH, ONE, POWDER, -1]], [0, 0, 0], "the head: a wall that holds a portion"],
		["body_at_solid", OPEN, [[H.IRON, ONE / 2, BODY, -1]], [0, 0, 0], "body coverage at BODY_SOLID_Q, with room"],
		["body_under_solid", OPEN, [[H.IRON, ONE / 2 - 1, BODY, -1]], [ONE, ONE, ONE],
			"body coverage one quantum under BODY_SOLID_Q"],
		["two_bodies", OPEN, [[H.IRON, ONE / 4, BODY, -1], [H.IRON, ONE / 4, BODY + 1, -1]], [0, 0, 0],
			"body coverage summed over two bodies' slots"],
		["body_dissolved", OPEN, [[H.IRON, ONE / 4, BODY, -1], [H.IRON, ONE / 4, BODY, 0]], [0, 0, 0],
			"a body-owned slot with a solvent word counts in the coverage"],
		["body_over_water", OPEN, [[H.IRON, ONE / 2, BODY, -1], [H.WATER, ONE / 2, LIQUID, -1]], [0, 0, 0],
			"the body's test before the liquid rule"],
		["water_at_min", OPEN, [[H.WATER, eighth, LIQUID, -1], [H.SAND, rest, LIQUID, -1]], [ONE, 0, ONE],
			"a carrier at LIQ_MIN_Q, lighter than sand and gravel, denser than ash"],
		["water_under_min", OPEN, [[H.WATER, eighth - 1, LIQUID, -1], [H.SAND, rest + 1, LIQUID, -1]], [0, 0, 0],
			"a carrier one quantum under LIQ_MIN_Q, lighter than sand and gravel"],
		["syrup_at_min", OPEN, [[syrup, eighth, LIQUID, -1], [H.SAND, rest, LIQUID, -1]], [0, 0, 0],
			"a carrier at LIQ_MIN_Q, as dense as sand"],
		["syrup_under_min", OPEN, [[syrup, eighth - 1, LIQUID, -1], [H.SAND, rest + 1, LIQUID, -1]], [0, 0, 0],
			"a carrier one quantum under LIQ_MIN_Q, as dense as sand"],
		["mercury_at_min", OPEN, [[H.MERCURY, eighth, LIQUID, -1], [H.SAND, rest, LIQUID, -1]], [0, 0, 0],
			"a carrier at LIQ_MIN_Q, denser than every powder"],
		["mercury_under_min", OPEN, [[H.MERCURY, eighth - 1, LIQUID, -1], [H.SAND, rest + 1, LIQUID, -1]], [0, 0, 0],
			"a carrier one quantum under LIQ_MIN_Q, denser than every powder"],
		["water_then_mercury", OPEN, [[H.WATER, ONE / 2, LIQUID, -1], [H.MERCURY, ONE / 2, LIQUID, -1]], [0, 0, 0],
			"two liquids, the mean denser than sand, the first lighter"],
		["mercury_then_water", OPEN, [[H.MERCURY, ONE / 16, LIQUID, -1], [H.WATER, 15 * ONE / 16, LIQUID, -1]],
			[ONE, 0, ONE], "two liquids, the mean lighter than sand, the first denser"],
		["sediment_alone", OPEN, [[H.ASH, ONE, LIQUID, -1]], [0, 0, 0],
			"a liquid-owned portion whose substance is no liquid: no carrier, no powder"],
		["bubble_alone", OPEN, [[H.STEAM, ONE, LIQUID, -1]], [0, 0, 0],
			"a liquid-owned gas-phase portion: room-taking, no carrier"],
		["water_in_a_body", OPEN, [[H.WATER, ONE / 4, BODY, -1], [H.SAND, 3 * ONE / 4, LIQUID, -1]], [0, 0, 0],
			"a liquid-phase portion that is not liquid-owned: no carrier"],
		["dissolved_water", OPEN, [[H.SAND, ONE, LIQUID, -1], [H.WATER, ONE / 2, LIQUID, 0]], [0, 0, 0],
			"a dissolved liquid: no carrier"],
		["dissolved_sand", OPEN, [[H.AIR, ONE / 2, GAS, -1], [H.SAND, ONE, POWDER, 0]], [ONE, ONE, ONE],
			"a dissolved slot takes no room"],
		["gas_alone", OPEN, [[H.AIR, ONE, GAS, -1]], [ONE, ONE, ONE], "gas takes no room"],
		["empty", OPEN, [], [ONE, ONE, ONE], "a cell with no slot: room ONE"],
		["full_sand", OPEN, [[H.SAND, ONE, POWDER, -1]], [0, 0, 0],
			"room of exactly 0; a powder as dense as sand, denser than gravel and ash"],
		["one_quantum_of_room", OPEN, [[H.SAND, ONE - 1, POWDER, -1]], [ONE, ONE, ONE], "room of one quantum"],
		["over_full", OPEN, [[H.ASH, ONE + 2, POWDER, -1]], [838_860, 0, 810_262],
			"a cell taken above ONE; a lighter powder"],
		["full_ash", OPEN, [[H.ASH, ONE, POWDER, -1]], [838_860, 0, 810_263], "a lighter powder in a full cell"],
		["sand_and_sediment", OPEN, [[H.SAND, ONE / 2, POWDER, -1], [H.ASH, ONE / 2, LIQUID, -1]], [0, 0, 0],
			"a full cell under the portion's density whose one powder is as dense (sand) or denser (gravel)"],
		["lighter_of_no_amount", OPEN,
			[[H.SAND, ONE / 2, POWDER, -1], [H.ASH, ONE / 2, LIQUID, -1], [H.ASH, 0, POWDER, -1]], [0, 0, 0],
			"a lighter powder of amount 0"],
		["lighter_dissolved", OPEN,
			[[H.SAND, ONE / 2, POWDER, -1], [H.ASH, ONE / 2, LIQUID, -1], [H.ASH, ONE / 4, POWDER, 1]], [0, 0, 0],
			"a lighter powder that is dissolved"],
		["floors_differ", OPEN, [[H.ASH, ONE / 2 - 1, POWDER, -1], [H.ASH, ONE / 2 + 1, LIQUID, -1]],
			[838_861, 0, 810_263], "two slots whose masses floored a slot differ from their sum floored"],
	]


static func bench(p: CellProps) -> CellWorld:
	## The hand-laid world of the header, for the table props() gives (p):
	## the sources in row 0 (the n-th powder of p in id order in (n, 0): air
	## ONE / 2 as gas, then ONE / 2 of the powder), then each case of _table
	## that has a cell of its own, in order from the head of row 1 on: its
	## mask, then its rows by CellWorld.add_portion in the order written.
	var w := CellWorld.new(WIDTH, HEIGHT)
	var n := 0
	for sub in range(p.size()):
		if p.phase[sub] != SubstanceDef.Phase.POWDER:
			continue
		w.add_portion(w.idx(n, 0), H.AIR, ONE / 2, GAS)
		w.add_portion(w.idx(n, 0), sub, ONE / 2, POWDER)
		n += 1
	var cell := w.width
	for entry: Array in _table():
		if entry[0] == "off_grid" or entry[0] == "first_cell":
			continue
		w.mask[cell] = entry[1]
		if entry[1] == WALL:
			w.wall_substance[cell] = H.IRON
		for row: Array in entry[2]:
			w.add_portion(cell, row[0], row[1], row[2], row[3])
		cell += 1
	return w


static func cases(w: CellWorld) -> Array:
	## The cases of the bench w, in the header's order, each a Dictionary:
	## "name"; "cell", its target in w (-1 for off_grid, 0 for first_cell,
	## then the cells from the head of row 1 on, in order, as bench laid
	## them); "branch", the branch of the law it reaches; "want", the law's
	## factor there for [sand, ash, gravel] (PackedInt32Array).
	var out := []
	var cell := w.width
	for entry: Array in _table():
		var at := cell
		if entry[0] == "off_grid":
			at = -1
		elif entry[0] == "first_cell":
			at = 0
		else:
			cell += 1
		out.append({"name": entry[0], "cell": at, "branch": entry[4], "want": PackedInt32Array(entry[3])})
	return out
