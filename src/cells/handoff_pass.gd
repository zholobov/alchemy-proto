class_name HandoffPass
extends RefCounted
## The handoffs between the cell world and the liquid solver at the tick
## (liquids design 2026-11-02, 7.5; core 6.3 in quanta; plan Task 14;
## rulings R37, R38 and R39), run after the gas pass and before the
## bridge's apply, which takes the removes the pass queues on the bridge
## and the spawn requests it makes. Two rules, each one walk over every
## cell in index order, the rest walk first (R39). The pass is not gated on
## chunk sleep: its inputs are the world and the solver's readback, and it
## marks every cell it changes. It never writes the settled flag, which is
## the powder pass's reading of a cell: sediment that rests this tick is
## judged by erosion with the flag as the powder pass left it, and the next
## tick's powder pass moves or settles the grains. Nothing eroded in a tick
## rests in it (a spawn request is a particle only after the apply, and a
## portion of the world at the next build), while sediment that rests in a
## cell the powder pass had settled joins its powder and can erode into a
## fast neighbour in the same tick: rest reads the cell's own velocity
## (under 8 * REST_SPEED_Q = 5_240 on each axis), erosion the neighbour's
## (sand in water erodes above 64_210). Every body is integer-only; each
## product's bound is in its function's comment.
##
## Sediment rest (7.5). A cell rests its sediment when the cell below is an
## obstacle of the bridge's mask, or the cell is in the grid's bottom row,
## and its readback velocity is under REST_BOUND_Q by magnitude on each
## axis. The mask is the one the previous apply uploaded (the apply
## rebuilds it after the handoffs): one tick late by design, and all open
## before the first apply. The readback is the one this tick's build
## consumed (ruling R36). Every sediment portion of such a cell
## (LiquidBridge.is_sediment, the reading the build enters it by) moves to
## OWNER_POWDER through world.move_owner and its remove is queued,
## add_remove(cell, substance, KIND_SEDIMENT, amount, amount): the
## solver's particles of that slot die at the apply. The energy stays in
## the cell; the liquid's share of it shrinks with its thermal mass and the
## apply's set_energy follows. A move the world refuses (no free slot and
## no powder portion of the substance to merge into; the overflow is
## counted) leaves the portion liquid-owned and queues nothing.
##
## Erosion (core 6.3). A settled cell erodes its first OWNER_POWDER portion
## in slot order when a 4-neighbour holding liquid flows faster than the
## critical speed. The neighbours are scanned right, down, left, up (the
## gas pass's order), in bounds only; one counts when its liquid_amount is
## at least LIQ_MIN_Q (liquid and sediment both count: the figure is the
## world's); v is the largest speed among those, isqrt(vel_x^2 + vel_y^2)
## of the readback, and the taker is the first neighbour in that order
## holding it (the documented tie-break, R37; P3). With rho_l the taker's
## room_taking_density and rho_p the portion's density_q, nothing erodes
## when rho_l <= 0, when rho_p <= rho_l or when v <= v_crit =
## critical_speed(rho_p, rho_l) (R38); otherwise eroded = min(amount,
## EROSION_RATE_TICK_Q * (v - v_crit) / v_crit) leaves the portion with the
## energy_share of its fine thermal mass, formed before the amount leaves
## (R1, R2), into a spawn request {cell: the taker, substance, kind:
## KIND_SEDIMENT, amount, energy}; the cell is compacted when the portion
## empties and both cells are marked. A figure under one quantum erodes
## nothing (no request, no mark). A cell erodes at most once per tick. The
## requests are sorted at the end of the run (P3).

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
	## The speed above which a liquid of density rho_l erodes a powder of
	## density rho_p > rho_l > 0 (core 6.3: v_crit = EROSION_K * sqrt(rho_p
	## / rho_l - 1)), in POS_ONE per tick: the floor root of the integer
	## rational EROSION_K_Q^2 * (rho_p - rho_l) / rho_l. EROSION_K2 is under
	## 2^32 and a difference of int32 densities under 2^31, so the product
	## stays under 2^63 (D4). At least 1: EROSION_K2 exceeds 2^31, hence
	## any int32 rho_l, and the difference is at least 1, so the quotient
	## is at least 1 and so is its root.
	assert(rho_l > 0 and rho_p > rho_l, "HandoffPass.critical_speed: the powder is not denser than a liquid with mass")
	return FixedMath.isqrt(FixedMath.mul_div(EROSION_K2, rho_p - rho_l, rho_l))


static func _rest(world: CellWorld, props: CellProps, bridge: LiquidBridge, readback: BridgeReadback, sleep: ChunkSleep,
		cell: int) -> void:
	## Sediment rest for one cell (7.5): over an obstacle of the bridge's
	## mask or in the bottom row, and slower than REST_BOUND_Q on each axis,
	## every sediment portion moves to OWNER_POWDER with its remove queued,
	## and the cell is marked. move_owner compacts the cell, so no slot
	## index is held across it: the slot scan restarts after each move, at
	## most SLOTS rounds since each round re-owns one portion. A refused
	## move leaves its portion and queues nothing; the round goes on to the
	## later slots, and a portion refused before a later one's merge freed
	## a slot is found again by the next round (each refusal is counted by
	## the world).
	var below := cell + world.width
	if below < world.cell_count and bridge.obstacle_mask[below] == 0:
		return
	if absi(readback.vel_x[cell]) >= REST_BOUND_Q or absi(readback.vel_y[cell]) >= REST_BOUND_Q:
		return
	var base := cell * CellWorld.SLOTS
	for _round in range(CellWorld.SLOTS):
		var moved := false
		for s in range(world.count[cell]):
			var i := base + s
			if not LiquidBridge.is_sediment(world, props, i):
				continue
			var sub := world.substance[i]
			var amount := world.amount[i]
			if world.move_owner(cell, s, CellWorld.OWNER_POWDER):
				bridge.edits.add_remove(cell, sub, CellWorld.KIND_SEDIMENT, amount, amount)
				sleep.mark_cell(cell)
				moved = true
				break
		if not moved:
			return


static func _erode(world: CellWorld, props: CellProps, readback: BridgeReadback, sleep: ChunkSleep, cell: int) -> void:
	## Erosion for one cell (core 6.3 in quanta; R37, R38): the settled
	## cell's first OWNER_POWDER portion in slot order gives eroded =
	## min(amount, EROSION_RATE_TICK_Q * (v - v_crit) / v_crit) to a
	## sediment spawn request in the fastest liquid neighbour, with the
	## energy_share of the eroded fine thermal mass taken before the amount
	## leaves. The rate's product: EROSION_RATE_TICK_Q is under 2^16 and v
	## is a root, under 2^32, so it stays under 2^48. v_crit is at least 1
	## past the guards (critical_speed), so the division is defined.
	if world.settled[cell] != 1:
		return
	var base := cell * CellWorld.SLOTS
	var i := -1
	for s in range(world.count[cell]):
		if world.owner[base + s] == CellWorld.OWNER_POWDER:
			i = base + s
			break
	if i < 0:
		return
	var nb := -1
	var v := -1
	for k in range(4):
		var c := _neighbour(world, cell, k)
		if c < 0 or world.liquid_amount(c, props) < CellWorld.LIQ_MIN_Q:
			continue
		var speed := _speed(readback, c)
		if speed > v:
			v = speed
			nb = c
	if nb < 0:
		return
	var sub := world.substance[i]
	var rho_l := world.room_taking_density(nb, props)
	var rho_p := props.density_q[sub]
	if rho_l <= 0 or rho_p <= rho_l:
		return
	var v_crit := critical_speed(rho_p, rho_l)
	if v <= v_crit:
		return
	assert(v_crit > 0, "HandoffPass: a critical speed of 0 past the density guards")
	var eroded := mini(world.amount[i], FixedMath.mul_div(LiquidConstants.EROSION_RATE_TICK_Q, v - v_crit, v_crit))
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
