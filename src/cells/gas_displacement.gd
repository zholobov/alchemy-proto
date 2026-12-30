class_name GasDisplacement
extends RefCounted
## The displacement law of a blob of cells about to be filled (core design
## 6.1, 6.4; ruling R23), shared by the paint (CellTick._displace_blob_gas:
## every filled cell keeps its pore gas and every open cell outside the
## blob is an exit) and the liquid bridge's build (liquids design 7.4,
## builder check 3: a cell the merge closes gives all of its gas, liquid
## having no pores, the floor's remainder with it, and a closed cell is no
## exit). A static pass over the world that reads the props, marks the
## sleep tracker and touches no scene: run holds the blob's membership and
## the exit distances in arrays a cell made at each call, forms a cell's
## open neighbours with _neighbours_into into an array of four, and takes
## the cells of each distance from a stable bucketing of the blob.
## Every body here is integer-only: products stay in 64 bits, divisions
## have non-negative operands and floor (D1, D4), and the chain is written
## in run's comment.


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
	## or received is marked; a cell that gave is compacted. The blob's
	## membership (in_blob, 1 for a blob cell) and the distances (dist, -1
	## for a cell no walk reached) are arrays a cell; the cells of each
	## distance are taken from `order`, the blob's cells with a distance
	## laid out by distance and, within one, in blob order (a counting
	## sort: at_d[d + 1] counts the cells at d, then the running sum makes
	## at_d[d] the place where the cells of d begin), so a cell the blob
	## lists twice is taken twice.
	var w := world.width
	var h := world.height
	var mask_a := world.mask
	# in_blob is read at cells outside the blob, which no statement here
	# writes: it stands on the zeros resize gives a packed array it grows.
	var in_blob := PackedByteArray()
	in_blob.resize(world.cell_count)
	for cell in blob:
		in_blob[cell] = 1
	var dist := PackedInt32Array()
	dist.resize(world.cell_count)
	dist.fill(-1)
	var nbs := PackedInt32Array()
	nbs.resize(4)
	var frontier := PackedInt32Array()
	for cell in blob:
		var nn := _neighbours_into(nbs, cell, w, h, mask_a)
		for k in range(nn):
			var nb := nbs[k]
			# In place: the exit's test
			if in_blob[nb] == 0 and bool(is_target.call(nb)):
				dist[cell] = 0
				frontier.append(cell)
				break
	var head := 0
	var farthest := 0
	while head < frontier.size():
		var cell := frontier[head]
		head += 1
		var next: int = dist[cell] + 1
		var nn := _neighbours_into(nbs, cell, w, h, mask_a)
		for k in range(nn):
			var nb := nbs[k]
			if in_blob[nb] == 1 and dist[nb] < 0:
				dist[nb] = next
				farthest = maxi(farthest, next)
				frontier.append(nb)
	# at_d is summed into at elements no statement here has written: it
	# stands on the zeros resize gives a packed array it grows.
	var at_d := PackedInt32Array()
	at_d.resize(farthest + 2)
	for cell in blob:
		if dist[cell] >= 0:
			at_d[dist[cell] + 1] += 1
	for d in range(1, farthest + 2):
		at_d[d] += at_d[d - 1]
	var order := PackedInt32Array()
	order.resize(at_d[farthest + 1])
	var fill := at_d.duplicate()
	for cell in blob:
		var dc := dist[cell]
		if dc >= 0:
			order[fill[dc]] = cell
			fill[dc] += 1
	for d in range(farthest, -1, -1):
		for o in range(at_d[d], at_d[d + 1]):
			var cell := order[o]
			var targets := PackedInt32Array()
			var nn := _neighbours_into(nbs, cell, w, h, mask_a)
			for k in range(nn):
				var nb := nbs[k]
				# In place: the exit's test
				var downhill := (in_blob[nb] == 0 and bool(is_target.call(nb))) if d == 0 else dist[nb] == d - 1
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


static func _neighbours_into(into: PackedInt32Array, cell: int, w: int, h: int, mask_a: PackedInt32Array) -> int:
	## The cell's open 4-neighbours (in bounds, and no wall: a mask entry
	## other than MASK_WALL) on a world w cells wide and h high whose mask
	## is mask_a, written into `into` from its slot 0 in the order up, down,
	## left, right; returns how many. `into` holds four slots; its slots
	## from the count on keep what they held.
	var x := cell % w
	var y := cell / w
	var n := 0
	if y > 0 and mask_a[cell - w] != CellWorld.MASK_WALL:
		into[n] = cell - w
		n += 1
	if y + 1 < h and mask_a[cell + w] != CellWorld.MASK_WALL:
		into[n] = cell + w
		n += 1
	if x > 0 and mask_a[cell - 1] != CellWorld.MASK_WALL:
		into[n] = cell - 1
		n += 1
	if x + 1 < w and mask_a[cell + 1] != CellWorld.MASK_WALL:
		into[n] = cell + 1
		n += 1
	return n
