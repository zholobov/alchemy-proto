class_name ReferenceGasPass
extends GasPass
## A test helper, not a suite (no test_ prefix): the gas pass of the start
## of the pass-speed plan's second round (design 2026-12-28, section 15),
## as far as the round's forms have changed the gas pass's helpers: it
## makes a ReferenceGasAdvection (form F2) where GasPass.run makes a
## GasAdvection, with a GasField and a GasPooling as the product makes
## them, and is otherwise the product's own. The reference of
## advection_walks_are_the_reference_walks (tests/unit/test_gas_advection.gd)
## and of the soak's third tick (tests/unit/test_pass_speed_soak.gd,
## PassSpeedHelpers.set_references). It adds no count and increments none.
## A CellTick takes one in its gas pass's place before its first tick
## (PassSpeedHelpers.set_references).


func run(world: CellWorld, props: CellProps, sky_cells: PackedInt32Array, sleep: ChunkSleep) -> void:
	## GasPass.run with the reference helpers: when the world is another
	## object than the last run's, the field, the advection and the pooling
	## are made here first (the five statements of GasPass.run that make
	## them, with ReferenceGasAdvection for GasAdvection), so the test of
	## GasPass.run that follows finds the world its own and makes nothing;
	## then GasPass.run.
	if world != _world:
		field = GasField.new(world)
		advection = ReferenceGasAdvection.new()
		pooling = GasPooling.new()
		field.refresh_all(world, props)
		_world = world
	super(world, props, sky_cells, sleep)
