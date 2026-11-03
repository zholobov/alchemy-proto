class_name LiquidTestHelpers
extends RefCounted
## Shared fixtures for the liquid solver's unit tests (liquids design
## 2026-11-02, section 9: law tests on grids of a few cells). Not a suite:
## no test_ prefix. state(w, h) builds a LiquidState over the cell
## fixture's substance table with a wall border, typed_state(w, h) the same
## with its ring typed TYPE_WALL by hand for the grid-stage suites; add
## appends one particle; sum_of and sparse read and write whole grid
## arrays. Every value is an integer at its design scale.


static func props() -> CellProps:
	## The cell fixture's substances (CellTestHelpers.make_props: ids AIR 1
	## to MERCURY 8, size 9 with the empty id 0).
	return CellTestHelpers.make_props()


static func state(w: int, h: int) -> LiquidState:
	## A w by h LiquidState with the fixture's substance table (density_q,
	## viscosity_q and heat_capacity_q per id, sub_cap = props().size() =
	## 9) and obstacle 1 on the outer ring, as a vessel's wall mask; no
	## particle, every other array 0.
	var pr := props()
	var s := LiquidState.new(w, h, pr.size())
	for id in range(pr.size()):
		s.substance_density[id] = pr.density_q[id]
		s.substance_viscosity[id] = pr.viscosity_q[id]
		s.substance_capacity[id] = pr.heat_capacity_q[id]
	for y in range(h):
		for x in range(w):
			if x == 0 or y == 0 or x == w - 1 or y == h - 1:
				s.obstacle[y * w + x] = 1
	return s


static func typed_state(w: int, h: int) -> LiquidState:
	## A w by h state (state) typed by hand as stage 3 types it from the
	## obstacle mask alone: TYPE_WALL on the ring, TYPE_AIR (0) elsewhere;
	## a test sets its FLUID cells, their inv_rho and the faces it needs on
	## it, so a grid stage is exercised on its own inputs.
	var s := state(w, h)
	for c in range(s.cell_count):
		if s.obstacle[c] == 1:
			s.type[c] = LiquidConstants.TYPE_WALL
	return s


static func sum_of(a: PackedInt32Array) -> int:
	## The sum of an array's entries.
	var t := 0
	for x in a:
		t += x
	return t


static func sparse(n: int, at: Dictionary) -> PackedInt32Array:
	## An array of n zeros with the given index -> value entries: an
	## expected grid array written by its non-zero entries.
	var a := PackedInt32Array()
	a.resize(n)
	for k: int in at:
		var value: int = at[k]
		a[k] = value
	return a


static func add(s: LiquidState, x_q: int, y_q: int, vx: int, vy: int, sub: int, kind: int, amount: int, energy: int) -> int:
	## Appends a particle at (x_q, y_q) (POS_ONE) with velocity (vx, vy)
	## (POS_ONE per tick), substance sub, kind, amount (FRAC_ONE) and
	## energy (ENERGY_ONE), its solutes, carries and reserved words 0, and
	## returns its index. Each given value is asserted to fit a signed word
	## before it is packed (design B1), since the packing would wrap it in
	## silence.
	var given: Array[int] = [x_q, y_q, vx, vy, sub, kind, amount, energy]
	for value in given:
		assert(LiquidState.fits_word(value), "LiquidTestHelpers.add: a value does not fit int32")
	var words := PackedInt32Array()
	words.resize(LiquidConstants.PARTICLE_WORDS)
	words[LiquidConstants.W_POS_X] = x_q
	words[LiquidConstants.W_POS_Y] = y_q
	words[LiquidConstants.W_VEL_X] = vx
	words[LiquidConstants.W_VEL_Y] = vy
	words[LiquidConstants.W_SUBSTANCE] = sub
	words[LiquidConstants.W_KIND] = kind
	words[LiquidConstants.W_AMOUNT] = amount
	words[LiquidConstants.W_ENERGY] = energy
	return s.append_particle(words)
