class_name LiquidScenarios96
extends RefCounted
## The acceptance scenarios' scenes at the game's size, 96x72, and the
## readers of a scenario's facts (liquids design 2026-11-02, sections 3,
## 7.4, 8 and 9: T2, T4 and the user-approved scenario set; plan Task 22a,
## ruling R128). Not a test: no test_ prefix. A scene is the tick fixture
## of the bridge at the sandbox's size, LiquidTestHelpers.cauldron(96, 72)
## (Vessel.build(CellWorld.new(96, 72), IRON) full of air at ambient, run
## seed 42, a LiquidTwinSolver attached), with its events queued and, where
## a pool is laid by hand, its particles in the twin's state: the form
## TestLiquidScenarios gives its 16x12 scenes. The windowed test puts a GPU
## solver where that twin stands (TestLiquidParityBoundary.on_device) and
## never runs the twin at this size; the readers take the state from
## whichever solver the tick drives (state_of), so one scenario is one
## function for the device and for a twin.
##
## The 96x72 vessel (Vessel.build): row 0 and the cells (0, 1 to 11) and
## (95, 1 to 11) are sky; the rim row is y = 12 (72 / 6) and the vessel is
## open from x = 2 to 93 in rows 12 to 39 and inside the oval below them,
## narrowing to x = 32 to 64 in row 68 (33 cells, LEDGE_ROW), x = 37 to 59
## in row 69 (23 cells, FLOOR_ROW) and x = 48 alone in row 70, the well,
## (48, 70), over the floor wall of row 71. The 16x12 cauldron's rim row,
## floor row and well, rows 2, 9 and 10, are these rows 12, 69 and 70.
##
## What every scenario reads at every hash point (begin, advance): the T2
## identity of the bridge chained from the scene's start
## (LiquidTestHelpers.tick_booked), the substeps the tick before ran and
## skipped, the dispatches and the reads its own calls cost a device, the
## state's particles (moving, largest_speed, of_kind, in_walls), the
## mirror law of design 7.4 (LiquidTestHelpers.mirror_off_state), what
## left by the sky, the tick's requests, and the figures of plan Task 22a
## (note_figures): the largest fill of a cell and the largest portion as
## the tick's readback reports them, the largest count of live particles
## in a cell before the boundary's merge (the readback's) and after it
## (the state's at the hash point), the largest live count, the spawn
## entries that waited, the overflow entries and the readbacks that took
## the slow road. Every figure is an integer.

const L := preload("res://tests/unit/liquid_test_helpers.gd")
const H := preload("res://tests/unit/cell_test_helpers.gd")

const ONE := FixedMath.FRAC_ONE
const POS_ONE := FixedMath.POS_ONE
const SUBSTEPS := LiquidConstants.SUBSTEPS_PER_TICK
const KIND_LIQUID := LiquidConstants.KIND_LIQUID
const W_AMOUNT := LiquidConstants.W_AMOUNT
const W_KIND := LiquidConstants.W_KIND
const W_SUBSTANCE := LiquidConstants.W_SUBSTANCE
const W_VEL_X := LiquidConstants.W_VEL_X
const W_VEL_Y := LiquidConstants.W_VEL_Y

## The sandbox's grid (CellWorld.W and H) and the vessel's rows the scenes
## name: the rim row (Vessel.RIM_DIVISOR: 72 / 6), the row above the floor
## row, the floor row and the well's row, with the well's column.
const WIDTH := 96
const HEIGHT := 72
const RIM_ROW := 12
const LEDGE_ROW := 68
const FLOOR_ROW := 69
const WELL_ROW := 70
const WELL_X := 48
## The laid scenes' paint ticks: the mercury's and the water's (the 16x12
## scenes' ticks, TestLiquidScenarios.LAID_TICK).
const LAID_TICK := 10
## The figures of a scenario by name, in the order the report's table has
## them (figures).
const FIGURES: PackedStringArray = ["fill", "portion", "count_before", "count_after", "live", "waited", "overflow", "slow_roads"]


static func cauldron() -> CellTick:
	## The sandbox's vessel full of air with a twin attached and nothing
	## queued (LiquidTestHelpers.cauldron at 96x72).
	return L.cauldron(WIDTH, HEIGHT)


static func cell(x: int, y: int) -> int:
	## The cell (x, y) of the 96-wide grid.
	return y * WIDTH + x


static func open_xs(t: CellTick, row: int) -> Array[int]:
	## The columns of the row's cells that are open (neither wall nor sky),
	## ascending.
	var xs: Array[int] = []
	for x in range(t.world.width):
		if t.world.mask[t.world.idx(x, row)] == CellWorld.MASK_OPEN:
			xs.append(x)
	return xs


static func open_cells(t: CellTick, top_row: int) -> int:
	## The open cells of the rows from top_row down to the well's.
	var n := 0
	for y in range(top_row, WELL_ROW + 1):
		n += open_xs(t, y).size()
	return n


static func pour(tick: int, x: int, on: bool, rate_q: int = L.POUR_RATE_Q) -> Dictionary:
	## The scenes' spigot at this size (LiquidTestHelpers.pour with the rim
	## row of the 96x72 vessel): water from the centre of the cell (x,
	## RIM_ROW), aimed straight down at a cell a tick, rate_q a tick (half
	## a cell by default), on or off.
	return {"tick": tick, "type": "spigot", "x_q": x * POS_ONE + POS_ONE / 2, "y_q": RIM_ROW * POS_ONE + POS_ONE / 2,
		"vel_x_q": 0, "vel_y_q": L.POUR_AIM_Y_Q, "substance": H.WATER, "rate_q": rate_q, "on": on}


static func paint(tick: int, at: int, sub: int, amount: int, own: int) -> Dictionary:
	## One paint event as CellTick.apply_inputs takes it.
	return {"tick": tick, "type": "paint", "cell": at, "substance": sub, "amount": amount, "owner": own}


static func lay(t: CellTick, x: int, y: int, sub: int, eighths: int) -> void:
	## `eighths` particles of ONE / 8 of the liquid `sub` at rest in the
	## cell (x, y) of the tick's twin, each with its ambient energy. A full
	## cell (eight) is laid as TestLiquidScenarios lays one: on the cell's
	## grid of four columns and two rows, particle k at the cell's corner
	## plus (2 * (k % 4) + 1) / 8 of a cell across and (2 * (k / 4) + 1) / 4
	## of a cell down, and the cell's air removed, the cell left empty at
	## energy 0 until the first tick's build enters the liquid. A partial
	## cell keeps its air (the liquid does not close it) and lies on the
	## cell's lower row first: its first four particles at three quarters
	## of a cell down, spread evenly across, the rest at one quarter.
	var twin := t.solver as LiquidTwinSolver
	var energy := t.world.ambient_energy_of(ONE / 8, sub, t.props)
	if eighths == 8:
		var at := t.world.idx(x, y)
		t.world.amount[at * CellWorld.SLOTS] = 0
		t.world.compact(at)
		t.world.set_ambient(at, t.props)
		for k in range(8):
			L.add(twin.state, x * POS_ONE + POS_ONE * (2 * (k % 4) + 1) / 8, y * POS_ONE + POS_ONE * (2 * (k / 4) + 1) / 4,
				0, 0, sub, KIND_LIQUID, ONE / 8, energy)
		return
	var lower := mini(eighths, 4)
	for k in range(lower):
		L.add(twin.state, x * POS_ONE + POS_ONE * (2 * k + 1) / (2 * lower), y * POS_ONE + 3 * POS_ONE / 4, 0, 0, sub, KIND_LIQUID, ONE / 8, energy)
	for k in range(eighths - lower):
		L.add(twin.state, x * POS_ONE + POS_ONE * (2 * k + 1) / (2 * (eighths - lower)), y * POS_ONE + POS_ONE / 4, 0, 0, sub, KIND_LIQUID,
			ONE / 8, energy)


static func lay_rows(t: CellTick, top_row: int, sub: int) -> void:
	## Every open cell of the rows from top_row down to the well's laid full
	## of `sub` at rest (lay), wall to wall, row by row from the top.
	for y in range(top_row, WELL_ROW + 1):
		for x in open_xs(t, y):
			lay(t, x, y, sub, 8)


static func set_hydrostatic(t: CellTick, top_row: int) -> void:
	## The pressure of a pool of water laid full from top_row down, at its
	## fixed point (design 6.3 and 6.4; tests/perf/liquids/REPORT.md, probe
	## 2: p = GRAVITY_SUBSTEP_Q * the rows of water at or above the cell,
	## 3276 in the surface row and 3276 more a row down): water's inv_rho
	## is 2^16, so every v face between two pool cells loses exactly the
	## quantum stage 6 added and every Jacobi equation is met to the
	## quantum, whatever the vessel's shape (a wall neighbour is skipped).
	var s := (t.solver as LiquidTwinSolver).state
	for y in range(top_row, WELL_ROW + 1):
		for x in open_xs(t, y):
			s.p[t.world.idx(x, y)] = LiquidConstants.GRAVITY_SUBSTEP_Q * (y - top_row + 1)


static func fill_scene(off_tick: int) -> CellTick:
	## Scenario 1's scene: the scenes' spigot in the rim row's cell over
	## the well, (48, 12), on from tick 0 and off from off_tick.
	var t := cauldron()
	t.apply_inputs([pour(0, WELL_X, true), pour(off_tick, WELL_X, false)])
	return t


static func mercury_events(t: CellTick) -> Array:
	## The laid scenes' mercury: paint events as OWNER_LIQUID at tick 0,
	## mercury ONE in the well and in each of the 23 cells of the floor
	## row, 24 cells.
	var events := [paint(0, cell(WELL_X, WELL_ROW), H.MERCURY, ONE, CellWorld.OWNER_LIQUID)]
	for x in open_xs(t, FLOOR_ROW):
		events.append(paint(0, cell(x, FLOOR_ROW), H.MERCURY, ONE, CellWorld.OWNER_LIQUID))
	return events


static func laid_scene(water_eighths: Array[int]) -> CellTick:
	## The laid scenes (TestLiquidScenarios._laid at this size): the
	## mercury of mercury_events and, at tick LAID_TICK, water painted as
	## OWNER_LIQUID in the 33 cells of row 68, the k-th cell from the left
	## given water_eighths[k] eighths of a cell (0: no paint). Each cell of
	## row 68 holds air alone then, so each paint applies whole.
	var t := cauldron()
	var events := mercury_events(t)
	var xs := open_xs(t, LEDGE_ROW)
	for k in range(xs.size()):
		if water_eighths[k] > 0:
			events.append(paint(LAID_TICK, cell(xs[k], LEDGE_ROW), H.WATER, water_eighths[k] * (ONE / 8), CellWorld.OWNER_LIQUID))
	t.apply_inputs(events)
	return t


static func uneven_eighths() -> Array[int]:
	## Scenario 2's layer: 6 eighths of row 68's 33 cells, 198 eighths,
	## laid as whole cells from the left ledge: 24 full cells, 6 eighths in
	## the 25th and nothing in the last eight (the 16x12 scene's 66 eighths
	## of 11 cells as 8 full cells, 2 eighths and two empty).
	var eighths: Array[int] = []
	for k in range(33):
		eighths.append(8 if k < 24 else (6 if k == 24 else 0))
	return eighths


static func level_eighths(each: int) -> Array[int]:
	## A level layer: `each` eighths in every one of row 68's 33 cells.
	var eighths: Array[int] = []
	for _k in range(33):
		eighths.append(each)
	return eighths


static func poured_scene(on_tick: int, off_tick: int) -> CellTick:
	## Scenario 2 as the design words it, water poured onto mercury: the
	## mercury of mercury_events and the scenes' spigot over the well on
	## from on_tick and off from off_tick.
	var t := cauldron()
	var events := mercury_events(t)
	events.append(pour(on_tick, WELL_X, true))
	events.append(pour(off_tick, WELL_X, false))
	t.apply_inputs(events)
	return t


static func calm_scene(top_row: int, hydrostatic: bool) -> CellTick:
	## Scenario 3's scene, the calm filled pool: every open cell of the
	## rows from top_row down to the well laid full of water at rest
	## (lay_rows), wall to wall, the pressure at 0 as the suite's 16x12
	## pool is laid, or at its fixed point (set_hydrostatic).
	var t := cauldron()
	lay_rows(t, top_row, H.WATER)
	if hydrostatic:
		set_hydrostatic(t, top_row)
	return t


static func bubble_scene(top_row: int, tick: int) -> CellTick:
	## Scenario 4's scene: the calm pool with its pressure at 0 and one
	## paint event, steam ONE / 8 as gas into the well at `tick`.
	var t := calm_scene(top_row, false)
	t.apply_inputs([paint(tick, cell(WELL_X, WELL_ROW), H.STEAM, ONE / 8, CellWorld.OWNER_GAS)])
	return t


static func wash_scene(nozzle_x: int, pile: Array[int], off_tick: int) -> CellTick:
	## Scenario 5's scene: sand ONE painted as powder at tick 0 into each
	## cell of `pile` and the scenes' spigot in the rim row's cell of
	## column nozzle_x, on from tick 0 and off from off_tick.
	var t := cauldron()
	var events := []
	for at in pile:
		events.append(paint(0, at, H.SAND, ONE, CellWorld.OWNER_POWDER))
	events.append(pour(0, nozzle_x, true))
	events.append(pour(off_tick, nozzle_x, false))
	t.apply_inputs(events)
	return t


static func drop_scene(tick: int, at: int) -> CellTick:
	## The scene of a pool that comes to rest in the middle of a tick: the
	## calm pool of the floor row and the well (calm_scene(FLOOR_ROW,
	## false)) and one paint event at `tick`, a cell of water as
	## OWNER_LIQUID into the air cell `at` above it. The request spawns as
	## one particle of a cell, which the boundary's splits divide while it
	## falls; it lands in the pool, which sloshes and comes to rest.
	var t := calm_scene(FLOOR_ROW, false)
	t.apply_inputs([paint(tick, at, H.WATER, ONE, CellWorld.OWNER_LIQUID)])
	return t


static func ledge_scene(film_eighths: int, tick: int, sand_eighths: int) -> CellTick:
	## The scene of a pool at rest woken by a change of the obstacle mask:
	## the calm pool of the floor row and the well under a level film of
	## film_eighths eighths of water in each of row 68's 33 cells (lay),
	## and one paint event at `tick`, sand_eighths eighths of a cell of
	## sand as powder into the film's first cell, (32, 68). That cell
	## stands over the floor wall with a wall on its left, so the sand
	## settles where it is painted (the powder pass has nowhere to move it)
	## and, at four eighths or more (PowderPass.POWDER_SOLID_Q), the cell
	## joins the obstacle mask at that tick's apply with the film's
	## particles in it. With the film and the sand under a cell together
	## the cell keeps room and is not closed, so the gas pass traps
	## nothing there and the mask is the tick's only wake.
	var t := calm_scene(FLOOR_ROW, false)
	var xs := open_xs(t, LEDGE_ROW)
	for x in xs:
		lay(t, x, LEDGE_ROW, H.WATER, film_eighths)
	t.apply_inputs([paint(tick, cell(xs[0], LEDGE_ROW), H.SAND, sand_eighths * (ONE / 8), CellWorld.OWNER_POWDER)])
	return t


static func count_in(s: LiquidState, at: int) -> int:
	## The live particles of the cell `at`.
	var n := 0
	for i in range(s.live):
		if s.particle(i, W_AMOUNT) > 0 and s.cell_of_particle(i) == at:
			n += 1
	return n


static func state_of(t: CellTick) -> LiquidState:
	## The solver's state at this point: the twin's own, or the one the GPU
	## solver's download_state reads back (null when the device fails the
	## read).
	var gpu := t.solver as LiquidGpuSolver
	if gpu != null:
		return gpu.download_state()
	return (t.solver as LiquidTwinSolver).state


static func hash_of(t: CellTick, s: LiquidState) -> int:
	## CellTick.state_hash formed from a state already read (s, state_of's
	## at this hash point): the world's hash folded with the solver's, the
	## twin's own fold over s, what waits in the bridge and what it
	## carries (fold_carried, the liquids plan's final review). The
	## scenarios that read a hash at every tick use it to read the device
	## once a tick, and each holds it equal to t.state_hash() at its last
	## tick.
	var twin := LiquidTwinSolver.new()
	twin.state = s
	return t.bridge.fold_carried(t.bridge.fold_waiting(FixedMath.fnv1a64(t.world.state_hash(), twin.state_hash())))


static func moving(s: LiquidState) -> int:
	## The live particles whose velocity is not (0, 0).
	var n := 0
	for i in range(s.live):
		if s.particle(i, W_AMOUNT) > 0 and (s.particle(i, W_VEL_X) != 0 or s.particle(i, W_VEL_Y) != 0):
			n += 1
	return n


static func largest_speed(s: LiquidState) -> int:
	## The largest velocity component of a live particle, as a magnitude,
	## POS_ONE per tick (the rest rule reads each axis by itself).
	var most := 0
	for i in range(s.live):
		if s.particle(i, W_AMOUNT) > 0:
			most = maxi(most, maxi(absi(s.particle(i, W_VEL_X)), absi(s.particle(i, W_VEL_Y))))
	return most


static func of_kind(s: LiquidState, kind: int) -> int:
	## The live particles of the kind.
	var n := 0
	for i in range(s.live):
		if s.particle(i, W_AMOUNT) > 0 and s.particle(i, W_KIND) == kind:
			n += 1
	return n


static func amount_of(s: LiquidState, sub: int) -> int:
	## FRAC: the summed amount of the state's particles of the substance.
	var total := 0
	for i in range(s.live):
		if s.particle(i, W_SUBSTANCE) == sub:
			total += s.particle(i, W_AMOUNT)
	return total


static func fluid_cells(s: LiquidState, row: int = -1) -> int:
	## The cells the last substep run typed TYPE_FLUID, in the given row
	## or, with -1, in the grid.
	var n := 0
	for c in range(s.cell_count):
		if s.type[c] == LiquidConstants.TYPE_FLUID and (row < 0 or c / s.width == row):
			n += 1
	return n


static func top_liquid_row(s: LiquidState) -> int:
	## The highest row (the least y) holding a live particle, the grid's
	## height when the state holds none.
	var top := s.height
	for i in range(s.live):
		if s.particle(i, W_AMOUNT) > 0:
			top = mini(top, s.cell_of_particle(i) / s.width)
	return top


static func in_walls(t: CellTick, s: LiquidState) -> int:
	## The live particles whose cell is a wall of the world.
	var n := 0
	for i in range(s.live):
		if s.particle(i, W_AMOUNT) > 0 and t.world.mask[s.cell_of_particle(i)] == CellWorld.MASK_WALL:
			n += 1
	return n


static func cell_counts(s: LiquidState) -> PackedInt32Array:
	## The live particles of every cell.
	var counts := PackedInt32Array()
	counts.resize(s.cell_count)
	for i in range(s.live):
		if s.particle(i, W_AMOUNT) > 0:
			counts[s.cell_of_particle(i)] += 1
	return counts


static func layers(t: CellTick, s: LiquidState) -> Dictionary:
	## The layering of the state's water and mercury at a hash point, the
	## design's facts of scenario 2 as integers (TestLiquidScenarios.
	## _layers over any state): "unsorted", the columns with a water
	## particle in a row under the column's highest mercury particle;
	## "mixed", the cells holding particles of both; "interface", [column,
	## the lowest water row, the highest mercury row] for each column
	## holding both, in column order; "mercury_rows", the rows holding a
	## mercury particle, ascending.
	var width := t.world.width
	var water_low := PackedInt32Array()
	var mercury_high := PackedInt32Array()
	water_low.resize(width)
	mercury_high.resize(width)
	water_low.fill(-1)
	mercury_high.fill(t.world.height)
	var holds := {}
	var mercury_rows := {}
	for i in range(s.live):
		if s.particle(i, W_AMOUNT) == 0:
			continue
		var at := s.cell_of_particle(i)
		var x := at % width
		var y := at / width
		var sub := s.particle(i, W_SUBSTANCE)
		holds[at] = int(holds.get(at, 0)) | (1 if sub == H.WATER else 2)
		if sub == H.WATER:
			water_low[x] = maxi(water_low[x], y)
		else:
			mercury_high[x] = mini(mercury_high[x], y)
			mercury_rows[y] = true
	var unsorted := 0
	var interface: Array[int] = []
	for x in range(width):
		if water_low[x] > mercury_high[x]:
			unsorted += 1
		if water_low[x] >= 0 and mercury_high[x] < t.world.height:
			interface.append_array([x, water_low[x], mercury_high[x]])
	var mixed := 0
	for at: int in holds:
		if int(holds[at]) == 3:
			mixed += 1
	var rows: Array = mercury_rows.keys()
	rows.sort()
	return {"unsorted": unsorted, "mixed": mixed, "interface": interface, "mercury_rows": rows}


static func sky_out(t: CellTick) -> int:
	## What the tick's build let leave by the sky on the solver's side
	## (ruling R76): the ledger's sky figures summed over the substances,
	## plus its energy figure, so 0 says nothing left.
	var ledger := t.bridge.ledger
	var total := ledger.sky_energy_out
	for sub: int in ledger.sky_out:
		total += int(ledger.sky_out[sub])
	return total


static func requests_of_kind(t: CellTick, kind: int) -> Array:
	## The tick's spawn requests of the kind as [cell, substance, amount,
	## energy] rows, in the list's order.
	var rows := []
	for r: Dictionary in t.world.spawn_requests:
		if int(r["kind"]) == kind:
			rows.append([int(r["cell"]), int(r["substance"]), int(r["amount"]), int(r["energy"])])
	return rows


static func owned(t: CellTick, sub: int, own: int) -> int:
	## FRAC: the amount of sub the world holds undissolved under the owner.
	var w := t.world
	var total := 0
	for i in range(w.cell_count * CellWorld.SLOTS):
		if w.amount[i] > 0 and w.substance[i] == sub and w.owner[i] == own and w.solvent[i] == -1:
			total += w.amount[i]
	return total


static func figures() -> Dictionary:
	## A scenario's figures at 0 (FIGURES).
	var f := {}
	for key in FIGURES:
		f[key] = 0
	return f


static func note_figures(f: Dictionary, t: CellTick, s: LiquidState, refused: int, reads: int) -> void:
	## Takes one hash point into the figures f. From the readback the
	## tick's build consumed (the pool as the tick's substeps left it,
	## before the boundary's apply): "fill", the largest sum of a cell's
	## merge slots and overflow entries, FRAC_ONE; "portion", the largest
	## amount of one slot or entry (one cell, one key); "count_before", the
	## largest sum of a cell's slot counts, the cell's live particles
	## before the boundary's merge and split (an overflow entry carries no
	## count); "overflow", the readback's overflow entries, summed over the
	## ticks. From the state at the hash point, after the apply:
	## "count_after", the largest count of live particles in a cell, and
	## "live", the largest live count, of the readback's and the state's.
	## "waited" adds `refused`, the spawn entries the pool refused at the
	## last apply and the build handed again; "slow_roads" counts the tick
	## when its own calls made more than one read of the device (a readback
	## built on the device is one read, a held one none and an apply in a
	## tick none: more is the slow road's read of the whole state).
	var r := t.bridge.readback
	var slots := LiquidConstants.MERGE_SLOTS
	var extra := {}
	for e in r.overflow:
		var at: int = e["cell"]
		extra[at] = int(extra.get(at, 0)) + int(e["amount"])
		f["portion"] = maxi(f["portion"], int(e["amount"]))
	for at in range(r.width * r.height):
		var fill: int = extra.get(at, 0)
		var count := 0
		for k in range(slots):
			var slot := at * slots + k
			if r.slot_substance[slot] != 0:
				fill += r.slot_amount[slot]
				count += r.slot_count[slot]
				f["portion"] = maxi(f["portion"], r.slot_amount[slot])
		f["fill"] = maxi(f["fill"], fill)
		f["count_before"] = maxi(f["count_before"], count)
	f["overflow"] = int(f["overflow"]) + r.overflow.size()
	for count in cell_counts(s):
		f["count_after"] = maxi(f["count_after"], count)
	f["live"] = maxi(f["live"], maxi(r.live, s.live))
	f["waited"] = int(f["waited"]) + refused
	if reads > 1:
		f["slow_roads"] = int(f["slow_roads"]) + 1


static func figure_row(f: Dictionary) -> Array[int]:
	## The figures as a row in FIGURES' order.
	var row: Array[int] = []
	for key in FIGURES:
		row.append(int(f[key]))
	return row


static func begin(t: CellTick, laid_by_hand: bool) -> Dictionary:
	## The start of a scenario's run on the tick t: the identity's start
	## (LiquidTestHelpers.scene_point for a pool laid by hand in the twin's
	## state, which the solver holds beyond the world's portions, else
	## hash_point), no books failed, no mirror off, the figures at 0. The
	## scene's start is read on the twin the scene was built with, so begin
	## is called before a GPU solver takes the twin's place.
	return {"point": L.scene_point(t) if laid_by_hand else L.hash_point(t), "books": PackedStringArray(), "mirror": PackedStringArray(),
		"figures": figures(), "ran": 0, "skipped": 0}


static func advance(t: CellTick, run: Dictionary, calls: int = 1) -> Dictionary:
	## One tick of a scenario by the sequence of
	## LiquidTestHelpers.run_to_hash_point, read at its hash point: the
	## substeps the tick before owes, in one call of twelve or in `calls`
	## equal calls with nothing read between them (6: the game's frames of
	## two), then the boundary with the T2 identity read
	## (LiquidTestHelpers.tick_booked; a failed identity is a line of
	## run["books"]). Returns the hash point's facts: "tick" its index,
	## "state" the solver's state there (state_of: one read of the device),
	## "ran" and "skipped" the substeps the tick before ran and slept
	## through, "dispatches" and "reads" what the tick's own calls (the
	## substeps and the boundary) recorded and read on a device (0 on a
	## twin), "refused" the spawn entries the build handed again; the
	## mirror law's line goes to run["mirror"] when it is off and the hash
	## point enters run["figures"] (note_figures).
	var index := t.tick_index
	var gpu := t.solver as LiquidGpuSolver
	var recorded := 0 if gpu == null else gpu.dispatches_recorded()
	var read := 0 if gpu == null else gpu.device_reads()
	var kept := t.bridge.waiting.size()
	var first := t.bridge.waiting_first
	if index > 0:
		for k in range(calls):
			t.run_substeps(k * (SUBSTEPS / calls), SUBSTEPS / calls)
	var books: PackedStringArray = run["books"]
	run["point"] = L.tick_booked(t, run["point"], books)
	run["books"] = books
	var dispatches := 0 if gpu == null else gpu.dispatches_recorded() - recorded
	var reads := 0 if gpu == null else gpu.device_reads() - read
	var refused := 0 if kept == 0 else kept - (t.bridge.readback.spawns_taken - first)
	var ran := t.solver.substeps_run()
	var skipped := t.solver.substeps_skipped()
	var s := state_of(t)
	var facts := {"tick": index, "state": s, "ran": ran - int(run["ran"]), "skipped": skipped - int(run["skipped"]),
		"dispatches": dispatches, "reads": reads, "refused": refused}
	run["ran"] = ran
	run["skipped"] = skipped
	var mirror := L.mirror_off_state(t, s)
	if mirror != "":
		var lines: PackedStringArray = run["mirror"]
		lines.append("tick %d: %s" % [index, mirror])
		run["mirror"] = lines
	note_figures(run["figures"], t, s, refused, reads)
	return facts


## The rest clauses of the settling design (2026-11-23, 10.1 and the gate
## H8; the settling plan's Task 13): the clauses the judges of fill,
## fill_10, laid_scaled and poured label UNMET, read from a run's facts
## with no pin in them, and the flat clause and the layering clause in
## 10.1's words (the judges' own, a top row of FLUID cells and "no cell
## holding both", are the old wording). The settling probe reads them on
## the twin (H8); the windowed judges take them in the plan's Task 20.
##
## Amendment 1 of the settling design (2026-12-14; the plan amendment's
## Task A2) re-words two clauses of laid_scaled and poured: the rest reads
## scenario 2's own window (C13) and the layering reads the laws' grain
## (C12). The runs are lengthened to 130 and 160 ticks in the probe's own
## table (SettlingScenes.GAME_TICKS) until the plan's Task 20, when the
## shared table and the windowed judges take both with the device's pins.
##
## The facts are TestLiquidScenariosGpu.facts' per hash point, "rows"
## ([substeps the tick before ran, skipped]), "moving" (the live
## particles with a velocity other than (0, 0): moving here and
## SettlingMeasure's nonzero, the same count), "handed" (the rate the
## tick's apply handed, 0 with the spigot off) and "gas" (the live gas
## particles), and "readings", rest_readings of the state at the run's
## last hash point.
##
## The clauses, each a line "<name>: <what was read>" when unmet:
##   rest      fill and fill_10 (scenario 1): a hash point no later than
##             the SETTLE_WITHIN-th after the spigot's last tick (counted
##             as the judges count: fill's tick 79 is the fiftieth after
##             tick 29) from which every velocity is 0 and the solver
##             asleep to the run's end (rest_index); laid_scaled and
##             poured (scenario 2, C13): such a hash point no later than
##             the SCENARIO_2_WITHIN-th after the last input, laid_scaled's
##             lay at LAID_TICK and poured's spigot's last tick (counted as
##             scenario 1 counts it: the last hash point whose apply
##             handed a rate);
##   gas       scenario 1: no gas particle at the end;
##   over      scenario 1: no cell over a cell and a particle (the
##             measure's over);
##   hole      scenario 1: no cell under liquid empty (the measure's
##             holes);
##   flat      scenario 1: the spread at most the largest particle of the
##             top rows, and at most (n - 1) * (2 * SHARE_MIN_Q - 1) over
##             the pool's n columns where the top layer reaches every one
##             of them (the measure's pool_columns and top_reached);
##   layering  laid_scaled and poured (scenario 2, C12: the laws' grain):
##             (1) no column holds an unsorted amount above LAYER_Q, a 64th
##             of a cell (SettlingMeasure's unsorted_q, the worst
##             column's), and (2) a row r such that no cell above it holds
##             more of the denser liquid, mercury, than mercury's largest
##             live particle and no cell below it more of the lighter,
##             water, than water's largest live particle: the greatest row
##             with a cell of water over water's grain at or above the
##             least row with a cell of mercury over mercury's grain (a
##             row r between them, inclusive, meets both sides).

## Scenario 1's window, ticks after the spigot's last tick.
const SETTLE_WITHIN := 50
## Scenario 2's window (amendment 1, C13), ticks after the last input.
const SCENARIO_2_WITHIN := 100
## The layering clause's unsorted amount, a 64th of a cell (C3's measure
## and tolerance).
const LAYER_Q := FixedMath.FRAC_ONE / 64


static func rest_readings(s: LiquidState) -> Dictionary:
	## The readings of a state the rest clauses take (the class's note
	## above): from SettlingMeasure.measure_state "over", "holes",
	## "spread_q", "top_largest_q", "pool_columns", "top_reached",
	## "nonzero" and "unsorted_q" (the worst column's unsorted amount); and
	## the layering's grain (C12): "mercury_rows_most" and
	## "water_rows_most", each row's largest cell amount of the liquid (an
	## Array of the grid's height), and "mercury_largest" and
	## "water_largest", the liquid's largest live particle (0 for none).
	var m := SettlingMeasure.measure_state(s)
	var mercury := PackedInt64Array()
	mercury.resize(s.cell_count)
	var water := PackedInt64Array()
	water.resize(s.cell_count)
	var mercury_largest := 0
	var water_largest := 0
	for i in range(s.live):
		var a := s.particle(i, W_AMOUNT)
		if a == 0:
			continue
		var sub := s.particle(i, W_SUBSTANCE)
		if sub == H.MERCURY:
			mercury[s.cell_of_particle(i)] += a
			mercury_largest = maxi(mercury_largest, a)
		elif sub == H.WATER:
			water[s.cell_of_particle(i)] += a
			water_largest = maxi(water_largest, a)
	var mercury_rows := []
	var water_rows := []
	for y in range(s.height):
		var m_most := 0
		var w_most := 0
		for x in range(s.width):
			m_most = maxi(m_most, mercury[y * s.width + x])
			w_most = maxi(w_most, water[y * s.width + x])
		mercury_rows.append(m_most)
		water_rows.append(w_most)
	var r := {"mercury_rows_most": mercury_rows, "water_rows_most": water_rows, "mercury_largest": mercury_largest, "water_largest": water_largest}
	for key in ["over", "holes", "spread_q", "top_largest_q", "pool_columns", "top_reached", "nonzero", "unsorted_q"]:
		r[key] = m[key]
	return r


static func layering_rows(r: Dictionary) -> Array[int]:
	## The layering's two rows over rest_readings (C12): [the least row with
	## a cell holding more mercury than mercury's largest live particle
	## (the rows' count for none), the greatest row with a cell holding
	## more water than water's largest live particle (-1 for none)]. A row
	## r with nothing over the grain above it and below it exists when the
	## second is at most the first.
	var mercury_rows: Array = r["mercury_rows_most"]
	var water_rows: Array = r["water_rows_most"]
	var mercury_over := mercury_rows.size()
	var water_under := -1
	for y in range(mercury_rows.size()):
		if int(mercury_rows[y]) > int(r["mercury_largest"]) and mercury_over == mercury_rows.size():
			mercury_over = y
		if int(water_rows[y]) > int(r["water_largest"]):
			water_under = y
	return [mercury_over, water_under]


static func rest_index(f: Dictionary) -> int:
	## The first hash point from which every velocity is 0 (f["moving"]) and
	## the solver asleep to the run's end: every later tick's twelve
	## substeps skipped, and the solver asleep at the point itself (its
	## next tick's substeps all skipped, or, at the last hash point, some
	## of the substeps before it skipped: it fell asleep within the tick).
	## -1 when there is none.
	var rows: Array = f["rows"]
	var velocities: Array = f["moving"]
	var last := rows.size() - 1
	var from := -1
	for i in range(last, -1, -1):
		if int(velocities[i]) != 0:
			break
		if i < last and rows[i + 1] != [0, SUBSTEPS]:
			break
		if i < last or int(rows[i][1]) > 0:
			from = i
	return from


static func rest_clauses(scene_name: String, f: Dictionary) -> PackedStringArray:
	## The unmet rest clauses of the scene (fill, fill_10, laid_scaled or
	## poured) on the run's facts f (the note above), each a line; empty
	## when every clause is met.
	assert(scene_name in ["fill", "fill_10", "laid_scaled", "poured"], "LiquidScenarios96.rest_clauses: no rest clauses for " + scene_name)
	var out := PackedStringArray()
	var r: Dictionary = f["readings"]
	var end: int = f["rows"].size() - 1
	var rest := rest_index(f)
	var handed: Array = f["handed"]
	var last_on := -1
	for i in range(handed.size()):
		if int(handed[i]) > 0:
			last_on = i
	if scene_name == "laid_scaled" or scene_name == "poured":
		var last_input := LAID_TICK if scene_name == "laid_scaled" else last_on
		if rest < 0 or rest > last_input + SCENARIO_2_WITHIN:
			out.append("rest: at rest from hash point %d, against %d (the last input %d + %d); moving at the end %d" % [rest,
				last_input + SCENARIO_2_WITHIN, last_input, SCENARIO_2_WITHIN, int(f["moving"][end])])
		if int(r["unsorted_q"]) > LAYER_Q:
			out.append("layering: a column holds %d q unsorted, against %d" % [int(r["unsorted_q"]), LAYER_Q])
		var layered := layering_rows(r)
		if layered[1] > layered[0]:
			out.append("layering: water over its grain %d q in row %d under mercury over its grain %d q in row %d" % [int(r["water_largest"]),
				layered[1], int(r["mercury_largest"]), layered[0]])
		return out
	if rest < 0 or rest > last_on + SETTLE_WITHIN:
		out.append("rest: at rest from hash point %d, against %d (the spigot's last tick %d + %d); moving at the end %d" % [rest,
			last_on + SETTLE_WITHIN, last_on, SETTLE_WITHIN, int(f["moving"][end])])
	if int(f["gas"][end]) != 0:
		out.append("gas: %d gas particles at the end" % int(f["gas"][end]))
	if int(r["over"]) != 0:
		out.append("over: %d cells over a cell and a particle" % int(r["over"]))
	if int(r["holes"]) != 0:
		out.append("hole: %d cells under liquid empty" % int(r["holes"]))
	var spread := int(r["spread_q"])
	var n := int(r["pool_columns"])
	var reached := int(r["top_reached"]) == n and n > 0
	var bound := (n - 1) * (2 * LiquidConstants.SHARE_MIN_Q - 1)
	if spread > int(r["top_largest_q"]) or (reached and spread > bound):
		out.append("flat: spread %d q against the top rows' largest particle %d q and, the layer reaching %d of %d columns, %d q" % [spread,
			int(r["top_largest_q"]), int(r["top_reached"]), n, bound])
	return out
