class_name ReferenceGasDisplacement
extends RefCounted
## A test helper, not a suite (no test_ prefix): the displacement law of a
## blob of cells about to be filled (GasDisplacement) in the form it had at
## the start of the pass-speed plan's second round (design 2026-12-28,
## section 15; form F1's first half), the reference of
## displacement_run_is_the_reference_run (tests/unit/test_gas_displacement.gd,
## with its cases and readers in tests/unit/displacement_walks.gd) and,
## called by ReferenceBridgeWalks._displace, of
## bridge_blob_is_the_reference_blob (tests/unit/test_bridge_walks.gd) and
## of the soak's third tick (tests/unit/test_pass_speed_soak.gd,
## PassSpeedHelpers.set_references). The round wrote GasDisplacement.run
## with the blob's membership and the exit distances in arrays a cell, a
## cell's open neighbours formed by GasDisplacement._neighbours_into into
## an array of four, and the cells of each distance taken from a stable
## bucketing of the blob, with no result moved; this class is what "no
## result" is held against: run, _is_exit and _open_neighbours below, with
## the two constants _open_neighbours reads, are the round's-start text,
## statement for statement (_is_exit and _open_neighbours left the product
## with that change and are kept here under their names). GasDisplacement.run
## is static, so no subclass can stand in for it at a call site: this class
## extends RefCounted, and its callers name it (the differential beside
## the product's run, ReferenceBridgeWalks._displace in the build). The
## paint (CellTick._displace_blob_gas) calls the product's run in every
## tick, a tick of references included. It adds no count. A law of the
## displacement that changes on purpose changes here too, or the
## differential says so.

## 4-neighbour offsets in the order up, down, left, right.
const NEIGHBOUR_DX: PackedInt32Array = [0, 0, -1, 1]
const NEIGHBOUR_DY: PackedInt32Array = [-1, 1, 0, 0]


static func run(world: CellWorld, props: CellProps, sleep: ChunkSleep, blob: PackedInt32Array,
		keep_pore_gas: bool, is_target: Callable) -> void:
	## Pushes the blob's gas above its post-fill capacity out into the exits
	## around it before the blob is filled, so a fill displaces atmosphere
	## instead of injecting it (spec 6.1, 6.4). Each cell keeps
	##   keep   = mul_div(R_MIN_Q, tau, C)   FRAC, floor: the share its pore holds at the same pressure once full (keep_pore_gas, the paint, ruling R23)
	##          = 0                           when keep_pore_gas is false (the build: liquid has no pores)
	##   leaves = FRAC_ONE - keep            FRAC; a cell at or under R_MIN_Q of room keeps everything
	## of every gas portion, with tau and C = capacity_of the cell's values
	## before the fill. An exit is a cell outside the blob that is in bounds,
	## not a wall and accepted by is_target.call(cell) -> bool (the paint
	## accepts every cell, the build refuses a closed one). Each blob cell
	## gets its exit distance (0 when it touches an exit, else one more than
	## its nearest blob neighbour, by a breadth-first walk from the
	## distance-0 cells); the leaving gas then flows strictly downhill in
	## that distance, farthest cells first and cells ascending within a
	## distance, each gas portion in slot order giving
	##   out   = (amount * leaves) >> FRAC_SHIFT   FRAC, floor: what leaves, the whole portion at keep 0
	##   share = out / targets                    FRAC, floor
	## to each downhill neighbour (up, down, left, right: the exits of a
	## distance-0 cell, the blob cells one nearer for the rest) through
	## move_amount, which carries the energy by the fine chain (R2); a cell
	## the gas flows through keeps the same share of what passes. The
	## division's remainder, out - share * targets, is under a quantum a
	## target. Where the cell keeps its pore gas (the paint) it stays with
	## the giver and waits there (exact R1). Where the cell gives all (the
	## build) it goes with the first downhill target's share, in the order
	## above, so a closing cell that has a way out keeps no gas (Task 14b,
	## rulings R66 and R69): under liquid a remainder has no next tick as
	## atmosphere, and the gas pass trapped it, a bubble of one to three
	## quanta, whenever the amount did not divide among the cell's exits.
	## Gas in a blob with no way out stays where it is. Every cell that gave
	## or received is marked; a cell that gave is compacted. The distances
	## are read by key only (P3).
	var distance := {}
	var frontier := PackedInt32Array()
	for cell in blob:
		for nb in _open_neighbours(world, cell):
			if _is_exit(blob, nb, is_target):
				distance[cell] = 0
				frontier.append(cell)
				break
	var head := 0
	var farthest := 0
	while head < frontier.size():
		var cell := frontier[head]
		head += 1
		var next: int = distance[cell] + 1
		for nb in _open_neighbours(world, cell):
			if blob.has(nb) and not distance.has(nb):
				distance[nb] = next
				farthest = maxi(farthest, next)
				frontier.append(nb)
	for d in range(farthest, -1, -1):
		for cell in blob:
			if not distance.has(cell) or int(distance[cell]) != d:
				continue
			var targets := PackedInt32Array()
			for nb in _open_neighbours(world, cell):
				var downhill := _is_exit(blob, nb, is_target) if d == 0 else (distance.has(nb) and int(distance[nb]) == d - 1)
				if downhill:
					targets.append(nb)
			if targets.is_empty():
				continue
			var keep := 0
			if keep_pore_gas:
				keep = FixedMath.mul_div(CellWorld.R_MIN_Q, GasField.tau_of(world, cell, props), GasField.capacity_of(world, cell, props))
			var leaves := FixedMath.FRAC_ONE - keep
			if leaves <= 0:
				continue
			var moved := false
			for s in range(world.count[cell]):
				var i := cell * CellWorld.SLOTS + s
				if world.owner[i] != CellWorld.OWNER_GAS:
					continue
				var out := (world.amount[i] * leaves) >> FixedMath.FRAC_SHIFT
				var share := out / targets.size()
				var first := share if keep_pore_gas else out - share * (targets.size() - 1)
				for k in range(targets.size()):
					var q := first if k == 0 else share
					if q > 0 and world.move_amount(cell, s, targets[k], q, props) >= 0:
						sleep.mark_cell(targets[k])
						moved = true
			if moved:
				sleep.mark_cell(cell)
				world.compact(cell)


static func _is_exit(blob: PackedInt32Array, cell: int, is_target: Callable) -> bool:
	## Whether an open neighbour is an exit of the blob: outside it and
	## accepted by is_target.
	if blob.has(cell):
		return false
	var accepted: bool = is_target.call(cell)
	return accepted


static func _open_neighbours(world: CellWorld, cell: int) -> PackedInt32Array:
	## In-bounds, non-wall 4-neighbours of a cell: up, down, left, right.
	var result := PackedInt32Array()
	var x := world.cell_x(cell)
	var y := world.cell_y(cell)
	for k in range(4):
		var nx := x + NEIGHBOUR_DX[k]
		var ny := y + NEIGHBOUR_DY[k]
		if world.in_bounds(nx, ny) and world.mask[world.idx(nx, ny)] != CellWorld.MASK_WALL:
			result.append(world.idx(nx, ny))
	return result
