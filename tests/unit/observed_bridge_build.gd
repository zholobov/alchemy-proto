class_name ObservedBridgeBuild
extends ReferenceBridgeWalks
## A test helper, not a suite (no test_ prefix): the reference bridge with
## a reader at three places of its build, the observer of
## bridge_build_walks_are_the_reference_walks and bridge_build_paths_count
## (tests/unit/test_bridge_walks.gd). Its build is ReferenceBridgeWalks'
## own, statement for statement (every override below calls super and
## hands its answer on). The readers are BridgeBuildWalks': read_drops at
## the head of _drop_and_list, on the world as step 1 meets it and the
## bridge's list; read_entry at the head of _enter_alone, which the
## round's-start build calls once for every cell of steps 2 and 3 as step
## 3 reaches it, behind the cell's carried rows; and read_entered behind
## it, which holds the reader's own word for the first path to what
## _enter_alone answered. It writes nothing the build reads.
## BridgeBuildWalks.observe puts one in a tick's bridge's place.

## The record the readers write for the last build
## (BridgeBuildWalks.new_record), made anew at every build.
var rec: Dictionary = BridgeBuildWalks.new_record()


func build(sleep: ChunkSleep, messages: PackedStringArray) -> void:
	rec = BridgeBuildWalks.new_record()
	super(sleep, messages)
	rec["made"] = not rested


func _drop_and_list(carried: Array[Dictionary]) -> PackedInt32Array:
	BridgeBuildWalks.read_drops(world, props, _liquid_known, _liquid_cells, rec)
	return super(carried)


func _enter_alone(cell: int, escaped_at: int, sleep: ChunkSleep) -> int:
	BridgeBuildWalks.read_entry(world, readback, cell, rec)
	var entered := super(cell, escaped_at, sleep)
	BridgeBuildWalks.read_entered(cell, entered, rec)
	return entered
