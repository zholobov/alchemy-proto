class_name ObservedGasPooling
extends ReferenceGasPooling
## A test helper, not a suite (no test_ prefix): the reference gas pooling
## with a reader at its run's two ends, the observer of
## pooling_walks_are_the_reference_walks (tests/unit/test_gas_pooling.gd).
## Its run is ReferenceGasPooling's own, between two calls of
## GasPoolingWalks: read before it, on the state the pooling meets (the
## world, the field and the sleeper as the gas pass's earlier steps left
## them), and read_behind after it, on the field's touched list and the
## sleeper it leaves. It writes nothing the pooling reads.
## GasPoolingWalks.observe puts one in a gas pass's pooling's place.

## The record the two readers write (GasPoolingWalks.new_record).
var rec: Dictionary = {}


func run(world: CellWorld, props: CellProps, field: GasField, sleep: ChunkSleep, ledger: GasLedger) -> void:
	GasPoolingWalks.read(world, props, field, sleep, rec)
	super(world, props, field, sleep, ledger)
	GasPoolingWalks.read_behind(world, field, sleep, rec)
