class_name BridgeReadback
extends RefCounted
## What the liquid solver reads back at the tick boundary (liquids design
## 2026-11-02, 7.2): the merge's slots per cell, the velocity field, the
## escaped sums, the spigot sums and the changed flag of the last substep
## run. This file holds the fields alone; Task 10 of the plan fills them
## (the twin's LiqMerge builds one) and adds the helpers cell_energy,
## cell_fill_liquid and slot_index (ruling R3 of 2026-11-02: the base
## class's readback() names this type before the boundary exists, so the
## file exists first). The slots: MERGE_SLOTS per cell keyed by
## (substance, kind) in substance-id order then kind, an empty slot's
## substance 0; a fifth key goes to overflow as {cell, substance, kind,
## amount, energy}. The escaped lists hold one entry per non-zero (cell,
## substance), cell ascending then substance ascending.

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
