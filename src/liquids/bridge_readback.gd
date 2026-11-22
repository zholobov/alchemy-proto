class_name BridgeReadback
extends RefCounted
## What the liquid solver reads back at the tick boundary (liquids design
## 2026-11-02, 7.2): the merge's slots per cell, the velocity field, the
## escaped sums, the spigot sums and the changed flag of the last substep
## run; the twin's LiqMerge builds one (ruling R3 of 2026-11-02: the base
## class's readback() names this type before the boundary exists, so the
## file came first and this task filled it). The slots: MERGE_SLOTS per
## cell at cell * MERGE_SLOTS + k, keyed by (substance, kind) in
## substance-id order then kind order, taken from the cell's first slot
## on, so that a cell whose first slot is empty has none in use (the
## bridge's build finds the cells the merge names by their first slot,
## plan Task 22b), an empty slot's substance 0, and a slot in use holds
## an amount above 0, as an overflow entry does: a merge passes a dead
## particle by (the twin's LiqMerge._scatter, stage_merge.gd:119, `if
## amount == 0: continue`; the device's liq_merge_scatter.glsl:155 to
## 158, the same test) and takes a slot or an entry only for a key that
## counts a particle (stage_merge.gd:194, `if s.merge_count[at] == 0:
## continue`; liq_merge_compact.glsl:138, `merge_count[at] != 0`), and
## an amount is never below 0, so the sum of a key that counts one is
## above 0 (the bridge's build says a portion of no amount at every
## tick it is handed one, and builds behind it: plan Task 22b's fix
## round 1, ruling R164), each
## with its amount sum (FRAC_ONE), energy sum (ENERGY_ONE, joined from
## the scratch's two words), particle count and solute sums (two ids with
## their amounts); a fifth key in a cell goes to overflow as {cell,
## substance, kind, amount, energy}, nothing dropped, for the build step
## to log (7.2; a particle whose solute ids fit none of its key's two
## solute slots is logged the same way with its four solute words added,
## see LiqMerge). The velocity field: per cell the oriented mean of its
## two u faces and of its two v faces (POS_ONE per tick). The escaped
## lists hold one entry per non-zero (cell, substance) of the escaped
## sums, cell ascending then substance ascending, the energy joined from
## its two words. The spigot sums are the tick's. The escaped list and
## the spigot sums are flows, carried once (ruling R31 of the plan's
## ledger): the solver hands them back on the readback it builds and
## empties them (clear_flows) on every return of a held readback, so a
## bridge that credits and books them from each readback books nothing
## twice. The helpers read the
## slots: cell_energy sums a cell's slot energies, cell_fill_liquid its
## liquid and sediment slots' amounts (the cell world's liquid_amount
## reading of fill_liquid, 7.4: a bubble takes room but is not liquid),
## and slot_index finds a key's slot, -1 when absent.

const SLOTS := LiquidConstants.MERGE_SLOTS

var width := 0
var height := 0
var live := 0
var changed := false

var slot_substance := PackedInt32Array()
var slot_kind := PackedInt32Array()
var slot_count := PackedInt32Array()
var slot_amount := PackedInt64Array()
var slot_energy := PackedInt64Array()
var slot_solute_a := PackedInt64Array()
var slot_solute_amt_a := PackedInt64Array()
var slot_solute_b := PackedInt64Array()
var slot_solute_amt_b := PackedInt64Array()
var overflow: Array[Dictionary] = []

var vel_x := PackedInt32Array()
var vel_y := PackedInt32Array()

var escaped_cell := PackedInt32Array()
var escaped_substance := PackedInt32Array()
var escaped_amount := PackedInt64Array()
var escaped_energy := PackedInt64Array()

var spigot_substance := 0
var spigot_amount := 0
var spigot_energy := 0

## How many of the spawn entries the solver's last apply was handed
## (LiqSpawn.expand's, in their order) its spawn stage took (ruling R108
## of 2026-11-11: an entry is taken while the particle pool has a free
## slot, and the tail that finds none is refused). The bridge reads it at
## the build to hand the refused tail again. It is the last apply's
## count, not a flow: a held readback returns it refreshed, as its live
## count is.
var spawns_taken := 0


func clear_flows() -> void:
	## Empties the tick's flows, the escaped list and the spigot sums
	## (R31); the merge, the velocity field and the spigot's substance
	## stay.
	escaped_cell = PackedInt32Array()
	escaped_substance = PackedInt32Array()
	escaped_amount = PackedInt64Array()
	escaped_energy = PackedInt64Array()
	spigot_amount = 0
	spigot_energy = 0


func cell_energy(cell: int) -> int:
	## The sum of the cell's slot energies.
	var e := 0
	for k in range(SLOTS):
		e += slot_energy[cell * SLOTS + k]
	return e


func cell_fill_liquid(cell: int) -> int:
	## The sum of the amounts of the cell's KIND_LIQUID and KIND_SEDIMENT
	## slots, a bubble's excluded.
	var fill := 0
	for k in range(SLOTS):
		var at := cell * SLOTS + k
		if slot_substance[at] != 0 and slot_kind[at] != LiquidConstants.KIND_GAS:
			fill += slot_amount[at]
	return fill


func slot_index(cell: int, substance: int, kind: int) -> int:
	## The index of the cell's slot keyed (substance, kind), -1 when the
	## cell holds none; the empty id 0 names no slot.
	if substance == 0:
		return -1
	for k in range(SLOTS):
		var at := cell * SLOTS + k
		if slot_substance[at] == substance and slot_kind[at] == kind:
			return at
	return -1
