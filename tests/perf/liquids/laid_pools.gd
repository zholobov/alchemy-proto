class_name LaidPools
extends RefCounted
## The pools the headless probe of the tick's CPU side lays as readbacks
## (plan Task 22b; tests/perf/liquids/bridge_probe.gd): the sandbox's
## 96x72 iron vessel full of air under a CellTick with a stub solver
## (StubLiquidSolver) and a timed bridge, and the readbacks a scene hands
## that stub. Not a test. A readback is laid as a solver's merge reads:
## per cell its substances in id order, each a slot with its particle
## count, its amount and the energy that amount carries at ambient
## (CellWorld.ambient_energy_of, the energy the spigot gives a particle).
## Integer-only, like the readbacks it stands for.
##
## The pool is the cauldron half full: the open cells of rows TOP_ROW to
## the well's (38 to 70: 2377 cells, the pool tests/perf/liquids/
## gpu_probe.gd lays at rest). At rest every cell of it is full, eight
## particles of an eighth of a cell (resting). Moving, it is two
## readbacks of the same matter handed in turn (moving), laid to the
## counts the windowed probe read off the half-full cauldron itself.

const C := preload("res://tests/integration/liquids/liquid_scenarios_96.gd")
const H := preload("res://tests/unit/cell_test_helpers.gd")

const ONE := FixedMath.FRAC_ONE
const SLOTS := LiquidConstants.MERGE_SLOTS
const KIND_LIQUID := LiquidConstants.KIND_LIQUID
## The pool's top row.
const TOP_ROW := 38
## The layered pool: mercury from this row down, and both liquids in the
## row above it.
const MERCURY_TOP_ROW := 55


static func new_tick() -> CellTick:
	## The world of every scene under a CellTick: the vessel full of air,
	## a timed bridge, a stub solver with nothing laid yet.
	var w := CellWorld.new(C.WIDTH, C.HEIGHT)
	var p: CellProps = H.make_props()
	var v := Vessel.build(w, H.IRON)
	H.fill_air(w, p)
	var t := CellTick.new(w, p, v)
	t.bridge = TimedLiquidBridge.new(w, p)
	t.solver = StubLiquidSolver.new()
	return t


static func blank(t: CellTick) -> BridgeReadback:
	## A readback of the world's size that names nothing: every slot
	## empty, the velocities 0, no flow.
	var r := BridgeReadback.new()
	r.width = t.world.width
	r.height = t.world.height
	var n := t.world.cell_count * SLOTS
	r.slot_substance.resize(n)
	r.slot_kind.resize(n)
	r.slot_count.resize(n)
	r.slot_amount.resize(n)
	r.slot_energy.resize(n)
	r.slot_solute_a.resize(n)
	r.slot_solute_amt_a.resize(n)
	r.slot_solute_b.resize(n)
	r.slot_solute_amt_b.resize(n)
	r.vel_x.resize(t.world.cell_count)
	r.vel_y.resize(t.world.cell_count)
	return r


static func put(t: CellTick, r: BridgeReadback, cell: int, sub: int, particles: int, amount: int, energy_offset: int = 0) -> void:
	## Adds one merge slot to the cell, the next free one (the caller puts
	## a cell's substances in id order, the merge's): `particles` particles
	## of the liquid `sub` holding `amount` together, at the energy the
	## amount carries at ambient plus energy_offset; the readback's live
	## count grows by the particles.
	var at := cell * SLOTS
	while r.slot_substance[at] != 0:
		at += 1
	assert(at < (cell + 1) * SLOTS, "LaidPools.put: a cell was laid more than MERGE_SLOTS substances")
	r.slot_substance[at] = sub
	r.slot_kind[at] = KIND_LIQUID
	r.slot_count[at] = particles
	r.slot_amount[at] = amount
	r.slot_energy[at] = t.world.ambient_energy_of(amount, sub, t.props) + energy_offset
	r.live += particles


static func cells(t: CellTick) -> PackedInt32Array:
	## The pool's cells, ascending: the open cells of rows TOP_ROW to the
	## well's.
	var found := PackedInt32Array()
	for y in range(TOP_ROW, C.WELL_ROW + 1):
		for x in C.open_xs(t, y):
			found.append(C.cell(x, y))
	return found


static func take_air(t: CellTick, cell: int) -> void:
	## Empties a cell that is laid full of liquid of its air, as
	## LiquidScenarios96.lay does: no portion, energy 0, until the first
	## build enters the liquid.
	for s in range(t.world.count[cell]):
		t.world.amount[cell * CellWorld.SLOTS + s] = 0
	t.world.compact(cell)
	t.world.set_ambient(cell, t.props)


static func substance_of_row(y: int, layered: bool) -> int:
	## The liquid a cell of the row holds: water, or in the layered pool
	## mercury from MERCURY_TOP_ROW down.
	return H.MERCURY if layered and y >= MERCURY_TOP_ROW else H.WATER


static func resting(t: CellTick, layered: bool) -> BridgeReadback:
	## The pool at rest as one readback: every cell full, eight particles
	## of an eighth of a cell, at ambient; in the layered pool the row
	## above the mercury holds half a cell of each (water's slot first:
	## the merge's order is by substance id). The cells' air is taken out.
	var r := blank(t)
	for cell in cells(t):
		var y := cell / t.world.width
		take_air(t, cell)
		if layered and y == MERCURY_TOP_ROW - 1:
			put(t, r, cell, H.WATER, 4, ONE / 2)
			put(t, r, cell, H.MERCURY, 4, ONE / 2)
		else:
			put(t, r, cell, substance_of_row(y, layered), 8, ONE)
	return r


## The moving pool's particle: a twelfth of a cell less a third of a
## quantum, 87_381, the particle of the windowed probe's fill (a cell a
## tick in twelve substeps), so that twelve of them are four quanta under
## a cell, as there.
const TWELFTH := ONE / 12
## What a warmed cell's energy stands off the ambient figure by, up in
## the first readback and down in the second.
const WARMED_OFFSET := 40
## The pairs of the moving pool by their place in the pool, pair j % 10:
## 0 a pair that is still, 1 one that is warmed alone, 2 to 5 one that
## moves and stays open, 6 and 7 one that moves and is open and closed
## in turn, 8 and 9 one that moves and stays closed.
const STILL_PAIRS := 1
const WARMED_PAIRS := 1
const OPEN_PAIRS := 4
const TURNING_PAIRS := 2


static func moving(t: CellTick, layered: bool) -> Dictionary:
	## The pool moving, as two readbacks of the same matter that the stub
	## hands in turn: {"first", "second", "said": what was laid, with its
	## counts}. Laid to the counts the windowed probe read off the
	## cauldron half full by the spigot, sixty ticks behind the spigot's
	## end (tests/perf/liquids/gpu_probe.gd, the lines "a tick's merge
	## against the tick before's" of its fill; tests/perf/liquids/
	## REPORT.md, the Task 22b part): of about 2398 cells the merge names,
	## about 1909 hold another amount than at the tick before (four of
	## five), about 188 the same amount at another energy, about 443 hold
	## under seven eighths of a cell and about 1086 hold gas beside their
	## liquid; that pool is twelve particles of 87_381 to a cell, four
	## quanta under a cell, so a "full" cell of it is open to gas. The
	## pool's cells are taken in pairs in their ascending order (cells 2j
	## and 2j + 1 of the list; an odd last cell is a still one), and a
	## pair is one of four by j % 10, the particles in twelfths (TWELFTH):
	##   0        still: twelve and twelve in both readbacks: a cell four
	##            quanta under full, open, whose air is left in it.
	##   1        warmed alone: thirteen and thirteen, the energy
	##            WARMED_OFFSET above the ambient figure in the first
	##            readback and as much below it in the second; closed
	##            by its liquid, its air taken out.
	##   2 to 5   moving and open: ten and eleven in the first readback,
	##            eleven and ten in the second. Both cells keep room in
	##            both, so their air stays with them (it is left in the
	##            world's cells), and the cell at ten is under seven
	##            eighths of a cell.
	##   6 and 7  moving, open and closed in turn: twelve and thirteen,
	##            then thirteen and twelve. The cell at thirteen is
	##            closed by its liquid and the one at twelve is open by
	##            four quanta, so each changes its kind at every tick;
	##            their air is taken out.
	##   8 and 9  moving and closed: thirteen and fourteen, then fourteen
	##            and thirteen. Both are closed by their liquid in both
	##            readbacks; their air is taken out.
	## So four cells of five move at every tick, one of ten is warmed
	## alone, one of five is under seven eighths, half keep room for gas
	## at every tick and one of five is open at every other tick: the
	## fill's pool by its counts, in a form two readbacks hold (the probe
	## prints how many of the cells hold gas beside their liquid at the
	## end, against the fill's 1086). The second readback is the first
	## with every pair's two amounts exchanged, so the two hold the same
	## matter, quantum for quantum. In the layered pool the cells from
	## MERCURY_TOP_ROW down are mercury, by the same pattern, and the row
	## above them holds six twelfths of mercury under the pattern's water
	## less six twelfths (two merge slots a cell).
	var first := blank(t)
	var second := blank(t)
	var pool := cells(t)
	var moved := 0
	var warmed := 0
	var partial := 0
	var open := 0
	for i in range(pool.size()):
		var cell := pool[i]
		var y := cell / t.world.width
		var kind := (i / 2) % 10
		var twelfths_a := 12
		var twelfths_b := 12
		var offset := 0
		var keeps_air := false
		if i == pool.size() - 1 and i % 2 == 0:
			kind = 0
		if kind < STILL_PAIRS:
			keeps_air = true
			open += 1
		elif kind < STILL_PAIRS + WARMED_PAIRS:
			twelfths_a = 13
			twelfths_b = 13
			offset = WARMED_OFFSET
			warmed += 1
		elif kind < STILL_PAIRS + WARMED_PAIRS + OPEN_PAIRS:
			twelfths_a = 10 + i % 2
			twelfths_b = 11 - i % 2
			keeps_air = true
			moved += 1
			open += 1
			partial += 1 if i % 2 == 0 else 0
		elif kind < STILL_PAIRS + WARMED_PAIRS + OPEN_PAIRS + TURNING_PAIRS:
			twelfths_a = 12 + i % 2
			twelfths_b = 13 - i % 2
			moved += 1
		else:
			twelfths_a = 13 + i % 2
			twelfths_b = 14 - i % 2
			moved += 1
		if not keeps_air:
			take_air(t, cell)
		if layered and y == MERCURY_TOP_ROW - 1:
			put(t, first, cell, H.WATER, twelfths_a - 6, (twelfths_a - 6) * TWELFTH, offset)
			put(t, first, cell, H.MERCURY, 6, 6 * TWELFTH)
			put(t, second, cell, H.WATER, twelfths_b - 6, (twelfths_b - 6) * TWELFTH, -offset)
			put(t, second, cell, H.MERCURY, 6, 6 * TWELFTH)
		else:
			var sub := substance_of_row(y, layered)
			put(t, first, cell, sub, twelfths_a, twelfths_a * TWELFTH, offset)
			put(t, second, cell, sub, twelfths_b, twelfths_b * TWELFTH, -offset)
	var said := "%d cells in rows %d to %d as two readbacks handed in turn, particles of %d quanta; of the cells %d hold another amount in each readback than in the other (pairs of ten and eleven, of twelve and thirteen and of thirteen and fourteen, twelfths exchanged), %d the same amount at another energy, %d stand under seven eighths of a cell at any one tick and %d keep room and their air at every tick" % [
		pool.size(), TOP_ROW, C.WELL_ROW, TWELFTH, moved, warmed, partial, open]
	return {"first": first, "second": second, "said": said}
