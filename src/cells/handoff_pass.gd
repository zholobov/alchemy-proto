class_name HandoffPass
extends RefCounted
## The handoffs between the cell world and the liquid solver at the tick
## (liquids design 2026-11-02, 7.5; core 6.3 in quanta; plan Task 14;
## rulings R37, R39, R50 to R60, R62 and R64), run after the gas pass and before the
## bridge's apply, which takes the removes the pass queues on the bridge
## and the spawn requests it makes. Two rules, each one walk in index
## order over the cells its rule can act in, the rest walk first (R39;
## the walks: run). The erosion walk is not gated on chunk sleep: its
## inputs are the world and the solver's readback, whose velocities move
## where no chunk is marked. The rest walk is left out while the liquid
## rests (LiquidBridge.rests, which reads the sleeper's flags; run says
## why that is the identity). The pass marks every cell it changes. The
## settled flag is the powder pass's
## reading of a cell, and the pass writes it in one case only: erosion
## clears it when it leaves the cell with no powder (R52). Sediment that
## rests this tick is judged by erosion with the flag as the powder pass
## left it, and the next tick's powder pass moves or settles the grains.
## Nothing eroded in a tick rests in it (a spawn request is a particle
## only after the apply, and a portion of the world at the next build),
## while sediment that rests in a cell the powder pass had settled joins
## its powder and can erode into a fast neighbour in the same tick: rest
## reads the cell's own velocity (under 8 * REST_SPEED_Q = 5_240 on each
## axis), erosion the neighbour's (sand erodes above 64_210 beside clear
## water, at any fill of the neighbour that counts). Every body is
## integer-only; each product's bound is in its function's comment.
##
## The draft law (R56): a liquid floats only what it can carry. A mass is
## a raw product, amount * density_q, never divided. A cell's carrier mass
## M is that of its liquid (world.carrier_mass: the room-taking
## OWNER_LIQUID portions of liquid-phase substances) and its float load L
## that of its light sediment, the sediment portions no denser than its
## world.liquid_density. A light layer floats while L <= M. Both rules
## read this one inequality per cell: rest keeps light sediment
## liquid-owned up to it, and the lift's offer (R62) is what is left
## under it in the liquid above the powder.
##
## Sediment rest (7.5). A cell rests its sediment when the cell below is
## an obstacle of the bridge's mask, or the cell is in the grid's bottom
## row, and its readback velocity is under REST_BOUND_Q by magnitude on
## each axis. The mask is the one the previous apply uploaded (the apply
## rebuilds it after the handoffs): one tick late by design, and all open
## before the first apply. The readback is the one this tick's build
## consumed (ruling R36). Every sediment portion of such a cell
## (LiquidBridge.is_sediment, the reading the build enters it by) goes to
## OWNER_POWDER in that tick through world.move_owner, which never refuses
## (R53: it merges into the cell's powder portion of the substance, else
## re-owns the slot in place), and its remove is queued, add_remove(cell,
## substance, KIND_SEDIMENT, amount, amount): the solver's particles of
## that slot die at the apply. One kind of portion is left (R56): light
## sediment the cell's own liquid carries. With rho_own =
## world.liquid_density(cell) > 0 and M the cell's carrier mass, the walk
## keeps a running load, from 0, over the slots in order: a sediment
## portion with density_q <= rho_own stays liquid-owned and queues nothing
## when running + amount * density_q <= M, and the running load takes its
## mass; one that does not fit rests whole, as every denser portion does
## and all the sediment of a cell with no liquid-phase portion. The energy
## stays in the cell; the liquid's share of it shrinks with its thermal
## mass and the apply's set_energy follows.
##
## Kind from phase (R51, R60). The world stores no kind: a liquid-owned
## portion's kind is its substance's phase (liquid phase: liquid; powder
## phase: sediment; gas phase: a bubble; a solid-phase substance has no
## kind and is never liquid-owned). That is an invariant of the two sims,
## not a reading the rest rule makes true. Its producers take the kind
## from the owner they hand over: the powder pass's hand-off and erosion
## request KIND_SEDIMENT for OWNER_POWDER matter, the gas pass's trap
## KIND_GAS for OWNER_GAS matter; the spigot and liquid paint enter
## liquid. So the owner must agree with the phase where matter enters: a
## paint event's owner agrees with its substance's phase, and a spigot's
## substance is a liquid (the entry rule, CellTick._is_input and
## CellTick._spigot_applies; plan Task 15). The check is the bridge's
## build: it asserts LiquidBridge.kind_agrees, true exactly for the kind
## the phase gives, for every merge slot and overflow entry it enters, and
## a gas phase for every escaped entry.
##
## Erosion and lift (core 6.3; R56 to R59, R62). A settled cell gives one
## powder portion per tick (CellWorld.is_powder, the powder pass's
## reading) to a 4-neighbour holding liquid. The neighbours are scanned
## right, down, left, up (the gas pass's order), in bounds only; one
## counts when its carrier_amount is at least LIQ_MIN_Q (R57: the gate
## reads the portions liquid_density is measured over, so sediment or
## bubbles alone are no liquid). Each counting neighbour makes a portion
## an offer by its own liquid (R59): rho_c is its
## CellWorld.liquid_density, the density of its liquid-phase portions
## alone (it does not depend on the fill, and settled powder or sediment
## in the neighbour is no part of it), and rho_p the portion's density_q.
## A powder no denser than that liquid, rho_p <= rho_c, is light in it
## (core 6.3: v_crit 0), and a liquid lifts a light powder only from
## above (R62, the lift law): the neighbour above the cell offers what
## its liquid can still carry of it, at any speed, 0 included:
## min(amount, spare / rho_p) with spare = max(0, M - L), M and L that
## neighbour's carrier mass and float load; a neighbour beside or below
## offers a light powder nothing (the powder lies beside that liquid, or
## floats on it). Buoyancy is vertical: with the powder pass's sink rule
## (a powder sinks down into a lighter liquid, R55 and R63) nothing in
## the laws moves a light powder sideways. A cell is the cell above
## exactly one cell and a cell erodes one portion a tick, so no liquid is
## asked twice for a lift in one run and the offer needs no tally. A
## denser powder is offered core 6.3's rate by a counting neighbour on
## any side: nothing when v <= v_crit, else min(amount,
## EROSION_RATE_TICK_Q * (v - v_crit) / v_crit), with v the neighbour's
## speed, isqrt(vel_x^2 + vel_y^2) of the readback, and v_crit =
## critical_speed(rho_p, rho_c). A liquid without density (rho_c 0)
## offers nothing, and a powder without density is light in any other
## and is offered whole by the one above it (R64). The taker is the
## neighbour offering the most, the first in the scan order on a tie (the
## documented tie-break, P3); for one liquid the rate grows with the
## speed, so below the clamp at the amount that is R37's fastest
## neighbour. The cell's portion is the first in slot order with a
## positive offer (R58: a dense portion no neighbour is fast enough for
## does not shield a light one behind it), and a figure under one quantum
## is no offer (no request, no mark). What leaves takes the energy_share
## of its fine thermal mass, formed before the amount leaves (R1, R2),
## into a spawn request {cell: the taker, substance, kind: KIND_SEDIMENT,
## amount, energy}; the cell is compacted when the portion empties, its
## settled flag is cleared when no powder is left in it (R52: a partly
## eroded cell, or one whose other powder portion remains, keeps the
## flag), and both cells are marked. A cell erodes at most once per tick.
## The requests are sorted at the end of the run (P3).
## EROSION_K_Q squared, 2_748_695_184: between 2^31 and 2^32.
const EROSION_K2 := LiquidConstants.EROSION_K_Q * LiquidConstants.EROSION_K_Q
## The rest rule's bound on each axis of the readback velocity (POS_ONE
## per tick): 8 * REST_SPEED_Q = 5_240, a tenth of a cell per tick (7.5).
const REST_BOUND_Q := 8 * LiquidConstants.REST_SPEED_Q
## The neighbour above a cell in _neighbour's order, the one neighbour
## whose liquid lifts a light powder (R62).
const NEIGHBOUR_UP := 3


func run(world: CellWorld, props: CellProps, bridge: LiquidBridge, sleep: ChunkSleep) -> void:
	## One tick's handoffs: the rest walk in index order, then the erosion
	## walk (R39), then the spawn requests' sort (P3). The readback must be
	## the one this tick's build left on the bridge.
	## The walks (plan Task 22b of 2026-11-15; until it each rule was
	## asked of every cell of the world). The rest rule acts on a cell's
	## sediment, a liquid-owned portion, and returns from any other cell
	## with nothing done, so the walk visits the cells that hold a
	## liquid-owned portion: the owners' array is searched for the next
	## such slot (a search the engine makes, not the script) and the walk
	## goes on behind that slot's cell; the rule writes its own cell
	## alone, so no cell ahead gains or loses its liquid by it. And the
	## walk is not made while the liquid rests (LiquidBridge.rests, where
	## the proof is: the last tick's walk rested nothing and no cell that
	## holds liquid was written since). The erosion rule acts on a
	## settled cell and returns from any other, so that walk visits the
	## cells whose settled flag is 1, found the same way; the rule clears
	## no flag but its own cell's. The order of the cells and of every
	## effect is the old one.
	var readback := bridge.readback
	assert(readback != null and readback.vel_x.size() == world.cell_count and readback.vel_y.size() == world.cell_count,
		"HandoffPass.run: no readback of the world's size (the bridge's build runs before the pass)")
	if not bridge.rests(sleep):
		var slot := world.owner.find(CellWorld.OWNER_LIQUID)
		while slot >= 0:
			var cell := slot / CellWorld.SLOTS
			_rest(world, props, bridge, readback, sleep, cell)
			slot = world.owner.find(CellWorld.OWNER_LIQUID, (cell + 1) * CellWorld.SLOTS)
	var settled := world.settled.find(1)
	while settled >= 0:
		_erode(world, props, readback, sleep, settled)
		settled = world.settled.find(1, settled + 1)
	world.sort_spawn_requests()


static func critical_speed(rho_p: int, rho_l: int) -> int:
	## The speed above which a liquid of density rho_l > 0 erodes a powder
	## of density rho_p (core 6.3: v_crit = EROSION_K * sqrt(max(rho_p /
	## rho_l - 1, 0))), in POS_ONE per tick: 0 for a powder no denser than
	## the liquid, which is light in it (what a liquid does with a light
	## powder is the lift law's, R62), else the floor root of the integer
	## rational EROSION_K_Q^2 * (rho_p - rho_l) / rho_l. EROSION_K2 is under
	## 2^32 and a difference of int32 densities under 2^31, so the product
	## stays under 2^63 (D4). The root is at least 1 for rho_p > rho_l:
	## EROSION_K2 exceeds 2^31, hence any int32 rho_l, and the difference
	## is at least 1, so the quotient is at least 1. So the result is 0
	## exactly when rho_p <= rho_l.
	assert(rho_l > 0, "HandoffPass.critical_speed: a liquid without density")
	if rho_p <= rho_l:
		return 0
	return FixedMath.isqrt(FixedMath.mul_div(EROSION_K2, rho_p - rho_l, rho_l))


static func _rest(world: CellWorld, props: CellProps, bridge: LiquidBridge, readback: BridgeReadback, sleep: ChunkSleep,
		cell: int) -> void:
	## Sediment rest for one cell (7.5; R53, R56): over an obstacle of the
	## bridge's mask or in the bottom row, and slower than REST_BOUND_Q on
	## each axis, every sediment portion the cell's own liquid does not
	## carry goes to OWNER_POWDER with its remove queued, and the cell is
	## marked. The cell's liquid is read once, and only when the walk has
	## found a sediment portion (a cell without sediment costs the slot
	## walk alone): M = world.carrier_mass(cell), the mass of its
	## liquid-phase liquid-owned portions, and rho_own =
	## world.liquid_density(cell), 0 when it holds none; a re-owned
	## sediment portion is no part of either, so neither changes in the
	## walk. The draft law (R56), over the slots in order with a running
	## load from 0:
	##   rho_own == 0 or density_q[sub] > rho_own      the portion rests
	##   mass = amount * density_q[sub]                raw: FRAC * FRAC, at most 2^25 * 2^26 = 2^51
	##   running + mass <= M                           it stays liquid-owned, queues nothing, and
	##                                                 running takes its mass
	##   else                                          the whole portion rests
	## An amount is a liquid portion, a merge sum of the bridge, whose
	## stated bound is CellWorld.PORTION_MAX_Q = 2^25 quanta (rulings R65
	## and R135 of 2026-11-12: nothing holds a portion under it, the build
	## reports one above), and the density_q of a substance a solver
	## carries is under 2^26 (LiquidTableRange). With every portion at or
	## under the bound running is at most M when a mass is added to it and
	## M is under 2^54 (CellWorld.carrier_mass), so the sum stays under
	## 2^55 (D4), and past the bound the sums hold while they stay under
	## 2^63; nothing is divided. A dense portion and a rested one are no
	## part of the load.
	## move_owner never refuses; it compacts the cell only when it merges,
	## and no slot index is held across that: the scan then starts over and
	## the running load with it (the portions that stayed are counted again,
	## the rested ones are powder now), at most SLOTS times, since each
	## merge frees a slot.
	var below := cell + world.width
	if below < world.cell_count and bridge.obstacle_mask[below] == 0:
		return
	if absi(readback.vel_x[cell]) >= REST_BOUND_Q or absi(readback.vel_y[cell]) >= REST_BOUND_Q:
		return
	var carrier := -1
	var rho_own := 0
	var running := 0
	var base := cell * CellWorld.SLOTS
	var s := 0
	while s < world.count[cell]:
		var i := base + s
		s += 1
		if not LiquidBridge.is_sediment(world, props, i):
			continue
		if carrier < 0:
			carrier = world.carrier_mass(cell, props)
			rho_own = world.liquid_density(cell, props)
		var sub := world.substance[i]
		var amount := world.amount[i]
		if rho_own > 0 and props.density_q[sub] <= rho_own:
			var mass := amount * props.density_q[sub]
			if running + mass <= carrier:
				running += mass
				continue
		var slots := world.count[cell]
		world.move_owner(cell, s - 1, CellWorld.OWNER_POWDER)
		bridge.edits.add_remove(cell, sub, CellWorld.KIND_SEDIMENT, amount, amount)
		sleep.mark_cell(cell)
		if world.count[cell] != slots:
			s = 0
			running = 0


static func _erode(world: CellWorld, props: CellProps, readback: BridgeReadback, sleep: ChunkSleep, cell: int) -> void:
	## Erosion and lift for one cell (core 6.3 in quanta; R52, R56 to R59,
	## R62). The gate (R57): a 4-neighbour counts when its carrier_amount
	## is at least LIQ_MIN_Q, and a settled cell with none erodes nothing.
	## The walk (R58): the cell's powder portions in slot order. A counting
	## neighbour c whose liquid has a density, rho_c = liquid_density(c) >
	## 0, makes the portion (amount, rho_p = its density_q) an offer by
	## that liquid (R59): _rate_offer when rho_p > rho_c, on any side;
	## when rho_p <= rho_c the powder is light in that liquid, and only
	## the neighbour above lifts it (R62: NEIGHBOUR_UP offers _float_offer,
	## the other three nothing). A liquid without density offers nothing:
	## nothing floats in it (the rest rule grounds all its sediment) and
	## critical_speed has no value for it. The taker is the neighbour
	## offering the most, the first in the scan order on a tie. The first
	## portion offered a positive amount erodes by it (_entrain) and ends
	## the cell's walk: one portion per cell per tick.
	if world.settled[cell] != 1:
		return
	var counting := 0
	for k in range(4):
		var c := _neighbour(world, cell, k)
		if c >= 0 and world.carrier_amount(c, props) >= CellWorld.LIQ_MIN_Q:
			counting |= 1 << k
	if counting == 0:
		return
	var base := cell * CellWorld.SLOTS
	for s in range(world.count[cell]):
		var i := base + s
		if not world.is_powder(i):
			continue
		var rho_p := props.density_q[world.substance[i]]
		var eroded := 0
		var taker := -1
		for k in range(4):
			if counting & (1 << k) == 0:
				continue
			var c := _neighbour(world, cell, k)
			var rho_c := world.liquid_density(c, props)
			if rho_c == 0:
				continue
			var offer := 0
			if rho_p > rho_c:
				offer = _rate_offer(readback, c, rho_c, world.amount[i], rho_p)
			elif k == NEIGHBOUR_UP:
				offer = _float_offer(world, props, c, rho_c, world.amount[i], rho_p)
			if offer > eroded:
				eroded = offer
				taker = c
		if taker < 0:
			continue
		_entrain(world, props, sleep, cell, i, taker, eroded)
		return


static func _float_offer(world: CellWorld, props: CellProps, c: int, rho_c: int, amount: int, rho_p: int) -> int:
	## The lift's offer (R56, R62): how much of a powder portion (amount,
	## rho_p <= rho_c) the liquid of c, the cell above the powder's, of
	## density rho_c > 0, can still carry: min(amount, spare / rho_p), at
	## any speed, with
	##   spare = max(0, M - L)
	##   M = world.carrier_mass(c)                     the mass of c's liquid
	##   L = Σ amount * density_q                      over c's sediment portions no denser than rho_c
	## A powder without density weighs nothing and is offered whole (nothing
	## is divided by it). M and L are sums of raw products over c's
	## liquid-owned portions, the amounts under 2^28 together (six
	## portions at their bound) and a density_q under 2^26
	## (CellWorld.carrier_mass's bound), so each is under 2^54 and their
	## difference within 2^54 either way (D4). The
	## dividend is not negative and the divisor rho_p at least 1, so the
	## quotient is the floor: the largest amount whose mass fits the spare.
	## c is asked once in a run (it is the cell above one cell, and a cell
	## erodes one portion a tick), so the spare needs no tally.
	if rho_p == 0:
		return amount
	var carried := 0
	var base := c * CellWorld.SLOTS
	for s in range(world.count[c]):
		var i := base + s
		if LiquidBridge.is_sediment(world, props, i) and props.density_q[world.substance[i]] <= rho_c:
			carried += world.amount[i] * props.density_q[world.substance[i]]
	return mini(amount, maxi(0, world.carrier_mass(c, props) - carried) / rho_p)


static func _rate_offer(readback: BridgeReadback, c: int, rho_c: int, amount: int, rho_p: int) -> int:
	## The dense offer (core 6.3's rate law; R59): how much of a powder
	## portion (amount, rho_p > rho_c) neighbour c's liquid, of density
	## rho_c > 0, entrains in a tick at its own speed v: nothing when v <=
	## v_crit = critical_speed(rho_p, rho_c), else min(amount,
	## EROSION_RATE_TICK_Q * (v - v_crit) / v_crit). EROSION_RATE_TICK_Q is
	## under 2^16 and v is a root, under 2^32, so the product stays under
	## 2^48 (D4); the divisor v_crit is at least 1 for rho_p > rho_c
	## (critical_speed).
	var v := _speed(readback, c)
	var v_crit := critical_speed(rho_p, rho_c)
	if v <= v_crit:
		return 0
	return mini(amount, FixedMath.mul_div(LiquidConstants.EROSION_RATE_TICK_Q, v - v_crit, v_crit))


static func _entrain(world: CellWorld, props: CellProps, sleep: ChunkSleep, cell: int, i: int, taker: int,
		eroded: int) -> void:
	## Moves eroded quanta of the cell's portion at slot index i into a
	## sediment spawn request in the taker, with the energy_share of their
	## fine thermal mass, formed before the amount leaves (R1, R2). The
	## cell is compacted when the portion empties, its settled flag is
	## cleared when no powder is left in it (R52), and both cells are
	## marked.
	var sub := world.substance[i]
	var e := world.energy_share(cell, world.thermal_mass_fine_of(eroded, sub, props), props)
	world.spawn_requests.append({
		"cell": taker, "substance": sub, "kind": CellWorld.KIND_SEDIMENT, "amount": eroded, "energy": e,
	})
	world.amount[i] -= eroded
	world.energy[cell] -= e
	if world.amount[i] == 0:
		world.compact(cell)
	if world.powder_amount(cell) == 0:
		world.settled[cell] = 0
	sleep.mark_cell(cell)
	sleep.mark_cell(taker)


static func _neighbour(world: CellWorld, cell: int, k: int) -> int:
	## The cell's k-th 4-neighbour in the gas pass's order, right (0), down
	## (1), left (2), up (3); -1 when it is off the grid: past the row's end
	## or before its start, past the last row or before the first.
	var w := world.width
	match k:
		0:
			return cell + 1 if cell % w + 1 < w else -1
		1:
			return cell + w if cell + w < world.cell_count else -1
		2:
			return cell - 1 if cell % w > 0 else -1
		_:
			return cell - w if cell >= w else -1


static func _speed(readback: BridgeReadback, cell: int) -> int:
	## The length of the cell's readback velocity, isqrt(vel_x^2 + vel_y^2),
	## in POS_ONE per tick. A solver caps each axis at VEL_CAP_Q, under
	## 2^20, so the sum is under 2^41; any int32 pair short of both axes at
	## -2^31 keeps it under 2^63.
	var vx := readback.vel_x[cell]
	var vy := readback.vel_y[cell]
	return FixedMath.isqrt(vx * vx + vy * vy)
