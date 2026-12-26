class_name LiquidState
extends RefCounted
## The integer liquid solver's state (liquids design 2026-11-02, section 4;
## exact arithmetic design 2026-10-20): the particle buffer, the staggered
## faces with their accumulators, the per-cell sums and fields, the
## per-cell particle lists, the two changed flags, the substance table,
## the escaped sums, the spigot state with its sums, the boundary
## merge's scratch and the stage work arrays (STAGE_WORK: the settle
## stage's order words, which are no state and have no buffer row), each
## array a
## PackedInt32Array in the layout the GPU buffers use, so the twin
## (src/liquids/twin, one class per stage) and the GLSL stages read the
## same words at the same offsets. State and accessors only: every stage
## is a static run(s) over this. Every stored value fits
## a signed 32-bit word (design B1): set_particle and store assert
## fits_word, since a PackedInt32Array keeps the low 32 bits of a wider int
## and reads them back as another number (2^31 reads -2^31), the wrap the
## GPU would suffer in silence. An unsigned word (an accumulator's or an
## energy sum's low word) is stored as its 32-bit pattern and read back
## signed, which LiquidMath's unsigned-word parameters accept. A
## particle's amount has a range of its own (design 4: 1 to FRAC_ONE, a
## particle never holds more than a cell, 0 being dead; ruling R75 of
## 2026-11-10): set_particle asserts amount_in_range when the word is
## W_AMOUNT and append_particle asserts it on the particle it appends,
## the two places a stage stores an amount (compaction and the solver's
## load move words that were stored under it). So has a particle's sink
## credit, word W_SINK_CREDIT (settling design 2026-11-23, S18 and N9:
## -POS_ONE to POS_ONE; ruling R174): set_particle asserts
## credit_in_range when the word is W_SINK_CREDIT.

const PARTICLE_WORDS := LiquidConstants.PARTICLE_WORDS

var width: int
var height: int
var cell_count: int
## The number of substance ids, CellProps.size() (id 0 the empty one): the
## length of each substance column and the escaped sums' inner dimension.
var sub_cap: int
## The particle pool (design 5; ruling R108 of 2026-11-11): the most
## particle slots the state ever holds, every cell at POOL_SLOTS_PER_CELL,
## the count the boundary's merge holds a cell at or under (capacity_of).
## It is the size of the GPU solver's particle buffer, sized once (exact
## S5), and a law both solvers obey: nothing appends past it. A spawn
## entry is taken while a slot is free and the tail that finds none is
## refused back to the bridge (LiqSpawn), a split happens only while a
## slot is free (LiqMergeSplit), and the spigot's stage asserts its
## substep's particles fit, the tick having cut the rate it hands the
## solver to the room the pool is sure to have (LiqSpigot,
## CellTick._spigot_of_tick). `live` counts the slots in use, dead
## particles included until the boundary's compaction drops them.
const POOL_SLOTS_PER_CELL := LiquidConstants.MERGE_ABOVE
var capacity: int

## The particle buffer: live * PARTICLE_WORDS words at LiquidConstants'
## W_* offsets, the GPU buffer's layout; particle i is words i *
## PARTICLE_WORDS to i * PARTICLE_WORDS + 15.
var particles := PackedInt32Array()
var live := 0

## Faces, POS_ONE per tick, signed. u has (width + 1) * height entries,
## u_index(x, y) = y * (width + 1) + x the face LEFT of cell (x, y), so a
## cell's left face is u_index(x, y) and its right face u_index(x + 1, y).
## v has width * (height + 1), v_index(x, y) = y * width + x the face
## ABOVE cell (x, y), so a cell's top face is v_index(x, y) and its bottom
## v_index(x, y + 1); y grows downward and v is positive downward. u_old
## and v_old are stage 5's copies for the FLIP delta.
var u := PackedInt32Array()
var v := PackedInt32Array()
var u_old := PackedInt32Array()
var v_old := PackedInt32Array()

## Per face, stage 2's accumulators (design B3): Σ vel * weight as two
## words, lo the unsigned low word (its pattern) and hi the signed carry
## word, and w the weight sum at WEIGHT_ONE.
var acc_u_lo := PackedInt32Array()
var acc_u_hi := PackedInt32Array()
var acc_u_w := PackedInt32Array()
var acc_v_lo := PackedInt32Array()
var acc_v_hi := PackedInt32Array()
var acc_v_w := PackedInt32Array()

## Per cell, stage 2's sums: the amount of the liquid and sediment
## particles and of every particle (FRAC_ONE) and the energy (ENERGY_ONE)
## as two words; and the cell's mass sum as two words (FRAC_ONE squared:
## the exact sum of ruling R11 of 2026-11-02, which stage 3c shifts down
## by 20 once per cell into mass). Stage 3b adds to it each gas
## particle's amount * rho_used, rho_used the particle's own density_q
## or, for one at rest in its medium, the medium's (ruling R24 of
## 2026-11-09); a liquid or sediment particle adds nothing there and lays
## its amount in cell_slab_amount, and stage 3c adds the thrust of the
## cell's liquid, fill_liquid * rho_liquid, the slabs taken as stratified
## (S25 of the settling design's amendment 1 of 2026-12-14, which amends
## R24 for liquid and sediment).
var cell_amount_liquid := PackedInt32Array()
var cell_amount_all := PackedInt32Array()
var cell_mass_lo := PackedInt32Array()
var cell_mass_hi := PackedInt32Array()
var cell_energy_lo := PackedInt32Array()
var cell_energy_hi := PackedInt32Array()

## Per cell, stage 2's viscosity sums (design 6.5; ruling R6 of
## 2026-11-02): the sum of amount * viscosity_q over the cell's
## KIND_LIQUID particles as two words (FRAC_ONE squared) and their amount
## sum cell_visc_w (FRAC_ONE), its weight; a bubble or a sediment grain
## adds to neither. Stage 11 divides the sums of a face's two cells, (V_a
## + V_b) / (W_a + W_b), into the face's viscosity, so no per-cell
## quotient is stored.
var cell_visc_lo := PackedInt32Array()
var cell_visc_hi := PackedInt32Array()
var cell_visc_w := PackedInt32Array()

## Per cell per substance, stage 2's amount sum of ruling R23 of 2026-11-09:
## at cell * sub_cap + substance, the summed amount (FRAC_ONE) of the
## cell's live particles of that substance, of every kind, zeroed by stage
## 1 and added by the GPU's atomic adds; stage 3 ranks the cell's entries
## for dominant where the cell holds gas alone (S19, below), and the
## boundary's merge scatter (plan Task 10) is the scratch's other reader.
var cell_sub_amount := PackedInt32Array()

## Per cell per substance, stage 2's amount sum over the cell's condensed
## particles alone (settling amendment 1 of 2026-12-14, 5.1's S19): at
## cell * sub_cap + substance, the summed amount (FRAC_ONE) of the cell's
## live KIND_LIQUID and KIND_SEDIMENT particles of that substance, beside
## cell_sub_amount, which sums every kind and does not change. Zeroed by
## stage 1 and added by stage 2; stage 3 ranks a cell's entries for
## dominant where the cell holds any liquid or sediment. An entry is at
## most cell_sub_amount's and a cell's entries sum to its
## cell_amount_liquid, so each is a word. Scratch of the substep like the
## fills: in neither the hash nor the save.
var cell_sub_condensed := PackedInt32Array()

## Per cell, stage 2's sum of the liquid at rest (settling amendment 1 of
## 2026-12-14, 5.3's S21): the summed amount (FRAC_ONE) of the cell's live
## KIND_LIQUID and KIND_SEDIMENT particles whose velocity is under
## QUIET_SPEED_Q in magnitude on both axes, taken with the cell's other
## sums: zeroed by stage 1 and added by stage 2. It is at most
## cell_amount_liquid, a word (N10). Its one reader is stage 3c's
## LiqDensity.air_pressure, in a cell typed AIR. Scratch of the substep
## like the fills: in neither the hash nor the save.
var rest_liquid := PackedInt32Array()

## Per cell per substance, stage 3b's slab bank (settling amendment 1 of
## 2026-12-14, 5.5's S25 and its call C23): at cell * sub_cap + substance,
## the amount (FRAC_ONE) of the cell's liquid and sediment that lies in
## that substance's slab. A live KIND_LIQUID or KIND_SEDIMENT particle
## adds its amount to its own substance's entry where it is of the cell's
## leading substance or the support rule holds it
## (LiqBuoyancy.rests_in_medium), and to the leading substance's entry
## where nothing holds it; a gas particle adds nothing. Zeroed by stage 1
## and added by stage 3b (LiqMass, the GPU's atomic adds); stage 3c
## (LiqDensity) gathers a cell's entries in slab_order and forms the
## density of the cell's liquid from them. A cell's entries sum to its
## fill_liquid, so each is a word (N15). Scratch of the substep like the
## fills: in neither the hash nor the save.
var cell_slab_amount := PackedInt32Array()

## Per cell, the fields stages 3 and 3c derive and the later stages read:
## fill_liquid and fill_all (FRAC_ONE, design 4's two fills; stage 3),
## mass (FRAC_ONE, the mass sum shifted once; stage 3c), rho (FRAC_ONE,
## mass over fill_all), inv_rho (2^36 / rho, design B4), type (TYPE_AIR,
## TYPE_FLUID or TYPE_WALL; all stage 3c's), dominant (stage 3's, the
## cell's leading substance: the id with the largest cell_sub_condensed
## entry where the cell holds any liquid or sediment, with the largest
## cell_sub_amount entry where it holds gas alone, the lower id on a tie,
## 0 for a cell with no amount: the medium stage 13b measures a particle's
## buoyancy against, ruling R23 as amendment 1's S19 amends it); the
## obstacle mask
## (1 for a wall cell, uploaded by the boundary); the divergence of stage
## 7; the pressure p, state between substeps and ticks (in the save and
## the hash), and its Jacobi partner p_next.
var fill_liquid := PackedInt32Array()
var fill_all := PackedInt32Array()
var mass := PackedInt32Array()
var rho := PackedInt32Array()
var inv_rho := PackedInt32Array()
var type := PackedInt32Array()
var dominant := PackedInt32Array()
var obstacle := PackedInt32Array()
var div := PackedInt32Array()
var p := PackedInt32Array()
var p_next := PackedInt32Array()

## Per cell, the pressure a cell typed AIR presses with on the FLUID cells
## beside it, under it and above it (settling amendment 1 of 2026-12-14,
## 5.3's S22: its p_a): ((rest_liquid * GRAVITY_SUBSTEP_Q) <<
## INV_RHO_SHIFT) / FLUID_FILL_Q / inv_rho for an AIR cell that holds
## liquid at rest and is borne (the cell below it an obstacle, outside
## the grid or FLUID), 0 for every other cell (LiqDensity.air_pressure).
## Written for every cell by a second walk at the end of stage 3c, after
## every type is written, and read by stages 8 and 9 as the fixed side of
## the solve where the side was 0. The AIR cell has no equation and its
## p word stays 0: this is not state between substeps, and is in neither
## the hash nor the save.
var p_air := PackedInt32Array()

## The per-cell particle lists of LiqCellLists: cell c's particles are
## cell_particles[cell_start[c] .. cell_start[c + 1]) in ascending index
## order; cell_start has cell_count + 1 entries, cell_particles live.
var cell_start := PackedInt32Array()
var cell_particles := PackedInt32Array()

## The changed flags (design 6.4; rulings R17 of 2026-11-02 and R18 of
## 2026-11-09): two, used in
## turn; flag is the index of the one the current substep writes, which
## LiqClear zeroes at the substep's start, and the other holds the
## previous substep's verdict. The flag is a motion flag, set where motion
## state that crosses substeps changes, and nowhere else: by set_particle
## when a new motion word (MOTION_WORD_MASK: the position, the velocity,
## the substance, the kind, the amount, the carries and the sink credit)
## differs from the stored one, never for the energy or the solute words
## (R18: energy and solutes ride on the particles and feed nothing in the
## motion, a liquid's density being its data value at every temperature,
## design 2, so the boundary's SET_ENERGY, SCALE_SOLUTE and ADD_SOLUTE
## edits leave the flag clear by construction and a heated pool at rest
## stays asleep, while REMOVE changes an amount and sets it), and by
## LiqJacobi's stores of p, judged over the whole solve: from the second
## sweep on where a store differs from the value it overwrites, and on an
## odd count at the last sweep where it differs from the value read: a
## solve sets it when it ends on a field other than the one it began with
## (LiqJacobi's header gives the rule).
## The scratch arrays (the faces and their accumulators, u_old and
## v_old, the cell sums, cell_sub_amount, cell_sub_condensed,
## rest_liquid, cell_slab_amount, the merge scratch, the fills, mass,
## rho, inv_rho, type, dominant, p_air, div, p_next) never set it: they
## are recomputed from the particles and p every substep; nor do the
## stage work arrays (STAGE_WORK), which a stage writes and clears
## within its own run. A substep is a
## pure function of the particles, p, the obstacle mask, the substance
## table and the spigot state, so unchanged particles and p give an
## identical substep, and a substep that left its flag clear mapped the
## state to itself: the driver (LiquidTwinSolver.run_substeps) skips the
## next one exactly (exact P5) unless the boundary woke it.
var changed := PackedInt32Array([0, 0])
var flag := 0

## The motion words of ruling R18 as a bit per W_* offset: bits 0 to 6 (the
## position, the velocity, the substance, the kind, the amount), 12 and 13
## (the carries) and 14 (the sink credit: it crosses substeps and feeds the
## settle stage, R18's own test of a motion word; settling design
## 2026-11-23, 6.1), 0x707F = 28_799; the energy (7), the four solute words
## (8 to 11) and the reserved word (15) are not motion. The grid include's
## copy (liquid_grid.glslinc) moved with this one (ruling R177), which
## test_liquid_shaders.gd's shaders_stage_texts_agree holds.
const MOTION_WORD_MASK := ((1 << LiquidConstants.W_POS_X) | (1 << LiquidConstants.W_POS_Y)
	| (1 << LiquidConstants.W_VEL_X) | (1 << LiquidConstants.W_VEL_Y)
	| (1 << LiquidConstants.W_SUBSTANCE) | (1 << LiquidConstants.W_KIND) | (1 << LiquidConstants.W_AMOUNT)
	| (1 << LiquidConstants.W_CARRY_X) | (1 << LiquidConstants.W_CARRY_Y) | (1 << LiquidConstants.W_SINK_CREDIT))

## The substance table the GPU uploads, sub_cap entries indexed by id:
## density_q, viscosity_q and heat_capacity_q (FRAC_ONE), CellProps'
## columns.
var substance_density := PackedInt32Array()
var substance_viscosity := PackedInt32Array()
var substance_capacity := PackedInt32Array()

## The order in which a cell's slabs lie (settling amendment 1 of
## 2026-12-14, 5.5's S25, step 2, and its call C21): the sub_cap substance
## ids by density_q falling, the lower id first on a tie, so that the
## first id whose slab a cell holds is its lowest slab. Formed once with
## the table (set_substance_table), a buffer beside the table's columns;
## stage 3c walks a cell's slab bank in it. An id no particle carries (a
## density_q of 0 among them) has its place at the order's end like any
## other and no slab in any cell. It is a function of the table alone:
## neither state nor scratch, in neither the hash nor the save.
var slab_order := PackedInt32Array()

## The escaped sums (design 7.2, 7.5): per cell per substance, at cell *
## sub_cap + substance, the amount (FRAC_ONE) and energy (ENERGY_ONE, two
## words) of the gas particles stage 15 converted at the free surface.
## They accumulate over the tick's substeps, so LiqClear leaves them; the
## boundary's readback (plan Task 10) copies them and calls clear_escaped
## (ruling R9 of 2026-11-02).
var escaped_amount := PackedInt32Array()
var escaped_energy_lo := PackedInt32Array()
var escaped_energy_hi := PackedInt32Array()

## The spigot state (design 6.7; P6: saved with its carry): on, the nozzle
## (x_q, y_q) at POS_ONE, the aim (vel_x_q, vel_y_q) at POS_ONE per tick,
## the substance id, rate_q the amount per tick at FRAC_ONE and carry the
## remainder of the per-substep division (under SUBSTEPS_PER_TICK),
## which LiqSpigot reads and writes; the boundary's apply sets the other
## seven from the tick's event. The spigot sums (design 7.2): the amount
## and energy the spigot spawned during the tick's substeps, accumulated
## by LiqSpigot and, like the escaped sums, zeroed by clear_escaped after
## the readback (ruling R9), never by a stage.
var spigot: Dictionary = {"on": false, "x_q": 0, "y_q": 0, "vel_x_q": 0, "vel_y_q": 0,
	"substance": 0, "rate_q": 0, "carry": 0}
var spigot_amount := 0
var spigot_energy := 0

## The boundary merge's scratch (design 7.2; plan Task 10): per cell per
## substance per kind, at merge_index(cell, substance, kind) = (cell *
## sub_cap + substance) * MERGE_KINDS + kind (the three kinds KIND_LIQUID,
## KIND_GAS, KIND_SEDIMENT, 0 to 2), the amount sum (FRAC_ONE, one word: a
## liquid portion, whose stated bound is CellWorld.PORTION_MAX_Q, 2^25
## quanta; a sum above the bound is kept whole, for the bridge's build to
## report, and the word itself holds 2^31, where the store's assert
## stands; rulings R65 and R135 of 2026-11-12), the energy sum as two
## words (B3: a portion's energy passes 2^32 well inside the bound), the
## particle count, and the solute sums, the first-seen solute ids
## merge_solute_a and merge_solute_b with the amount sums of the
## particles carrying each.
## LiqMerge zeroes the scratch at its start (a readback may follow a
## readback with no substep between, design 6.4), scatters every live
## particle into it (the GPU's atomic adds, exact S4) and compacts each
## cell's non-empty keys in id order into the readback's slots. Scratch,
## never state: neither the hash nor the save covers it.
const MERGE_KINDS := 3
var merge_amount := PackedInt32Array()
var merge_energy_lo := PackedInt32Array()
var merge_energy_hi := PackedInt32Array()
var merge_count := PackedInt32Array()
var merge_solute_a := PackedInt32Array()
var merge_solute_amt_a := PackedInt32Array()
var merge_solute_b := PackedInt32Array()
var merge_solute_amt_b := PackedInt32Array()

## The stage work arrays (settling amendment 3 of 2026-12-26, 5.2's S26;
## its plan's decision 1 and ruling R406): a stage's working memory that
## lives in the state so that the stage's two passes meet in it, named
## here because it is not state. The rule of an array named in STAGE_WORK:
## it is all zero whenever no stage is running (the stage that writes it
## clears what it wrote before it ends), and it is in no hash, no save, no
## upload, no download and no parity compare; it is no row of
## LiquidGpuFrame.buffer_rows, and the device holds its own buffer of the
## same name as a row of LiquidGpuFrame.non_state_rows from the task that
## builds the stage there. The guard gpu_buffer_rows_cover_state
## (test_liquid_gpu_frame.gd) takes a member named here as accounted for
## and fails on a name that is no PackedInt32Array of the state or is
## also a buffer row.
##
## settle_orders: the order words of the settle stage's flat law, for one
## phase: SETTLE_ORDER_WORDS = 6 words a particle slot of the pool, slot
## i's at i * SETTLE_ORDER_WORDS, at LiqSettleOrders' offsets (the op
## bits, a share's amount, its energy, its two solute parts, the sink
## pace's gain), the device's layout. The phase's plan writes them, one
## thread a pair of cells; its apply (LiqSettleApply) carries each
## particle's order out and clears the slot. Sized once, by the capacity.
const STAGE_WORK: PackedStringArray = ["settle_orders"]
var settle_orders := PackedInt32Array()


func _init(p_width: int, p_height: int, p_sub_cap: int) -> void:
	width = p_width
	height = p_height
	cell_count = width * height
	sub_cap = p_sub_cap
	capacity = capacity_of(width, height)
	var u_count := (width + 1) * height
	var v_count := width * (height + 1)
	u = _zeros(u_count)
	v = _zeros(v_count)
	u_old = _zeros(u_count)
	v_old = _zeros(v_count)
	acc_u_lo = _zeros(u_count)
	acc_u_hi = _zeros(u_count)
	acc_u_w = _zeros(u_count)
	acc_v_lo = _zeros(v_count)
	acc_v_hi = _zeros(v_count)
	acc_v_w = _zeros(v_count)
	cell_amount_liquid = _zeros(cell_count)
	cell_amount_all = _zeros(cell_count)
	cell_mass_lo = _zeros(cell_count)
	cell_mass_hi = _zeros(cell_count)
	cell_energy_lo = _zeros(cell_count)
	cell_energy_hi = _zeros(cell_count)
	cell_visc_lo = _zeros(cell_count)
	cell_visc_hi = _zeros(cell_count)
	cell_visc_w = _zeros(cell_count)
	cell_sub_amount = _zeros(cell_count * sub_cap)
	cell_sub_condensed = _zeros(cell_count * sub_cap)
	rest_liquid = _zeros(cell_count)
	cell_slab_amount = _zeros(cell_count * sub_cap)
	fill_liquid = _zeros(cell_count)
	fill_all = _zeros(cell_count)
	mass = _zeros(cell_count)
	rho = _zeros(cell_count)
	inv_rho = _zeros(cell_count)
	type = _zeros(cell_count)
	dominant = _zeros(cell_count)
	obstacle = _zeros(cell_count)
	div = _zeros(cell_count)
	p = _zeros(cell_count)
	p_next = _zeros(cell_count)
	p_air = _zeros(cell_count)
	cell_start = _zeros(cell_count + 1)
	substance_density = _zeros(sub_cap)
	substance_viscosity = _zeros(sub_cap)
	substance_capacity = _zeros(sub_cap)
	slab_order = _zeros(sub_cap)
	escaped_amount = _zeros(cell_count * sub_cap)
	escaped_energy_lo = _zeros(cell_count * sub_cap)
	escaped_energy_hi = _zeros(cell_count * sub_cap)
	var merge_entries := cell_count * sub_cap * MERGE_KINDS
	merge_amount = _zeros(merge_entries)
	merge_energy_lo = _zeros(merge_entries)
	merge_energy_hi = _zeros(merge_entries)
	merge_count = _zeros(merge_entries)
	merge_solute_a = _zeros(merge_entries)
	merge_solute_amt_a = _zeros(merge_entries)
	merge_solute_b = _zeros(merge_entries)
	merge_solute_amt_b = _zeros(merge_entries)
	settle_orders = _zeros(LiquidConstants.SETTLE_ORDER_WORDS * capacity)


func set_substance_table(props: CellProps) -> void:
	## Fills the three substance columns from CellProps' quanta columns,
	## id by id (props.size() must be sub_cap, asserted): the one table
	## construction the twin solver's setup and the test fixture share, so
	## the two agree. Each quantum is asserted to fit a word (B1): the
	## columns are PackedInt64Array and the GPU's table holds words. A
	## solver's setup comes here only with a table LiquidTableRange took,
	## which holds every figure of every row to its word first (ruling
	## R148 of 2026-11-12), so no store here stops a setup. Then forms
	## slab_order from the densities stored (S25's order of slabs: the ids
	## by density_q falling, the lower id first on a tie), once for the
	## table and not each substep: the ids are taken in rising order and
	## each is set after every id placed before it that is at least as
	## dense, an insertion that compares densities and divides nothing,
	## so an unused id's 0 is a density like another.
	assert(props.size() == sub_cap, "LiquidState.set_substance_table: props.size() is not sub_cap")
	for id in range(sub_cap):
		store(substance_density, id, props.density_q[id])
		store(substance_viscosity, id, props.viscosity_q[id])
		store(substance_capacity, id, props.heat_capacity_q[id])
	for id in range(sub_cap):
		var at := id
		while at > 0 and substance_density[slab_order[at - 1]] < substance_density[id]:
			slab_order[at] = slab_order[at - 1]
			at -= 1
		slab_order[at] = id


static func capacity_of(p_width: int, p_height: int) -> int:
	## The particle slots of a p_width by p_height grid, every cell at
	## POOL_SLOTS_PER_CELL: the one definition of the pool's size, which the
	## state holds as `capacity` and the GPU solver sizes its particle
	## buffer by (LiquidGpuFrame.capacity_of is this function).
	return p_width * p_height * POOL_SLOTS_PER_CELL


func free_slots() -> int:
	## The particle slots the pool has left, capacity - live, never below 0
	## (a state laid by hand past the pool has none): what a spawn, a split
	## and the spigot ask before they append (ruling R108).
	return maxi(0, capacity - live)


static func fits_word(value: int) -> bool:
	## The guard of every store (design B1): whether value fits a signed
	## word, [-2^31, 2^31). A store of anything else into a PackedInt32Array
	## would keep its low 32 bits and read back a different number, the
	## wrap the GPU suffers, so set_particle and store assert this instead.
	return LiquidMath.fits_i32(value)


static func amount_in_range(value: int) -> bool:
	## The guard of a particle's amount (design 4's per-particle table;
	## ruling R75): whether value is 0 to FRAC_ONE. A live particle holds
	## 1 to FRAC_ONE, never more than a cell, and 0 is a dead one that
	## compaction drops. The energy rows of the table lean on it (a
	## particle's energy is at most a cell's) and so does every stage that
	## moves a particle from cell to cell: one hop changes a cell by at
	## most a cell. set_particle and append_particle assert this where an
	## amount is stored.
	return value >= 0 and value <= FixedMath.FRAC_ONE


static func credit_in_range(value: int) -> bool:
	## The guard of a particle's sink credit (word W_SINK_CREDIT; settling
	## design 2026-11-23, S18 and N9; ruling R174, the range's one
	## predicate): whether value is -POS_ONE to POS_ONE, both ends in.
	## set_particle asserts it where word 14 is stored, as it asserts
	## amount_in_range for the amount.
	return value >= -FixedMath.POS_ONE and value <= FixedMath.POS_ONE


static func store(arr: PackedInt32Array, i: int, value: int) -> void:
	## A grid store with the guard of B1: arr[i] = value after the assert
	## that value fits a signed word. The stages store every derived value
	## through this; an unsigned low word, which LiquidMath returns as a
	## word by construction, is stored directly as its pattern.
	assert(fits_word(value), "LiquidState.store: the value does not fit int32")
	arr[i] = value


func particle(i: int, word: int) -> int:
	## The word at offset word (a W_* constant) of particle i.
	return particles[i * PARTICLE_WORDS + word]


func set_particle(i: int, word: int, value: int) -> void:
	## Stores value at offset word of particle i after the assert that it
	## fits a signed word (B1), and sets changed[flag] when the value
	## differs from the stored word and the word is a motion word
	## (MOTION_WORD_MASK; design 6.4; rulings R17 and R18): the particle
	## buffer is state between substeps, so a changed motion word is a
	## changed substep; a store of the word already there is not, and
	## neither is a store of the energy or a solute word, which the motion
	## never reads. An amount (word W_AMOUNT) is asserted to be 0 to
	## FRAC_ONE as well (amount_in_range, ruling R75), and a sink credit
	## (word W_SINK_CREDIT) -POS_ONE to POS_ONE (credit_in_range, ruling
	## R174).
	assert(fits_word(value), "LiquidState.set_particle: the value does not fit int32")
	assert(word != LiquidConstants.W_AMOUNT or amount_in_range(value),
		"LiquidState.set_particle: the amount is outside its range, 0 to FRAC_ONE")
	assert(word != LiquidConstants.W_SINK_CREDIT or credit_in_range(value),
		"LiquidState.set_particle: the sink credit is outside its range, -POS_ONE to POS_ONE")
	var at := i * PARTICLE_WORDS + word
	if particles[at] != value:
		particles[at] = value
		if (MOTION_WORD_MASK >> word) & 1 == 1:
			changed[flag] = 1


func append_particle(words: PackedInt32Array) -> int:
	## Appends a particle given as its PARTICLE_WORDS words (asserted) and
	## returns its index, the old live count; the caller has already packed
	## the words, so their fit is the caller's (LiquidTestHelpers.add
	## asserts it before packing). The particle's amount is asserted to be
	## 0 to FRAC_ONE (amount_in_range, ruling R75): a spawn, the spigot and
	## a split store their amounts here.
	assert(words.size() == PARTICLE_WORDS, "LiquidState.append_particle: not PARTICLE_WORDS words")
	assert(amount_in_range(words[LiquidConstants.W_AMOUNT]),
		"LiquidState.append_particle: the amount is outside its range, 0 to FRAC_ONE")
	particles.append_array(words)
	live += 1
	return live - 1


func u_index(x: int, y: int) -> int:
	## The u face at column x (0 to width) of row y: the face left of cell
	## (x, y) and right of cell (x - 1, y).
	return y * (width + 1) + x


func v_index(x: int, y: int) -> int:
	## The v face at row y (0 to height) of column x: the face above cell
	## (x, y) and below cell (x, y - 1).
	return y * width + x


func merge_index(cell: int, substance: int, kind: int) -> int:
	## The merge scratch's entry for (cell, substance, kind): (cell *
	## sub_cap + substance) * MERGE_KINDS + kind, the substance column of
	## cell_sub_amount's layout widened by the kind.
	return (cell * sub_cap + substance) * MERGE_KINDS + kind


func cell_of_particle(i: int) -> int:
	## The cell holding particle i, (pos_y >> POS_SHIFT) * width + (pos_x >>
	## POS_SHIFT): the positions are non-negative, so the shifts are floors
	## (B5 forbids only the shift of a negative value).
	var base := i * PARTICLE_WORDS
	var cx := particles[base + LiquidConstants.W_POS_X] >> FixedMath.POS_SHIFT
	var cy := particles[base + LiquidConstants.W_POS_Y] >> FixedMath.POS_SHIFT
	return cy * width + cx


func clear_escaped() -> void:
	## Zeroes the escaped sums and the spigot sums, once per tick after the
	## boundary's readback has copied them (design 7.2; ruling R9): both
	## accumulate over the tick's substeps, which is why LiqClear leaves
	## them alone; no stage calls this.
	escaped_amount.fill(0)
	escaped_energy_lo.fill(0)
	escaped_energy_hi.fill(0)
	spigot_amount = 0
	spigot_energy = 0


static func _zeros(n: int) -> PackedInt32Array:
	## A new array of n zeros.
	var a := PackedInt32Array()
	a.resize(n)
	return a
