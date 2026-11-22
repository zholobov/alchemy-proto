class_name SandboxSpigot
extends RefCounted
## The sandbox's spigot (liquids design 6.7; plan Task 23a): the nozzle
## fixed at the centre of the vessel's rim row, the aim the vector from
## the nozzle to the pointer scaled to SPIGOT_SPEED_Q a tick, and the
## spigot event CellTick.apply_inputs takes, on or off, at a cell a tick
## (RATE_Q; the tick cuts what a tick delivers to the nozzle cell's room
## and the pool's, CellTick._spigot_of_tick). Pure integer arithmetic on
## positions in POS_ONE: the sandbox converts the pointer at its display
## boundary and samples the aim every physics frame, as it samples paint.

## The aim's length, POS_ONE per tick: four cells a tick, inside the
## solver's VEL_CAP_Q (ten).
const SPIGOT_SPEED_Q := 4 * FixedMath.POS_ONE
## The spigot's rate, FRAC_ONE per tick: a cell a tick.
const RATE_Q := FixedMath.FRAC_ONE


static func nozzle_of(world: CellWorld, vessel: Vessel) -> Vector2i:
	## The centre of the cell (width / 2, rim_y) in POS_ONE: x * POS_ONE +
	## POS_ONE / 2, y the same.
	var half := FixedMath.POS_ONE / 2
	return Vector2i((world.width / 2) * FixedMath.POS_ONE + half, vessel.rim_y * FixedMath.POS_ONE + half)


static func aim_of(nozzle: Vector2i, pointer: Vector2i) -> Vector2i:
	## The vector from nozzle to pointer scaled to SPIGOT_SPEED_Q: each
	## component |d| * SPIGOT_SPEED_Q / FixedMath.isqrt(dx^2 + dy^2), floor,
	## with d's sign (the magnitude divided, then oriented). The floor root
	## is at least each |d|, so no component passes SPIGOT_SPEED_Q. The
	## pointer on the nozzle aims straight down, (0, SPIGOT_SPEED_Q). Bounds:
	## a component of d is under 2^24 for any pointer within a few hundred
	## cells, its square under 2^48 and its product with the speed under
	## 2^42, inside 63 bits.
	var dx := pointer.x - nozzle.x
	var dy := pointer.y - nozzle.y
	var length := FixedMath.isqrt(dx * dx + dy * dy)
	if length == 0:
		return Vector2i(0, SPIGOT_SPEED_Q)
	return Vector2i(_scaled(dx, length), _scaled(dy, length))


static func event(tick: int, nozzle: Vector2i, aim: Vector2i, substance: int, on: bool) -> Dictionary:
	## The spigot event of a tick with apply_inputs' fields: the nozzle,
	## the aim, the substance, RATE_Q and on. The off event is the same
	## fields with on false, which the tick applies as off.
	return {"tick": tick, "type": "spigot", "x_q": nozzle.x, "y_q": nozzle.y, "vel_x_q": aim.x, "vel_y_q": aim.y,
		"substance": substance, "rate_q": RATE_Q, "on": on}


static func _scaled(d: int, length: int) -> int:
	## |d| * SPIGOT_SPEED_Q / length, floor, with d's sign.
	var q := absi(d) * SPIGOT_SPEED_Q / length
	return -q if d < 0 else q
