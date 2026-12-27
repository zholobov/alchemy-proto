class_name LiquidParticleStates
extends RefCounted
## States laid by hand for the particle stages of a substep, each run
## alone (liquids design 2026-11-02, 6.1 stages 13 to 15 with 13b, 6.4,
## 6.6, 6.7 and 6.8; plan Task 20): stage 13 (LiqG2p), stage 13b
## (LiqBuoyancy), stage 14 (LiqAdvect), stage 15 (LiqSurface) and the
## spigot's stage (LiqSpigot), the twin's class against the device's
## stage on a state whose every word the stage reads is set by hand, so
## that each branch of the stage occurs at a place that is known, and on
## both sides of each threshold: the rest rule one quantum under
## REST_SPEED_Q and at it, the still field's four samples (S20) one
## quantum under it and at it, the fit test of the support (the cell
## below or above at FRAC_ONE - amount and one quantum over), the cap at
## VEL_CAP_Q and one past it, a step
## that lands on the last quantum before an obstacle and on the
## obstacle's first, a bubble one quantum under LIQ_MIN_Q of liquid and at
## it. A scene reaches most of these branches only by chance and none of
## the thresholds to the quantum.
##
## Not a test: no test_ prefix. cases() builds the cases, each with the
## stage to run and, for the spigot's, the tick, the substep and the run
## seed its draws are keyed by; run_twin runs the twin's class. tally(e,
## stage, ..., seen) counts into `seen` the branches the twin's stage
## meets on a state e given as it stands at that stage's start (MUST_SEE
## lists them all): the vacuity guard of the stage parity's clause 10
## (tests/integration/liquids/test_liquid_parity_stages.gd), which
## requires every branch on the cases here, where a stage is judged
## alone, and counts them too on the first input of every state it runs
## the stages on. tests/unit/test_liquid_particle_states.gd holds headless
## that every branch is met and what the twin makes of each case by hand.
##
## The grids have no wall ring (LiquidState.new and the fixture's table):
## the grid's edge is a wall to stage 14 and the sky to stage 15, and the
## cases stand against both. A stage run alone reads the grid words a
## whole substep would have written before it, so each state sets them:
## the types and the faces for stage 13; the types, the dominant
## substances, the fills and the mask for 13b; the types and the mask for
## stage 14; the two fills and the mask for stage 15; and for stages 13
## and 14, under a particle in an AIR cell, the fill and the dominant
## substance of the cell below, which the support's sinking clause reads
## (LiqBuoyancy.carried_below).

const L := preload("res://tests/unit/liquid_test_helpers.gd")
const H := preload("res://tests/unit/cell_test_helpers.gd")

const POS_ONE := FixedMath.POS_ONE
const HALF := FixedMath.POS_ONE / 2
const ONE := FixedMath.FRAC_ONE
const AIR := LiquidConstants.TYPE_AIR
const FLUID := LiquidConstants.TYPE_FLUID
const WALL := LiquidConstants.TYPE_WALL
const LIQUID := LiquidConstants.KIND_LIQUID
const GAS := LiquidConstants.KIND_GAS
const SEDIMENT := LiquidConstants.KIND_SEDIMENT
const SPAWN := LiquidConstants.SPAWN_AMOUNT_Q
const CAP := LiquidConstants.VEL_CAP_Q
const REST := LiquidConstants.REST_SPEED_Q
const GRAVITY := LiquidConstants.GRAVITY_SUBSTEP_Q
const SUBSTEPS := LiquidConstants.SUBSTEPS_PER_TICK
const LIQ_MIN := CellWorld.LIQ_MIN_Q
const HALF_FULL := LiquidConstants.FLUID_FILL_Q
const SPREAD := LiquidConstants.SPIGOT_SPREAD_Q
const W_POS_X := LiquidConstants.W_POS_X
const W_POS_Y := LiquidConstants.W_POS_Y
const W_VEL_X := LiquidConstants.W_VEL_X
const W_VEL_Y := LiquidConstants.W_VEL_Y
const W_SUBSTANCE := LiquidConstants.W_SUBSTANCE
const W_KIND := LiquidConstants.W_KIND
const W_AMOUNT := LiquidConstants.W_AMOUNT
const W_ENERGY := LiquidConstants.W_ENERGY
const W_CARRY_X := LiquidConstants.W_CARRY_X
const W_CARRY_Y := LiquidConstants.W_CARRY_Y
## The stages a case runs, by the names the solver gives them.
const G2P := "liq_g2p"
const BUOYANCY := "liq_buoyancy"
const ADVECT := "liq_advect"
const SURFACE := "liq_surface"
const SPIGOT := "liq_spigot"
## Stage 3b, by the solver's name: with stages 13, 13b and 14 it reads a
## cell's dominant substance, and the dominant state (dominant_state) is
## laid for the four.
const MASS := "liq_mass"
const DOMINANT_STAGES: PackedStringArray = [MASS, G2P, BUOYANCY, ADVECT]
## The uniform faces of the g2p state's three regions: A none, B at 20
## quanta past the cap, C a field that fell by 7 quanta since stage 5.
const FIELD_PAST_CAP := 655_380
const FIELD_NEW_U := 1000
const FIELD_OLD_U := 1007
const FIELD_NEW_V := -3000
const FIELD_OLD_V := -2993
## The cases the twin's class must leave word for word as they are, a
## spigot with nothing to spawn and one that is off; it changes every
## other.
const UNCHANGED: PackedStringArray = ["spigot_nothing", "spigot_off"]
## Two branches of stage 13b are not in MUST_SEE: with this fixture's
## table neither can be reached (the settling plan's Task 22 and its
## review, M4). LiqBuoyancy.supported is reached only through
## rests_in_medium after is_majority, so its rho_self == rho_amb needs
## two substances of one density_q; run's term == 0 needs a gas particle
## not of its cell's majority whose density is within 1/3276 of the
## dominant's. The fixture's table holds eight distinct densities (the
## closest pair, gravel and sand, 12 % apart) and the registry's carried
## substances thirteen (the closest, sulfur and salt, about 4 % apart). A
## table that carried a duplicate density would reach both, and they
## would then belong here.
## What the particle stages must meet, each at least once (tally).
const MUST_SEE: PackedStringArray = [
	# stage 13
	"stage 13: a dead particle", "stage 13: a particle in a WALL cell", "stage 13: a particle in free flight",
	"stage 13: a carried particle in an AIR cell", "stage 13: a particle in a FLUID cell",
	"stage 13: a sample whose weights sum to WEIGHT_ONE", "stage 13: a sample whose weights sum to 65_534",
	"stage 13: a sample with a face past the lattice", "stage 13: a negative FLIP share that does not divide evenly",
	"stage 13: a negative PIC share that does not divide evenly", "stage 13: the rest rule zeroes a velocity",
	"stage 13: a speed one quantum under the rest speed on both axes", "stage 13: a speed of the rest speed itself",
	"stage 13: a velocity under the rest speed on one axis alone", "stage 13: a velocity at or above the rest speed on both axes",
	"stage 13: the cap clamps a velocity above it", "stage 13: the cap clamps a velocity below it", "stage 13: a velocity of the cap itself",
	"stage 13: a moving particle in a field at rest", "stage 13: a new u sample one quantum under the rest speed",
	"stage 13: a new u sample of the rest speed", "stage 13: a saved u sample one quantum under the rest speed",
	"stage 13: a saved u sample of the rest speed", "stage 13: a new v sample one quantum under the rest speed",
	"stage 13: a new v sample of the rest speed", "stage 13: a saved v sample one quantum under the rest speed",
	"stage 13: a saved v sample of the rest speed", "stage 13: a particle in an AIR cell over a cell it fits to the quantum",
	"stage 13: a particle in an AIR cell over a cell it misses by one quantum",
	# stage 13b
	"stage 13b: a dead particle", "stage 13b: a particle that is no gas", "stage 13b: a liquid minority met by the skip",
	"stage 13b: a sediment minority met by the skip", "stage 13b: a particle outside a FLUID cell", "stage 13b: a particle of its cell's majority",
	"stage 13b: a sinking particle in the bottom row", "stage 13b: a sinking particle over an obstacle",
	"stage 13b: a sinking particle over a cell it fits", "stage 13b: a sinking particle over a cell it fits to the quantum",
	"stage 13b: a sinking particle over a cell it misses by one quantum",
	"stage 13b: a sinking particle over a cell it does not fit, of a lighter majority",
	"stage 13b: a sinking particle over a cell it does not fit that carries it", "stage 13b: a rising particle in the top row",
	"stage 13b: a rising particle under an obstacle", "stage 13b: a bubble under an AIR cell",
	"stage 13b: a rising particle under a cell it fits", "stage 13b: a rising particle under a cell it fits to the quantum",
	"stage 13b: a rising particle under a cell it misses by one quantum",
	"stage 13b: a rising particle under a cell it does not fit, of a heavier majority",
	"stage 13b: a rising particle under a cell it does not fit that holds it",
	"stage 13b: a push inside the cap", "stage 13b: the cap clamps a sinking particle", "stage 13b: the cap clamps a rising particle",
	# stage 14
	"stage 14: a dead particle", "stage 14: gravity on a particle in free flight", "stage 14: the cap clamps a falling particle",
	"stage 14: a carried particle in an AIR cell takes no gravity", "stage 14: a particle in a FLUID cell takes no gravity",
	"stage 14: an open step on x", "stage 14: an open step on y", "stage 14: a zero step that keeps a carry",
	"stage 14: a negative total that does not divide evenly", "stage 14: a step into an obstacle to the right",
	"stage 14: a step into an obstacle to the left", "stage 14: a step into an obstacle below", "stage 14: a step into an obstacle above",
	"stage 14: a step off the grid's right edge", "stage 14: a step off the grid's left edge", "stage 14: a step off the grid's bottom edge",
	"stage 14: a step off the grid's top edge", "stage 14: a step that lands on the last quantum before an obstacle",
	"stage 14: a step that lands on an obstacle's first quantum", "stage 14: a y step blocked in the column the x step entered",
	"stage 14: a particle in an obstacle pushed up", "stage 14: a particle in an obstacle pushed down",
	"stage 14: a particle in an obstacle pushed left", "stage 14: a particle in an obstacle pushed right",
	"stage 14: a particle sealed in an obstacle keeps its velocity and its carry", "stage 14: a sealed particle whose step the obstacle blocks",
	"stage 14: a neighbour of the push-out that is off the grid",
	"stage 14: a particle in an AIR cell over a cell it fits to the quantum",
	"stage 14: a particle in an AIR cell over a cell it misses by one quantum",
	# stage 15
	"stage 15: a dead bubble", "stage 15: a particle that is no gas", "stage 15: a bubble in the top row converts",
	"stage 15: a bubble one quantum under LIQ_MIN_Q of liquid converts", "stage 15: a bubble in LIQ_MIN_Q of liquid stays",
	"stage 15: a bubble under an open cell one quantum under LIQ_MIN_Q converts", "stage 15: a bubble under an open cell of LIQ_MIN_Q stays",
	"stage 15: a bubble under an obstacle one quantum under half full converts", "stage 15: a bubble under an obstacle in a half-full cell stays",
	"stage 15: an escaped energy sum past one word", "stage 15: two bubbles into one entry", "stage 15: two gases in one cell",
	"stage 15: an entry that already held escaped gas",
	# the spigot's stage
	"the spigot: off", "the spigot: nothing to spawn", "the spigot: a remainder particle alone",
	"the spigot: full particles and a remainder", "the spigot: full particles and no remainder", "the spigot: a carry taken in",
	"the spigot: a carry left", "the spigot: a spread draw below 0", "the spigot: a spread draw above 0",
	"the spigot: the cap clamps a spawned velocity above it", "the spigot: the cap clamps a spawned velocity below it",
	"the spigot: a negative perpendicular share that does not divide evenly", "the spigot: a run seed past one word",
	"the spigot: a tick past one word", "the spigot: a substance other than water",
]


static func cases() -> Array[Dictionary]:
	## The cases, {name, state, stage, tick, substep, seed} each: the state
	## laid by hand, the stage to run on it alone and, for the spigot's
	## stage, the tick, the substep and the run seed of its draws (0, 0 and
	## 1 for a stage that reads none of them).
	return [
		_case("g2p_rest_cap_and_blend", g2p_state(), G2P),
		_case("g2p_field_at_rest", g2p_field_state(), G2P),
		_case("buoyancy_support_and_cap", buoyancy_state(), BUOYANCY),
		_case("advect_steps_and_walls", advect_state(), ADVECT),
		_case("advect_push_out", push_out_state(), ADVECT),
		_case("surface_thresholds_and_sums", surface_state(), SURFACE),
		_case("spigot_remainder", spigot_state(H.WATER, 524_288, 0, 0, POS_ONE, true), SPIGOT, 7, 5, 42),
		_case("spigot_full_and_rest", spigot_state(H.MERCURY, 3 * ONE + 4, 11, 30_000, -40_000, true), SPIGOT, (3 << 32) + 7, 11, (5 << 32) + 42),
		_case("spigot_full_at_the_cap", spigot_state(H.WATER, 12 * 6 * SPAWN, 0, -CAP, CAP, true), SPIGOT, 0, 0, 42),
		_case("spigot_nothing", spigot_state(H.WATER, 0, 7, 0, POS_ONE, true), SPIGOT, 1, 2, 42),
		_case("spigot_off", spigot_state(H.WATER, 524_288, 3, 0, POS_ONE, false), SPIGOT, 1, 2, 42),
	]


static func run_twin(s: LiquidState, stage: String, tick: int, substep: int, run_seed: int) -> void:
	## Runs the twin's class of a case's stage on s.
	match stage:
		G2P:
			LiqG2p.run(s)
		BUOYANCY:
			LiqBuoyancy.run(s)
		ADVECT:
			LiqAdvect.run(s)
		SURFACE:
			LiqSurface.run(s)
		SPIGOT:
			LiqSpigot.run(s, tick, substep, run_seed)
		MASS:
			LiqMass.run(s)


static func tally(e: LiquidState, stage: String, tick: int, substep: int, run_seed: int, seen: Dictionary) -> void:
	## Counts into `seen` the branches the twin's stage meets on e, a state
	## as it stands when that stage begins; nothing for a stage that is
	## none of the five.
	match stage:
		G2P:
			_tally_g2p(e, seen)
		BUOYANCY:
			_tally_buoyancy(e, seen)
		ADVECT:
			_tally_advect(e, seen)
		SURFACE:
			_tally_surface(e, seen)
		SPIGOT:
			_tally_spigot(e, tick, substep, run_seed, seen)


static func _case(case_name: String, s: LiquidState, stage: String, tick: int = 0, substep: int = 0, run_seed: int = 1) -> Dictionary:
	return {"name": case_name, "state": s, "stage": stage, "tick": tick, "substep": substep, "seed": run_seed}


static func _blank(width: int, height: int) -> LiquidState:
	## A width by height state with the fixture's substance table and
	## nothing else: no ring, every cell AIR and empty.
	var s := LiquidState.new(width, height, L.props().size())
	s.set_substance_table(L.props())
	return s


static func _wall(s: LiquidState, x: int, y: int) -> void:
	## Makes cell (x, y) an obstacle, typed WALL.
	s.obstacle[y * s.width + x] = 1
	s.type[y * s.width + x] = WALL


static func dominant_state() -> LiquidState:
	## The dominant state (Task 20's fix round 1, the source review's M2):
	## a state whose `dominant` holds full words, as an uploaded state may
	## before a substep's stage 3 has written the array, for the stages
	## that read it run alone (DOMINANT_STAGES). The device's stages read
	## the word through dominant_of, which holds it to the table's ids, so
	## what they make of this state is what the twin's classes make of it
	## with every word held to 0 .. sub_cap - 1 (dominant_held; the twin
	## itself stops on a word out of the table). 3x4, no obstacle, no
	## field; each particle SPAWN_AMOUNT_Q at its cell's middle with
	## velocity (10, -10). The cells that matter, with the word each holds
	## and the id it is held to:
	##   (1, 0) = 1   AIR, an eighth full: a particle of iron's density
	##                (8_252_293) over cell 4; its word -3, held to 0;
	##   (0, 1) = 3   FLUID and full, its word 2^31 - 1, held to 8
	##                (mercury): a water particle, which rises (the cell
	##                above, 0, holds 600_000: not AIR and not full);
	##   (1, 1) = 4   FLUID and full, its word 1_000_003, held to 8: a
	##                mercury particle (the majority) and a water particle
	##                afloat under cell 1;
	##   (2, 1) = 5   AIR: a steam bubble over cell 8; its word 77, held
	##                to 8;
	##   (1, 2) = 7 and (2, 2) = 8   FLUID and full, no particle, their
	##                words -2^31 and -1, held to 0 (the empty id, whose
	##                density is 0: lighter than anything, so they carry
	##                nothing);
	##   (1, 3) = 10  FLUID and full in the bottom row, its word -7, held
	##                to 0: a water particle the grid's edge carries.
	## Two gas particles follow the six (Task A5's fix round 1, for S25
	## and the gas-alone push of stage 13b): 6, a steam bubble in cell 10,
	## which the grid's edge carries while its cell's medium has no
	## density (steam sinks in it) and which rises in air (held to 1); 7, an
	## air bubble in cell 3, which rises and fits cell 0 (600_000 held, at
	## most 917_504 lets an eighth in), so nothing holds it.
	## Every other cell holds a word of its own index and 1000. Each end of
	## the clamp decides each of the four stages. Held to 8, cell 4 carries
	## the iron particle and is mercury to its own two particles, and cell
	## 3 is mercury to the air bubble (held to 7, gravel, cell 4 would
	## carry neither, the slabs of the iron, the mercury and cell 3's water
	## would be others, and the air bubble would be pushed by -3274 for
	## -3275). Held to 0, cell 8 does not carry the steam bubble of cell 5
	## and the grid's edge holds the one of cell 10, at no density and with
	## no push (held to 1, air, cell 8 would carry the one, and nothing
	## would hold the other, cell 7 being full and air by its word: it
	## would be pushed by -1638 and loaded at its own density).
	var s := _blank(3, 4)
	for c in range(s.cell_count):
		s.dominant[c] = 1000 + c
	var words := {1: -3, 3: 2_147_483_647, 4: 1_000_003, 5: 77, 7: -2_147_483_648, 8: -1, 10: -7}
	for c: int in words:
		var word: int = words[c]
		s.dominant[c] = word
	for c: int in [3, 4, 7, 8, 10]:
		s.type[c] = FLUID
		s.fill_all[c] = ONE
	s.fill_all[0] = 600_000
	s.fill_all[1] = SPAWN
	s.fill_all[5] = SPAWN
	# [cell x, cell y, substance, kind]
	var laid: Array[Array] = [[1, 0, H.IRON, LIQUID], [0, 1, H.WATER, LIQUID], [1, 1, H.MERCURY, LIQUID], [1, 1, H.WATER, LIQUID],
		[2, 1, H.STEAM, GAS], [1, 3, H.WATER, LIQUID], [1, 3, H.STEAM, GAS], [0, 1, H.AIR, GAS]]
	for row in laid:
		var cx: int = row[0]
		var cy: int = row[1]
		L.add(s, cx * POS_ONE + HALF, cy * POS_ONE + HALF, 10, -10, row[2], row[3], SPAWN, 0)
	return s


static func dominant_held(s: LiquidState, low: int, high: int) -> LiquidState:
	## A copy of s with every word of `dominant` held to low .. high: at 0
	## and sub_cap - 1 the state the device's stages read through
	## dominant_of.
	var held := LiquidParity.copy_of(s)
	for c in range(held.cell_count):
		held.dominant[c] = clampi(held.dominant[c], low, high)
	return held


static func g2p_state() -> LiquidState:
	## Stage 13 alone, 12x4. Row 1 is FLUID, the rest AIR; the cells of row
	## 1 hold 600_000, so they carry nothing above them, and the bottom row
	## has the grid's edge under it, which carries; cell (11, 2) is an
	## obstacle. The faces are uniform by region, so a sample is the
	## region's value whatever the weights: region A (cells 0 to 3) no
	## field at all; region B (cells 5 to 7) u and u_old at FIELD_PAST_CAP
	## and v and v_old at its negative; region C (cells 9 to 11) u 1000
	## over a saved 1007 and v -3000 over a saved -2993. The particles, at
	## the middle of their cells but for the three said otherwise:
	##   0  (0, 1), vel (688, 688): blended to (654, 654), at rest;
	##   1  (1, 1), vel (689, 0): (655, 0), the rest speed itself;
	##   2  (2, 1), vel (0, -689): (0, -655);
	##   3  (3, 1), vel (-688, 688): (-654, 654), at rest;
	##   4  (0, 1), vel (688, 689): (654, 655), under on one axis alone;
	##   5  (5, 1), vel (655_360, -655_360): one past the cap on both axes;
	##   6  (6, 1) at (6 * POS_ONE + 20_000, POS_ONE + 20_000), vel
	##      (655_340, -655_340): inside the cap, on samples whose weights
	##      sum to 65_534 (a sample taken over WEIGHT_ONE would read the
	##      field 20 quanta short, at the cap, and lose the pull);
	##   7  (7, 1), vel (655_359, 0): the cap itself on x;
	##   8  (9, 1) at (9 * POS_ONE + 40_000, POS_ONE + 20_000), vel (987,
	##      -2987): the general blend, both quotients by orientation, on
	##      samples whose weights sum to 65_534: (981, -2993);
	##   9  (9, 0), AIR over a cell that does not carry: free flight;
	##   10 (10, 3), AIR on the grid's floor, vel (2000, 0): carried;
	##   11 (11, 2), in the obstacle: untouched;
	##   12 (10, 1), dead: untouched;
	##   13 (11, 1) on the grid's last quantum of x, vel (1000, -3000): the
	##      sample's far face lies past the lattice.
	var s := _blank(12, 4)
	for x in range(12):
		s.type[1 * 12 + x] = FLUID
		s.fill_all[1 * 12 + x] = 600_000
	_wall(s, 11, 2)
	for y in range(4):
		for x in range(13):
			var f := y * 13 + x
			if x >= 5 and x <= 8:
				s.u[f] = FIELD_PAST_CAP
				s.u_old[f] = FIELD_PAST_CAP
			elif x >= 9:
				s.u[f] = FIELD_NEW_U
				s.u_old[f] = FIELD_OLD_U
	for y in range(5):
		for x in range(12):
			var f := y * 12 + x
			if x >= 5 and x <= 7:
				s.v[f] = -FIELD_PAST_CAP
				s.v_old[f] = -FIELD_PAST_CAP
			elif x >= 9:
				s.v[f] = FIELD_NEW_V
				s.v_old[f] = FIELD_OLD_V
	var row := POS_ONE + HALF
	L.add(s, HALF, row, 688, 688, H.WATER, LIQUID, SPAWN, 1)
	L.add(s, POS_ONE + HALF, row, 689, 0, H.WATER, LIQUID, SPAWN, 1)
	L.add(s, 2 * POS_ONE + HALF, row, 0, -689, H.WATER, LIQUID, SPAWN, 1)
	L.add(s, 3 * POS_ONE + HALF, row, -688, 688, H.WATER, LIQUID, SPAWN, 1)
	L.add(s, HALF, row, 688, 689, H.WATER, LIQUID, SPAWN, 1)
	L.add(s, 5 * POS_ONE + HALF, row, CAP, -CAP, H.WATER, LIQUID, SPAWN, 1)
	L.add(s, 6 * POS_ONE + 20_000, POS_ONE + 20_000, CAP - 20, -(CAP - 20), H.WATER, LIQUID, SPAWN, 1)
	L.add(s, 7 * POS_ONE + HALF, row, CAP - 1, 0, H.WATER, LIQUID, SPAWN, 1)
	L.add(s, 9 * POS_ONE + 40_000, POS_ONE + 20_000, 987, -2987, H.WATER, LIQUID, SPAWN, 1)
	L.add(s, 9 * POS_ONE + HALF, HALF, 5, 5, H.WATER, LIQUID, SPAWN, 1)
	L.add(s, 10 * POS_ONE + HALF, 3 * POS_ONE + HALF, 2000, 0, H.WATER, LIQUID, SPAWN, 1)
	L.add(s, 11 * POS_ONE + HALF, 2 * POS_ONE + HALF, 77, -77, H.WATER, LIQUID, SPAWN, 1)
	L.add(s, 10 * POS_ONE + HALF, row, 77, -77, H.WATER, LIQUID, 0, 1)
	L.add(s, 12 * POS_ONE - 1, row, 1000, -3000, H.WATER, LIQUID, SPAWN, 1)
	return s


static func g2p_field_state() -> LiquidState:
	## Stage 13 alone, 14x3: the still field of S20 (the settling design's
	## amendment 1, 5.2; LiqG2p.field_at_rest) on both sides of each of its
	## four comparisons, and the support's fit test under a particle in an
	## AIR cell (LiqBuoyancy.carried_below). Row 1 is FLUID and holds
	## 600_000 a cell, rows 0 and 2 AIR. The faces are uniform by region,
	## a region the two columns of faces a particle in the region's first
	## cell samples (u and u_old at columns 2k and 2k + 1, v and v_old at
	## the same columns, every row), so a sample is the region's value
	## whatever the weights. The regions as (u, u_old, v, v_old):
	##   0  (654, -654, 654, -654): every sample one quantum under the rest
	##      speed, a field at rest;
	##   1  (655, -654, 654, -654): the new u sample at the rest speed;
	##   2  (654, -655, 654, -654): the saved u sample at it;
	##   3  (654, -654, -655, -654): the new v sample at it;
	##   4  (654, -654, 654, 655): the saved v sample at it;
	##   5  (1000, 1007, -3000, -2993): a field that fell by 7 quanta, as
	##      g2p_state's region C.
	## The particles, water of SPAWN_AMOUNT_Q at the middle of their cells:
	##   0 to 4  in row 1 at the first cell of regions 0 to 4, vel (3000,
	##      -3000): 0 moves in a field at rest, 1 to 4 each in a field one
	##      sample takes out of rest;
	##   5  (10, 0), AIR, vel (2000, 0), over the cell (10, 1), which holds
	##      FRAC_ONE - SPAWN_AMOUNT_Q + 1 = 917_505 with water its dominant:
	##      the particle misses fitting it by one quantum, and a water
	##      majority is not lighter than it, so the cell carries it;
	##   6  (12, 0), AIR, vel (5, 5), over the cell (12, 1) at 917_504, which
	##      it fits to the quantum: free flight.
	var s := _blank(14, 3)
	for x in range(14):
		s.type[1 * 14 + x] = FLUID
		s.fill_all[1 * 14 + x] = 600_000
		s.dominant[1 * 14 + x] = H.WATER
	s.fill_all[1 * 14 + 10] = ONE - SPAWN + 1
	s.fill_all[1 * 14 + 12] = ONE - SPAWN
	var regions: Array[Array] = [[654, -654, 654, -654], [655, -654, 654, -654], [654, -655, 654, -654], [654, -654, -655, -654],
		[654, -654, 654, 655], [FIELD_NEW_U, FIELD_OLD_U, FIELD_NEW_V, FIELD_OLD_V]]
	for k in range(regions.size()):
		var field: Array = regions[k]
		for x: int in [2 * k, 2 * k + 1]:
			for y in range(3):
				s.u[y * 15 + x] = field[0]
				s.u_old[y * 15 + x] = field[1]
			for y in range(4):
				s.v[y * 14 + x] = field[2]
				s.v_old[y * 14 + x] = field[3]
	for k in range(5):
		L.add(s, 2 * k * POS_ONE + HALF, POS_ONE + HALF, 3000, -3000, H.WATER, LIQUID, SPAWN, 1)
	L.add(s, 10 * POS_ONE + HALF, HALF, 2000, 0, H.WATER, LIQUID, SPAWN, 1)
	L.add(s, 12 * POS_ONE + HALF, HALF, 5, 5, H.WATER, LIQUID, SPAWN, 1)
	return s


static func _medium(s: LiquidState, x: int, y: int, dominant: int, fill: int, cell_type: int) -> void:
	## Gives cell (x, y) a dominant substance, a fill_all and a type by
	## hand, the words stage 13b reads of a cell.
	var c := y * s.width + x
	s.dominant[c] = dominant
	s.fill_all[c] = fill
	s.type[c] = cell_type


static func buoyancy_state() -> LiquidState:
	## Stage 13b alone, 28x5. Every particle but particles 16, 17 and 22
	## lies in row 2 at the middle of its column's cell, a FLUID cell whose
	## majority is water (mercury in columns 8 to 10, steam in columns 16
	## to 21 and 26); the cell above (row 1) and the cell below (row 3) of
	## each column are laid for one branch of the support rule. The stage
	## pushes gas alone (settling design 6.1; the twin's since the settling
	## plan's Task 14, the device's since its Task 16): a liquid or a
	## sediment particle is skipped before anything is read of its cell,
	## whatever its branch of the support rule, and a gas particle's
	## support reads the fit test (the cell it pushes toward holds more
	## than FRAC_ONE - amount = 917_504 for a particle of SPAWN_AMOUNT_Q).
	## The terms (LiqBuoyancy's worked values): steam in water -3274, air
	## in steam 1638 (3276 * (1258 - 629) / 1258, exactly).
	##   0  mercury, vel_y 100, over a cell that is not full: skipped;
	##   1  mercury over a full cell of mercury: skipped;
	##   2  mercury over a full cell of water, the lighter: skipped;
	##   3  mercury over an obstacle: skipped;
	##   4  steam (gas), vel_y -100, under a FLUID cell that is not full
	##      (700_000), which it fits: rises, -3374;
	##   5  steam under an AIR cell (100): a bubble is never afloat, -3374;
	##   6  ash (sediment) under an AIR cell: skipped;
	##   7  ash under a FLUID cell that is not full: skipped;
	##   8  water in a cell of mercury under a full cell of water: skipped;
	##   9  water in mercury under a full cell of mercury: skipped;
	##   10 water in mercury under an obstacle: skipped;
	##   11 water in water: skipped;
	##   12 mercury, vel_y 655_000, over a cell that is not full: skipped,
	##      not capped;
	##   13 steam, vel_y -655_000: -658_274, capped to -655_360;
	##   14 mercury in a cell typed AIR: skipped;
	##   15 mercury, dead: untouched;
	##   16 mercury in the bottom row (0, 4): skipped;
	##   17 steam in the top row (4, 0): the sky is no cell to rise into;
	##   18 air (gas), vel_y 100, in steam over (16, 3), water at 917_504,
	##      which it fits to the quantum: sinks, 1738;
	##   19 air over (17, 3), steam at 917_505, which it misses by one
	##      quantum, of a lighter majority: sinks, 1738;
	##   20 air over (18, 3), water at 917_505: carried;
	##   21 air over the obstacle (19, 3): carried;
	##   22 air in the bottom row (20, 4), in steam: the grid's edge
	##      carries it;
	##   23 air, vel_y 655_000, over the empty cell (21, 3): 656_638,
	##      capped to 655_360;
	##   24 steam, vel_y -100, in water under (22, 1), water at 917_504,
	##      which it fits to the quantum: rises, -3374;
	##   25 steam under (23, 1), water at 917_505, which it misses by one
	##      quantum, of a heavier majority: rises, -3374;
	##   26 steam under (24, 1), steam at 917_505: held;
	##   27 steam under the obstacle (25, 1): held;
	##   28 steam in a cell of steam: the majority;
	##   29 steam in a cell typed AIR (27, 2): untouched.
	## particle_states_buoyancy_values derives the twin's values.
	var s := _blank(28, 5)
	var water := H.WATER
	var mercury := H.MERCURY
	var steam := H.STEAM
	var fits := ONE - SPAWN
	for x in range(28):
		var medium := water
		if x >= 8 and x <= 10:
			medium = mercury
		elif (x >= 16 and x <= 21) or x == 26:
			medium = steam
		_medium(s, x, 2, medium, 900_000, AIR if x == 14 or x == 27 else FLUID)
	_medium(s, 0, 3, water, 500_000, FLUID)
	_medium(s, 1, 3, mercury, ONE, FLUID)
	_medium(s, 2, 3, water, ONE, FLUID)
	_wall(s, 3, 3)
	_medium(s, 4, 1, water, 700_000, FLUID)
	_medium(s, 5, 1, water, 100, AIR)
	_medium(s, 6, 1, water, 100, AIR)
	_medium(s, 7, 1, water, 700_000, FLUID)
	_medium(s, 8, 1, water, ONE, FLUID)
	_medium(s, 9, 1, mercury, ONE, FLUID)
	_wall(s, 10, 1)
	_medium(s, 12, 3, water, 500_000, FLUID)
	_medium(s, 13, 1, water, 700_000, FLUID)
	_medium(s, 15, 3, water, 500_000, FLUID)
	_medium(s, 0, 4, water, 900_000, FLUID)
	_medium(s, 4, 0, water, 900_000, FLUID)
	_medium(s, 16, 3, water, fits, FLUID)
	_medium(s, 17, 3, steam, fits + 1, FLUID)
	_medium(s, 18, 3, water, fits + 1, FLUID)
	_wall(s, 19, 3)
	_medium(s, 20, 4, steam, 900_000, FLUID)
	_medium(s, 22, 1, water, fits, FLUID)
	_medium(s, 23, 1, water, fits + 1, FLUID)
	_medium(s, 24, 1, steam, fits + 1, FLUID)
	_wall(s, 25, 1)
	var row := 2 * POS_ONE + HALF
	# [column, substance, kind, vel_y, amount]
	var laid: Array[Array] = [
		[0, mercury, LIQUID, 100, SPAWN], [1, mercury, LIQUID, 100, SPAWN], [2, mercury, LIQUID, 100, SPAWN], [3, mercury, LIQUID, 100, SPAWN],
		[4, steam, GAS, -100, SPAWN], [5, steam, GAS, -100, SPAWN], [6, H.ASH, SEDIMENT, -100, SPAWN], [7, H.ASH, SEDIMENT, -100, SPAWN],
		[8, water, LIQUID, -100, SPAWN], [9, water, LIQUID, -100, SPAWN], [10, water, LIQUID, -100, SPAWN], [11, water, LIQUID, 50, SPAWN],
		[12, mercury, LIQUID, 655_000, SPAWN], [13, steam, GAS, -655_000, SPAWN], [14, mercury, LIQUID, 100, SPAWN],
		[15, mercury, LIQUID, 100, 0],
	]
	for cell in laid:
		var x: int = cell[0]
		var sub: int = cell[1]
		var kind: int = cell[2]
		var vy: int = cell[3]
		var amount: int = cell[4]
		L.add(s, x * POS_ONE + HALF, row, 0, vy, sub, kind, amount, 1)
	L.add(s, HALF, 4 * POS_ONE + HALF, 0, 100, mercury, LIQUID, SPAWN, 1)
	L.add(s, 4 * POS_ONE + HALF, HALF, 0, -100, steam, GAS, SPAWN, 1)
	for x: int in [16, 17, 18, 19]:
		L.add(s, x * POS_ONE + HALF, row, 0, 100, H.AIR, GAS, SPAWN, 1)
	L.add(s, 20 * POS_ONE + HALF, 4 * POS_ONE + HALF, 0, 100, H.AIR, GAS, SPAWN, 1)
	L.add(s, 21 * POS_ONE + HALF, row, 0, 655_000, H.AIR, GAS, SPAWN, 1)
	for x: int in [22, 23, 24, 25, 26, 27]:
		L.add(s, x * POS_ONE + HALF, row, 0, -100, steam, GAS, SPAWN, 1)
	return s


static func advect_state() -> LiquidState:
	## Stage 14 alone, 12x6: the steps and the walls. Obstacles at (1, 2),
	## (5, 1), (7, 2), (8, 0), (5, 3) and (2, 4); the cells named FLUID
	## below are typed so, every other cell AIR and empty. The particles:
	##   0  (0, 1), AIR over an empty cell, at rest: gravity, vel_y 3276,
	##      a step of 273;
	##   1  (1, 1), AIR over the obstacle (1, 2): carried, nothing moves;
	##   2  (2, 1), FLUID, vel (0, 120): no gravity, a step of 10;
	##   3  (3, 1), AIR over an empty cell, vel_y 655_000: gravity capped
	##      to 655_360, a step of 54_613 with a carry of 4;
	##   4  (4, 1), FLUID, at x = 4 * POS_ONE + 60_000 with vel_x 200_000:
	##      the step of 16_666 lands in the obstacle (5, 1), x is clamped
	##      to 5 * POS_ONE - 1 with velocity and carry 0;
	##   5  (6, 1), FLUID, at x = 6 * POS_ONE + 5536 with vel_x -200_000:
	##      into the same obstacle from the right, x = 6 * POS_ONE;
	##   6  (7, 1), FLUID, at y = POS_ONE + 60_000 with vel_y 200_000: into
	##      the obstacle (7, 2), y = 2 * POS_ONE - 1;
	##   7  (8, 1), FLUID, at y = POS_ONE + 5536 with vel_y -200_000: into
	##      the obstacle (8, 0), y = POS_ONE;
	##   8  (11, 3), FLUID, at x = 11 * POS_ONE + 60_000, vel_x 200_000:
	##      off the grid's right edge, x = 12 * POS_ONE - 1;
	##   9  (0, 3), FLUID, at x = 5536, vel_x -200_000: off the left edge,
	##      x = 0;
	##   10 (9, 5), FLUID, at y = 5 * POS_ONE + 60_000, vel_y 200_000: off
	##      the bottom edge, y = 6 * POS_ONE - 1;
	##   11 (9, 0), FLUID, at y = 5536, vel_y -200_000: off the top edge, y
	##      = 0;
	##   12 (10, 1), FLUID, vel (5, -5) with carries (3, -3): the totals 8
	##      and -8 step 0 and are kept as the carries;
	##   13 (10, 3), FLUID, vel (-100, 100): steps of -8 and 8 with the
	##      carries -4 and 4, by orientation;
	##   14 (4, 3), FLUID, at x = 5 * POS_ONE - 10 with vel_x 108: the step
	##      of 9 lands on the last quantum before the obstacle (5, 3) and
	##      is taken;
	##   15 the same place with vel_x 120: the step of 10 lands on the
	##      obstacle's first quantum and is blocked;
	##   16 (1, 3), FLUID, at (2 * POS_ONE - 10_000, 4 * POS_ONE - 10_000)
	##      with vel (200_000, 200_000): x enters column 2, and y is then
	##      blocked by the obstacle (2, 4), which the old column's cell (1,
	##      4) is not;
	##   17 (2, 1), dead: untouched;
	##   18 (6, 4), AIR, at rest, over the FLUID cell (6, 5), water at
	##      FRAC_ONE - SPAWN_AMOUNT_Q = 917_504, which it fits to the
	##      quantum: not carried, gravity, a step of 273;
	##   19 (3, 4), AIR, vel_x 120, over the FLUID cell (3, 5), water at
	##      917_505, which it misses by one quantum: carried, no gravity, a
	##      step of 10 on x.
	var s := _blank(12, 6)
	for cell: Vector2i in [Vector2i(1, 2), Vector2i(5, 1), Vector2i(7, 2), Vector2i(8, 0), Vector2i(5, 3), Vector2i(2, 4)]:
		_wall(s, cell.x, cell.y)
	for cell: Vector2i in [Vector2i(2, 1), Vector2i(4, 1), Vector2i(6, 1), Vector2i(7, 1), Vector2i(8, 1), Vector2i(11, 3), Vector2i(0, 3),
			Vector2i(9, 5), Vector2i(9, 0), Vector2i(10, 1), Vector2i(10, 3), Vector2i(4, 3), Vector2i(1, 3)]:
		s.type[cell.y * 12 + cell.x] = FLUID
	var row := POS_ONE + HALF
	L.add(s, HALF, row, 0, 0, H.WATER, LIQUID, SPAWN, 1)
	L.add(s, POS_ONE + HALF, row, 0, 0, H.WATER, LIQUID, SPAWN, 1)
	L.add(s, 2 * POS_ONE + HALF, row, 0, 120, H.WATER, LIQUID, SPAWN, 1)
	L.add(s, 3 * POS_ONE + HALF, row, 0, 655_000, H.WATER, LIQUID, SPAWN, 1)
	L.add(s, 4 * POS_ONE + 60_000, row, 200_000, 0, H.WATER, LIQUID, SPAWN, 1)
	L.add(s, 6 * POS_ONE + 5536, row, -200_000, 0, H.WATER, LIQUID, SPAWN, 1)
	L.add(s, 7 * POS_ONE + HALF, POS_ONE + 60_000, 0, 200_000, H.WATER, LIQUID, SPAWN, 1)
	L.add(s, 8 * POS_ONE + HALF, POS_ONE + 5536, 0, -200_000, H.WATER, LIQUID, SPAWN, 1)
	L.add(s, 11 * POS_ONE + 60_000, 3 * POS_ONE + HALF, 200_000, 0, H.WATER, LIQUID, SPAWN, 1)
	L.add(s, 5536, 3 * POS_ONE + HALF, -200_000, 0, H.WATER, LIQUID, SPAWN, 1)
	L.add(s, 9 * POS_ONE + HALF, 5 * POS_ONE + 60_000, 0, 200_000, H.WATER, LIQUID, SPAWN, 1)
	L.add(s, 9 * POS_ONE + HALF, 5536, 0, -200_000, H.WATER, LIQUID, SPAWN, 1)
	var kept := L.add(s, 10 * POS_ONE + HALF, row, 5, -5, H.WATER, LIQUID, SPAWN, 1)
	s.particles[kept * LiquidConstants.PARTICLE_WORDS + W_CARRY_X] = 3
	s.particles[kept * LiquidConstants.PARTICLE_WORDS + W_CARRY_Y] = -3
	L.add(s, 10 * POS_ONE + HALF, 3 * POS_ONE + HALF, -100, 100, H.WATER, LIQUID, SPAWN, 1)
	L.add(s, 5 * POS_ONE - 10, 3 * POS_ONE + HALF, 108, 0, H.WATER, LIQUID, SPAWN, 1)
	L.add(s, 5 * POS_ONE - 10, 3 * POS_ONE + HALF, 120, 0, H.WATER, LIQUID, SPAWN, 1)
	L.add(s, 2 * POS_ONE - 10_000, 4 * POS_ONE - 10_000, 200_000, 200_000, H.WATER, LIQUID, SPAWN, 1)
	L.add(s, 2 * POS_ONE + HALF, row, 300, 300, H.WATER, LIQUID, 0, 1)
	for below: Array in [[6, ONE - SPAWN], [3, ONE - SPAWN + 1]]:
		var x: int = below[0]
		var fill: int = below[1]
		s.type[5 * 12 + x] = FLUID
		s.fill_all[5 * 12 + x] = fill
		s.dominant[5 * 12 + x] = H.WATER
	L.add(s, 6 * POS_ONE + HALF, 4 * POS_ONE + HALF, 0, 0, H.WATER, LIQUID, SPAWN, 1)
	L.add(s, 3 * POS_ONE + HALF, 4 * POS_ONE + HALF, 120, 0, H.WATER, LIQUID, SPAWN, 1)
	return s


static func push_out_state() -> LiquidState:
	## Stage 14 alone, 9x5: the push-out of a particle inside an obstacle
	## (design 6.8; ruling R16), the first open 4-neighbour in the order
	## up, down, left, right. The obstacles: (1, 2); (3, 2) with (3, 1);
	## (5, 2) with (5, 1) and (5, 3); (7, 2) with (7, 1) and (7, 3); (6, 2)
	## with (6, 1) and (6, 3), which the columns beside it seal; the corner
	## (0, 0); the corner (8, 4) with (8, 3); and (2, 4) with (2, 3). The
	## particles, each a quarter of a cell into its obstacle cell with vel
	## (7, -7) and carries (2, 2) but for the two sealed ones:
	##   0  in (1, 2): the cell above is open, to the middle of (1, 1);
	##   1  in (3, 2): above is an obstacle, below is open, to (3, 3);
	##   2  in (5, 2): above and below are obstacles, left is open, to (4,
	##      2);
	##   3  in (7, 2): only the right is open, to (8, 2);
	##   4  in (0, 0): above is off the grid, below is open, to (0, 1);
	##   5  in (8, 4): above is an obstacle, below is off the grid, left is
	##      open, to (7, 4);
	##   6  in (6, 2), sealed, vel (5, -5) with carries (3, -3): its steps
	##      are 0, no wall test runs, and it stays with its velocity and
	##      the totals 8 and -8 as its carries (R16);
	##   7  in (6, 2), sealed, vel (200_000, 0): its step is blocked by its
	##      own cell, x is clamped to 7 * POS_ONE - 1 with velocity and
	##      carry 0, and it stays there;
	##   8  in (2, 4), in the bottom row: above is an obstacle, below is
	##      off the grid, and both the left and the right are open: left
	##      comes first, to (1, 4).
	## A pushed particle arrives with velocity and carries 0.
	var s := _blank(9, 5)
	for cell: Vector2i in [Vector2i(1, 2), Vector2i(3, 2), Vector2i(3, 1), Vector2i(5, 2), Vector2i(5, 1), Vector2i(5, 3), Vector2i(7, 2),
			Vector2i(7, 1), Vector2i(7, 3), Vector2i(6, 2), Vector2i(6, 1), Vector2i(6, 3), Vector2i(0, 0), Vector2i(8, 4), Vector2i(8, 3),
			Vector2i(2, 4), Vector2i(2, 3)]:
		_wall(s, cell.x, cell.y)
	var quarter := POS_ONE / 4
	for cell: Vector2i in [Vector2i(1, 2), Vector2i(3, 2), Vector2i(5, 2), Vector2i(7, 2), Vector2i(0, 0), Vector2i(8, 4)]:
		var i := L.add(s, cell.x * POS_ONE + quarter, cell.y * POS_ONE + quarter, 7, -7, H.WATER, LIQUID, SPAWN, 1)
		s.particles[i * LiquidConstants.PARTICLE_WORDS + W_CARRY_X] = 2
		s.particles[i * LiquidConstants.PARTICLE_WORDS + W_CARRY_Y] = 2
	var sealed := L.add(s, 6 * POS_ONE + quarter, 2 * POS_ONE + quarter, 5, -5, H.WATER, LIQUID, SPAWN, 1)
	s.particles[sealed * LiquidConstants.PARTICLE_WORDS + W_CARRY_X] = 3
	s.particles[sealed * LiquidConstants.PARTICLE_WORDS + W_CARRY_Y] = -3
	L.add(s, 6 * POS_ONE + quarter, 2 * POS_ONE + HALF, 200_000, 0, H.WATER, LIQUID, SPAWN, 1)
	var between := L.add(s, 2 * POS_ONE + quarter, 4 * POS_ONE + quarter, 7, -7, H.WATER, LIQUID, SPAWN, 1)
	s.particles[between * LiquidConstants.PARTICLE_WORDS + W_CARRY_X] = 2
	s.particles[between * LiquidConstants.PARTICLE_WORDS + W_CARRY_Y] = 2
	return s


static func surface_state() -> LiquidState:
	## Stage 15 alone, 10x4: the free-surface conversion on both sides of
	## its thresholds (LIQ_MIN_Q = 131_072, FLUID_FILL_Q = 524_288), the
	## fills and the mask set by hand. Obstacles at (4, 1) and (5, 1). The
	## particles, steam bubbles of 1000 quanta and an energy of 40 but
	## where said:
	##   0  (0, 0), the top row, fill_liquid 131_071: converts;
	##   1  (1, 0), fill_liquid 131_072: stays;
	##   2  (2, 2) under the open cell (2, 1) whose fill_liquid is 131_071:
	##      converts;
	##   3  (3, 2) under (3, 1) with fill_liquid 131_072: covered, stays;
	##   4  (4, 2) under the obstacle (4, 1), fill_all 524_287: converts;
	##   5  (5, 2) under the obstacle (5, 1), fill_all 524_288: a packed
	##      pocket, stays;
	##   6  (0, 0), water, KIND_LIQUID: no bubble, untouched;
	##   7  (0, 0), steam, dead: untouched;
	##   8, 9, 10  (7, 0), steam of 1000, 2000 and 3000 with energies 2^31 -
	##      1, 2^31 - 1 and 5: one entry takes 6000 and 2^32 + 3 of energy,
	##      the words (1, 3);
	##   11, 12  (8, 0), steam of 111 with energy 7 and air of 222 with
	##      energy 9: two entries of one cell;
	##   13 (9, 0), steam of 50 with energy 32, into an entry that held
	##      1000 and the energy words (2, 2^32 - 16): 1050 and (3, 16).
	var s := _blank(10, 4)
	_wall(s, 4, 1)
	_wall(s, 5, 1)
	s.fill_liquid[0] = LIQ_MIN - 1
	s.fill_liquid[1] = LIQ_MIN
	s.fill_liquid[1 * 10 + 2] = LIQ_MIN - 1
	s.fill_liquid[1 * 10 + 3] = LIQ_MIN
	s.fill_all[2 * 10 + 4] = HALF_FULL - 1
	s.fill_all[2 * 10 + 5] = HALF_FULL
	var steam := H.STEAM
	L.add(s, HALF, HALF, 0, 0, steam, GAS, 1000, 40)
	L.add(s, POS_ONE + HALF, HALF, 0, 0, steam, GAS, 1000, 40)
	L.add(s, 2 * POS_ONE + HALF, 2 * POS_ONE + HALF, 0, 0, steam, GAS, 1000, 40)
	L.add(s, 3 * POS_ONE + HALF, 2 * POS_ONE + HALF, 0, 0, steam, GAS, 1000, 40)
	L.add(s, 4 * POS_ONE + HALF, 2 * POS_ONE + HALF, 0, 0, steam, GAS, 1000, 40)
	L.add(s, 5 * POS_ONE + HALF, 2 * POS_ONE + HALF, 0, 0, steam, GAS, 1000, 40)
	L.add(s, HALF, HALF, 0, 0, H.WATER, LIQUID, 1000, 40)
	L.add(s, HALF, HALF, 0, 0, steam, GAS, 0, 40)
	L.add(s, 7 * POS_ONE + HALF, HALF, 0, 0, steam, GAS, 1000, LiquidMath.I32_MAX)
	L.add(s, 7 * POS_ONE + HALF, HALF, 0, 0, steam, GAS, 2000, LiquidMath.I32_MAX)
	L.add(s, 7 * POS_ONE + HALF, HALF, 0, 0, steam, GAS, 3000, 5)
	L.add(s, 8 * POS_ONE + HALF, HALF, 0, 0, steam, GAS, 111, 7)
	L.add(s, 8 * POS_ONE + HALF, HALF, 0, 0, H.AIR, GAS, 222, 9)
	L.add(s, 9 * POS_ONE + HALF, HALF, 0, 0, steam, GAS, 50, 32)
	var held := 9 * s.sub_cap + steam
	s.escaped_amount[held] = 1000
	s.escaped_energy_lo[held] = -16
	s.escaped_energy_hi[held] = 2
	return s


static func spigot_state(sub: int, rate: int, carry: int, aim_x: int, aim_y: int, on: bool) -> LiquidState:
	## The spigot's stage alone, 6x5: three particles of water lie in the
	## grid already, so a spawn takes the slots from 3 on, and the spigot
	## pours `sub` from the middle of cell (2, 1) at the given rate, carry
	## and aim, on or off; the spigot sums hold 500 and 600 from earlier
	## substeps of the tick.
	var s := _blank(6, 5)
	for x in range(3):
		L.add(s, x * POS_ONE + HALF, 3 * POS_ONE + HALF, 10, -10, H.WATER, LIQUID, SPAWN, 600_064)
	s.spigot = {"on": on, "x_q": 2 * POS_ONE + HALF, "y_q": POS_ONE + HALF, "vel_x_q": aim_x, "vel_y_q": aim_y,
		"substance": sub, "rate_q": rate, "carry": carry}
	s.spigot_amount = 500
	s.spigot_energy = 600
	return s


static func _fit_side(e: LiquidState, i: int, cell: int, stage: String, seen: Dictionary) -> void:
	## Counts for live particle i in an AIR cell the fit test's bound under
	## it (LiqBuoyancy.carried_below): the cell below at FRAC_ONE - amount,
	## which the particle fits to the quantum, or one quantum over it, which
	## it misses fitting by one; nothing for any other cell below, the
	## grid's edge and an obstacle among them.
	var below := cell + e.width
	if below >= e.cell_count or e.obstacle[below] == 1:
		return
	var room := ONE - e.particle(i, W_AMOUNT)
	if e.fill_all[below] == room:
		LiquidParity.count(seen, stage + ": a particle in an AIR cell over a cell it fits to the quantum")
	elif e.fill_all[below] == room + 1:
		LiquidParity.count(seen, stage + ": a particle in an AIR cell over a cell it misses by one quantum")


static func _rest_bound(sample: int, what: String, seen: Dictionary) -> void:
	## Counts a sample of the still field's test (S20) that stands at its
	## bound: one quantum under REST_SPEED_Q in magnitude, or at it.
	if absi(sample) == REST - 1:
		LiquidParity.count(seen, "stage 13: a %s sample one quantum under the rest speed" % what)
	elif absi(sample) == REST:
		LiquidParity.count(seen, "stage 13: a %s sample of the rest speed" % what)


static func _tally_g2p(e: LiquidState, seen: Dictionary) -> void:
	## Stage 13's branches on e: per particle its selection (dead, in a
	## WALL cell, in free flight, carried in an AIR cell, in a FLUID cell,
	## and for one in an AIR cell the fit test's bound under it) and, for
	## one that blends, its samples' weight sums and faces, the still
	## field's four samples at their bound and a moving particle in a field
	## at rest (S20: the saved samples read as the new ones), the two
	## shares' rounding, the rest rule's side and the cap's.
	var w := e.width
	var h := e.height
	for i in range(e.live):
		if e.particle(i, W_AMOUNT) == 0:
			LiquidParity.count(seen, "stage 13: a dead particle")
			continue
		var c := e.cell_of_particle(i)
		var t := e.type[c]
		if t == WALL:
			LiquidParity.count(seen, "stage 13: a particle in a WALL cell")
			continue
		if t == AIR:
			_fit_side(e, i, c, "stage 13", seen)
		if t == AIR and not LiqBuoyancy.carried_below(e, i):
			LiquidParity.count(seen, "stage 13: a particle in free flight")
			continue
		LiquidParity.count(seen, "stage 13: a carried particle in an AIR cell" if t == AIR else "stage 13: a particle in a FLUID cell")
		var px := e.particle(i, W_POS_X)
		var py := e.particle(i, W_POS_Y)
		for stencil: PackedInt32Array in [LiqP2g.stencil(px, py - HALF, w, h - 1, w + 1), LiqP2g.stencil(px - HALF, py, w - 1, h, w)]:
			var weights := 0
			var missing := false
			for n in range(4):
				if stencil[n] >= 0:
					weights += stencil[4 + n]
				else:
					missing = true
			if missing:
				LiquidParity.count(seen, "stage 13: a sample with a face past the lattice")
			if weights == LiquidConstants.WEIGHT_ONE:
				LiquidParity.count(seen, "stage 13: a sample whose weights sum to WEIGHT_ONE")
			elif weights == LiquidConstants.WEIGHT_ONE - 2:
				LiquidParity.count(seen, "stage 13: a sample whose weights sum to 65_534")
		var pics: Array[int] = [LiqG2p.sample(e.u, px, py - HALF, w, h - 1, w + 1), LiqG2p.sample(e.v, px - HALF, py, w - 1, h, w)]
		var olds: Array[int] = [LiqG2p.sample(e.u_old, px, py - HALF, w, h - 1, w + 1), LiqG2p.sample(e.v_old, px - HALF, py, w - 1, h, w)]
		_rest_bound(pics[0], "new u", seen)
		_rest_bound(olds[0], "saved u", seen)
		_rest_bound(pics[1], "new v", seen)
		_rest_bound(olds[1], "saved v", seen)
		if LiqG2p.field_at_rest(pics[0], olds[0], pics[1], olds[1]):
			olds = [pics[0], pics[1]]
			if e.particle(i, W_VEL_X) != 0 or e.particle(i, W_VEL_Y) != 0:
				LiquidParity.count(seen, "stage 13: a moving particle in a field at rest")
		var blended: Array[int] = []
		for axis in range(2):
			var vel := e.particle(i, W_VEL_X + axis)
			var pic := pics[axis]
			var old := olds[axis]
			var delta := pic - old
			var pull := pic - vel
			if delta < 0 and (-delta * LiquidConstants.FLIP_NUM) % LiquidConstants.FLIP_DEN != 0:
				LiquidParity.count(seen, "stage 13: a negative FLIP share that does not divide evenly")
			if pull < 0 and (-pull * LiqG2p.PIC_NUM) % LiquidConstants.FLIP_DEN != 0:
				LiquidParity.count(seen, "stage 13: a negative PIC share that does not divide evenly")
			blended.append(vel + LiquidMath.div_oriented_i64(delta * LiquidConstants.FLIP_NUM, LiquidConstants.FLIP_DEN)
				+ LiquidMath.div_oriented_i64(pull * LiqG2p.PIC_NUM, LiquidConstants.FLIP_DEN))
		var under_x := absi(blended[0]) < REST
		var under_y := absi(blended[1]) < REST
		if under_x and under_y:
			if blended[0] != 0 or blended[1] != 0:
				LiquidParity.count(seen, "stage 13: the rest rule zeroes a velocity")
			if absi(blended[0]) == REST - 1 and absi(blended[1]) == REST - 1:
				LiquidParity.count(seen, "stage 13: a speed one quantum under the rest speed on both axes")
			continue
		if absi(blended[0]) == REST or absi(blended[1]) == REST:
			LiquidParity.count(seen, "stage 13: a speed of the rest speed itself")
		LiquidParity.count(seen, "stage 13: a velocity under the rest speed on one axis alone" if under_x or under_y
			else "stage 13: a velocity at or above the rest speed on both axes")
		for value in blended:
			if value > CAP:
				LiquidParity.count(seen, "stage 13: the cap clamps a velocity above it")
			elif value < -CAP:
				LiquidParity.count(seen, "stage 13: the cap clamps a velocity below it")
			elif absi(value) == CAP:
				LiquidParity.count(seen, "stage 13: a velocity of the cap itself")


static func _fit_bound(e: LiquidState, i: int, dest: int, direction: String, seen: Dictionary) -> void:
	## Counts the fit test's bound at dest for live particle i pushing in
	## `direction` ("sinking ... over" or "rising ... under"): dest at
	## FRAC_ONE - amount, which the particle fits to the quantum, or one
	## quantum over it.
	var room := ONE - e.particle(i, W_AMOUNT)
	if e.fill_all[dest] == room:
		LiquidParity.count(seen, "stage 13b: a %s a cell it fits to the quantum" % direction)
	elif e.fill_all[dest] == room + 1:
		LiquidParity.count(seen, "stage 13b: a %s a cell it misses by one quantum" % direction)


static func _tally_buoyancy(e: LiquidState, seen: Dictionary) -> void:
	## Stage 13b's branches on e, as LiqBuoyancy.run stands (gas alone;
	## the support on the fit test): per particle whether it is dead or no
	## gas (and for a liquid or a sediment particle that is a minority of
	## its FLUID cell, which the push on every kind would have moved, its
	## kind); for a gas particle whether it is outside a FLUID cell or of
	## its cell's majority; for a gas minority, which way it pushes and
	## what lies there (the support rule's clauses with their verdicts, the
	## fit test's two sides and its bound to the quantum, a bubble under an
	## AIR cell, which is never afloat); and for one that is pushed, the
	## cap's side.
	var w := e.width
	for i in range(e.live):
		if e.particle(i, W_AMOUNT) == 0:
			LiquidParity.count(seen, "stage 13b: a dead particle")
			continue
		var c := e.cell_of_particle(i)
		var kind := e.particle(i, W_KIND)
		if kind != GAS:
			LiquidParity.count(seen, "stage 13b: a particle that is no gas")
			if e.type[c] == FLUID and not LiqBuoyancy.is_majority(e, i):
				LiquidParity.count(seen, "stage 13b: a sediment minority met by the skip" if kind == SEDIMENT
					else "stage 13b: a liquid minority met by the skip")
			continue
		if e.type[c] != FLUID:
			LiquidParity.count(seen, "stage 13b: a particle outside a FLUID cell")
			continue
		if LiqBuoyancy.is_majority(e, i):
			LiquidParity.count(seen, "stage 13b: a particle of its cell's majority")
			continue
		var rho_self := e.substance_density[e.particle(i, W_SUBSTANCE)]
		var rho_amb := e.substance_density[e.dominant[c]]
		var room := ONE - e.particle(i, W_AMOUNT)
		if rho_self > rho_amb:
			var below := c + w
			if below >= e.cell_count:
				LiquidParity.count(seen, "stage 13b: a sinking particle in the bottom row")
			elif e.obstacle[below] == 1:
				LiquidParity.count(seen, "stage 13b: a sinking particle over an obstacle")
			else:
				_fit_bound(e, i, below, "sinking particle over", seen)
				if e.fill_all[below] <= room:
					LiquidParity.count(seen, "stage 13b: a sinking particle over a cell it fits")
				elif e.substance_density[e.dominant[below]] >= rho_self:
					LiquidParity.count(seen, "stage 13b: a sinking particle over a cell it does not fit that carries it")
				else:
					LiquidParity.count(seen, "stage 13b: a sinking particle over a cell it does not fit, of a lighter majority")
		elif rho_self < rho_amb:
			var above := c - w
			if above < 0:
				LiquidParity.count(seen, "stage 13b: a rising particle in the top row")
			elif e.obstacle[above] == 1:
				LiquidParity.count(seen, "stage 13b: a rising particle under an obstacle")
			else:
				if e.fill_all[above] < HALF_FULL:
					LiquidParity.count(seen, "stage 13b: a bubble under an AIR cell")
				_fit_bound(e, i, above, "rising particle under", seen)
				if e.fill_all[above] <= room:
					LiquidParity.count(seen, "stage 13b: a rising particle under a cell it fits")
				elif e.substance_density[e.dominant[above]] <= rho_self:
					LiquidParity.count(seen, "stage 13b: a rising particle under a cell it does not fit that holds it")
				else:
					LiquidParity.count(seen, "stage 13b: a rising particle under a cell it does not fit, of a heavier majority")
		if LiqBuoyancy.supported(e, i):
			continue
		var pushed := e.particle(i, W_VEL_Y) + LiquidMath.div_oriented_i64(GRAVITY * (rho_self - rho_amb), maxi(rho_self, rho_amb))
		if pushed > CAP:
			LiquidParity.count(seen, "stage 13b: the cap clamps a sinking particle")
		elif pushed < -CAP:
			LiquidParity.count(seen, "stage 13b: the cap clamps a rising particle")
		else:
			LiquidParity.count(seen, "stage 13b: a push inside the cap")


static func _blocked(e: LiquidState, x: int, y: int) -> bool:
	## LiqAdvect._blocked: whether the position is off the grid or in an
	## obstacle cell.
	if x < 0 or y < 0 or x >= e.width * POS_ONE or y >= e.height * POS_ONE:
		return true
	return e.obstacle[(y >> FixedMath.POS_SHIFT) * e.width + (x >> FixedMath.POS_SHIFT)] == 1


static func _tally_advect(e: LiquidState, seen: Dictionary) -> void:
	## Stage 14's branches on e, the stage's own steps taken again for each
	## particle: the gravity's three cases and its cap; per axis an open
	## step, a zero step that keeps a carry, a negative total that does
	## not divide evenly, a step into an obstacle or off the grid on each
	## side, the two landings a quantum apart at an obstacle's edge, and a
	## y step blocked in the column x entered; then the push-out's five
	## ends and a neighbour off the grid.
	var w := e.width
	var h := e.height
	var span_x := w * POS_ONE
	var span_y := h * POS_ONE
	for i in range(e.live):
		if e.particle(i, W_AMOUNT) == 0:
			LiquidParity.count(seen, "stage 14: a dead particle")
			continue
		var px := e.particle(i, W_POS_X)
		var py := e.particle(i, W_POS_Y)
		var vx := e.particle(i, W_VEL_X)
		var vy := e.particle(i, W_VEL_Y)
		var cx := px >> FixedMath.POS_SHIFT
		var cy := py >> FixedMath.POS_SHIFT
		var t := e.type[cy * w + cx]
		if t == AIR:
			_fit_side(e, i, cy * w + cx, "stage 14", seen)
		if t == AIR and not LiqBuoyancy.carried_below(e, i):
			LiquidParity.count(seen, "stage 14: gravity on a particle in free flight")
			if vy + GRAVITY > CAP:
				LiquidParity.count(seen, "stage 14: the cap clamps a falling particle")
			vy = clampi(vy + GRAVITY, -CAP, CAP)
		elif t == AIR:
			LiquidParity.count(seen, "stage 14: a carried particle in an AIR cell takes no gravity")
		elif t == FLUID:
			LiquidParity.count(seen, "stage 14: a particle in a FLUID cell takes no gravity")
		var sealed_blocked := false
		var total_x := vx + e.particle(i, W_CARRY_X)
		var step_x := LiquidMath.div_oriented_i64(total_x, SUBSTEPS)
		var carry_x := total_x - step_x * SUBSTEPS
		if total_x < 0 and (-total_x) % SUBSTEPS != 0:
			LiquidParity.count(seen, "stage 14: a negative total that does not divide evenly")
		var old_x := px
		if step_x == 0:
			if total_x != 0:
				LiquidParity.count(seen, "stage 14: a zero step that keeps a carry")
		else:
			var new_x := px + step_x
			if _blocked(e, new_x, py):
				if new_x >= span_x:
					LiquidParity.count(seen, "stage 14: a step off the grid's right edge")
				elif new_x < 0:
					LiquidParity.count(seen, "stage 14: a step off the grid's left edge")
				else:
					LiquidParity.count(seen, "stage 14: a step into an obstacle to the right" if step_x > 0 else "stage 14: a step into an obstacle to the left")
					if (new_x >> FixedMath.POS_SHIFT) != cx and (new_x & (POS_ONE - 1)) == 0 and step_x > 0:
						LiquidParity.count(seen, "stage 14: a step that lands on an obstacle's first quantum")
					if e.obstacle[cy * w + cx] == 1:
						sealed_blocked = true
				px = (cx + 1) * POS_ONE - 1 if step_x > 0 else cx * POS_ONE
				vx = 0
				carry_x = 0
			else:
				LiquidParity.count(seen, "stage 14: an open step on x")
				if (new_x & (POS_ONE - 1)) == POS_ONE - 1 and _blocked(e, new_x + 1, py):
					LiquidParity.count(seen, "stage 14: a step that lands on the last quantum before an obstacle")
				px = new_x
		var total_y := vy + e.particle(i, W_CARRY_Y)
		var step_y := LiquidMath.div_oriented_i64(total_y, SUBSTEPS)
		var carry_y := total_y - step_y * SUBSTEPS
		if total_y < 0 and (-total_y) % SUBSTEPS != 0:
			LiquidParity.count(seen, "stage 14: a negative total that does not divide evenly")
		if step_y == 0:
			if total_y != 0:
				LiquidParity.count(seen, "stage 14: a zero step that keeps a carry")
		else:
			var new_y := py + step_y
			if _blocked(e, px, new_y):
				if new_y >= span_y:
					LiquidParity.count(seen, "stage 14: a step off the grid's bottom edge")
				elif new_y < 0:
					LiquidParity.count(seen, "stage 14: a step off the grid's top edge")
				else:
					LiquidParity.count(seen, "stage 14: a step into an obstacle below" if step_y > 0 else "stage 14: a step into an obstacle above")
					if not _blocked(e, old_x, new_y):
						LiquidParity.count(seen, "stage 14: a y step blocked in the column the x step entered")
				py = (cy + 1) * POS_ONE - 1 if step_y > 0 else cy * POS_ONE
				vy = 0
				carry_y = 0
			else:
				LiquidParity.count(seen, "stage 14: an open step on y")
				py = new_y
		px = clampi(px, 0, span_x - 1)
		py = clampi(py, 0, span_y - 1)
		cx = px >> FixedMath.POS_SHIFT
		cy = py >> FixedMath.POS_SHIFT
		if e.obstacle[cy * w + cx] != 1:
			continue
		var names: PackedStringArray = ["up", "down", "left", "right"]
		var pushed := ""
		for n in range(4):
			var nx := cx + LiqAdvect.DX[n]
			var ny := cy + LiqAdvect.DY[n]
			if nx < 0 or ny < 0 or nx >= w or ny >= h:
				LiquidParity.count(seen, "stage 14: a neighbour of the push-out that is off the grid")
				continue
			if e.obstacle[ny * w + nx] == 1:
				continue
			pushed = names[n]
			break
		if pushed != "":
			LiquidParity.count(seen, "stage 14: a particle in an obstacle pushed " + pushed)
		elif sealed_blocked:
			LiquidParity.count(seen, "stage 14: a sealed particle whose step the obstacle blocks")
		elif vx != 0 or vy != 0 or carry_x != 0 or carry_y != 0:
			LiquidParity.count(seen, "stage 14: a particle sealed in an obstacle keeps its velocity and its carry")


static func _tally_surface(e: LiquidState, seen: Dictionary) -> void:
	## Stage 15's branches on e: per particle whether it is a live bubble
	## and, for one, which clause of the rule decides it, with the three
	## thresholds a quantum apart; and from the entries the converted ones
	## go into, a sum past one word, two bubbles in one entry, two gases
	## in one cell and an entry that held gas already.
	var w := e.width
	var into := {}
	var cells := {}
	for i in range(e.live):
		if e.particle(i, W_KIND) != GAS:
			LiquidParity.count(seen, "stage 15: a particle that is no gas")
			continue
		if e.particle(i, W_AMOUNT) == 0:
			LiquidParity.count(seen, "stage 15: a dead bubble")
			continue
		var c := e.cell_of_particle(i)
		var converts := false
		if e.fill_liquid[c] >= LIQ_MIN:
			if e.fill_liquid[c] == LIQ_MIN:
				LiquidParity.count(seen, "stage 15: a bubble in LIQ_MIN_Q of liquid stays")
		elif c < w:
			converts = true
			LiquidParity.count(seen, "stage 15: a bubble in the top row converts")
			if e.fill_liquid[c] == LIQ_MIN - 1:
				LiquidParity.count(seen, "stage 15: a bubble one quantum under LIQ_MIN_Q of liquid converts")
		elif e.obstacle[c - w] == 1:
			converts = e.fill_all[c] < HALF_FULL
			if e.fill_all[c] == HALF_FULL - 1:
				LiquidParity.count(seen, "stage 15: a bubble under an obstacle one quantum under half full converts")
			elif e.fill_all[c] == HALF_FULL:
				LiquidParity.count(seen, "stage 15: a bubble under an obstacle in a half-full cell stays")
		else:
			converts = e.fill_liquid[c - w] < LIQ_MIN
			if e.fill_liquid[c - w] == LIQ_MIN - 1:
				LiquidParity.count(seen, "stage 15: a bubble under an open cell one quantum under LIQ_MIN_Q converts")
			elif e.fill_liquid[c - w] == LIQ_MIN:
				LiquidParity.count(seen, "stage 15: a bubble under an open cell of LIQ_MIN_Q stays")
		if not converts:
			continue
		var at := c * e.sub_cap + e.particle(i, W_SUBSTANCE)
		var energy := LiquidMath.to_i64(e.escaped_energy_hi[at], e.escaped_energy_lo[at]) if not into.has(at) else int(into[at])
		if not into.has(at):
			if e.escaped_amount[at] != 0:
				LiquidParity.count(seen, "stage 15: an entry that already held escaped gas")
			if cells.has(c):
				LiquidParity.count(seen, "stage 15: two gases in one cell")
			cells[c] = true
		else:
			LiquidParity.count(seen, "stage 15: two bubbles into one entry")
		energy += e.particle(i, W_ENERGY)
		if energy > LiquidMath.MASK32 and (not into.has(at) or int(into[at]) <= LiquidMath.MASK32):
			LiquidParity.count(seen, "stage 15: an escaped energy sum past one word")
		into[at] = energy


static func _tally_spigot(e: LiquidState, tick: int, substep: int, run_seed: int, seen: Dictionary) -> void:
	## The spigot's branches on e: off; nothing to spawn; a remainder
	## alone, full particles with one, full particles without; a carry
	## taken in and a carry left; and per spawned particle its draw's
	## sign, the cap's side on each axis and a negative perpendicular
	## share that does not divide evenly; the run seed's and the tick's
	## high words; a substance other than water.
	var on: bool = e.spigot["on"]
	if not on:
		LiquidParity.count(seen, "the spigot: off")
		return
	var rate: int = e.spigot["rate_q"]
	var carry: int = e.spigot["carry"]
	var total := rate + carry
	var amount := total / SUBSTEPS
	var full := amount / SPAWN
	var rest := amount - full * SPAWN
	if carry > 0:
		LiquidParity.count(seen, "the spigot: a carry taken in")
	if total - amount * SUBSTEPS > 0:
		LiquidParity.count(seen, "the spigot: a carry left")
	if amount == 0:
		LiquidParity.count(seen, "the spigot: nothing to spawn")
		return
	if full == 0:
		LiquidParity.count(seen, "the spigot: a remainder particle alone")
	elif rest > 0:
		LiquidParity.count(seen, "the spigot: full particles and a remainder")
	else:
		LiquidParity.count(seen, "the spigot: full particles and no remainder")
	if run_seed >> 32 != 0:
		LiquidParity.count(seen, "the spigot: a run seed past one word")
	if tick >> 32 != 0:
		LiquidParity.count(seen, "the spigot: a tick past one word")
	var sub: int = e.spigot["substance"]
	if sub != H.WATER:
		LiquidParity.count(seen, "the spigot: a substance other than water")
	var aim_x: int = e.spigot["vel_x_q"]
	var aim_y: int = e.spigot["vel_y_q"]
	for n in range(full + (1 if rest > 0 else 0)):
		var f := (FixedMath.hash32(run_seed, tick, substep, n) % (2 * SPREAD + 1)) - SPREAD
		if f < 0:
			LiquidParity.count(seen, "the spigot: a spread draw below 0")
		elif f > 0:
			LiquidParity.count(seen, "the spigot: a spread draw above 0")
		for share: int in [-aim_y * f, aim_x * f]:
			if share < 0 and (-share) % ONE != 0:
				LiquidParity.count(seen, "the spigot: a negative perpendicular share that does not divide evenly")
		for value: int in [aim_x + LiquidMath.div_oriented_i64(-aim_y * f, ONE), aim_y + LiquidMath.div_oriented_i64(aim_x * f, ONE)]:
			if value > CAP:
				LiquidParity.count(seen, "the spigot: the cap clamps a spawned velocity above it")
			elif value < -CAP:
				LiquidParity.count(seen, "the spigot: the cap clamps a spawned velocity below it")
