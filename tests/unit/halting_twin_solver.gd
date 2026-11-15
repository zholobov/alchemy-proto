class_name HaltingTwinSolver
extends LiquidTwinSolver
## A test helper, not a suite (no test_ prefix): a twin one of whose
## applies can be told to run not at all, the twin's words for what the
## GPU solver's apply is when a fault of its opening check halts it
## (liquids design 2026-11-02, sections 6.4 and 7.3; rulings R120 (4),
## R127 and R140 of the plan's ledger; tests/unit/test_liquid_lost.gd).
## The twin has no fault to halt on; the device has, and what it then
## leaves is, by LiquidGpuApply's header: no stage of the apply ran, so no
## particle changed; the CPU's side of the apply happened all the same,
## the tick taken, the event's seven words written to the spigot's and the
## wake set where the apply wakes; and the count of spawn entries taken is
## what the device's word then reads as. The windowed test of the lost
## read (tests/integration/liquids/test_liquid_lost_read.gd) holds the
## device to this model, state for state and count for count.

## What halted_count holds for the device until ruling R140: the count of
## spawn entries taken was not written at all by a halted apply.
const NOT_WRITTEN := -1

## Whether the next apply runs not at all; it clears itself.
var halt_next := false
## What the count of spawn entries taken is behind a halted apply: 0, the
## device's since ruling R140 (the word the apply wrote before its
## dispatches is read as no entry taken), or NOT_WRITTEN, the device's
## until then: the count the apply before left, of another list.
var halted_count := 0


func apply(edits: LiquidEdits, spawns: Array[Dictionary], spigot: Dictionary, tick_index: int) -> void:
	if not halt_next:
		super(edits, spawns, spigot, tick_index)
		return
	halt_next = false
	_tick = tick_index
	edits.sort()
	for key in EVENT_KEYS:
		state.spigot[key] = spigot[key]
	var on: bool = spigot["on"]
	if on or spawns.size() > 0 or edits.kind.has(LiquidEdits.REMOVE):
		_woken = true
	if edits.size() > 0:
		_edited = true
	if halted_count != NOT_WRITTEN:
		_spawns_taken = halted_count
