class_name LiquidSettleSweep
extends RefCounted
## The generated pairs of the flat settle law's sweep (settling
## amendment 3 of 2026-12-26, 5.2's S26; Task F4's review, fix round 1):
## for a seed, one pair of cells drawn from two to four classes in a
## walled state, laid from the game's own substance table, with the
## stage 3 fields formed (a drawn class that gets no particle leaves a
## pair of fewer). The sweep (test_liquid_settle_phase.gd,
## phase_no_particle_holds_two_orders) runs each pair's plan and reads
## its order words before any apply; the scratch comparison of the
## review's part 2 builds the same pairs from the same seeds and runs
## them through the measured code as well, so this file leans on nothing
## but the tree's sources under src/ (no test helper).
##
## The generator is an integer one whose constants are here: x = (x *
## MUL + ADD) & MASK (the constants of LiqSettleOrders.order_of's
## shuffle), a draw of n being (x >> 12) % n (the low bits of such a
## generator repeat early). A seed's first word is (seed * 7919 +
## 104_729) & MASK. A pair is its draws in the order pair() makes them,
## so a change to pair() changes every pair: the sweep asserts counts
## above 0, not the pairs' figures.
##
## What a pair is drawn from:
##   - the state: 5 cells wide, 4 or 5 high, obstacle on the outer
##     ring. A vertical pair is a over b in one column (x 1 to 3), b on
##     the floor row: its upper row is 1 (odd, phase 3) in the state of
##     4 and 2 (even, phase 2) in the state of 5. A horizontal pair
##     lies on the floor row, a at x 1 (phase 1) or 2 (phase 0), b at
##     its right;
##   - the classes: one pair in sixteen holds gas alone (two or three
##     of Air, Steam, Flammable Gas); the others two, three or four of
##     the registry's five liquids (Water, Hot Water, Mercury, Oil,
##     Acid) and one powder as sediment (Sand, Salt or Iron Filings),
##     each a class of its own (density_q >> SETTLE_RHO_SHIFT differs
##     for all of them);
##   - the particles, by one of four shapes: both cells of eight
##     eighths (two shapes in four, one with one amount drawn afresh);
##     each cell of six to ten eighths; each cell of none to ten
##     particles of drawn amounts (an eighth, half an eighth, two
##     eighths, a sliver of 600 to 20_599 q, 16_384 to 316_383 q). A
##     particle's class is drawn evenly, or with cell a leaning to the
##     first half of the classes and b to the second, or the reverse;
##   - one liquid particle in ten names Salt as its first solute (a key
##     of its own in its class: a share finds no receiver of it);
##   - one pair in eight of those without gas alone holds one gas
##     particle more (it takes no part);
##   - one pair in four is given one to three moving particles, on
##     either axis, at 16_383, 16_384 or 40_000 either way (S5's speed
##     is 16_384: the loud pair and the way of S31);
##   - in a vertical pair every particle of cell a is given a stored
##     credit: 0, 60_480, 65_535 or a draw under 65_536 (S30's holders,
##     due and not).
## The pressure stays 0.

const MUL := 1_103_515_245
const ADD := 12_345
const MASK := 0x7fffffff
const WIDTH := 5
const EIGHTH := LiquidConstants.SPAWN_AMOUNT_Q
const LIQUIDS: Array[String] = ["Water", "Hot Water", "Mercury", "Oil", "Acid"]
const POWDERS: Array[String] = ["Sand", "Salt", "Iron Filings"]
const GASES: Array[String] = ["Air", "Steam", "Flammable Gas"]
const SOLUTE := "Salt"
const SPEEDS: Array[int] = [16_383, 16_384, 40_000, -16_383, -16_384, -40_000]
## The sub-cell places of a cell's particles, in the order laid (two
## across, four down; past the eighth they are taken again).
const SLOT_X: Array[int] = [FixedMath.POS_ONE / 4, 3 * FixedMath.POS_ONE / 4]
const SLOT_Y: Array[int] = [FixedMath.POS_ONE / 8, 3 * FixedMath.POS_ONE / 8, 5 * FixedMath.POS_ONE / 8, 7 * FixedMath.POS_ONE / 8]


static func table() -> Dictionary:
	## The game's substance table: {"props": the CellProps of the
	## registry's substances in its order, "ids": each substance's id by
	## its name}.
	var registry := load("res://src/substance/substance_registry.gd")
	var defs: Array = [null]
	var ids := {}
	for path: String in registry.SUBSTANCE_PATHS:
		var def := load(path) as SubstanceDef
		defs.append(def)
		ids[def.substance_name] = defs.size() - 1
	return {"props": CellProps.from_substances(defs), "ids": ids}


static func draw(rng: PackedInt64Array, n: int) -> int:
	## The generator's next draw of n (the header): 0 to n - 1.
	rng[0] = (rng[0] * MUL + ADD) & MASK
	return (rng[0] >> 12) % n


static func pair(pair_seed: int, held: Dictionary) -> Dictionary:
	## The pair of a seed over the table held (table()): {"s": its
	## state with the stage 3 fields formed, "a", "b": its two cells,
	## "horizontal", "phase": the phase the pair is a pair of}.
	var props: CellProps = held["props"]
	var ids: Dictionary = held["ids"]
	var rng := PackedInt64Array([(pair_seed * 7919 + 104_729) & MASK])
	for _burn in range(3):
		draw(rng, 2)
	var horizontal := draw(rng, 2) == 0
	var height := 4 + draw(rng, 2)
	var s := LiquidState.new(WIDTH, height, props.size())
	s.set_substance_table(props)
	for y in range(height):
		for x in range(WIDTH):
			if x == 0 or y == 0 or x == WIDTH - 1 or y == height - 1:
				s.obstacle[y * WIDTH + x] = 1
	var a := 0
	var b := 0
	var phase := 0
	if horizontal:
		var x := 1 + draw(rng, 2)
		a = (height - 2) * WIDTH + x
		b = a + 1
		phase = x & 1
	else:
		a = (height - 3) * WIDTH + 1 + draw(rng, 3)
		b = a + WIDTH
		phase = LiqSettle.VERTICAL_FROM + ((height - 3) & 1)
	# The classes: [substance id, kind].
	var classes: Array = []
	var gas_alone := draw(rng, 16) == 0
	if gas_alone:
		var skip := draw(rng, 4)
		for at in range(GASES.size()):
			if at != skip:
				classes.append([ids[GASES[at]], LiquidConstants.KIND_GAS])
	else:
		var pool: Array = []
		for liquid in LIQUIDS:
			pool.append([ids[liquid], LiquidConstants.KIND_LIQUID])
		pool.append([ids[POWDERS[draw(rng, POWDERS.size())]], LiquidConstants.KIND_SEDIMENT])
		var wanted := 2 + draw(rng, 3)
		for _pick in range(wanted):
			var at := draw(rng, pool.size())
			classes.append(pool[at])
			pool.remove_at(at)
	# The particles.
	var shape := draw(rng, 4)
	var lean := draw(rng, 3)
	var cells: Array[int] = [a, b]
	for side in range(2):
		var amounts: Array[int] = []
		if shape <= 1:
			for _k in range(8):
				amounts.append(EIGHTH)
			if shape == 1:
				amounts[draw(rng, 8)] = _amount(rng)
		elif shape == 2:
			for _k in range(6 + draw(rng, 5)):
				amounts.append(EIGHTH)
		else:
			for _k in range(draw(rng, 11)):
				amounts.append(_amount(rng))
		for slot in range(amounts.size()):
			var of := _class_drawn(rng, classes.size(), lean, side)
			var sub: int = classes[of][0]
			var kind: int = classes[of][1]
			var i := _lay(s, cells[side], slot, sub, kind, amounts[slot])
			if kind == LiquidConstants.KIND_LIQUID and draw(rng, 10) == 0:
				s.set_particle(i, LiquidConstants.W_SOLUTE_A, ids[SOLUTE])
	if not gas_alone and draw(rng, 8) == 0:
		var gas_cell := cells[draw(rng, 2)]
		var gas: int = ids[GASES[draw(rng, GASES.size())]]
		_lay(s, gas_cell, 7, gas, LiquidConstants.KIND_GAS, 20_000 + draw(rng, 111_073))
	if s.live > 0 and draw(rng, 4) == 0:
		for _k in range(1 + draw(rng, 3)):
			var i := draw(rng, s.live)
			var word := LiquidConstants.W_VEL_X if draw(rng, 2) == 0 else LiquidConstants.W_VEL_Y
			s.set_particle(i, word, SPEEDS[draw(rng, SPEEDS.size())])
	if not horizontal:
		for i in range(s.live):
			if s.cell_of_particle(i) != a:
				continue
			var kind_of := draw(rng, 4)
			var credit := 0
			if kind_of == 1:
				credit = 60_480
			elif kind_of == 2:
				credit = 65_535
			elif kind_of == 3:
				credit = draw(rng, 65_536)
			s.set_particle(i, LiquidConstants.W_SINK_CREDIT, credit)
	fields(s)
	return {"s": s, "a": a, "b": b, "horizontal": horizontal, "phase": phase}


static func fields(s: LiquidState) -> void:
	## This substep's fields as the settle stage reads them: stages 1 to
	## 3c of the substep in the driver's order.
	LiqClear.run(s)
	LiqCellLists.run(s)
	LiqP2g.run(s)
	LiqNormalise.run(s)
	LiqMass.run(s)
	LiqDensity.run(s)


static func _amount(rng: PackedInt64Array) -> int:
	## A drawn amount (the header's list).
	var of := draw(rng, 8)
	if of <= 3:
		return EIGHTH
	if of == 4:
		return EIGHTH / 2
	if of == 5:
		return 16_384 + draw(rng, 300_000)
	if of == 6:
		return 600 + draw(rng, 20_000)
	return 2 * EIGHTH


static func _class_drawn(rng: PackedInt64Array, count: int, lean: int, side: int) -> int:
	## A particle's class out of count: evenly (lean 0), or two draws in
	## three from the half of the classes its cell leans to (lean 1:
	## cell a to the first half; lean 2: to the second).
	if lean == 0 or draw(rng, 3) == 0:
		return draw(rng, count)
	var half := (count + 1) / 2
	var first := (lean == 1) == (side == 0)
	if first:
		return draw(rng, half)
	return half + draw(rng, count - half)


static func _lay(s: LiquidState, cell: int, slot: int, sub: int, kind: int, amount: int) -> int:
	## Appends one particle at rest in the cell's sub-cell place slot;
	## returns its index.
	var words := PackedInt32Array()
	words.resize(LiquidConstants.PARTICLE_WORDS)
	var place := slot % (SLOT_X.size() * SLOT_Y.size())
	words[LiquidConstants.W_POS_X] = (cell % s.width) * FixedMath.POS_ONE + SLOT_X[place % SLOT_X.size()]
	words[LiquidConstants.W_POS_Y] = (cell / s.width) * FixedMath.POS_ONE + SLOT_Y[place / SLOT_X.size()]
	words[LiquidConstants.W_SUBSTANCE] = sub
	words[LiquidConstants.W_KIND] = kind
	words[LiquidConstants.W_AMOUNT] = amount
	return s.append_particle(words)
