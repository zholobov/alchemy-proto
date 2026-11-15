class_name StubLiquidSolver
extends LiquidSolver
## A test helper, not a suite (no test_ prefix): a liquid solver that
## cannot be used, or that says it can and hands no readback, for the
## tests of a tick that does not run (liquids design 2026-11-02, section
## 3; ruling R140 of 2026-11-12; tests/unit/test_liquid_lost.gd). It
## holds no state and runs nothing; each method the tick or the bridge may
## call is overridden, so that none falls through to the interface's
## error, and the ones that would change something are counted by name
## (calls), so that a test can hold that none of them was made.

## What unusable() answers: "" for a solver that says it can be used.
var why := ""
## What unusable() answers from the readback's call on, when not "": the
## solver that a read of its device loses in that very call.
var why_behind_readback := ""
## What lost() and table_fault() answer.
var loss := ""
var fault := ""
## The word state_hash() answers, any fixed word: a stub holds no state.
var hash_word := 77
## The methods called since the stub was made, by name, in order.
var calls := PackedStringArray()


func setup(_width: int, _height: int, _props: CellProps, _run_seed: int) -> void:
	calls.append("setup")


func table_fault() -> String:
	return fault


func lost() -> String:
	return loss


func unusable() -> String:
	calls.append("unusable")
	return why


func set_obstacles(_mask: PackedInt32Array) -> void:
	calls.append("set_obstacles")


func apply(_edits: LiquidEdits, _spawns: Array[Dictionary], _spigot: Dictionary, _tick_index: int) -> void:
	calls.append("apply")


func run_substeps(_first: int, _count: int) -> void:
	calls.append("run_substeps")


func readback() -> BridgeReadback:
	## null: the readback of a solver that hands none; and from here on
	## the solver cannot be used, when the test said so
	## (why_behind_readback).
	calls.append("readback")
	if why_behind_readback != "":
		why = why_behind_readback
	return null


func state_hash() -> int:
	return hash_word


func save() -> Dictionary:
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


func layer_bytes() -> PackedByteArray:
	return PackedByteArray()
