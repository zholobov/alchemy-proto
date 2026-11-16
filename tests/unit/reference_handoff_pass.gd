class_name ReferenceHandoffPass
extends HandoffPass
## A test helper, not a suite (no test_ prefix): the handoff pass with
## its run in the form it had before plan Task 22b (liquids design
## 2026-11-02, section 7.5; the pass of commit e6d1eae), the reference of
## the differential tests of tests/unit/test_liquid_bridge_rest.gd beside
## ReferenceLiquidBridge: both walks over every cell of the world, the
## rest walk first. run is that commit's text, statement for statement;
## the two rules it calls, _rest and _erode, are the pass's own, which
## the task did not touch.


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
