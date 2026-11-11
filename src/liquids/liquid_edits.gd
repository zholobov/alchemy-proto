class_name LiquidEdits
extends RefCounted
## The boundary's per-cell edits to the liquid solver (liquids design
## 2026-11-02, 7.3; exact P3): a struct of arrays, one entry per edit, that
## the bridge fills on the CPU and LiquidSolver.apply consumes; the twin's
## LiqApply walks them cell by cell (ruling R3 of 2026-11-02: the base
## class's signatures name this type before the boundary exists, so the
## file came first and this task filled it). An edit is its kind and up to
## four 64-bit operands: REMOVE (a = substance, b = kind, c = the amount
## removed, d = the total, the key's whole amount in the cell as the
## merge reported it), SET_ENERGY (a = the cell's liquid
## energy), SCALE_SOLUTE (a = substance, b = num, c = den) and ADD_SOLUTE
## (a = solvent, b = substance, c = amount). add_remove stores c = min(up_to,
## total), the amount the cell world credits to the taker as it queues
## the edit (7.3: R = min(up_to, T)) or, for the build's removes of a sky
## cell's merge portions, books out by the sky (ruling R76 of 2026-11-10:
## no taker), and returns it. A cell may hold several removes of one
## key, each with the key's whole amount as its total (the build queues
## one for each place the merge reports the key in). sort puts the edits
## in the apply's order, by cell, then kind, then a, then b, a stable
## insertion sort, so two edits equal on those keys keep the order they
## were added in (the documented tie-break of P3); the kinds' values put
## REMOVE first in a cell and SET_ENERGY before the solute edits, and
## LiqApply defers SET_ENERGY to the end of the cell's walk as 7.3 orders
## (amount and solute edits, then set_energy). has_amount_edit answers
## the bridge's question of 7.3 (an amount or solute edit touched the
## cell this tick, so set_energy is sent after them): any edit of the cell
## other than SET_ENERGY. cells_with_edits lists the distinct cells
## ascending. clear sizes every column to zero, after which the object
## takes edits as a new one would (the bridge keeps two of them, its queue
## and the batch it sent, and swaps them at every apply).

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


func clear() -> void:
	## Sizes every column to zero: no edit is left, and the next one added
	## is the object's only edit.
	cell.clear()
	kind.clear()
	a.clear()
	b.clear()
	c.clear()
	d.clear()


func add_remove(p_cell: int, substance: int, p_kind: int, up_to: int, total: int) -> int:
	## Queues remove(cell, substance, kind, up_to) with d = total, the
	## key's whole amount in the cell as the merge reported it (its slot
	## and its overflow entries), and returns c = min(up_to, total), the
	## amount removed. A second remove of the key in the cell carries the
	## same total; sort keeps the two in the order they were added.
	assert(up_to >= 0 and total >= 0, "LiquidEdits.add_remove: a negative amount")
	var removed := mini(up_to, total)
	_add(p_cell, REMOVE, substance, p_kind, removed, total)
	return removed


func add_set_energy(p_cell: int, energy: int) -> void:
	## Queues set_energy(cell, energy): a = energy.
	assert(energy >= 0, "LiquidEdits.add_set_energy: a negative energy")
	_add(p_cell, SET_ENERGY, energy, 0, 0, 0)


func add_scale_solute(p_cell: int, substance: int, num: int, den: int) -> void:
	## Queues scale_solute(cell, substance, num, den): a = substance, b =
	## num, c = den.
	assert(num >= 0 and den > 0, "LiquidEdits.add_scale_solute: the rational is not non-negative over positive")
	_add(p_cell, SCALE_SOLUTE, substance, num, den, 0)


func add_add_solute(p_cell: int, solvent: int, substance: int, amount: int) -> void:
	## Queues add_solute(cell, solvent, substance, amount): a = solvent, b
	## = substance, c = amount.
	assert(amount >= 0, "LiquidEdits.add_add_solute: a negative amount")
	_add(p_cell, ADD_SOLUTE, solvent, substance, amount, 0)


func sort() -> void:
	## The apply's order: by cell, then kind, then a, then b, stable.
	for i in range(1, size()):
		var j := i
		while j > 0 and _before(j, j - 1):
			_swap(j, j - 1)
			j -= 1


func has_amount_edit(p_cell: int) -> bool:
	## Whether the cell has an edit other than SET_ENERGY (a remove or a
	## solute edit: one that changes an amount).
	for i in range(size()):
		if cell[i] == p_cell and kind[i] != SET_ENERGY:
			return true
	return false


func cells_with_edits() -> PackedInt32Array:
	## The distinct cells with an edit, ascending.
	var cells := cell.duplicate()
	cells.sort()
	var distinct := PackedInt32Array()
	for i in range(cells.size()):
		if i == 0 or cells[i] != cells[i - 1]:
			distinct.append(cells[i])
	return distinct


func _add(p_cell: int, p_kind: int, p_a: int, p_b: int, p_c: int, p_d: int) -> void:
	## Appends one edit's columns.
	cell.append(p_cell)
	kind.append(p_kind)
	a.append(p_a)
	b.append(p_b)
	c.append(p_c)
	d.append(p_d)


func _before(i: int, j: int) -> bool:
	## Whether edit i sorts strictly before edit j: by cell, then kind,
	## then a, then b.
	if cell[i] != cell[j]:
		return cell[i] < cell[j]
	if kind[i] != kind[j]:
		return kind[i] < kind[j]
	if a[i] != a[j]:
		return a[i] < a[j]
	return b[i] < b[j]


func _swap(i: int, j: int) -> void:
	## Exchanges the columns of edits i and j.
	var cell_i := cell[i]
	cell[i] = cell[j]
	cell[j] = cell_i
	var kind_i := kind[i]
	kind[i] = kind[j]
	kind[j] = kind_i
	var a_i := a[i]
	a[i] = a[j]
	a[j] = a_i
	var b_i := b[i]
	b[i] = b[j]
	b[j] = b_i
	var c_i := c[i]
	c[i] = c[j]
	c[j] = c_i
	var d_i := d[i]
	d[i] = d[j]
	d[j] = d_i
