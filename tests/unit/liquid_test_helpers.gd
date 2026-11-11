class_name LiquidTestHelpers
extends RefCounted
## Shared fixtures for the liquid solver's unit tests (liquids design
## 2026-11-02, section 9: law tests on grids of a few cells). Not a suite:
## no test_ prefix. state(w, h) builds a LiquidState over the cell
## fixture's substance table with a wall border, typed_state(w, h) the same
## with its ring typed TYPE_WALL by hand for the grid-stage suites; add
## appends one particle; sum_of and sparse read and write whole grid
## arrays; cauldron and run are the tick fixture of the bridge and the
## sandbox's loop over it; books_hold is the bridge's T2 identity (design
## 7.4), hash_point the start of the next tick's and tick_booked one tick
## run with the identity read at its hash point, the tick's logged powder
## and gas paint counted in. Every value is an integer at its design
## scale.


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


static func cauldron(w: int, h: int) -> CellTick:
	## The tick fixture of the bridge (plan Task 13): a w by h iron vessel
	## (Vessel.build) full of air at ambient, the sandbox's starting world
	## at that size, with a LiquidTwinSolver set up on the same grid and
	## substances at the tick's run seed attached as its solver; the solver
	## holds no particle and no obstacle until the first apply uploads the
	## mask. At 8x8 the vessel's interior is 20 open cells (rows 1 to 4 at x
	## 2 to 5, row 5 at x 3 to 5, row 6 at x 4) under the sky row.
	var world := CellWorld.new(w, h)
	var p := props()
	var vessel := Vessel.build(world, CellTestHelpers.IRON)
	CellTestHelpers.fill_air(world, p)
	var t := CellTick.new(world, p, vessel)
	var solver := LiquidTwinSolver.new()
	solver.setup(w, h, p, t.run_seed)
	t.solver = solver
	return t


static func run(t: CellTick, ticks: int) -> void:
	## Runs ticks of the sandbox's loop: run_tick (the boundary), then the
	## tick's SUBSTEPS_PER_TICK substeps.
	for _i in range(ticks):
		t.run_tick()
		t.run_substeps()


static func hash_point(t: CellTick) -> Dictionary:
	## The identity's left-hand sides at the hash point of the tick just
	## run, the start of the next tick's identity (ruling R34): per
	## substance of the props (ids 1 up) the world's total plus what is
	## handed, and the energy likewise, as {"amounts": {sub: int},
	## "energy": int} for books_hold(t, amounts, energy).
	var amounts := {}
	for sub in range(1, t.props.size()):
		amounts[sub] = CellTestHelpers.total_amount(t.world, sub) + int(t.bridge.ledger.handed.get(sub, 0))
	return {"amounts": amounts, "energy": CellTestHelpers.total_energy(t.world) + t.bridge.ledger.handed_energy}


static func books_hold(t: CellTick, start: Dictionary, start_e: int) -> String:
	## The T2 identity of the bridge (liquids design 7.4; plan Tasks 12, 13
	## and 15b; ruling R34: every ledger is the tick's own and the identity
	## is chained between hash points; ruling R76: the sky takes the
	## solver's matter too) at the hash point of a tick, per substance sub
	## of the tick's props (ids 1 up) and for the energy, every term an
	## integer:
	##   total_amount(world, sub) + handed[sub]
	##     == start[sub] + paint_in[sub] + spigot_in[sub] - gas.ledger.net(sub) - sky_out[sub]
	##   total_energy(world) + handed_energy
	##     == start_e + paint_energy_in + spigot_energy_in - gas.ledger.energy_net() - sky_energy_out
	##        + burner_energy_in - burner_energy_out + boundary_energy_in - boundary_energy_out
	## with start and start_e the previous hash point's left-hand sides
	## (hash_point of the tick before, or at tick 0 the scene's totals plus
	## what the solver holds beyond the world's liquid-owned portions) and
	## every ledger the tick's own: the bridge ledger's inputs (the paint,
	## the spigot), what is handed (the tick's requests and the portions a
	## full cell refused at the build, on the solver's side and not yet
	## back through the merge) and what left by the sky on the solver's
	## side (the merge portions of sky cells, which the build books and
	## the apply removes), the gas ledger's sky figures and the heat pass's
	## four, each pass zeroing its figures at the start of its run and the
	## bridge ledger cleared by the tick before its inputs. Returns "ok",
	## or the first identity that fails as one line with both sides and
	## their terms, the gas pass's as "sky net" and the bridge's as "sky
	## out".
	var ledger := t.bridge.ledger
	var gas := t.gas.ledger
	for sub in range(1, t.props.size()):
		var world_total := CellTestHelpers.total_amount(t.world, sub)
		var handed := int(ledger.handed.get(sub, 0))
		var paint := int(ledger.paint_in.get(sub, 0))
		var spigot := int(ledger.spigot_in.get(sub, 0))
		var net := gas.net(sub)
		var sky := int(ledger.sky_out.get(sub, 0))
		var begin := int(start.get(sub, 0))
		if world_total + handed != begin + paint + spigot - net - sky:
			return "substance %d: world %d + handed %d = %d, expected start %d + paint %d + spigot %d - sky net %d - sky out %d = %d" % [
				sub, world_total, handed, world_total + handed, begin, paint, spigot, net, sky, begin + paint + spigot - net - sky]
	var e_world := CellTestHelpers.total_energy(t.world)
	var e_net := gas.energy_net()
	var e_heat := t.heat.burner_energy_in - t.heat.burner_energy_out + t.heat.boundary_energy_in - t.heat.boundary_energy_out
	var e_expected := start_e + ledger.paint_energy_in + ledger.spigot_energy_in - e_net - ledger.sky_energy_out + e_heat
	if e_world + ledger.handed_energy != e_expected:
		return "energy: world %d + handed %d = %d, expected start %d + paint %d + spigot %d - sky net %d - sky out %d + heat %d = %d" % [
			e_world, ledger.handed_energy, e_world + ledger.handed_energy, start_e, ledger.paint_energy_in,
			ledger.spigot_energy_in, e_net, ledger.sky_energy_out, e_heat, e_expected]
	return "ok"


static func tick_booked(t: CellTick, point: Dictionary, books: PackedStringArray) -> Dictionary:
	## One run_tick with the T2 identity read at its hash point (books_hold,
	## with the bridge's sky term, chained from `point`, a hash_point or a
	## suite's scene point of the same shape): an identity that fails is
	## appended to `books` as a line, "tick N: " and books_hold's. The
	## bridge's ledger books the tick's liquid paint and the spigot; the
	## tick's powder and gas paint enters the world at the input and is
	## booked by the log alone (the cell tick suite's conservation tests
	## read it there), so the amount and the energy of every powder and gas
	## entry the tick logged are added to the start before the identity is
	## read: design 7.4's "the inputs being the paint and the spigot",
	## whole. Returns the tick's hash point, the start of the next tick's
	## identity. The substeps are the caller's.
	var tick := t.tick_index
	var logged := t.inputs.size()
	t.run_tick()
	var amounts: Dictionary = point["amounts"]
	amounts = amounts.duplicate()
	var energy: int = point["energy"]
	for k in range(logged, t.inputs.size()):
		var e: Dictionary = t.inputs[k]
		if String(e["type"]) == "paint" and int(e["owner"]) != CellWorld.OWNER_LIQUID:
			var sub: int = e["substance"]
			amounts[sub] = int(amounts.get(sub, 0)) + int(e["amount"])
			energy += int(e["energy"])
	var held := books_hold(t, amounts, energy)
	if held != "ok":
		books.append("tick %d: %s" % [tick, held])
	return hash_point(t)
