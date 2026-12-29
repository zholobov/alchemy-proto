class_name CellTestHelpers
extends RefCounted
## Shared integer fixtures for the cell-world unit tests. Not a suite: no
## test_ prefix. Every value is an integer at its design scale; tests write
## quanta as integers or shifts and assert exact equality, so there is no
## tolerance helper here.

const AIR := 1
const SAND := 2
const ASH := 3
const WATER := 4
const STEAM := 5
const IRON := 6
const GRAVEL := 7
const MERCURY := 8


static func make_props() -> CellProps:
	## Ids: 1 air, 2 sand, 3 ash, 4 water, 5 steam, 6 iron, 7 gravel, 8
	## mercury, authored in parts per million (design 4.5) through add_ppm, so
	## only the quanta columns are read by the integer world. Quanta (floor of
	## ppm * 2^20 / 10^6): air density 1258, heat capacity 251_658,
	## conductivity 20_971; sand 2_621_440 / 209_715 / 314_572; ash 524_288 /
	## 209_715 / 104_857; water 1_048_576 / 1_048_576 / 629_145; steam 629 /
	## 524_288 / 20_971; iron 8_252_293 / 115_343 / 83_886_080; gravel
	## 2_306_867 / 209_715 / 314_572; mercury 14_155_776 / 34_603 / 314_572
	## (its support 1_000_000 ppm, water's). Permeability is 1_000_000 ppm for
	## every substance, as the float fixture's default was. Viscosity (liquids
	## design 6.5) is water's 300_000 ppm, 314_572, and mercury's 150_000 ppm,
	## 157_286; every other substance leaves the default 0.
	var p := CellProps.new()
	p.add_ppm("Air", SubstanceDef.Phase.GAS, 1200, 240_000, 20_000, 0, Color(0.8, 0.8, 0.9), 1_000_000)
	p.add_ppm("Sand", SubstanceDef.Phase.POWDER, 2_500_000, 200_000, 300_000, 10_000_000, Color(0.85, 0.75, 0.45), 1_000_000)
	p.add_ppm("Ash", SubstanceDef.Phase.POWDER, 500_000, 200_000, 100_000, 10_000_000, Color(0.4, 0.4, 0.4), 1_000_000)
	p.add_ppm("Water", SubstanceDef.Phase.LIQUID, 1_000_000, 1_000_000, 600_000, 1_000_000, Color(0.2, 0.5, 0.9), 1_000_000, 300_000)
	p.add_ppm("Steam", SubstanceDef.Phase.GAS, 600, 500_000, 20_000, 0, Color(0.9, 0.9, 0.95), 1_000_000)
	p.add_ppm("Iron", SubstanceDef.Phase.SOLID, 7_870_000, 110_000, 80_000_000, 10_000_000, Color(0.5, 0.5, 0.55), 1_000_000)
	p.add_ppm("Gravel", SubstanceDef.Phase.POWDER, 2_200_000, 200_000, 300_000, 10_000_000, Color(0.55, 0.5, 0.45), 1_000_000)
	p.add_ppm("Mercury", SubstanceDef.Phase.LIQUID, 13_500_000, 33_000, 300_000, 1_000_000, Color(0.78, 0.8, 0.85), 1_000_000, 150_000)
	return p


static func pour_centres() -> Array[Vector2i]:
	## The centres of the 3x3 sand blobs of the thin pour, the scene of
	## the tick suite's tick_thin_pour_sleeps and of the soak's
	## soak_sleeps_and_wakes: x in 20, 23, ..., 74 (19 columns) and, for
	## each, y in 60, 63, 66, in that order, 57 centres. The one place both
	## suites read them from.
	var centres: Array[Vector2i] = []
	for cx in range(20, 76, 3):
		for cy in range(60, 67, 3):
			centres.append(Vector2i(cx, cy))
	return centres


static func result(test_name: String, ok: bool, msg: String) -> Dictionary:
	return {"name": test_name, "pass": ok, "msg": msg}


static func total_amount(world: CellWorld, sub: int) -> int:
	## Sum of the amount of one substance over every slot, FRAC_ONE scale.
	var t := 0
	for i in range(world.cell_count * CellWorld.SLOTS):
		if world.substance[i] == sub:
			t += world.amount[i]
	return t


static func total_energy(world: CellWorld) -> int:
	## Sum of the energy array, ENERGY_ONE scale.
	var e := 0
	for cell in range(world.cell_count):
		e += world.energy[cell]
	return e


static func all_active(world: CellWorld) -> ChunkSleep:
	## A sleep tracker with every chunk active and heat-active.
	var s := ChunkSleep.new(world.width, world.height)
	s.mark_all()
	return s


static func gas_of(world: CellWorld, x: int, y: int, sub: int) -> int:
	## Quantity of one gas substance at (x, y), 0 when absent.
	var c := world.idx(x, y)
	var s := world.find_portion(c, sub, CellWorld.OWNER_GAS)
	return 0 if s < 0 else world.amount[c * CellWorld.SLOTS + s]


static func fill_air(world: CellWorld, props: CellProps) -> void:
	## One FRAC_ONE of air (gas) in every cell that is not a wall, then every
	## cell's energy at ambient for what it holds.
	for cell in range(world.cell_count):
		if world.mask[cell] != CellWorld.MASK_WALL:
			world.add_portion(cell, AIR, FixedMath.FRAC_ONE, CellWorld.OWNER_GAS)
	world.reset_energy_ambient(props)


static func awake(world: CellWorld) -> ChunkSleep:
	## A sleep tracker with every chunk active and no chunk changed yet, so a
	## test can read which chunks a run marks.
	var s := ChunkSleep.new(world.width, world.height)
	s.begin_tick()
	return s


static func slept_while_changing(sleep: ChunkSleep, prev_hash: int, now_hash: int) -> bool:
	## The vacuity guard of the sleeping-exact and save-load tests (the Task
	## 11 ruling, the per-pass suites since the final review of 2026-11-01):
	## whether a tick changed the state hash while fewer than all chunks were
	## active, so the run slept somewhere with work still going on and a
	## comparison against it is not vacuous. A run that marks every chunk
	## never satisfies it.
	return now_hash != prev_hash and sleep.active_count() < sleep.chunk_count


static func half_awake(world: CellWorld, active_first: int, active_second: int) -> ChunkSleep:
	## A sleep tracker for a two-chunk world with nothing changed and the two
	## chunks' active flags set directly, as the gas pass tests do.
	var s := ChunkSleep.new(world.width, world.height)
	s.begin_tick()
	s.begin_tick()
	s.active[0] = active_first
	s.active[1] = active_second
	return s
