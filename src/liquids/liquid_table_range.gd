class_name LiquidTableRange
extends RefCounted
## The range check of a substance table for the liquid solvers (liquids
## design 2026-11-02, section 4; exact arithmetic design 2026-10-20, 4.3
## and 4.5; rulings R65, R109 and R135 of the plan's ledger, 2026-11-12):
## whether the arithmetic of a liquid portion can carry every substance of
## a CellProps table up to the portion's bound, CellWorld.PORTION_MAX_Q.
## A substance it cannot carry is refused where a solver takes its table,
## on the twin and on the GPU solver alike (their setup asks fault and
## takes no table that has one), and the registry's data is held to the
## same check by the ceiling rule's test (substance_energy_ceiling), so
## that it fails as data, before any solver sees it. A pure question over
## the props: no state, no device, no solver.
##
## What is read. A solver holds a particle of a liquid-phase substance
## (KIND_LIQUID), of a powder-phase one (sediment) and of a gas-phase one
## (a bubble): the kind is the phase's (ruling R51, LiquidBridge.
## kind_agrees), and a solid-phase substance is never a particle. So the
## substances of those three phases are held, each by its name, its id and
## the figure that fails, and a solid, or the empty row a registry with a
## hole holds, is not read. In this order, the first fault of a substance
## being the one named:
##   - density_q above 0. Stage 13b divides the buoyant force by the
##     larger of a particle's density and its medium's
##     (LiqBuoyancy._quantum) for a particle of any kind; at a density of
##     0 the twin stopped on an assert in the middle of a run and the
##     device stored a quotient of its own (ruling R109).
##   - density_q and heat_capacity_q non-negative signed words: the table
##     the device holds is words, and the products below must not wrap in
##     this check itself. A heat capacity of 0 is in range (such a
##     substance carries no energy and divides nothing).
##   - a portion at the bound weighs inside a signed word: (PORTION_MAX_Q
##     * density_q) >> FRAC_SHIFT, 32 * density_q, at most 2^31 - 1, so
##     density_q at most 67_108_863, 64 waters less a quantum. A cell's
##     mass is one word in the solver (LiqDensity: the twin's store
##     asserts, the device's shift keeps the low word) and
##     CellWorld.mass_of is the same chain.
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
## The registry's own rule for a gas, a product under 2^32 for the 2048
## cells of atmosphere a cell may hold, is the cell world's and stays its
## test's; it is the stricter of the two for a gas.

## The bound of the density-capacity product (exact design 4.3): 2^42.
const PRODUCT_LIMIT := 1 << 42


static func carried(phase: int) -> bool:
	## Whether a solver may hold a particle of a substance of this phase:
	## a liquid, a powder (sediment) or a gas (a bubble); never a solid.
	return phase == SubstanceDef.Phase.LIQUID or phase == SubstanceDef.Phase.POWDER or phase == SubstanceDef.Phase.GAS


static func fault_of(props: CellProps, id: int) -> String:
	## "" when the substance `id` of the table is in range or is of a phase
	## no solver carries, else its first fault in the header's order, as
	## "<name> (id <id>): <the figure and what it fails>".
	if not carried(props.phase[id]):
		return ""
	var density := props.density_q[id]
	var capacity := props.heat_capacity_q[id]
	var who := "%s (id %d)" % [props.names[id], id]
	if density <= 0:
		return "%s: density_q %d is not above 0 (a particle's buoyancy divides by it)" % [who, density]
	if density > LiquidMath.I32_MAX:
		return "%s: density_q %d does not fit a signed word" % [who, density]
	if capacity < 0:
		return "%s: heat_capacity_q %d is negative" % [who, capacity]
	if capacity > LiquidMath.I32_MAX:
		return "%s: heat_capacity_q %d does not fit a signed word" % [who, capacity]
	var mass := (CellWorld.PORTION_MAX_Q * density) >> FixedMath.FRAC_SHIFT
	if mass > LiquidMath.I32_MAX:
		return "%s: a portion at the bound, %d quanta, weighs %d at density_q %d, past a signed word (a cell's mass)" % [
			who, CellWorld.PORTION_MAX_Q, mass, density]
	var product := density * capacity
	if product >= PRODUCT_LIMIT:
		return "%s: density_q %d by heat_capacity_q %d is %d, not under 2^42 = %d (a particle's fine thermal mass in words)" % [
			who, density, capacity, product, PRODUCT_LIMIT]
	return ""


static func faults(props: CellProps) -> PackedStringArray:
	## The first fault of every substance of the table that is out of
	## range, in id order (the empty id 0 is no substance); empty for a
	## table a solver can take.
	var found := PackedStringArray()
	for id in range(1, props.size()):
		var fault_text := fault_of(props, id)
		if fault_text != "":
			found.append(fault_text)
	return found


static func fault(props: CellProps) -> String:
	## "" for a table a solver can take, else its faults joined by "; ":
	## what a solver's setup asks and names in its refusal.
	return "; ".join(faults(props))
