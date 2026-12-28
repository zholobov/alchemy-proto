class_name StubLiquidSolver
extends LiquidSolver
## A test helper, not a suite (no test_ prefix): a liquid solver that
## cannot be used, or that says it can and hands no readback, for the
## tests of a tick that does not run (liquids design 2026-11-02, section
## 3; ruling R140 of 2026-11-12; tests/unit/test_liquid_lost.gd); and one
## that says it can be used and hands the readbacks a caller laid (laid),
## for the probe of the tick's CPU side at the game's size, where the
## twin takes seconds a tick (plan Task 22b; tests/perf/liquids/
## bridge_probe.gd: the bridge's cost is a function of the world and the
## readback). It
## holds no state and runs nothing; each method the tick or the bridge may
## call is overridden, so that none falls through to the interface's
## error, and the ones that would change something are counted by name
## (calls), so that a test can hold that none of them was made. What it
## says of itself it says as a solver does (the tests review's Minor 11
## of the safety item's part 2): unusable() is the text it was told, and
## lost() and table_fault() are that text's own parts, as
## LiquidGpuSolver's are ("the solver is lost: " and the loss; "the
## solver is not set up: its substance table was refused: " and the
## fault), so a stub told it is lost says so by lost() too; the two are
## counted with the rest. And the two answers a solver that cannot be
## read refuses are refused here (the tests re-review's Minor 6 of that
## item's fix round; rulings R153 (2) and R154 (3)): a stub told it is
## lost, or that its table was refused, answers state_hash() with 0,
## which is no hash, and save() with an empty save, which is no save, as
## LiquidGpuSolver does, and both calls are counted. What the stub does
## not say is the error line a production solver says with each of the
## two (one a method since the loss; at every call behind a refused
## table): the unit suite prints no error line, and that line is held
## where a device is (tests/integration/liquids/test_liquid_lost_read.gd)
## and headless by test_liquid_table_refused.gd.
##
## The readbacks laid. A stub told nothing (why "") with readbacks laid
## answers lost(), unusable() and table_fault() as a healthy solver does,
## "", and its readback() hands the laid ones in turn, the list over
## again from its first when it ends; with one laid, the same object at
## every call. A readback handed twice running is the held one, and the
## stub hands it as the twin does (LiquidTwinSolver.readback, ruling
## R31): the same object, its flows emptied (BridgeReadback.clear_flows),
## its merge and its velocities as laid. A readback that follows another
## is handed as laid, flows and all: a built one. Nothing else of a
## solver is promised: the apply, the mask and the substeps are counted
## and change nothing, so a laid readback does not follow the edits the
## bridge sends (its energies are the laid ones at every tick), and the
## live count and the count of spawn entries taken are the laid
## readback's own words.
##
## The layer (plan Task 23b). prepare_layer() is counted; a stub that can
## be used and is not told its layer stands (layer_stands, a solver at
## rest, which prepares nothing) fixes a copy of the bytes laid in
## `layer` and answers true; else it fixes nothing and answers false.
## layer_bytes() is counted and hands the bytes the last prepare fixed,
## empty before any.

## The two openings of unusable()'s text behind which a solver's own
## words stand (LiquidGpuSolver.unusable; LiquidTwinSolver's for the
## second).
const LOST_OPENING := "the solver is lost: "
const REFUSED_OPENING := "the solver is not set up: its substance table was refused: "

## What unusable() answers: "" for a solver that says it can be used.
var why := ""
## What unusable() answers from the readback's call on, when not "": the
## solver that a read of its device loses in that very call.
var why_behind_readback := ""
## What unusable() answers from the apply's call on, when not "": the
## solver that loses itself in its apply (a proof refused there; the
## liquids plan's final review, ruling R160). The apply is still counted
## and changes nothing else.
var why_behind_apply := ""
## The word state_hash() answers from a stub that can be used, any fixed
## word: a stub holds no state.
var hash_word := 77
## The methods called since the stub was made, by name, in order.
var calls := PackedStringArray()
## The readbacks readback() hands in turn while the stub can be used;
## none laid, it hands none.
var laid: Array[BridgeReadback] = []
## The bytes a prepare_layer() fixes, and whether it fixes none (a solver
## at rest: its layer is the one already drawn).
var layer := PackedByteArray()
var layer_stands := false
## How many readbacks were handed, and the one handed last.
var _turn := 0
var _handed: BridgeReadback = null
var _prepared := PackedByteArray()


func setup(_width: int, _height: int, _props: CellProps, _run_seed: int) -> void:
	calls.append("setup")


func table_fault() -> String:
	## The fault unusable()'s text names, "" when it names none.
	calls.append("table_fault")
	return why.trim_prefix(REFUSED_OPENING) if why.begins_with(REFUSED_OPENING) else ""


func lost() -> String:
	## The loss unusable()'s text names, "" when it names none.
	calls.append("lost")
	return why.trim_prefix(LOST_OPENING) if why.begins_with(LOST_OPENING) else ""


func unusable() -> String:
	calls.append("unusable")
	return why


func set_obstacles(_mask: PackedInt32Array) -> void:
	calls.append("set_obstacles")


func apply(_edits: LiquidEdits, _spawns: Array[Dictionary], _spigot: Dictionary, _tick_index: int) -> void:
	## Counted; from here on the solver cannot be used, when the test said
	## so (why_behind_apply).
	calls.append("apply")
	if why_behind_apply != "":
		why = why_behind_apply


func run_substeps(_first: int, _count: int) -> void:
	calls.append("run_substeps")


func readback() -> BridgeReadback:
	## null: the readback of a solver that hands none; and from here on
	## the solver cannot be used, when the test said so
	## (why_behind_readback). A stub that can be used hands the next of
	## the readbacks laid (the header): the one handed last again with
	## its flows emptied, the held readback, or another as laid.
	calls.append("readback")
	if why_behind_readback != "":
		why = why_behind_readback
	if why != "" or laid.is_empty():
		return null
	var next := laid[_turn % laid.size()]
	_turn += 1
	if next == _handed:
		next.clear_flows()
	_handed = next
	return next


func state_hash() -> int:
	## hash_word from a stub that can be used; 0, which is no hash, from
	## one told it cannot be (the header). Counted.
	calls.append("state_hash")
	return hash_word if why == "" else 0


func save() -> Dictionary:
	## An empty save, which is no save: a stub told it cannot be used
	## refuses one as a solver does, and a stub that can be used holds no
	## state to save. Counted.
	calls.append("save")
	return {}


func load(_data: Dictionary) -> void:
	calls.append("load")


func live_count() -> int:
	return 0


func substeps_run() -> int:
	return 0


func substeps_skipped() -> int:
	return 0


func readbacks_run() -> int:
	return 0


func prepare_layer() -> bool:
	## A copy of `layer` fixed, and true, from a stub that can be used and
	## whose layer does not stand; else nothing fixed, false. Counted.
	calls.append("prepare_layer")
	if why != "" or layer_stands:
		return false
	_prepared = layer.duplicate()
	return true


func layer_bytes() -> PackedByteArray:
	## The bytes the last prepare fixed, empty before any. Counted.
	calls.append("layer_bytes")
	return _prepared
