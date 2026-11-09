class_name LiquidTestHelpers
extends RefCounted
## Shared fixtures for the liquid solver's unit tests (liquids design
## 2026-11-02, section 9: law tests on grids of a few cells). Not a suite:
## no test_ prefix. state(w, h) builds a LiquidState over the cell
## fixture's substance table with a wall border, typed_state(w, h) the same
## with its ring typed TYPE_WALL by hand for the grid-stage suites; add
## appends one particle; sum_of and sparse read and write whole grid
## arrays; books_hold is the bridge's T2 identity (design 7.4). Every value
## is an integer at its design scale.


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
	s.set_substance_table(pr)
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


static func books_hold(world: CellWorld, p_props: CellProps, bridge: LiquidBridge, tick: CellTick, start: Dictionary,
		start_e: int) -> String:
	## The T2 identity of the bridge (liquids design 7.4; plan Task 12) at
	## the hash point of a tick, per substance sub of p_props (ids 1 up) and
	## for the energy, every term an integer:
	##   total_amount(world, sub) + handed[sub]
	##     == start[sub] + paint_in[sub] + spigot_in[sub] - gas.ledger.net(sub)
	##   total_energy(world) + handed_energy
	##     == start_e + paint_energy_in + spigot_energy_in - gas.ledger.energy_net()
	##        + burner_energy_in - burner_energy_out + boundary_energy_in - boundary_energy_out
	## with start and start_e the previous hash point's left-hand sides (or
	## the run's start) and the ledgers the tick's own: the bridge ledger's
	## inputs (the paint, the spigot) and what is handed (the tick's
	## requests and the portions a full cell refused, on the solver's side
	## and not yet back through the merge), the gas ledger's sky figures
	## and the heat pass's four. Returns "ok", or the first identity that
	## fails as one line with both sides and their terms. Until plan Task 13
	## gives CellTick its bridge, the bridge and the tick are passed apart,
	## and tick may be null when no tick has run (a build on its own: the
	## gas and heat terms then read 0); Task 13 adapts the signature to
	## books_hold(t: CellTick, start: Dictionary, start_e: int).
	var ledger := bridge.ledger
	var gas: GasLedger = null if tick == null else tick.gas.ledger
	for sub in range(1, p_props.size()):
		var world_total := CellTestHelpers.total_amount(world, sub)
		var handed := int(ledger.handed.get(sub, 0))
		var paint := int(ledger.paint_in.get(sub, 0))
		var spigot := int(ledger.spigot_in.get(sub, 0))
		var net := 0 if gas == null else gas.net(sub)
		var begin := int(start.get(sub, 0))
		if world_total + handed != begin + paint + spigot - net:
			return "substance %d: world %d + handed %d = %d, expected start %d + paint %d + spigot %d - sky net %d = %d" % [
				sub, world_total, handed, world_total + handed, begin, paint, spigot, net, begin + paint + spigot - net]
	var e_world := CellTestHelpers.total_energy(world)
	var e_net := 0 if gas == null else gas.energy_net()
	var e_heat := 0
	if tick != null:
		e_heat = tick.heat.burner_energy_in - tick.heat.burner_energy_out + tick.heat.boundary_energy_in - tick.heat.boundary_energy_out
	var e_expected := start_e + ledger.paint_energy_in + ledger.spigot_energy_in - e_net + e_heat
	if e_world + ledger.handed_energy != e_expected:
		return "energy: world %d + handed %d = %d, expected start %d + paint %d + spigot %d - sky net %d + heat %d = %d" % [
			e_world, ledger.handed_energy, e_world + ledger.handed_energy, start_e, ledger.paint_energy_in,
			ledger.spigot_energy_in, e_net, e_heat, e_expected]
	return "ok"
