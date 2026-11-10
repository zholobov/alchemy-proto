class_name HandoffPass
extends RefCounted
## The handoffs between the cell world and the liquid solver at the tick
## (liquids design 2026-11-02, 7.5; core 6.3 in quanta; plan Task 14;
## rulings R37, R39 and R50 to R54), run after the gas pass and before the
## bridge's apply, which takes the removes the pass queues on the bridge
## and the spawn requests it makes. Two rules, each one walk over every
## cell in index order, the rest walk first (R39). The pass is not gated on
## chunk sleep: its inputs are the world and the solver's readback, and it
## marks every cell it changes. The settled flag is the powder pass's
## reading of a cell, and the pass writes it in one case only: erosion
## clears it when it leaves the cell with no powder (R52). Sediment that
## rests this tick is judged by erosion with the flag as the powder pass
## left it, and the next tick's powder pass moves or settles the grains.
## Nothing eroded in a tick rests in it (a spawn request is a particle only
## after the apply, and a portion of the world at the next build), while
## sediment that rests in a cell the powder pass had settled joins its
## powder and can erode into a fast neighbour in the same tick: rest reads
## the cell's own velocity (under 8 * REST_SPEED_Q = 5_240 on each axis),
## erosion the neighbour's (sand erodes above 64_210 beside clear water,
## at any fill of the neighbour). Every body is integer-only; each
## product's bound is in its function's comment.
##
## Sediment rest (7.5). A cell rests its sediment when the cell below is an
## obstacle of the bridge's mask, or the cell is in the grid's bottom row,
## and its readback velocity is under REST_BOUND_Q by magnitude on each
## axis. The mask is the one the previous apply uploaded (the apply
## rebuilds it after the handoffs): one tick late by design, and all open
## before the first apply. The readback is the one this tick's build
## consumed (ruling R36). Every sediment portion of such a cell
## (LiquidBridge.is_sediment, the reading the build enters it by) goes to
## OWNER_POWDER in that tick through world.move_owner, which never refuses
## (R53: it merges into the cell's powder portion of the substance, else
## re-owns the slot in place), and its remove is queued, add_remove(cell,
## substance, KIND_SEDIMENT, amount, amount): the solver's particles of
## that slot die at the apply. One kind of portion is left: a grain no
## denser than its own cell's liquid, density_q <= rho_own with rho_own =
## world.liquid_density(cell) > 0, stays liquid-owned and queues nothing
## (R50 c). Erosion would entrain it at rest, so it is not at rest; any
## positive amount of liquid counts, and a cell with no liquid-phase
## portion rests all its sediment. The energy stays in the cell; the
## liquid's share of it shrinks with its thermal mass and the apply's
## set_energy follows.
##
## Kind from phase (R51). The world stores no kind: a liquid-owned
## portion's kind is its substance's phase (powder phase: sediment; gas
## phase: a bubble; else liquid). That is an invariant of the two sims,
## not a reading the rest rule makes true. Its producers take the kind
## from the owner they hand over: the powder pass's hand-off and erosion
## request KIND_SEDIMENT for OWNER_POWDER matter, the gas pass's trap
## KIND_GAS for OWNER_GAS matter; the spigot and liquid paint enter
## liquid. So the owner must agree with the phase where matter enters: a
## paint event's owner agrees with its substance's phase (the entry rule,
## which Task 15 builds in the tick's dispatch). The check is the bridge's
## build: it asserts LiquidBridge.kind_agrees for every merge slot and
## overflow entry it enters, and a gas phase for every escaped entry.
##
## Erosion (core 6.3; R50). A settled cell erodes its first powder portion
## in slot order (CellWorld.is_powder, the powder pass's reading: R54)
## against its fastest 4-neighbour holding liquid. The neighbours are
## scanned right, down, left, up (the gas pass's order), in bounds only;
## one counts when its liquid_amount is at least LIQ_MIN_Q and its
## liquid_density is over 0 (R50 d: sediment or bubbles alone are no
## liquid); v is the largest speed among those, isqrt(vel_x^2 + vel_y^2)
## of the readback, and the taker is the first neighbour in that order
## holding it (the documented tie-break, R37; P3). rho_l is the taker's
## CellWorld.liquid_density, the density of its liquid-phase portions
## alone: it does not depend on the fill, and settled powder or sediment
## in the neighbour is no part of it (R50 a, for R38's bulk density).
## rho_p is the portion's density_q and v_crit = critical_speed(rho_p,
## rho_l). A powder no denser than the liquid, rho_p <= rho_l, has v_crit
## 0 and its whole portion is entrained at once, at any speed, 0 included:
## that is floating (core 6.3; R50 b). A denser one erodes nothing when v
## <= v_crit, else eroded = min(amount, EROSION_RATE_TICK_Q * (v - v_crit)
## / v_crit), and a figure under one quantum erodes nothing (no request,
## no mark). What leaves takes the energy_share of its fine thermal mass,
## formed before the amount leaves (R1, R2), into a spawn request {cell:
## the taker, substance, kind: KIND_SEDIMENT, amount, energy}; the cell is
## compacted when the portion empties, its settled flag is cleared when no
## powder is left in it (R52: a partly eroded cell, or one whose other
## powder portion remains, keeps the flag), and both cells are marked. A
## cell erodes at most once per tick. The requests are sorted at the end
## of the run (P3).

## EROSION_K_Q squared, 2_748_695_184: between 2^31 and 2^32.
const EROSION_K2 := LiquidConstants.EROSION_K_Q * LiquidConstants.EROSION_K_Q
## The rest rule's bound on each axis of the readback velocity (POS_ONE
## per tick): 8 * REST_SPEED_Q = 5_240, a tenth of a cell per tick (7.5).
const REST_BOUND_Q := 8 * LiquidConstants.REST_SPEED_Q


func run(world: CellWorld, props: CellProps, bridge: LiquidBridge, sleep: ChunkSleep) -> void:
	## One tick's handoffs: the rest walk over every cell in index order,
	## then the erosion walk (R39), then the spawn requests' sort (P3). The
	## readback must be the one this tick's build left on the bridge.
	var readback := bridge.readback
	assert(readback != null and readback.vel_x.size() == world.cell_count and readback.vel_y.size() == world.cell_count,
		"HandoffPass.run: no readback of the world's size (the bridge's build runs before the pass)")
	for cell in range(world.cell_count):
		_rest(world, props, bridge, readback, sleep, cell)
	for cell in range(world.cell_count):
		_erode(world, props, readback, sleep, cell)
	world.sort_spawn_requests()


static func critical_speed(rho_p: int, rho_l: int) -> int:
	## The speed above which a liquid of density rho_l > 0 erodes a powder
	## of density rho_p (core 6.3: v_crit = EROSION_K * sqrt(max(rho_p /
	## rho_l - 1, 0))), in POS_ONE per tick: 0 for a powder no denser than
	## the liquid, which floats (R50 b), else the floor root of the integer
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
	## Sediment rest for one cell (7.5; R50 c, R53): over an obstacle of the
	## bridge's mask or in the bottom row, and slower than REST_BOUND_Q on
	## each axis, every sediment portion denser than the cell's own liquid
	## goes to OWNER_POWDER with its remove queued, and the cell is marked.
	## rho_own is the cell's liquid_density, read once (a re-owned sediment
	## portion is no part of it), 0 when the cell holds no liquid-phase
	## portion: then every sediment portion rests. A portion with density_q
	## <= rho_own is left liquid-owned and queues nothing. move_owner never
	## refuses; it compacts the cell only when it merges, and no slot index
	## is held across that: the scan then starts over, at most SLOTS times,
	## since each merge frees a slot.
	var below := cell + world.width
	if below < world.cell_count and bridge.obstacle_mask[below] == 0:
		return
	if absi(readback.vel_x[cell]) >= REST_BOUND_Q or absi(readback.vel_y[cell]) >= REST_BOUND_Q:
		return
	var rho_own := world.liquid_density(cell, props)
	var base := cell * CellWorld.SLOTS
	var s := 0
	while s < world.count[cell]:
		var i := base + s
		s += 1
		if not LiquidBridge.is_sediment(world, props, i):
			continue
		var sub := world.substance[i]
		if rho_own > 0 and props.density_q[sub] <= rho_own:
			continue
		var amount := world.amount[i]
		var slots := world.count[cell]
		world.move_owner(cell, s - 1, CellWorld.OWNER_POWDER)
		bridge.edits.add_remove(cell, sub, CellWorld.KIND_SEDIMENT, amount, amount)
		sleep.mark_cell(cell)
		if world.count[cell] != slots:
			s = 0


static func _erode(world: CellWorld, props: CellProps, readback: BridgeReadback, sleep: ChunkSleep, cell: int) -> void:
	## Erosion for one cell (core 6.3 in quanta; R37, R50, R52, R54): the
	## settled cell's first powder portion in slot order against the fastest
	## neighbour whose liquid counts, rho_l that neighbour's liquid_density.
	## A portion no denser than the liquid (v_crit 0) leaves whole at any
	## speed; a denser one gives eroded = min(amount, EROSION_RATE_TICK_Q *
	## (v - v_crit) / v_crit) when v > v_crit. What leaves goes to a sediment
	## spawn request in that neighbour with the energy_share of its fine
	## thermal mass, taken before the amount leaves. The rate's product:
	## EROSION_RATE_TICK_Q is under 2^16 and v is a root, under 2^32, so it
	## stays under 2^48; the division is by a v_crit over 0. The settled
	## flag is cleared when the cell is left with no powder (R52).
	if world.settled[cell] != 1:
		return
	var base := cell * CellWorld.SLOTS
	var i := -1
	for s in range(world.count[cell]):
		if world.is_powder(base + s):
			i = base + s
			break
	if i < 0:
		return
	var nb := -1
	var v := -1
	for k in range(4):
		var c := _neighbour(world, cell, k)
		if c < 0 or world.liquid_amount(c, props) < CellWorld.LIQ_MIN_Q or world.liquid_density(c, props) <= 0:
			continue
		var speed := _speed(readback, c)
		if speed > v:
			v = speed
			nb = c
	if nb < 0:
		return
	var sub := world.substance[i]
	var rho_l := world.liquid_density(nb, props)
	assert(rho_l > 0, "HandoffPass: the taker holds no liquid past the neighbour scan")
	var v_crit := critical_speed(props.density_q[sub], rho_l)
	var eroded := world.amount[i]
	if v_crit > 0:
		if v <= v_crit:
			return
		eroded = mini(eroded, FixedMath.mul_div(LiquidConstants.EROSION_RATE_TICK_Q, v - v_crit, v_crit))
		if eroded == 0:
			return
	var e := world.energy_share(cell, world.thermal_mass_fine_of(eroded, sub, props), props)
	world.spawn_requests.append({
		"cell": nb, "substance": sub, "kind": CellWorld.KIND_SEDIMENT, "amount": eroded, "energy": e,
	})
	world.amount[i] -= eroded
	world.energy[cell] -= e
	if world.amount[i] == 0:
		world.compact(cell)
	if world.powder_amount(cell) == 0:
		world.settled[cell] = 0
	sleep.mark_cell(cell)
	sleep.mark_cell(nb)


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
