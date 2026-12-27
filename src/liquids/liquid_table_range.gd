class_name LiquidTableRange
extends RefCounted
## The range check of a substance table for the liquid solvers (liquids
## design 2026-11-02, section 4; exact arithmetic design 2026-10-20, 4.3
## and 4.5; rulings R65, R109, R135, R147, R148 and R152 of the plan's
## ledger, 2026-11-12): whether the solver's stages and the arithmetic of
## a liquid portion can carry every substance of a CellProps table. A table
## they cannot carry is refused where a solver takes it by setup, on the
## twin and on the GPU solver alike (their setup asks fault and takes no
## table that has one), and the registry's data is held to the same check
## by the ceiling rule's test (substance_energy_ceiling), so that it
## fails as data, before any solver sees it. A pure question over the
## props: no state, no device, no solver. Setup is the one road the check
## stands on: a state written up to a GPU solver (upload_state) or
## assigned to a twin by hand carries its own three columns and is not
## asked; that road is the test harness's (the parity suites, and the GPU
## solver's own twin over a state it read back), and no production
## caller hands a solver a table by it. And the check reads one substance
## at a time: what two make together, a light gas under a dense liquid,
## no term states (the density's term says what it does not hold).
##
## What is read, in this order, the first fault of a substance being the
## one named.
##
## Of every row of the table, a solid's among them: each figure a solver
## stores fits its word. LiquidState.set_substance_table stores the
## density_q, the viscosity_q and the heat_capacity_q of every id in
## signed words and asserts each (the device's table is words), so a
## figure outside [-2^31, 2^31 - 1] in any row would stop the setup after
## the check had passed: it is refused here first, in that order of the
## three. (The empty id's row is zeros by construction and faults leaves
## it out.)
##
## Then of a substance a solver may hold as a particle. A solver holds a
## particle of a liquid-phase substance (KIND_LIQUID), of a powder-phase
## one (sediment) and of a gas-phase one (a bubble): the kind is the
## phase's (ruling R51, LiquidBridge.kind_agrees, which the build asserts
## of every merge portion), and a solid-phase substance is never a
## particle. Of those three phases:
##   - density_q above 0. Stage 13b divides the buoyant force by the
##     larger of a particle's density and its medium's
##     (LiqBuoyancy._quantum) for a particle of any kind; at a density of
##     0 the twin stopped on an assert in the middle of a run and the
##     device stored a quotient of its own (ruling R109).
##   - density_q at least DENSITY_MIN_Q = 131, the edge of the words one
##     substance alone can pass: stage 3c's inverse density and stage 8's
##     divisor and products (rulings R148 and R152). A cell's
##     density is rho = floor(m * 2^20 / fill) with m = (sum of amount *
##     the density loaded) >> 20, the one floor of stage 3c: for a cell of
##     particles of density d it is as low as about d / 2 where m is 1,
##     and d - 2 at the least in a FLUID cell (fill at least 2^19). Two
##     words lean on it. Stage 3c stores inv_rho = 2^36 / rho in a
##     signed word, which wants rho at least 33 (2^36 / 32 is 2^31): d =
##     65 reads 32 (a particle of 31_776 quanta) and d = 66 never under
##     33, so that edge is 66. Stage 8 divides by the sum of a FLUID
##     cell's four weights, each an inv_rho of a FLUID cell or the mean of
##     two, and the divisor of a division by orientation is a positive
##     signed word (LiquidMath.div_oriented_i64 asserts it and the GLSL
##     takes an int): an inv_rho at most (2^31 - 1) / 4 = 536_870_911, so
##     rho at least 129 in a FLUID cell (inv_rho 532_709_121, four of them
##     2_130_836_484); d = 130 reads 128 there (a particle of 528_353
##     quanta, inv_rho 2^29, four of them 2^31, on which the twin stops
##     forty times a substep) and d = 131 never under 129. The larger
##     edge stands: 131 (125 ppm of density). The same edge keeps the
##     solve's four products of a weight and a pressure word inside 64
##     signed bits (4 * 2^29 * 2^31 is 2^62).
##     What the edge does not hold (ruling R152; R148's reason, that
##     steam's weight is only today's data, is withdrawn). Stage 9 takes
##     from a face its weight times the difference of two pressures over
##     2^16, and stage 11 sums five faces into its Laplacian; each is a
##     signed word, and both lean on the lightest weight carried times
##     the pool's pressure (liquids design B4). A FLUID cell at rho 129
##     beside an AIR cell may hold a pressure of 264_192 at the most
##     before the face's change passes its word, about the hydrostatic
##     pressure under six rows of mercury (44_230 a row); at steam's
##     weight, 109_600_441, it is 1_284_096, about 29 rows, and a full
##     vessel is 72 deep. That is a condition on the lightest gas and
##     the densest liquid together, the pool's depth and the cells'
##     fill, which no term of one substance states. Seen on the twin
##     (the source review of the safety item's fix round): the fixture's
##     mercury, six wide and 6 or 10 rows deep in a walled box, at rest,
##     then one or two of its cells made a gas where they are and 240
##     substeps run, 16 runs a gas. A gas at density_q 131 stops 6 runs
##     (the earliest 16 substeps after the pocket was made; the largest
##     face 55 percent of a word), at 262 it stops 7 (81 percent), at
##     419 it stops 1 (32 percent), and the fixture's steam, 629, none
##     (18 percent). The stops are stage 11's Laplacian past its word,
##     on the faces stage 9 left; in water the same pockets run. From
##     pools laid cold, 24 runs each, the gas at 131 stops 7 and steam
##     itself 1. Nothing holds that condition today: the twin stops on
##     its assert, and the device, which forms that sum in one word,
##     keeps the low word. So 131 is not the least a gas may weigh to be
##     carried under a dense liquid, and lowering the edge would move it
##     the wrong way. The condition is B4's, which the settling design
##     (2026-11-23, 7.4) keeps open: it removed the one term by which
##     over-fill entered the pressure and measured nothing that could
##     state the bound. Its probe is the settling probe's set pockets
##     (risk 9), a record: in 100 ticks the twin stops in 1 of the 40
##     fixtures under the flat law, in 2 under the first
##     (tests/perf/liquids/settling/REPORT.md, "The gas pockets to 100
##     ticks").
##   - heat_capacity_q not negative (a negative capacity would pass as a
##     small product). A heat capacity of 0 is in range (such a substance
##     carries no energy and divides nothing).
##   - a liquid's viscosity_q not negative. Stage 2 sums amount *
##     viscosity_q over a cell's KIND_LIQUID particles and stage 11
##     asserts that the sum is not negative (LiqViscosity.face_viscosity),
##     where the twin stopped on a liquid authored below 0. A powder's or
##     a gas's viscosity is read by no stage (ruling R6) and is held to
##     its word alone.
##   - a liquid's viscosity_q at most VISCOSITY_MAX_Q = 3 * FRAC_ONE =
##     3_145_728, the stability edge of stage 11's explicit scheme
##     (ruling R152 of 2026-11-12). The stage adds visc_face * laplacian
##     / (VISC_RATE_DEN * FRAC_ONE) to a face, the divisor 12_582_912
##     and visc_face the amount-weighted mean of the liquids'
##     viscosity_q on the face's two sides, so at most the largest in
##     the table: the coefficient a substep is visc_face / 12_582_912,
##     and the five-point scheme is stable while it is at most 1 /
##     4. The edge itself is carried: at exactly a quarter a face's new
##     value is the mean of its four neighbours, the last coefficient at
##     which it stays within the range of the faces around it, and the
##     scheme's most contrary mode, a face of u among four of -u, turns
##     over to -u at its own size; one quantum past the edge that mode
##     grows. What the term keeps out is the stage's own quotient past
##     its word. Seen on the twin (the same review): pools of a liquid
##     of water's density and heat capacity, six wide in a walled box 8
##     by 10 or 14, with one or two cells of packed steam, 24 runs a
##     viscosity, 120 substeps. None stops at water's own viscosity, at
##     3 or at 12 FRAC_ONE; 1 stops at 100 (the earliest in substep 17,
##     counted from 0), 16 at 700 and 16 at 1000 (substep 2), 4 at the
##     word's top; every one of the 435 asserts is the quotient's own,
##     div_oriented_i64(visc * laplacian, RATE_DEN) in LiqViscosity.run,
##     where the device would go on with a wrong word in silence. The
##     arithmetic's own figure is 12 FRAC_ONE and not this edge: at or
##     under it the quotient is at most the Laplacian, itself a word,
##     whatever the faces are; past it the quotient passes a word from a
##     Laplacian of 12 * 2^31 / v, v the viscosity in FRAC_ONE (at 700
##     it holds to 36_814_005 and is passed from 36_814_006), which the
##     faces beside a steam pocket reach in an ordinary pool at an
##     ordinary fill. A pool of one liquid alone does not: the golden
##     pour ran without an error line at every viscosity up to the
##     word's top, and the fix round before this one took that scene for
##     the stage's range (its reading under ruling R148 c). Between 3
##     and 12 the quotient's word holds and the scheme does not, and the
##     store of the new face can pass a word (ruling R155 of 2026-11-15,
##     the re-review of that round: a kept face at -1_500_000_000 among
##     four at -1_750_000_000 has a Laplacian of -1_000_000_000 and at 9
##     FRAC_ONE a quotient of -750_000_000, both words, and its new
##     value, -2_250_000_000, is none: past a quarter the face's own
##     weight is negative, so the sum can leave the range of the faces
##     read). 3 is the one edge at which the quotient and the new face
##     are both words wherever the Laplacian is one, and a liquid the
##     scheme cannot carry stably is refused by name rather than run
##     wrong in silence. The registry's liquids stand at 157_286 to
##     734_003, under 0.75 FRAC_ONE. A liquid more viscous than the edge
##     wants a law (an implicit step), which no design has yet taken
##     up (the settling design, 2026-11-23, C7).
##   - a portion at the bound weighs inside a signed word: (PORTION_MAX_Q
##     * density_q) >> FRAC_SHIFT, 32 * density_q, at most 2^31 - 1, so
##     density_q at most 67_108_863, 64 waters less a quantum. This is
##     the term of the solver's cell mass, one word (LiqDensity: the
##     twin's store asserts, the device's shift keeps the low word).
##     Stage 3b weighs each gas particle of a cell at its own density or,
##     where the cell's majority or the support rule carries it, at the
##     density of the cell's dominant substance (LiqMass, ruling R24),
##     which is a substance of that cell's own particles; stage 3c weighs
##     the cell's liquid and sediment, fill_liquid of it, at rho_liquid,
##     the density of its slabs taken as stratified (LiqDensity, S25 of
##     the settling design's amendment 1), which lies between the lightest
##     and the densest slab's density_q, each slab a substance of the
##     cell's own particles (bound N15, asserted): a cell's mass is at
##     most its whole fill, every key together, times the largest
##     density_q among the substances in it. So with this term a cell
##     whose whole liquid fill is at or under the bound weighs inside the
##     word whatever its mix, and the term says nothing of a cell whose
##     fill is above the bound, for which no portion need be above it
##     (ruling R147): the bridge's build measures each open cell's whole
##     fill and says so, at the tick's boundary; between two boundaries
##     nothing measures a cell, the twin stops on the store's assert and
##     the device keeps the low word. With the registry as it stands the
##     word holds to 159_072_862 quanta of fill, 151.7 cells, in a
##     mercury-dominant cell and is passed from 159_072_863. The physical
##     bound on a cell's fill is the settle stage's (the settling design,
##     2026-11-23, 7.4): it bounds what a pool keeps, at rest a cell and
##     a particle except inside a region closed by obstacles that holds
##     more than its room (gate H4's own verdict there, its amendment 1's
##     C14: odd:sealed rests with its fullest cell at 1_184_192 quanta,
##     tests/perf/liquids/settling/logs/amendment3/h9/odd.log), and no
##     law caps what advection carries in: while a pour runs, the bound
##     read at every tick's end is its amendment 3's C33, a gate
##     (1_310_976 quanta on the probe's one-liquid pours), and the fills
##     inside a tick are read by no gate (up to 1_696_102 quanta in water
##     poured onto mercury, the largest over that pour's worst ticks
##     under the flat law:
##     tests/perf/liquids/settling/logs/amendment3/pour2_trace/README.md).
##     The fullest cell at a tick's end on the record of h9 held
##     3_315_788 quanta
##     (tests/perf/liquids/settling/logs/amendment3/readings/fullest.txt).
##     CellWorld.mass_of is the same chain for one portion.
##   - density_q * heat_capacity_q under PRODUCT_LIMIT, 2^42 (exact design
##     4.3). A particle of one cell forms amount * density_q *
##     heat_capacity_q in words, under 2^62, so that its fine thermal mass
##     fits a word (LiquidMath.thermal_mass_fine); the spigot's energy
##     (ambient_energy_of) and SET_ENERGY's partition stand on it. At 2^42
##     itself the twin's stage read 2_400_256 for an eighth of a cell where
##     the device's routine wrapped to 0. For the cell world the same
##     bound keeps a portion at the bound under 2^37 of fine thermal mass
##     and under 2^27 of thermal mass (CellWorld.thermal_mass_fine_of,
##     thermal_mass_of).
##
## Then of the table whole, once (settling amendment 3 of 2026-12-26,
## 6.2's N17; its plan's Task F4): the distinct settle classes among the
## substances a solver may hold as a particle are at most SETTLE_CLASSES
## = 24. A particle's class in the settle stage is its substance's
## density_q >> SETTLE_RHO_SHIFT (class_of), a pair's classes are those
## of the particles in its two cells, and a pair's thread on the device
## holds SETTLE_CLASSES of them; a pair's classes are classes of
## distinct carried substances, so a table of no more distinct classes
## never meets the cap in a run. Two substances whose density_q agree
## above their low SETTLE_RHO_SHIFT bits are one class, and a solid's
## density is no class of a particle. A table past the cap has one
## fault line, after its rows' (class_fault), and is refused at setup on
## the twin and on the device alike.
##
## What is not a term: the pair. No term reads two substances together,
## so the condition under the density's edge above, the lightest weight
## carried times the pool's pressure, is held by nothing, and a table
## this check takes can still stop the twin in the middle of a run: a
## gas between 131 and steam's 629 under mercury, and steam itself from
## a pool laid cold. A pair term derived for the game's size would
## refuse the game's own registry or be a figure of today's data (ruling
## R152), so none is built. The settling design (2026-11-23, 7.4)
## keeps it open with B4's pressure bound, and states the bound on a
## cell's fill as what a pool keeps (above); no design has taken the
## pair up.
##
## The registry's own rule for a gas, a density-capacity product under
## 2^32 for the 2048 cells of atmosphere a cell may hold, is the cell
## world's and stays its test's; it is the stricter of the two for a gas.

## The least density_q of a substance a solver may hold as a particle
## (the header's derivation): what stage 8's weight sum, a positive
## signed word, can carry in a FLUID cell. It is the edge of one
## substance's own words and not of what a pool of two can carry.
const DENSITY_MIN_Q := 131
## The most a liquid's viscosity_q may be (ruling R152 of 2026-11-12):
## the stability edge of stage 11's explicit scheme, a quarter of its
## rate's divisor (LiqViscosity.RATE_DEN = VISC_RATE_DEN * FRAC_ONE =
## 12_582_912); the edge itself is carried.
const VISCOSITY_MAX_Q := 3 * FixedMath.FRAC_ONE
## The bound of the density-capacity product (exact design 4.3): 2^42.
const PRODUCT_LIMIT := 1 << 42


static func carried(phase: int) -> bool:
	## Whether a solver may hold a particle of a substance of this phase:
	## a liquid, a powder (sediment) or a gas (a bubble); never a solid.
	return phase == SubstanceDef.Phase.LIQUID or phase == SubstanceDef.Phase.POWDER or phase == SubstanceDef.Phase.GAS


static func fault_of(props: CellProps, id: int) -> String:
	## "" when the row `id` of the table is in range, else its first fault
	## in the header's order, as "<name> (id <id>): <the figure and what it
	## fails>". A row of a phase no solver carries is held to its three
	## words alone.
	var density := props.density_q[id]
	var viscosity := props.viscosity_q[id]
	var capacity := props.heat_capacity_q[id]
	var who := "%s (id %d)" % [props.names[id], id]
	if not LiquidMath.fits_i32(density):
		return "%s: density_q %d does not fit a signed word" % [who, density]
	if not LiquidMath.fits_i32(viscosity):
		return "%s: viscosity_q %d does not fit a signed word" % [who, viscosity]
	if not LiquidMath.fits_i32(capacity):
		return "%s: heat_capacity_q %d does not fit a signed word" % [who, capacity]
	if not carried(props.phase[id]):
		return ""
	if density <= 0:
		return "%s: density_q %d is not above 0 (a particle's buoyancy divides by it)" % [who, density]
	if density < DENSITY_MIN_Q:
		return "%s: density_q %d is under %d (a cell's inverse density and the pressure solve's weights)" % [who, density, DENSITY_MIN_Q]
	if capacity < 0:
		return "%s: heat_capacity_q %d is negative" % [who, capacity]
	if props.phase[id] == SubstanceDef.Phase.LIQUID and viscosity < 0:
		return "%s: viscosity_q %d is negative (a liquid's viscosity sum)" % [who, viscosity]
	if props.phase[id] == SubstanceDef.Phase.LIQUID and viscosity > VISCOSITY_MAX_Q:
		return "%s: viscosity_q %d is past %d (the stability edge of the explicit viscosity, 3 * FRAC_ONE)" % [who, viscosity, VISCOSITY_MAX_Q]
	var mass := (CellWorld.PORTION_MAX_Q * density) >> FixedMath.FRAC_SHIFT
	if mass > LiquidMath.I32_MAX:
		return "%s: a portion at the bound, %d quanta, weighs %d at density_q %d, past a signed word (a cell's mass)" % [
			who, CellWorld.PORTION_MAX_Q, mass, density]
	var product := density * capacity
	if product >= PRODUCT_LIMIT:
		return "%s: density_q %d by heat_capacity_q %d is %d, not under 2^42 = %d (a particle's fine thermal mass in words)" % [
			who, density, capacity, product, PRODUCT_LIMIT]
	return ""


static func class_of(density_q: int) -> int:
	## The settle class of a density_q (the settle stage's S3): its bits
	## above the low SETTLE_RHO_SHIFT. A plain shift, unasserted: the
	## check reads tables whose rows may be out of range.
	return density_q >> LiquidConstants.SETTLE_RHO_SHIFT


static func classes(props: CellProps) -> PackedInt64Array:
	## The distinct settle classes (class_of) of the substances of the
	## table that a solver may hold as a particle (carried), in id order
	## of their first substance.
	var found := PackedInt64Array()
	for id in range(1, props.size()):
		if not carried(props.phase[id]):
			continue
		var settle_class := class_of(props.density_q[id])
		if not found.has(settle_class):
			found.append(settle_class)
	return found


static func class_fault(props: CellProps) -> String:
	## "" when the table's carried substances are of SETTLE_CLASSES
	## distinct settle classes at the most, else the table's one fault
	## line for them (N17, the header).
	var count := classes(props).size()
	if count <= LiquidConstants.SETTLE_CLASSES:
		return ""
	return "the table: %d distinct settle classes (density_q >> %d) among the substances a solver carries, past SETTLE_CLASSES = %d (a pair's thread of the settle stage holds no more, N17)" % [
		count, LiquidConstants.SETTLE_RHO_SHIFT, LiquidConstants.SETTLE_CLASSES]


static func faults(props: CellProps) -> PackedStringArray:
	## The first fault of every row of the table that is out of range, in
	## id order (the empty id 0 is no substance, and its row is zeros),
	## and then the table's fault for more distinct settle classes than a
	## pair's thread holds (class_fault); empty for a table a solver can
	## take.
	var found := PackedStringArray()
	for id in range(1, props.size()):
		var fault_text := fault_of(props, id)
		if fault_text != "":
			found.append(fault_text)
	var class_text := class_fault(props)
	if class_text != "":
		found.append(class_text)
	return found


static func fault(props: CellProps) -> String:
	## "" for a table a solver can take, else its faults joined by "; ":
	## what a solver's setup asks and names in its refusal.
	return "; ".join(faults(props))
