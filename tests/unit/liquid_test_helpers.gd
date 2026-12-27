class_name LiquidTestHelpers
extends RefCounted
## Shared fixtures for the liquid solver's unit tests (liquids design
## 2026-11-02, section 9: law tests on grids of a few cells). Not a suite:
## no test_ prefix. state(w, h) builds a LiquidState over the cell
## fixture's substance table with a wall border, typed_state(w, h) the same
## with its ring typed TYPE_WALL by hand for the grid-stage suites; add
## appends one particle; sum_of and sparse read and write whole grid
## arrays; cauldron and run are the tick fixture of the bridge and the
## sandbox's loop over it, run_to_hash_point the same loop ended at a hash
## point (ruling R47); books_hold is the bridge's T2 identity (design
## 7.4), hash_point the start of the next tick's, scene_point the start
## of a hand-laid scene's first and tick_booked one tick run with the
## identity read at its hash point, the tick's logged powder and gas
## paint counted in; pour is the scenes' spigot event and
## golden_setup and golden_scene the golden scene of design 9's T4 (plan
## Task 16), before its first tick and at its hash point; loaded is the
## suites' one loader of a tick saved at its hash point; body_of reads
## one function's source for the tests of an asserting line no run can
## trip; liquid_portions and mirror_off read the mirror law of design
## 7.4, the world's side and the whole law at a hash point, and
## mirror_off_state the same law over a state read from any solver;
## dense_props, dense_cell and the DENSE_ figures are the fixture of the
## portion's bound (a liquid at the registry's ceiling and a cell of
## thirty-three of its particles), ring_world and tick_over a walled
## world with a twin over it, and build the first half of a boundary by
## hand (moved here from the suites that each held a copy; the safety
## item's fix round 1); thin_props is the table of the density's lower
## edge (the safety item's part 3: the table check's unit test and the
## tick parity's edge scenes read the one definition); settle_pair, lay
## and settle_fields are the fixture of the settle stage's law tests
## (settling design 2026-11-23; the settling plan's Task 3): a walled
## state of one pair of open cells on a floor, particles laid a cell at a
## time in the cell's sub-cell slots, and this substep's stage 3 fields
## formed from them; every_kind_scene is a scene on which twelve runs of
## the settle stage take every kind of candidate (the settling plan's
## Task 9: the walk's two exactness tests run on it). Every value is an
## integer at its design scale.

## The scenes' spigot (pour; plan Task 16): water from the centre of a
## cell of the rim row, y = 2 in the 16x12 cauldron (Vessel.RIM_DIVISOR:
## 12 / 6), aimed straight down at a cell a tick, POS_ONE = 65_536, the
## aim of the input suite's scenes and a tenth of VEL_CAP_Q, at half a
## cell a tick, FRAC_ONE / 2 = 524_288: each of a tick's twelve substeps
## spawns one particle of 43_690 or 43_691 (LiqSpigot: total = rate +
## carry, amount = total / 12; 524_288 = 12 * 43_690 + 8, the carries 8, 4
## and 0 in turn, so the amounts are 43_690, 43_691, 43_691 four times).
const POUR_ROW := 2
const POUR_AIM_Y_Q := FixedMath.POS_ONE
const POUR_RATE_Q := FixedMath.FRAC_ONE / 2
## The golden scene (golden_setup): the 16x12 cauldron, the scenes' spigot
## in the rim row's centre cell (8, 2) = 40, the column of the vessel's
## well (8, 10), on from tick 0 and off from tick 8, and the ticks it is
## run for. Pinned with the golden hash (TestLiquidScenarios.
## GOLDEN_LIQUIDS): changing one of these changes the scene.
const GOLDEN_WIDTH := 16
const GOLDEN_HEIGHT := 12
const GOLDEN_NOZZLE_X := 8
const GOLDEN_OFF_TICK := 8
const GOLDEN_TICKS := 20
## Dense's id in dense_props' table: the ninth substance.
const DENSE := 9
## The cell of dense_cell, (1, 1) of its 5x4 state, and its figures: the
## fine thermal masses m = (amount * P) >> 30, P = 4_398_042_316_800, of a
## particle of FRAC_ONE (P >> 10), of FRAC_ONE / 2 (half of it) and of
## FRAC_ONE / 2 + 7 (that and floor(7 * P / 2^30) = 28_671), and their sum
## over the thirty-three, 31 * 4_294_963_200 + 2_147_481_600 +
## 2_147_510_271.
const DENSE_CELL := 6
const DENSE_MASSES: Array[int] = [4_294_963_200, 2_147_481_600, 2_147_510_271]
const DENSE_MASS_SUM := 137_438_851_071
## The sub-cell slots of lay: the 2x4 sub-lattice of a cell's eight
## particles, slot k at (SLOT_X[k % 2], SLOT_Y[k / 2]), the sub-cell
## centres the probe suites lay their pools at (TestLiquidProbes.SUB_X,
## SUB_Y), sub-row by sub-row.
const SLOT_X: Array[int] = [FixedMath.POS_ONE / 4, 3 * FixedMath.POS_ONE / 4]
const SLOT_Y: Array[int] = [FixedMath.POS_ONE / 8, 3 * FixedMath.POS_ONE / 8, 5 * FixedMath.POS_ONE / 8, 7 * FixedMath.POS_ONE / 8]
## SET_ENERGY's partitions of that cell, [the figure, the floor of a
## particle of FRAC_ONE, of the half, of the last, the remainder index 0
## takes], each floor floor(figure * m / DENSE_MASS_SUM): the last figure
## whose product with a full particle's mass fits 63 bits, the first past
## it, a cell at the bound at 2000 degrees and 12_345 more, the cell at
## the 10_000-degree ceiling (a figure of two words), and two figures near
## the top of what a particle's energy word can then hold (products of 68
## bits: index 0 of the last holds 2_147_468_303, 15_345 under 2^31). The
## tests that read them derive them (apply_set_energy_past_63_bits the
## first three, apply_pack_set_energy_past_63_bits all six); the apply
## parity's dense cases take the six figures from here
## (LiquidApplyStates.dense_figures).
const DENSE_PARTITIONS: Array[Array] = [
	[2_147_485_696, 67_108_914, 33_554_457, 33_554_904, 1],
	[2_147_485_697, 67_108_914, 33_554_457, 33_554_905, 1],
	[4_194_312_345, 131_072_233, 65_536_116, 65_536_991, 15],
	[20_971_500_000, 655_359_238, 327_679_619, 327_683_993, 10],
	[68_000_000_000, 2_124_999_556, 1_062_499_778, 1_062_513_963, 23],
	[68_719_000_000, 2_147_468_302, 1_073_734_151, 1_073_748_486, 1],
]


static func props() -> CellProps:
	## The cell fixture's substances (CellTestHelpers.make_props: ids AIR 1
	## to MERCURY 8, size 9 with the empty id 0).
	return CellTestHelpers.make_props()


static func dense_props() -> CellProps:
	## The fixture's substances and a ninth, Dense (id DENSE = 9), a liquid
	## at the registry's ceiling: the pair substance_energy_ceiling writes
	## as the one that still fits, density 1_999_999 ppm by heat capacity
	## 2_000_000 ppm. Quanta: density_q floor(1_999_999 * 2^20 / 10^6) =
	## floor(2_097_150.95) = 2_097_150, heat_capacity_q 2_097_152 = 2^21,
	## their product 2_097_150 * 2^21 = 4_398_042_316_800, under 2^42 =
	## 4_398_046_511_104; conductivity 600_000 ppm, 629_145, water's.
	var p := props()
	p.add_ppm("Dense", SubstanceDef.Phase.LIQUID, 1_999_999, 2_000_000, 600_000, 1_000_000, Color.WHITE, 1_000_000, 300_000)
	return p


static func thin_props() -> CellProps:
	## The fixture's substances and a ninth, Thin (id 9), a liquid at the
	## lower edge of a carried density (rulings R148, R151 and R152):
	## authored at 125 ppm, density_q floor(125 * 2^20 / 10^6) =
	## floor(131.072) = 131, LiquidTableRange.DENSITY_MIN_Q; heat capacity
	## 1_000_000 ppm, 2^20; viscosity 300_000 ppm, water's.
	var p := props()
	p.add_ppm("Thin", SubstanceDef.Phase.LIQUID, 125, 1_000_000, 300_000, 1_000_000, Color.WHITE, 1_000_000, 300_000)
	return p


static func dense_cell() -> LiquidState:
	## A 5x4 state over dense_props' table with thirty-three Dense
	## particles at rest at the centre of cell (1, 1) = DENSE_CELL, energy
	## 0: thirty-one of FRAC_ONE, one of FRAC_ONE / 2 and one of FRAC_ONE /
	## 2 + 7, 33_554_439 quanta, seven past the portion's bound; the cell
	## lists built. No obstacle is set.
	var p := dense_props()
	var s := LiquidState.new(5, 4, p.size())
	s.set_substance_table(p)
	for amount in dense_amounts():
		add(s, FixedMath.POS_ONE + FixedMath.POS_ONE / 2, FixedMath.POS_ONE + FixedMath.POS_ONE / 2, 0, 0, DENSE,
			LiquidConstants.KIND_LIQUID, amount, 0)
	LiqCellLists.run(s)
	return s


static func dense_amounts() -> Array[int]:
	## The amounts of dense_cell's crowd, in index order: thirty-one of
	## FRAC_ONE, one of FRAC_ONE / 2 and one of FRAC_ONE / 2 + 7 (the one
	## list: the apply parity's dense state lays the same crowd in six
	## cells, LiquidApplyStates).
	var amounts: Array[int] = []
	for _k in range(31):
		amounts.append(FixedMath.FRAC_ONE)
	amounts.append_array([FixedMath.FRAC_ONE / 2, FixedMath.FRAC_ONE / 2 + 7])
	return amounts


static func ring_world(width: int, height: int, p: CellProps, sky_row: bool = false) -> CellWorld:
	## A width by height world with an iron wall on its outer ring and air
	## ONE at ambient (energy 1378) in every cell that is no wall; with
	## sky_row its top row is open to the sky from x = 1 to width - 2
	## (MASK_SKY, no wall substance) before the air is laid, so those
	## cells hold the air too.
	var w := CellWorld.new(width, height)
	for cell in range(w.cell_count):
		var x := w.cell_x(cell)
		var y := w.cell_y(cell)
		if x == 0 or y == 0 or x == width - 1 or y == height - 1:
			w.mask[cell] = CellWorld.MASK_WALL
			w.wall_substance[cell] = CellTestHelpers.IRON
	if sky_row:
		for x in range(1, width - 1):
			w.mask[x] = CellWorld.MASK_SKY
			w.wall_substance[x] = 0
	CellTestHelpers.fill_air(w, p)
	return w


static func tick_over(w: CellWorld, p: CellProps) -> CellTick:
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


static func build(t: CellTick) -> PackedStringArray:
	## The first half of a boundary by hand, as run_tick makes it: the
	## solver's readback taken, the world's begin, the ledger's clear and
	## the bridge's build; returns the build's messages. A test then
	## appends requests as a pass would and applies.
	var messages := PackedStringArray()
	t.bridge.take_readback(t.solver)
	t.world.begin_tick()
	t.bridge.ledger.clear()
	t.bridge.build(t.sleep, messages)
	return messages


static func state(w: int, h: int) -> LiquidState:
	## A w by h LiquidState with the fixture's substance table (density_q,
	## viscosity_q and heat_capacity_q per id, sub_cap = props().size() =
	## 9) and obstacle 1 on the outer ring, as a vessel's wall mask; no
	## particle, every other array 0.
	var pr := props()
	var s := LiquidState.new(w, h, pr.size())
	s.set_substance_table(pr)
	for y in range(h):
		for x in range(w):
			if x == 0 or y == 0 or x == w - 1 or y == h - 1:
				s.obstacle[y * w + x] = 1
	return s


static func typed_state(w: int, h: int) -> LiquidState:
	## A w by h state (state) typed by hand as stage 3 types it from the
	## obstacle mask alone: TYPE_WALL on the ring, TYPE_AIR (0) elsewhere;
	## a test sets its FLUID cells, their inv_rho and the faces it needs on
	## it, so a grid stage is exercised on its own inputs.
	var s := state(w, h)
	for c in range(s.cell_count):
		if s.obstacle[c] == 1:
			s.type[c] = LiquidConstants.TYPE_WALL
	return s


static func settle_pair(horizontal: bool) -> LiquidState:
	## The settle stage's pair fixture (settling design 6.2; the settling
	## plan's Task 3): a walled state (state) whose only open cells are
	## the two of one pair, a = width + 1 and b its right neighbour a + 1
	## (horizontal: a 4x3 state, a = 5 at (1, 1), b = 6 at (2, 1)) or its
	## lower neighbour a + width (vertical: a 3x4 state, a = 4 at (1, 1),
	## b = 7 at (1, 2)), with the ring's last row a floor under them. No
	## particle, every field 0: a test lays its particles (lay), forms the
	## fields (settle_fields) and sets p itself.
	return state(4, 3) if horizontal else state(3, 4)


static func lay(s: LiquidState, cell: int, sub: int, kind: int, amounts: Array[int]) -> PackedInt32Array:
	## Lays one particle an amount in the cell, in the cell's sub-cell
	## slots in order (SLOT_X, SLOT_Y), and returns their indices in the
	## order laid. The first lands in the slot after the particles the
	## cell holds already (counted over every particle in it, a dead one
	## too), so two lays into one cell share no place until the cell
	## holds eight; past the eighth the slots are taken again from the
	## first. Each particle is of substance sub and the given kind, at
	## velocity 0 and energy 0, its other words 0 (add). An amount of 0
	## lays a dead particle, which holds its slot.
	var held := 0
	for i in range(s.live):
		if s.cell_of_particle(i) == cell:
			held += 1
	var x_q := (cell % s.width) * FixedMath.POS_ONE
	var y_q := (cell / s.width) * FixedMath.POS_ONE
	var laid := PackedInt32Array()
	for amount in amounts:
		var slot := held % (SLOT_X.size() * SLOT_Y.size())
		laid.append(add(s, x_q + SLOT_X[slot % SLOT_X.size()], y_q + SLOT_Y[slot / SLOT_X.size()], 0, 0, sub, kind, amount, 0))
		held += 1
	return laid


static func settle_fields(s: LiquidState) -> void:
	## This substep's fields as the settle stage reads them (settling
	## design 6.1, S1): stages 1 to 3c of the substep in the driver's
	## order, LiqClear, LiqCellLists, LiqP2g, LiqNormalise, LiqMass and
	## LiqDensity, so that the per-cell lists, fill_all, dominant and type
	## are formed from the particles as they lie. The pressure p is stage
	## 8's and is not formed here: it stays what the state holds (0 in a
	## fresh one), the test's to set.
	LiqClear.run(s)
	LiqCellLists.run(s)
	LiqP2g.run(s)
	LiqNormalise.run(s)
	LiqMass.run(s)
	LiqDensity.run(s)


static func every_kind_scene() -> LiquidState:
	## A scene laid so that twelve runs of the settle stage alone
	## (settle_fields, then LiqSettle.run) took every kind of candidate
	## of the stage's first law (settling design 6.5's S7 and 6.9's S18;
	## the settling plan's Task 9; that law and the test that held the
	## claim left in amendment 3's Task F6). Under the flat law the scene
	## serves the walk's order test (TestLiquidSettle) and the stage's
	## test by value, which holds that every phase acts on it
	## (phase_run_is_the_four_phases). A 26x5 walled
	## state: open cells x 1 to 24, y 1 to 3, on a floor, cut into nine
	## rooms by walls in the columns 5, 8, 11, 14, 17, 19, 21 and 23;
	## pressures 37 * (cell mod 7), differing from cell to cell. No field
	## is formed. The rooms, an eighth being 131_072 q:
	##   - x 1 to 4, a pool to level (the stage suite's scene of the whole
	##     moves and the shares): on the floor water of 5, 1 and 9 eighths
	##     and 2 eighths of mercury under 1 of water; over them 4 eighths
	##     of water, 3 of water with 1 of mercury, and 2; over those 1
	##     eighth, three particles of 16_384 q with two of 300_000 q, an
	##     empty cell and a steam particle (gas);
	##   - x 6 and 7, side by side on the floor, four mercury eighths and
	##     four water eighths: a swap levels the interface;
	##   - x 9 and 10, two mercury particles of a quarter of a cell beside
	##     four water eighths: an exchange of one for two;
	##   - x 12 and 13, mercury of 600_000 q with water of 448_576 q
	##     beside 400_000 q with 648_576 q, both cells full: an exchange
	##     share levels the interface;
	##   - x 15 and 16, two mercury particles of 300_000 q with water of
	##     448_576 q beside eight water eighths: an exchange with change;
	##   - x 18, a mercury eighth, laid with a sink credit of POS_ONE, and
	##     seven water eighths over eight water eighths, the upper cell in
	##     the even row 2: a paced swap, due at once;
	##   - x 20, eight mercury eighths over a water eighth and seven of
	##     mercury, every credit 0: the water rises through mercury at
	##     10_112 a substep, so a swap is due at the seventh run;
	##   - x 22, a sand grain of 16_573 q, laid with a credit of POS_ONE,
	##     water of 114_499 q and seven water eighths over eight water
	##     eighths: a paced exchange with change;
	##   - x 24, mercury of 200_000 q that carries ash, plain mercury of
	##     180_000 q and water of 668_576 q over water of 500_000 q that
	##     carries ash, plain water of 190_000 q and mercury of 358_576 q:
	##     a capped vertical exchange share a run, while it lasts.
	var s := state(26, 5)
	var w := s.width
	for x: int in [5, 8, 11, 14, 17, 19, 21, 23]:
		for y in range(1, 4):
			s.obstacle[y * w + x] = 1
	var eighth := LiquidConstants.SPAWN_AMOUNT_Q
	var liquid := LiquidConstants.KIND_LIQUID
	var water := CellTestHelpers.WATER
	var mercury := CellTestHelpers.MERCURY
	## Each row is [x, y, substance, kind, amounts]; eighths(n) below is n
	## amounts of an eighth.
	var rows: Array = [
		[1, 3, water, liquid, _eighths(5)], [2, 3, water, liquid, _eighths(1)], [3, 3, water, liquid, _eighths(9)], [4, 3, mercury, liquid, _eighths(2)],
		[4, 3, water, liquid, _eighths(1)], [1, 2, water, liquid, _eighths(4)], [2, 2, water, liquid, _eighths(3)], [2, 2, mercury, liquid, _eighths(1)],
		[3, 2, water, liquid, _eighths(2)], [1, 1, water, liquid, _eighths(1)], [2, 1, water, liquid, [16_384, 16_384, 16_384, 300_000, 300_000]],
		[4, 1, CellTestHelpers.STEAM, LiquidConstants.KIND_GAS, _eighths(1)],
		[6, 3, mercury, liquid, _eighths(4)], [7, 3, water, liquid, _eighths(4)],
		[9, 3, mercury, liquid, [2 * eighth, 2 * eighth]], [10, 3, water, liquid, _eighths(4)],
		[12, 3, mercury, liquid, [600_000]], [12, 3, water, liquid, [448_576]], [13, 3, mercury, liquid, [400_000]], [13, 3, water, liquid, [648_576]],
		[15, 3, mercury, liquid, [300_000, 300_000]], [15, 3, water, liquid, [448_576]], [16, 3, water, liquid, _eighths(8)],
		[20, 2, mercury, liquid, _eighths(8)], [20, 3, water, liquid, _eighths(1)], [20, 3, mercury, liquid, _eighths(7)],
	]
	for row: Array in rows:
		var x: int = row[0]
		var y: int = row[1]
		var sub: int = row[2]
		var kind: int = row[3]
		var amounts: Array[int] = []
		amounts.assign(row[4])
		lay(s, y * w + x, sub, kind, amounts)
	var tracer := lay(s, 2 * w + 18, mercury, liquid, [eighth])
	lay(s, 2 * w + 18, water, liquid, _eighths(7))
	lay(s, 3 * w + 18, water, liquid, _eighths(8))
	s.set_particle(tracer[0], LiquidConstants.W_SINK_CREDIT, FixedMath.POS_ONE)
	var grain := lay(s, 2 * w + 22, CellTestHelpers.SAND, LiquidConstants.KIND_SEDIMENT, [16_573])
	lay(s, 2 * w + 22, water, liquid, [114_499])
	lay(s, 2 * w + 22, water, liquid, _eighths(7))
	lay(s, 3 * w + 22, water, liquid, _eighths(8))
	s.set_particle(grain[0], LiquidConstants.W_SINK_CREDIT, FixedMath.POS_ONE)
	var salted_mercury := lay(s, 2 * w + 24, mercury, liquid, [200_000, 180_000])
	lay(s, 2 * w + 24, water, liquid, [668_576])
	var salted_water := lay(s, 3 * w + 24, water, liquid, [500_000, 190_000])
	lay(s, 3 * w + 24, mercury, liquid, [358_576])
	s.set_particle(salted_mercury[0], LiquidConstants.W_SOLUTE_A, CellTestHelpers.ASH)
	s.set_particle(salted_water[0], LiquidConstants.W_SOLUTE_A, CellTestHelpers.ASH)
	for c in range(s.cell_count):
		s.p[c] = 37 * (c % 7)
	return s


static func _eighths(n: int) -> Array[int]:
	## n amounts of an eighth of a cell, SPAWN_AMOUNT_Q.
	var amounts: Array[int] = []
	for _k in range(n):
		amounts.append(LiquidConstants.SPAWN_AMOUNT_Q)
	return amounts


static func sum_of(a: PackedInt32Array) -> int:
	## The sum of an array's entries.
	var t := 0
	for x in a:
		t += x
	return t


static func sparse(n: int, at: Dictionary) -> PackedInt32Array:
	## An array of n zeros with the given index -> value entries: an
	## expected grid array written by its non-zero entries.
	var a := PackedInt32Array()
	a.resize(n)
	for k: int in at:
		var value: int = at[k]
		a[k] = value
	return a


static func add(s: LiquidState, x_q: int, y_q: int, vx: int, vy: int, sub: int, kind: int, amount: int, energy: int) -> int:
	## Appends a particle at (x_q, y_q) (POS_ONE) with velocity (vx, vy)
	## (POS_ONE per tick), substance sub, kind, amount (FRAC_ONE) and
	## energy (ENERGY_ONE), its solutes, carries, sink credit and reserved
	## word 0, and
	## returns its index. Each given value is asserted to fit a signed word
	## before it is packed (design B1), since the packing would wrap it in
	## silence.
	var given: Array[int] = [x_q, y_q, vx, vy, sub, kind, amount, energy]
	for value in given:
		assert(LiquidState.fits_word(value), "LiquidTestHelpers.add: a value does not fit int32")
	var words := PackedInt32Array()
	words.resize(LiquidConstants.PARTICLE_WORDS)
	words[LiquidConstants.W_POS_X] = x_q
	words[LiquidConstants.W_POS_Y] = y_q
	words[LiquidConstants.W_VEL_X] = vx
	words[LiquidConstants.W_VEL_Y] = vy
	words[LiquidConstants.W_SUBSTANCE] = sub
	words[LiquidConstants.W_KIND] = kind
	words[LiquidConstants.W_AMOUNT] = amount
	words[LiquidConstants.W_ENERGY] = energy
	return s.append_particle(words)


static func cauldron(w: int, h: int) -> CellTick:
	## The tick fixture of the bridge (plan Task 13): a w by h iron vessel
	## (Vessel.build) full of air at ambient, the sandbox's starting world
	## at that size, with a LiquidTwinSolver set up on the same grid and
	## substances at the tick's run seed attached as its solver; the solver
	## holds no particle and no obstacle until the first apply uploads the
	## mask. At 8x8 the vessel's interior is 20 open cells (rows 1 to 4 at x
	## 2 to 5, row 5 at x 3 to 5, row 6 at x 4) under the sky row.
	var world := CellWorld.new(w, h)
	var p := props()
	var vessel := Vessel.build(world, CellTestHelpers.IRON)
	CellTestHelpers.fill_air(world, p)
	var t := CellTick.new(world, p, vessel)
	var solver := LiquidTwinSolver.new()
	solver.setup(w, h, p, t.run_seed)
	t.solver = solver
	return t


static func run(t: CellTick, ticks: int) -> void:
	## Runs ticks of the sandbox's loop: run_tick (the boundary), then the
	## tick's SUBSTEPS_PER_TICK substeps.
	for _i in range(ticks):
		t.run_tick()
		t.run_substeps()


static func run_to_hash_point(t: CellTick, ticks: int) -> void:
	## Runs `ticks` ticks and stops at the last one's hash point (liquids
	## design 3 and 8; ruling R47): for each tick, first the substeps the
	## tick before owes (run_substeps, when tick_index > 0: a tick's
	## substeps run after its hash point and before the next boundary),
	## then run_tick. The tick is left after the apply and before any
	## substep, where the state hash and a save are taken, so a fresh scene
	## and a continuation loaded at a hash point advance by the same call,
	## and a second call continues the first: run_to_hash_point(t, a) then
	## (t, b) is run_to_hash_point(t, a + b).
	for _i in range(ticks):
		if t.tick_index > 0:
			t.run_substeps()
		t.run_tick()


static func pour(tick: int, x: int, on: bool) -> Dictionary:
	## The scenes' spigot event for the given tick (see POUR_ROW): water
	## from the centre of the cell (x, POUR_ROW), (x * 65_536 + 32_768, 2 *
	## 65_536 + 32_768 = 163_840), aimed (0, POUR_AIM_Y_Q), POUR_RATE_Q a
	## tick, on or off. The cell must be neither wall nor sky (rulings R43
	## and R76): in the 16x12 cauldron the rim row is open from x = 2 to 13.
	return {"tick": tick, "type": "spigot", "x_q": x * FixedMath.POS_ONE + FixedMath.POS_ONE / 2,
		"y_q": POUR_ROW * FixedMath.POS_ONE + FixedMath.POS_ONE / 2, "vel_x_q": 0, "vel_y_q": POUR_AIM_Y_Q,
		"substance": CellTestHelpers.WATER, "rate_q": POUR_RATE_Q, "on": on}


static func golden_setup() -> CellTick:
	## The golden scene before its first tick (liquids design 9's T4, "the
	## twin's small full-pipeline scene"; plan Task 16): cauldron(16, 12)
	## with two spigot events queued, the scenes' spigot (pour) on at tick 0
	## in the rim row's centre cell (8, 2) = 40, nozzle (557_056, 163_840),
	## aim (0, 65_536), 524_288 a tick, and the same event off at tick 8. A
	## spigot event is a level (ruling R42), so the applies of ticks 0 to 7
	## hand the solver the spigot on and those ticks' substeps spawn; the
	## nozzle's cell is open air above the pool, the stream's own tail in
	## it stays under half a cell, and ruling R74 cuts no tick (see
	## golden_scene_shape). The run seed is the tick's, 42.
	var t := cauldron(GOLDEN_WIDTH, GOLDEN_HEIGHT)
	t.apply_inputs([pour(0, GOLDEN_NOZZLE_X, true), pour(GOLDEN_OFF_TICK, GOLDEN_NOZZLE_X, false)])
	return t


static func golden_scene() -> CellTick:
	## The golden scene at its hash point (ruling R47): golden_setup run
	## for GOLDEN_TICKS = 20 ticks by run_to_hash_point, so tick_index is
	## 20, the substeps of ticks 0 to 18 have run and those of tick 19 have
	## not. Its state_hash is TestLiquidScenarios.GOLDEN_LIQUIDS, the hash
	## the GPU solver must reproduce bit for bit over the same scene (plan
	## Tasks 18 to 22).
	var t := golden_setup()
	run_to_hash_point(t, GOLDEN_TICKS)
	return t


static func loaded(t: CellTick, leave_out: String = "", vessel: Vessel = null, fresh: LiquidSolver = null) -> CellTick:
	## The save of a tick at its hash point, loaded (exact P6; liquids
	## design 8; rulings R46 and R49), the suites' one loader (Task 16's
	## review, minor 8; Task 22a's, minor 9: the windowed scenarios load
	## onto a device by it): a new CellWorld given the saved world by
	## copy_from; the vessel given (the bridge suite's bare one over its
	## ring world) or, by default, a cauldron's, Vessel.build on the copy;
	## a new CellTick; when the saved tick drives a solver, a new solver,
	## `fresh` (one the caller made and did not set up: a LiquidGpuSolver
	## for a continuation on a device) or, by default, a LiquidTwinSolver,
	## set up on the same size, props and run seed and given the solver's
	## save, and the bridge given its save (which uploads the obstacle mask
	## to the new solver); and the scalars the loader carries: tick_index,
	## run_seed, the heat pass's burner_on, burner_temperature_q and
	## substeps, pending_spigot (the player's setting, outside the hash and
	## the solver's save since ruling R74) and the events not yet due, each
	## a copy. leave_out names one item left as the new tick has it, a
	## case's Break: "burner" (the burner stays off), "substeps" (the heat
	## pass's substeps stay 1), "pending_spigot" (the setting stays off),
	## "pending" (no event is queued), "solver" (the new solver is not
	## given the save) or "bridge" (the bridge is not loaded: no mask is
	## uploaded).
	var w := CellWorld.new(t.world.width, t.world.height)
	w.copy_from(t.world)
	var c := CellTick.new(w, t.props, vessel if vessel != null else Vessel.build(w, CellTestHelpers.IRON))
	if t.solver != null:
		var solver := fresh
		if solver == null:
			solver = LiquidTwinSolver.new()
		solver.setup(w.width, w.height, t.props, t.run_seed)
		if leave_out != "solver":
			solver.load(t.solver.save())
		c.solver = solver
		if leave_out != "bridge":
			c.bridge.load(t.bridge.save(), solver)
	c.tick_index = t.tick_index
	c.run_seed = t.run_seed
	if leave_out != "burner":
		c.heat.burner_on = t.heat.burner_on
		c.heat.burner_temperature_q = t.heat.burner_temperature_q
	if leave_out != "substeps":
		c.heat.substeps = t.heat.substeps
	if leave_out != "pending_spigot":
		c.pending_spigot = t.pending_spigot.duplicate()
	if leave_out != "pending":
		c.pending = t.pending.duplicate(true)
	return c


static func body_of(text: String, head: String) -> String:
	## The source of the function whose line begins with head, up to the
	## next function's line; empty when no line begins with head. For the
	## tests that read an asserting line no run can trip (with
	## TestStaticGuards.findings).
	var from := text.find("\n" + head)
	if from < 0:
		return ""
	var to := text.length()
	var next_heads: Array[int] = [text.find("\nfunc ", from + 1), text.find("\nstatic func ", from + 1)]
	for at in next_heads:
		if at >= 0 and at < to:
			to = at
	return text.substr(from, to - from)


static func liquid_portions(w: CellWorld, cell: int) -> Array[int]:
	## The cell's OWNER_LIQUID portions that are no solute's, in slot
	## order, as [substance, amount, ...]: the world's side of the mirror
	## (design 7.4).
	var a: Array[int] = []
	var base := cell * CellWorld.SLOTS
	for s in range(w.count[cell]):
		var i := base + s
		if w.owner[i] == CellWorld.OWNER_LIQUID and w.solvent[i] == -1:
			a.append_array([w.substance[i], w.amount[i]])
	return a


static func mirror_off(t: CellTick) -> String:
	## The mirror law of design 7.4 at a hash point, read on the twin:
	## after the apply the solver's particles are the cell world's
	## OWNER_LIQUID portions plus the tick's spawn requests, cell for cell
	## and substance for substance, and their energies sum per cell to the
	## liquid's share (CellWorld.liquid_energy_share) plus the requests'
	## energies. It is read per cell and per substance, the amounts summed
	## over a cell's particles of a substance, not slot by slot. It holds
	## at every hash point since ruling R91 (a split's half stays in its
	## particle's cell; before it a half placed across a border broke the
	## law in the two cells at that hash point). "" when it holds in every
	## cell, else the first cell off
	## with both sides, as "cell c: particles {substance: amount} at e, the
	## world and the requests {..} at e".
	return mirror_off_state(t, (t.solver as LiquidTwinSolver).state)


static func mirror_off_state(t: CellTick, s: LiquidState) -> String:
	## mirror_off over a solver's state however it was read: the twin's own
	## (mirror_off), or the one a GPU solver's download_state handed back at
	## the hash point (plan Task 22a: the scenarios at 96x72 on the device).
	## The law and the line it returns are mirror_off's.
	var held := {}
	var held_e := {}
	for i in range(s.live):
		var amount := s.particle(i, LiquidConstants.W_AMOUNT)
		if amount == 0:
			continue
		var cell := s.cell_of_particle(i)
		var sub := s.particle(i, LiquidConstants.W_SUBSTANCE)
		if not held.has(cell):
			held[cell] = {}
			held_e[cell] = 0
		held[cell][sub] = int(held[cell].get(sub, 0)) + amount
		held_e[cell] = int(held_e[cell]) + s.particle(i, LiquidConstants.W_ENERGY)
	var asked := {}
	var asked_e := {}
	for r: Dictionary in t.world.spawn_requests:
		var cell: int = r["cell"]
		var sub: int = r["substance"]
		if not asked.has(cell):
			asked[cell] = {}
			asked_e[cell] = 0
		asked[cell][sub] = int(asked[cell].get(sub, 0)) + int(r["amount"])
		asked_e[cell] = int(asked_e[cell]) + int(r["energy"])
	for cell in range(t.world.cell_count):
		var want: Dictionary = asked.get(cell, {}).duplicate()
		var want_e: int = asked_e.get(cell, 0)
		var portions := liquid_portions(t.world, cell)
		for k in range(0, portions.size(), 2):
			want[portions[k]] = int(want.get(portions[k], 0)) + portions[k + 1]
		if not portions.is_empty():
			want_e += t.world.liquid_energy_share(cell, t.props)
		var got: Dictionary = held.get(cell, {})
		var got_e: int = held_e.get(cell, 0)
		if got != want or got_e != want_e:
			return "cell %d: particles %s at %d, the world and the requests %s at %d" % [cell, str(got), got_e, str(want), want_e]
	return ""


static func hash_point(t: CellTick) -> Dictionary:
	## The identity's left-hand sides at the hash point of the tick just
	## run, the start of the next tick's identity (ruling R34): per
	## substance of the props (ids 1 up) the world's total plus what is
	## handed, and the energy likewise, as {"amounts": {sub: int},
	## "energy": int} for books_hold(t, amounts, energy).
	var amounts := {}
	for sub in range(1, t.props.size()):
		amounts[sub] = CellTestHelpers.total_amount(t.world, sub) + int(t.bridge.ledger.handed.get(sub, 0))
	return {"amounts": amounts, "energy": CellTestHelpers.total_energy(t.world) + t.bridge.ledger.handed_energy}


static func scene_point(t: CellTick) -> Dictionary:
	## The start of the first tick's identity (books_hold, tick_booked) for
	## a scene whose liquid is laid by hand in the twin, in hash_point's
	## shape: per substance of the props (ids 1 up) the world's total plus
	## what the twin's particles hold, and the energy likewise. Before the
	## first build the laid liquid is on the solver's side alone, where a
	## tick's requests stand until the merge returns them.
	var s := (t.solver as LiquidTwinSolver).state
	var amounts := {}
	for sub in range(1, t.props.size()):
		amounts[sub] = CellTestHelpers.total_amount(t.world, sub)
	var energy := CellTestHelpers.total_energy(t.world)
	for i in range(s.live):
		var sub := s.particle(i, LiquidConstants.W_SUBSTANCE)
		amounts[sub] = int(amounts[sub]) + s.particle(i, LiquidConstants.W_AMOUNT)
		energy += s.particle(i, LiquidConstants.W_ENERGY)
	return {"amounts": amounts, "energy": energy}


static func books_hold(t: CellTick, start: Dictionary, start_e: int) -> String:
	## The T2 identity of the bridge (liquids design 7.4; plan Tasks 12, 13
	## and 15b; ruling R34: every ledger is the tick's own and the identity
	## is chained between hash points; ruling R76: the sky takes the
	## solver's matter too) at the hash point of a tick, per substance sub
	## of the tick's props (ids 1 up) and for the energy, every term an
	## integer:
	##   total_amount(world, sub) + handed[sub]
	##     == start[sub] + paint_in[sub] + spigot_in[sub] - gas.ledger.net(sub) - sky_out[sub]
	##   total_energy(world) + handed_energy
	##     == start_e + paint_energy_in + spigot_energy_in - gas.ledger.energy_net() - sky_energy_out
	##        + burner_energy_in - burner_energy_out + boundary_energy_in - boundary_energy_out
	## with start and start_e the previous hash point's left-hand sides
	## (hash_point of the tick before, or at tick 0 the scene's totals plus
	## what the solver holds beyond the world's liquid-owned portions) and
	## every ledger the tick's own: the bridge ledger's inputs (the paint,
	## the spigot), what is handed (the tick's requests and the portions a
	## full cell refused at the build, on the solver's side and not yet
	## back through the merge) and what left by the sky on the solver's
	## side (the merge portions of sky cells, which the build books and
	## the apply removes), the gas ledger's sky figures and the heat pass's
	## four, each pass zeroing its figures at the start of its run and the
	## bridge ledger cleared by the tick before its inputs. Returns "ok",
	## or the first identity that fails as one line with both sides and
	## their terms, the gas pass's as "sky net" and the bridge's as "sky
	## out".
	var ledger := t.bridge.ledger
	var gas := t.gas.ledger
	for sub in range(1, t.props.size()):
		var world_total := CellTestHelpers.total_amount(t.world, sub)
		var handed := int(ledger.handed.get(sub, 0))
		var paint := int(ledger.paint_in.get(sub, 0))
		var spigot := int(ledger.spigot_in.get(sub, 0))
		var net := gas.net(sub)
		var sky := int(ledger.sky_out.get(sub, 0))
		var begin := int(start.get(sub, 0))
		if world_total + handed != begin + paint + spigot - net - sky:
			return "substance %d: world %d + handed %d = %d, expected start %d + paint %d + spigot %d - sky net %d - sky out %d = %d" % [
				sub, world_total, handed, world_total + handed, begin, paint, spigot, net, sky, begin + paint + spigot - net - sky]
	var e_world := CellTestHelpers.total_energy(t.world)
	var e_net := gas.energy_net()
	var e_heat := t.heat.burner_energy_in - t.heat.burner_energy_out + t.heat.boundary_energy_in - t.heat.boundary_energy_out
	var e_expected := start_e + ledger.paint_energy_in + ledger.spigot_energy_in - e_net - ledger.sky_energy_out + e_heat
	if e_world + ledger.handed_energy != e_expected:
		return "energy: world %d + handed %d = %d, expected start %d + paint %d + spigot %d - sky net %d - sky out %d + heat %d = %d" % [
			e_world, ledger.handed_energy, e_world + ledger.handed_energy, start_e, ledger.paint_energy_in,
			ledger.spigot_energy_in, e_net, ledger.sky_energy_out, e_heat, e_expected]
	return "ok"


static func tick_booked(t: CellTick, point: Dictionary, books: PackedStringArray) -> Dictionary:
	## One run_tick with the T2 identity read at its hash point (books_hold,
	## with the bridge's sky term, chained from `point`, a hash_point or a
	## suite's scene point of the same shape): an identity that fails is
	## appended to `books` as a line, "tick N: " and books_hold's. The
	## bridge's ledger books the tick's liquid paint and the spigot; the
	## tick's powder and gas paint enters the world at the input and is
	## booked by the log alone (the cell tick suite's conservation tests
	## read it there), so the amount and the energy of every powder and gas
	## entry the tick logged are added to the start before the identity is
	## read: design 7.4's "the inputs being the paint and the spigot",
	## whole. Returns the tick's hash point, the start of the next tick's
	## identity. The substeps are the caller's.
	var tick := t.tick_index
	var logged := t.inputs.size()
	t.run_tick()
	var amounts: Dictionary = point["amounts"]
	amounts = amounts.duplicate()
	var energy: int = point["energy"]
	for k in range(logged, t.inputs.size()):
		var e: Dictionary = t.inputs[k]
		if String(e["type"]) == "paint" and int(e["owner"]) != CellWorld.OWNER_LIQUID:
			var sub: int = e["substance"]
			amounts[sub] = int(amounts.get(sub, 0)) + int(e["amount"])
			energy += int(e["energy"])
	var held := books_hold(t, amounts, energy)
	if held != "ok":
		books.append("tick %d: %s" % [tick, held])
	return hash_point(t)


static func amounts_by_substance(s: LiquidState) -> PackedInt64Array:
	## Each substance's amount over the live particles, by id (sub_cap
	## entries): the start of the conservation identity books_off forms.
	var out := PackedInt64Array()
	out.resize(s.sub_cap)
	for i in range(s.live):
		var amount := s.particle(i, LiquidConstants.W_AMOUNT)
		if amount != 0:
			out[s.particle(i, LiquidConstants.W_SUBSTANCE)] += amount
	return out


static func outflow_by_substance(s: LiquidState) -> PackedInt64Array:
	## What the state's sums say left the particles, by substance: the
	## escaped sums (escaped_amount[cell * sub_cap + substance]) less what
	## the spigot made (spigot_amount, of the spigot's substance). Both
	## accumulate until clear_escaped (LiquidState).
	var out := PackedInt64Array()
	out.resize(s.sub_cap)
	for at in range(s.escaped_amount.size()):
		if s.escaped_amount[at] != 0:
			out[at % s.sub_cap] += s.escaped_amount[at]
	if s.spigot_amount != 0:
		out[int(s.spigot["substance"])] -= s.spigot_amount
	return out


static func books_off(s: LiquidState, carried: PackedInt64Array, start: PackedInt64Array) -> int:
	## The conservation identity by substance (the settling probe's books,
	## ruling R199 and R200): the first substance whose live amount plus
	## its outflow (outflow_by_substance) plus `carried` (the outflow a
	## caller read before clearing the sums) differs from `start`
	## (amounts_by_substance at the start), or -1 when none does.
	var now := amounts_by_substance(s)
	var out := outflow_by_substance(s)
	for k in range(s.sub_cap):
		if now[k] + out[k] + carried[k] != start[k]:
			return k
	return -1
