class_name CellTestHelpers
extends RefCounted
## Shared fixtures for the cell-world unit tests. Not a suite: no test_ prefix.

const AIR := 1
const SAND := 2
const ASH := 3
const WATER := 4
const STEAM := 5
const IRON := 6
const GRAVEL := 7


static func make_props() -> CellProps:
	## Ids: 1 air, 2 sand, 3 ash, 4 water, 5 steam, 6 iron, 7 gravel.
	var p := CellProps.new()
	p.add("Air", SubstanceDef.Phase.GAS, 0.0012, 0.24, 0.02, 0.0, Color(0.8, 0.8, 0.9))
	p.add("Sand", SubstanceDef.Phase.POWDER, 2.5, 0.2, 0.3, 10.0, Color(0.85, 0.75, 0.45))
	p.add("Ash", SubstanceDef.Phase.POWDER, 0.5, 0.2, 0.1, 10.0, Color(0.4, 0.4, 0.4))
	p.add("Water", SubstanceDef.Phase.LIQUID, 1.0, 1.0, 0.6, 1.0, Color(0.2, 0.5, 0.9))
	p.add("Steam", SubstanceDef.Phase.GAS, 0.0006, 0.5, 0.02, 0.0, Color(0.9, 0.9, 0.95))
	p.add("Iron", SubstanceDef.Phase.SOLID, 7.87, 0.11, 80.0, 10.0, Color(0.5, 0.5, 0.55))
	p.add("Gravel", SubstanceDef.Phase.POWDER, 2.2, 0.2, 0.3, 10.0, Color(0.55, 0.5, 0.45))
	return p


static func result(test_name: String, ok: bool, msg: String) -> Dictionary:
	return {"name": test_name, "pass": ok, "msg": msg}


static func near(a: float, b: float, tol: float) -> bool:
	return absf(a - b) <= tol


static func total_amount(world: CellWorld, sub: int) -> float:
	var t := 0.0
	for i in range(world.cell_count * CellWorld.SLOTS):
		if world.substance[i] == sub:
			t += world.amount[i]
	return t


static func total_energy(world: CellWorld, props: CellProps) -> float:
	## Energy of every cell that holds matter; an empty open cell has none.
	var e := 0.0
	for cell in range(world.cell_count):
		if world.count[cell] == 0 and world.mask[cell] != CellWorld.MASK_WALL:
			continue
		e += world.thermal_mass_raw(cell, props) * world.temperature[cell]
	return e


static func all_active(world: CellWorld) -> ChunkSleep:
	## A sleep tracker with every chunk active and heat-active.
	var s := ChunkSleep.new(world)
	s.mark_all()
	return s
