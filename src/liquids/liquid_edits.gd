class_name LiquidEdits
extends RefCounted
## The boundary's per-cell edits to the liquid solver (liquids design
## 2026-11-02, 7.3): a struct of arrays, one entry per edit, that the
## bridge fills on the CPU and LiquidSolver.apply consumes. This file holds
## the layout alone, the constants and the arrays Task 10 of the plan
## fills with its methods (add_remove, add_set_energy, add_scale_solute,
## add_add_solute, sort, has_amount_edit, cells_with_edits) and the twin's
## LiqApply reads (ruling R3 of 2026-11-02: the base class's signatures
## name this type before the boundary exists, so the file exists first).
## An edit is its kind and up to four 64-bit operands: REMOVE (a =
## substance, b = kind, c = the amount removed, d = the slot's total),
## SET_ENERGY (a = the cell's liquid energy), SCALE_SOLUTE (a = substance,
## b = num, c = den) and ADD_SOLUTE (a = solvent, b = substance, c =
## amount).

const REMOVE := 0
const SET_ENERGY := 1
const SCALE_SOLUTE := 2
const ADD_SOLUTE := 3

var cell := PackedInt32Array()
var kind := PackedInt32Array()
var a := PackedInt64Array()
var b := PackedInt64Array()
var c := PackedInt64Array()
var d := PackedInt64Array()


func size() -> int:
	## The number of edits, the length of every column.
	return cell.size()
