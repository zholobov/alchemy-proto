class_name TestLiquidApplyLayout
extends RefCounted
## Unit tests for what the GPU solver's apply brings from the CPU (liquids
## design 2026-11-02, sections 3 step 4, 5 and 7.3; exact P3; rulings R29,
## R79, R108 and R120; plan Task 21b): LiquidApplyLayout, the shapes of the
## apply's buffers, the edits packed in the order the twin's walk runs
## them, the range check of every word an apply hands the device, the
## covers of the live count and the wake as the CPU knows it. Static and
## without a device: the stages against the twin are the windowed parity's
## (tests/integration/liquids/test_liquid_parity_apply.gd). Every expected
## value is an integer or a string, compared by equality and derived by
## hand in its test's comment (exact T1).

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")
const A := preload("res://src/liquids/liquid_apply_layout.gd")

const LIQUID := LiquidConstants.KIND_LIQUID
const TWO32 := LiquidMath.TWO32
const I32_MAX := LiquidMath.I32_MAX


static func run_tests() -> Array:
	return [
		_test_layout_places(),
		_test_pack_edits_execution_order(),
		_test_edit_batches_at_the_room(),
		_test_edit_fault_per_word(),
		_test_spawn_fault_per_word(),
		_test_event_fault_per_word(),
		_test_covers(),
		_test_wakes_terms(),
	]


static func _test_layout_places() -> Dictionary:
	## The apply's five buffers, none of them state (ruling R120: the push
	## block is full, so a stage's own figures ride as header words of the
	## buffer they describe). On a 4x4 grid, 16 cells and 16 * 16 = 256
	## particle slots:
	##   edits       a header of 4 words, an item of 3 words a cell (48), and
	##               room for 4 rows a cell, 64 rows of 5 words (320): the
	##               rows begin at word 52 and the buffer holds 372;
	##   spawns      a header of 4 and an entry of 6 words a slot: 1540;
	##   compaction  a header of 4 and a word a block of 64 slots: 256 / 64 =
	##               4 blocks, 8 words;
	##   moved       a particle a slot: 256 * 16 = 4096;
	##   splits      a header of 4 and a word a cell: 20.
	## The blocks of a pool that is no multiple of 64 round up: 96 slots
	## (3x2) are 2 blocks, 16 slots (1x1) are 1. At the sandbox's 96x72,
	## 6912 cells and 110_592 slots: 4 + 20_736 + 5 * 27_648 = 158_980,
	## 4 + 663_552 = 663_556, 4 + 1728 = 1732, 1_769_472 and 6916. rows()
	## lists the five under the names the stages declare them by, in that
	## order, and the frame's list of the buffers that are no state ends
	## with them. Break: size the rows by the cells (a tick with an energy
	## edit a cell and one remove more does not fit), or count the blocks
	## by a floor (the last 32 slots of a 3x2 pool have no block).
	var small: Array[int] = [A.edit_rows_room(16), A.edit_rows_base(16), A.edits_words(16), A.spawns_words(256), A.block_count(256),
		A.compaction_words(256), A.moved_words(256), A.splits_words(16), A.block_count(96), A.block_count(16)]
	var large: Array[int] = [A.edits_words(6912), A.spawns_words(110_592), A.compaction_words(110_592), A.moved_words(110_592),
		A.splits_words(6912)]
	var rows := A.rows(4, 4)
	var frame_rows := LiquidGpuFrame.non_state_rows(4, 4)
	var tail := frame_rows.slice(frame_rows.size() - rows.size())
	var expected_rows := [["edits", 372], ["spawns", 1540], ["compaction", 8], ["moved", 4096], ["splits", 20]]
	var ok := (small == [64, 52, 372, 1540, 4, 8, 4096, 20, 2, 1] and large == [158_980, 663_556, 1732, 1_769_472, 6916]
		and rows == expected_rows and tail == expected_rows)
	var msg := "expected [rows' room, rows' base, edits, spawns, blocks, compaction, moved, splits] of a 4x4 grid and the blocks of 96 and of 16 slots = [64, 52, 372, 1540, 4, 8, 4096, 20, 2, 1], the five buffers at 96x72 = [158980, 663556, 1732, 1769472, 6916], and the rows %s, the last of the frame's buffers that are no state; got %s, %s, rows %s, the frame's last %s" % [
		str(expected_rows), str(small), str(large), str(rows), str(tail)]
	return H.result("apply_layout_places", ok, msg)


static func _six_edits() -> LiquidEdits:
	## Six edits over three cells, added out of order: a set_energy of 700
	## for cell 5, a remove of 300 of 1000 of (substance 2, liquid) there,
	## an add_solute of 50 of substance 4 to solvent 2 there, a remove of
	## nothing in cell 3, a set_energy of 2^33 + 5 for cell 5 and a
	## scale_solute of substance 4 by 1 / 3 in cell 9.
	var edits := LiquidEdits.new()
	edits.add_set_energy(5, 700)
	edits.add_remove(5, 2, LIQUID, 300, 1000)
	edits.add_add_solute(5, 2, 4, 50)
	edits.add_remove(3, 2, LIQUID, 0, 77)
	edits.add_set_energy(5, 2 * TWO32 + 5)
	edits.add_scale_solute(9, 4, 1, 3)
	return edits


static func _test_pack_edits_execution_order() -> Dictionary:
	## The edits as the device walks them (design 7.3: "amount and solute
	## edits, then set_energy"; LiqApply._walk). The twin runs a cell's
	## edits in the sorted order with every SET_ENERGY put off to the end
	## of the cell's walk; the rows are packed in that order, so that the
	## stage runs them as they come and a cell's rows can be cut between
	## two batches anywhere. The six edits (_six_edits) sort to cell 3's
	## remove, cell 5's remove, its two set_energy (700 before 2^33 + 5:
	## the order is by cell, kind, a) and its add_solute, and cell 9's
	## scale_solute. The rows, five words each, the kind first:
	##   cell 3: the remove of nothing, [0, 0, 0, 0, 0] (the twin returns
	##           before it reads an operand, so none is packed);
	##   cell 5: the remove [0, 2, 0, 300, 1000], the add_solute [3, 2, 4,
	##           50, 0], then the two energies, each as its low and its high
	##           word, [1, 700, 0, 0, 0] and [1, 5, 2, 0, 0];
	##   cell 9: the scale_solute [2, 4, 1, 3, 0].
	## The items, [cell, first row, rows] each: [3, 0, 1], [5, 1, 4], [9, 5,
	## 1]; the header [3 items, 6 rows, 0, 0]. One batch on a 4x4 grid
	## (room for 64 rows): its head is the header and the items, 13 words,
	## and its rows 30. An energy of 2^32 - 1 packs to the words (-1, 0),
	## the low word's pattern. No edit gives no batch. The caller's object
	## is sorted in place, as the twin sorts it. Break: pack in the sorted
	## order (cell 5's energies run before its add_solute), keep a
	## remove's total when nothing is removed, or drop the energy's high
	## word.
	var edits := _six_edits()
	var batches := A.pack_edits(edits, 16)
	var head := PackedInt32Array()
	var rows := PackedInt32Array()
	if batches.size() == 1:
		head = batches[0][0]
		rows = batches[0][1]
	var expected_head := PackedInt32Array([3, 6, 0, 0, 3, 0, 1, 5, 1, 4, 9, 5, 1])
	var expected_rows := PackedInt32Array([
		0, 0, 0, 0, 0,
		0, 2, 0, 300, 1000,
		3, 2, 4, 50, 0,
		1, 700, 0, 0, 0,
		1, 5, 2, 0, 0,
		2, 4, 1, 3, 0])
	var wide := LiquidEdits.new()
	wide.add_set_energy(0, TWO32 - 1)
	var wide_batches := A.pack_edits(wide, 16)
	var wide_rows := PackedInt32Array()
	if wide_batches.size() == 1:
		wide_rows = wide_batches[0][1]
	var sorted_cells := edits.cell == PackedInt32Array([3, 5, 5, 5, 5, 9])
	var ok := (batches.size() == 1 and head == expected_head and rows == expected_rows and wide_rows == PackedInt32Array([1, -1, 0, 0, 0])
		and A.pack_edits(LiquidEdits.new(), 16).is_empty() and sorted_cells)
	var msg := "expected one batch whose head is %s and whose rows are %s, an energy of 2^32 - 1 as the row [1, -1, 0, 0, 0], no batch of no edit and the caller's edits sorted by cell; got %d batch(es), head %s, rows %s, the wide row %s, sorted %s" % [
		str(expected_head), str(expected_rows), batches.size(), str(head), str(rows), str(wide_rows), str(sorted_cells)]
	return H.result("apply_pack_edits_execution_order", ok, msg)


static func _energies(per_cell: Array[int]) -> LiquidEdits:
	## per_cell[c] set_energy edits for the cell c, of 100 * c + k for the
	## k-th of the cell.
	var edits := LiquidEdits.new()
	for cell in range(per_cell.size()):
		for n in range(per_cell[cell]):
			edits.add_set_energy(cell, 100 * cell + n)
	return edits


static func _test_edit_batches_at_the_room() -> Dictionary:
	## No edit is dropped or cut short (ruling R120): the rows' room is 4 a
	## cell, a list past it goes up in more than one batch, and a batch is
	## cut wherever the room ends, between two rows of one cell too (the
	## rows stand in the order they run, so the next batch goes on where
	## the first stopped). On a grid of 2 cells the room is 8 rows.
	##   - 6 energies for cell 0 and 2 for cell 1, 8 rows: one batch, items
	##     [0, 0, 6] and [1, 6, 2], header [2, 8, 0, 0];
	##   - 6 and 3, 9 rows: two batches. The first is as above; the second
	##     holds the ninth row alone, item [1, 0, 1], header [1, 1, 0, 0],
	##     and that row is cell 1's third energy, [1, 102, 0, 0, 0];
	##   - 17 for cell 0 alone: three batches of 8, 8 and 1 rows, each one
	##     item of cell 0 from its row 0.
	## The rows of the batches, taken together, are the rows of the list
	## in order: 9 * 5 = 45 words whose kinds are all 1 and whose energies
	## run 0 to 5, then 100 to 102. Break: cut a batch at a cell's
	## boundary only (17 edits of one cell never fit), start the second
	## batch's item at the row it had in the list (the stage reads past
	## the batch), or drop what does not fit.
	var whole := A.pack_edits(_energies([6, 2]), 2)
	var two := A.pack_edits(_energies([6, 3]), 2)
	var three := A.pack_edits(_energies([17]), 2)
	var heads: Array[PackedInt32Array] = []
	for batch in whole + two + three:
		heads.append(batch[0])
	var expected_heads: Array[PackedInt32Array] = [
		PackedInt32Array([2, 8, 0, 0, 0, 0, 6, 1, 6, 2]),
		PackedInt32Array([2, 8, 0, 0, 0, 0, 6, 1, 6, 2]), PackedInt32Array([1, 1, 0, 0, 1, 0, 1]),
		PackedInt32Array([1, 8, 0, 0, 0, 0, 8]), PackedInt32Array([1, 8, 0, 0, 0, 0, 8]), PackedInt32Array([1, 1, 0, 0, 0, 0, 1]),
	]
	var energies := PackedInt32Array()
	var kinds := PackedInt32Array()
	for batch in two:
		var rows: PackedInt32Array = batch[1]
		for r in range(rows.size() / A.EDIT_ROW_WORDS):
			kinds.append(rows[r * A.EDIT_ROW_WORDS])
			energies.append(rows[r * A.EDIT_ROW_WORDS + 1])
	var last: PackedInt32Array = two[1][1] if two.size() == 2 else PackedInt32Array()
	var ok := (whole.size() == 1 and two.size() == 2 and three.size() == 3 and heads == expected_heads
		and energies == PackedInt32Array([0, 1, 2, 3, 4, 5, 100, 101, 102]) and kinds == PackedInt32Array([1, 1, 1, 1, 1, 1, 1, 1, 1])
		and last == PackedInt32Array([1, 102, 0, 0, 0]))
	var msg := "expected 1, 2 and 3 batches of 8, 9 and 17 rows at a room of 8, their heads %s, the nine energies of the second list in order over its two batches and its last batch's one row [1, 102, 0, 0, 0]; got %d, %d and %d batches, heads %s, energies %s of kinds %s, the last row %s" % [
		str(expected_heads), whole.size(), two.size(), three.size(), str(heads), str(energies), str(kinds), str(last)]
	return H.result("apply_edit_batches_at_the_room", ok, msg)


static func _edit(cell: int, kind: int, a: int, b: int, c: int, d: int) -> LiquidEdits:
	## One edit given as its columns, as no adder would take it.
	var edits := LiquidEdits.new()
	edits.cell.append(cell)
	edits.kind.append(kind)
	edits.a.append(a)
	edits.b.append(b)
	edits.c.append(c)
	edits.d.append(d)
	return edits


static func _test_edit_fault_per_word() -> Dictionary:
	## A range check with a test per word for the edits an apply brings
	## (ruling R120; the reviews of Task 20). The twin stops on an edit it
	## cannot run (LiqApply's asserts); a stage has no way to stop, so the
	## solver refuses the apply before anything goes up. edit_fault reads
	## each edit as LiqApply would, in the list's order, and names the
	## first that it would stop on, on a grid of 16 cells:
	##   - the cell: -1 and 16 are off the grid, 0 and 15 are on it;
	##   - the kind: 4 and -1 are no kind;
	##   - REMOVE (a substance, b kind, c amount, d total): an amount of 0
	##     is taken whatever the rest holds (the twin returns first), 300 of
	##     1000 and 1000 of 1000 are taken; a negative amount, a total of 0
	##     under an amount, an amount above its total, a total past a word
	##     and a substance or a kind past a word are refused;
	##   - SET_ENERGY (a energy): 0, 2^33 + 5 and 2^62 are taken (the
	##     energy goes up as two words), -1 is refused;
	##   - SCALE_SOLUTE (a substance, b num, c den): 0 / 1 and 7 / 3 are
	##     taken; a negative numerator, a denominator of 0 and one below 0,
	##     a numerator or a denominator past a word and a substance past a
	##     word are refused;
	##   - ADD_SOLUTE (a solvent, b substance, c amount): an amount of 0 is
	##     taken whatever the rest holds, 50 of substance 4 is taken; a
	##     negative amount, a substance of 0 and one below 0, and an
	##     amount, a substance or a solvent past a word are refused.
	## The fault names the edit's place in the list, so of two edits the
	## second's is "edit 1". Break: leave a word unchecked (its row here is
	## taken), or check a remove of nothing (the build's remove for an
	## empty key is refused).
	var big := I32_MAX + 1
	# [what, the edit, the fault, "" when it is taken]
	var rows: Array[Array] = [
		["cell -1", _edit(-1, LiquidEdits.SET_ENERGY, 0, 0, 0, 0), "edit 0: its cell -1 is off the grid's 16 cells"],
		["cell 16", _edit(16, LiquidEdits.SET_ENERGY, 0, 0, 0, 0), "edit 0: its cell 16 is off the grid's 16 cells"],
		["cell 0", _edit(0, LiquidEdits.SET_ENERGY, 0, 0, 0, 0), ""],
		["cell 15", _edit(15, LiquidEdits.SET_ENERGY, 0, 0, 0, 0), ""],
		["kind 4", _edit(0, 4, 0, 0, 0, 0), "edit 0: its kind 4 is no kind of edit"],
		["kind -1", _edit(0, -1, 0, 0, 0, 0), "edit 0: its kind -1 is no kind of edit"],
		["remove of nothing", _edit(0, LiquidEdits.REMOVE, big, big, 0, -5), ""],
		["remove of a part", _edit(0, LiquidEdits.REMOVE, 2, 0, 300, 1000), ""],
		["remove of all", _edit(0, LiquidEdits.REMOVE, 2, 0, 1000, 1000), ""],
		["remove of a negative amount", _edit(0, LiquidEdits.REMOVE, 2, 0, -1, 1000), "edit 0: a remove's amount -1 is negative"],
		["remove with no total", _edit(0, LiquidEdits.REMOVE, 2, 0, 1, 0), "edit 0: a remove's amount 1 is above its total 0"],
		["remove above its total", _edit(0, LiquidEdits.REMOVE, 2, 0, 1001, 1000), "edit 0: a remove's amount 1001 is above its total 1000"],
		["remove of a total past a word", _edit(0, LiquidEdits.REMOVE, 2, 0, 5, big), "edit 0: a remove's total 2147483648 does not fit int32"],
		["remove of a substance past a word", _edit(0, LiquidEdits.REMOVE, big, 0, 5, 9), "edit 0: a remove's substance 2147483648 or kind 0 does not fit int32"],
		["remove of a kind past a word", _edit(0, LiquidEdits.REMOVE, 2, -big - 1, 5, 9), "edit 0: a remove's substance 2 or kind -2147483649 does not fit int32"],
		["energy 0", _edit(0, LiquidEdits.SET_ENERGY, 0, 0, 0, 0), ""],
		["energy past a word", _edit(0, LiquidEdits.SET_ENERGY, 2 * TWO32 + 5, 0, 0, 0), ""],
		["energy 2^62", _edit(0, LiquidEdits.SET_ENERGY, 1 << 62, 0, 0, 0), ""],
		["energy -1", _edit(0, LiquidEdits.SET_ENERGY, -1, 0, 0, 0), "edit 0: a set_energy's energy -1 is negative"],
		["scale 0 / 1", _edit(0, LiquidEdits.SCALE_SOLUTE, 4, 0, 1, 0), ""],
		["scale 7 / 3", _edit(0, LiquidEdits.SCALE_SOLUTE, 4, 7, 3, 0), ""],
		["scale -1 / 3", _edit(0, LiquidEdits.SCALE_SOLUTE, 4, -1, 3, 0), "edit 0: a scale_solute's rational -1 / 3 is not non-negative over positive"],
		["scale 1 / 0", _edit(0, LiquidEdits.SCALE_SOLUTE, 4, 1, 0, 0), "edit 0: a scale_solute's rational 1 / 0 is not non-negative over positive"],
		["scale 1 / -3", _edit(0, LiquidEdits.SCALE_SOLUTE, 4, 1, -3, 0), "edit 0: a scale_solute's rational 1 / -3 is not non-negative over positive"],
		["scale of a numerator past a word", _edit(0, LiquidEdits.SCALE_SOLUTE, 4, big, 3, 0), "edit 0: a scale_solute's substance 4, numerator 2147483648 or denominator 3 does not fit int32"],
		["scale of a denominator past a word", _edit(0, LiquidEdits.SCALE_SOLUTE, 4, 1, big, 0), "edit 0: a scale_solute's substance 4, numerator 1 or denominator 2147483648 does not fit int32"],
		["scale of a substance past a word", _edit(0, LiquidEdits.SCALE_SOLUTE, big, 1, 3, 0), "edit 0: a scale_solute's substance 2147483648, numerator 1 or denominator 3 does not fit int32"],
		["add of nothing", _edit(0, LiquidEdits.ADD_SOLUTE, big, -3, 0, 0), ""],
		["add of 50", _edit(0, LiquidEdits.ADD_SOLUTE, 2, 4, 50, 0), ""],
		["add of a negative amount", _edit(0, LiquidEdits.ADD_SOLUTE, 2, 4, -1, 0), "edit 0: an add_solute's amount -1 is negative"],
		["add of substance 0", _edit(0, LiquidEdits.ADD_SOLUTE, 2, 0, 50, 0), "edit 0: an add_solute's substance 0 is not above 0"],
		["add of substance -1", _edit(0, LiquidEdits.ADD_SOLUTE, 2, -1, 50, 0), "edit 0: an add_solute's substance -1 is not above 0"],
		["add of an amount past a word", _edit(0, LiquidEdits.ADD_SOLUTE, 2, 4, big, 0), "edit 0: an add_solute's solvent 2, substance 4 or amount 2147483648 does not fit int32"],
		["add of a substance past a word", _edit(0, LiquidEdits.ADD_SOLUTE, 2, big, 50, 0), "edit 0: an add_solute's solvent 2, substance 2147483648 or amount 50 does not fit int32"],
		["add of a solvent past a word", _edit(0, LiquidEdits.ADD_SOLUTE, big, 4, 50, 0), "edit 0: an add_solute's solvent 2147483648, substance 4 or amount 50 does not fit int32"],
	]
	var wrong := PackedStringArray()
	for row in rows:
		var edits: LiquidEdits = row[1]
		var fault := A.edit_fault(edits, 16)
		if fault != row[2]:
			wrong.append("%s: `%s`" % [row[0], fault])
	var second := _six_edits()
	second.add_set_energy(2, 0)
	second.a[second.size() - 1] = -9
	var placed := A.edit_fault(second, 16)
	var ok := wrong.is_empty() and placed == "edit 6: a set_energy's energy -9 is negative" and A.edit_fault(_six_edits(), 16) == ""
	var msg := "expected the %d edits to be taken or refused as written, a seventh edit's fault to name edit 6 and the six edits of the packing test to have none; got wrong %s, `%s`, `%s`" % [
		rows.size(), str(wrong), placed, A.edit_fault(_six_edits(), 16)]
	return H.result("apply_edit_fault_per_word", ok, msg)


static func _request(cell: int, sub: int, kind: int, amount: int, energy: int) -> Dictionary:
	## One spawn request.
	return {"cell": cell, "substance": sub, "kind": kind, "amount": amount, "energy": energy}


static func _test_spawn_fault_per_word() -> Dictionary:
	## A range check with a test per word for the spawn requests an apply
	## brings, and the entries as they go up (rulings R79, R108 and R120).
	## The twin's spawn stage stops on a request it cannot expand or append
	## (LiqSpawn.expand's and run's asserts); the solver refuses the apply.
	## spawn_fault, on a grid of 16 cells and a table of 9 ids: the list
	## must be sorted by cell (the ranks depend on it); a request must hold
	## its five keys; its cell lies on the grid (0 and 15 do, -1 and 16 do
	## not); its substance is an id of the table above 0 (1 and 8 are, 0,
	## -1 and 9 are not); its kind is one of the three (0 and 2 are, -1 and 3
	## are not); its amount is above 0 (1 is, 0 and -1 are not); its
	## energy is at least 0 (0 is, -1 is not) and each part of it fits a
	## word: 2^31 for an amount of one cell is one part of 2^31, refused,
	## and for an amount of two cells two parts of 2^30, taken.
	## pack_spawns writes the header [count, 0, 0, 0] and six words an
	## entry, [cell, substance, kind, amount, energy, rank], for at most as
	## many entries as the pool has slots, since no more can ever be taken:
	## the requests (cell 5: water 3 * FRAC_ONE / 2 at energy 9; cell 5:
	## steam 7 at 2) expand to three entries, two halves of the first (786_
	## 432 each; the energy 5 and 4) at ranks 0 and 1 and the second at
	## rank 2, 22 words; with room for 2 the count is 2 and the words 16.
	## No request packs to the header alone, [0, 0, 0, 0]. Break: leave a
	## word unchecked, or send up more entries than the pool has slots.
	var water := H.WATER
	var good := _request(5, water, LIQUID, 7, 2)
	var lacking := good.duplicate()
	lacking.erase("energy")
	# [what, the requests, the fault]
	var rows: Array[Array] = [
		["none", [], ""],
		["one", [good], ""],
		["unsorted", [_request(6, water, LIQUID, 7, 2), good], "the spawn requests are not sorted by cell: request 1 is of cell 5 after cell 6"],
		["a key missing", [lacking], "spawn request 0 lacks energy"],
		["cell -1", [_request(-1, water, LIQUID, 7, 2)], "spawn request 0: its cell -1 is off the grid's 16 cells"],
		["cell 16", [_request(16, water, LIQUID, 7, 2)], "spawn request 0: its cell 16 is off the grid's 16 cells"],
		["cells 0 and 15", [_request(0, water, LIQUID, 7, 2), _request(15, water, LIQUID, 7, 2)], ""],
		["substance 0", [_request(5, 0, LIQUID, 7, 2)], "spawn request 0: its substance 0 is no substance of the table's 9"],
		["substance -1", [_request(5, -1, LIQUID, 7, 2)], "spawn request 0: its substance -1 is no substance of the table's 9"],
		["substance 9", [_request(5, 9, LIQUID, 7, 2)], "spawn request 0: its substance 9 is no substance of the table's 9"],
		["substances 1 and 8", [_request(5, 1, LIQUID, 7, 2), _request(5, 8, LIQUID, 7, 2)], ""],
		["kind -1", [_request(5, water, -1, 7, 2)], "spawn request 0: its kind -1 is none of the 3 kinds"],
		["kind 3", [_request(5, water, 3, 7, 2)], "spawn request 0: its kind 3 is none of the 3 kinds"],
		["kind 2", [_request(5, water, 2, 7, 2)], ""],
		["amount 0", [_request(5, water, LIQUID, 0, 2)], "spawn request 0: its amount 0 is not above 0 or its energy 2 is negative"],
		["amount -1", [_request(5, water, LIQUID, -1, 2)], "spawn request 0: its amount -1 is not above 0 or its energy 2 is negative"],
		["amount 1 at energy 0", [_request(5, water, LIQUID, 1, 0)], ""],
		["energy -1", [_request(5, water, LIQUID, 7, -1)], "spawn request 0: its amount 7 is not above 0 or its energy -1 is negative"],
		["an energy part past a word", [_request(5, water, LIQUID, FixedMath.FRAC_ONE, I32_MAX + 1)], "spawn request 0: a part of its energy 2147483648 does not fit int32"],
		["two energy parts of 2^30", [_request(5, water, LIQUID, 2 * FixedMath.FRAC_ONE, I32_MAX + 1)], ""],
		["the second of two", [good, _request(5, 0, LIQUID, 7, 2)], "spawn request 1: its substance 0 is no substance of the table's 9"],
	]
	var wrong := PackedStringArray()
	for row in rows:
		var listed: Array[Dictionary] = []
		listed.assign(row[1])
		var fault := A.spawn_fault(listed, 16, 9)
		if fault != row[2]:
			wrong.append("%s: `%s`" % [row[0], fault])
	var requests: Array[Dictionary] = [_request(5, water, LIQUID, 3 * FixedMath.FRAC_ONE / 2, 9), _request(5, H.STEAM, LiquidConstants.KIND_GAS, 7, 2)]
	var entries := LiqSpawn.expand(requests, LiqSpawn.NO_LIMIT)
	var packed := A.pack_spawns(entries, 256)
	var expected := PackedInt32Array([3, 0, 0, 0,
		5, water, LIQUID, 786_432, 5, 0,
		5, water, LIQUID, 786_432, 4, 1,
		5, H.STEAM, LiquidConstants.KIND_GAS, 7, 2, 2])
	var capped := A.pack_spawns(entries, 2)
	var none: Array[Dictionary] = []
	var expected_capped := expected.slice(0, 16)
	expected_capped[0] = 2
	var ok := (wrong.is_empty() and packed == expected and capped == expected_capped and capped.size() == 16
		and A.pack_spawns(none, 256) == PackedInt32Array([0, 0, 0, 0]))
	var msg := "expected the %d request lists to be taken or refused as written, the three entries of two requests packed as %s, the same at a room of 2 as the header [2, 0, 0, 0] and the first two entries, and no request as the header alone; got wrong %s, packed %s, capped %s, none %s" % [
		rows.size(), str(expected), str(wrong), str(packed), str(capped), str(A.pack_spawns(none, 256))]
	return H.result("apply_spawn_fault_per_word", ok, msg)


static func _event(on: bool, x_q: int, y_q: int, sub: int, rate: int) -> Dictionary:
	## A spigot event aimed down at a cell a tick.
	return {"on": on, "x_q": x_q, "y_q": y_q, "vel_x_q": 0, "vel_y_q": FixedMath.POS_ONE, "substance": sub, "rate_q": rate}


static func _test_event_fault_per_word() -> Dictionary:
	## The spigot's event is range checked as an upload's spigot is (ruling
	## R120; the review of Task 20's M3: LiquidStateRange.spigot_fault took
	## a state alone). The event's keys are the solver's spigot keys
	## without the carry, which is the solver's own, and they are the
	## twin's EVENT_KEYS in the twin's order: on, x_q, y_q, vel_x_q,
	## vel_y_q, substance, rate_q. event_fault, on a 4x4 grid (the nozzle's
	## span is 4 * 65_536 = 262_144 on each axis) with a table of 9 ids:
	## an event lacks none of the seven; each word fits int32, on or off
	## (the device stores a word); and while it is on its substance is an
	## id of the table above 0, its nozzle lies inside the grid and its
	## rate is not negative, the checks of LiquidStateRange in its order
	## and its words. An event that is off is taken with any words that
	## fit: its stage reads none of them. event_words gives the seven
	## words the scalars' buffer holds from its word 4 on, on as 1 or 0.
	## event_off is the event that is off with every word at 0 (plan Task
	## 21b's fix round 1, the source review's M4): it has no fault, its
	## words are seven zeros, and it is the cell tick's
	## CellTick.spigot_off() by value. The solver's side forms its own so
	## that it does not name the class that holds a solver: no line of
	## code of src/liquids names CellTick (TestStaticGuards.scan_liquids
	## over the solver's scripts, more than twenty of them). Break: leave
	## a word unchecked, read the nozzle's span as the cells, refuse an
	## event that is off for a word its stage never reads, hand a stage
	## run alone an event that is on, or name the cell tick in the solver.
	var water := H.WATER
	var span := 4 * FixedMath.POS_ONE
	var good := _event(true, 100_000, 163_840, water, 524_288)
	var keys := A.event_keys()
	var wrong := PackedStringArray()
	for key in keys:
		var lacking := good.duplicate()
		lacking.erase(key)
		if A.event_fault(lacking, 4, 4, 9) != "the spigot event lacks %s" % key:
			wrong.append("lacking %s: `%s`" % [key, A.event_fault(lacking, 4, 4, 9)])
		if key == "on":
			continue
		var wide := good.duplicate()
		wide[key] = I32_MAX + 1
		wide["on"] = false
		if A.event_fault(wide, 4, 4, 9) != "the spigot event's %s 2147483648 does not fit int32" % key:
			wrong.append("%s past a word: `%s`" % [key, A.event_fault(wide, 4, 4, 9)])
	# [what, the event, the fault]
	var rows: Array[Array] = [
		["on, in range", good, ""],
		["on at the grid's last quantum", _event(true, span - 1, span - 1, 8, 0), ""],
		["on at the origin with substance 1", _event(true, 0, 0, 1, I32_MAX), ""],
		["substance 0", _event(true, 100_000, 163_840, 0, 524_288), "the spigot is on with the substance 0, no substance of the table's 9"],
		["substance 9", _event(true, 100_000, 163_840, 9, 524_288), "the spigot is on with the substance 9, no substance of the table's 9"],
		["x -1", _event(true, -1, 163_840, water, 524_288), "the spigot is on with its nozzle at (-1, 163840), outside the grid's 4 by 4 cells"],
		["x at the span", _event(true, span, 163_840, water, 524_288), "the spigot is on with its nozzle at (262144, 163840), outside the grid's 4 by 4 cells"],
		["y -1", _event(true, 100_000, -1, water, 524_288), "the spigot is on with its nozzle at (100000, -1), outside the grid's 4 by 4 cells"],
		["y at the span", _event(true, 100_000, span, water, 524_288), "the spigot is on with its nozzle at (100000, 262144), outside the grid's 4 by 4 cells"],
		["rate -1", _event(true, 100_000, 163_840, water, -1), "the spigot is on with the rate -1, a negative rate"],
		["off, out of range", _event(false, -5, span, 0, -1), ""],
	]
	for row in rows:
		var event: Dictionary = row[1]
		var fault := A.event_fault(event, 4, 4, 9)
		if fault != row[2]:
			wrong.append("%s: `%s`" % [row[0], fault])
	var words := A.event_words(good)
	var off_words := A.event_words(_event(false, -5, span, 0, -1))
	var off := A.event_off()
	var naming: Dictionary = TestStaticGuards.scan_liquids(PackedStringArray(["\\bCellTick\\b"]))
	var named: PackedStringArray = naming["found"]
	var scanned: PackedStringArray = naming["scanned"]
	var ok := (wrong.is_empty() and keys == PackedStringArray(LiquidTwinSolver.EVENT_KEYS) and keys.size() == 7
		and words == PackedInt32Array([1, 100_000, 163_840, 0, 65_536, water, 524_288])
		and off_words == PackedInt32Array([0, -5, span, 0, 65_536, 0, -1])
		and off == CellTick.spigot_off() and A.event_fault(off, 4, 4, 9) == "" and A.event_words(off) == PackedInt32Array([0, 0, 0, 0, 0, 0, 0])
		and named.is_empty() and scanned.size() > 20)
	var msg := "expected the event's keys to be the twin's %s, an event that lacks one or holds a word past int32 to be refused by name, the %d events to be taken or refused as written, the words [1, 100000, 163840, 0, 65536, %d, 524288] and [0, -5, 262144, 0, 65536, 0, -1], the event that is off to be the cell tick's %s, with no fault and seven words of 0, and no line of code of the solver's scripts (more than 20) to name CellTick; got keys %s, wrong %s, words %s and %s, the event that is off %s with the fault `%s` and the words %s, naming lines %s in %d scripts" % [
		str(LiquidTwinSolver.EVENT_KEYS), rows.size(), water, str(CellTick.spigot_off()), str(keys), str(wrong), str(words), str(off_words),
		str(off), A.event_fault(off, 4, 4, 9), str(A.event_words(off)), str(named), scanned.size()]
	return H.result("apply_event_fault_per_word", ok, msg)


static func _test_covers() -> Dictionary:
	## The live count through an apply is the device's to know (ruling R120
	## (2); design 5): the compaction lowers it by the dead slots it finds,
	## the spawns raise it by the entries the pool takes and the splits by
	## at most SPLIT_BELOW - 1 = 3 a cell. The CPU sizes every dispatch by a
	## cover, a count that is never below the device's, and each stage
	## ranges itself by the device's own count. covers(base, entries, cells,
	## capacity) gives the three, each held to the capacity:
	##   - the count before the apply, `base`: the opening check, the first
	##     cell lists, the edits and the first compaction;
	##   - base + entries: the cell lists after the spawns;
	##   - base + entries + 3 * cells: the last compaction, and what the
	##     solver holds after the apply. It is the reserve the bridge keeps
	##     (LiquidBridge.pool_room: capacity - live - entries - 3 * cells),
	##     so the tick's cut of the spigot and the whole-call refusal of
	##     run_substeps agree: a tick's spawns added to the cover never
	##     pass the capacity.
	## By hand on a 4x4 grid (16 cells, 256 slots): 100 particles and 10
	## entries give [100, 110, 158]; 200 and 10 give [200, 210, 256] (258
	## held to the pool); 250 and 10 give [250, 256, 256]; none of either
	## gives [0, 0, 48]. And the room is the bridge's own answer, not a
	## formula written again here (the tests review's Minor 7): a
	## LiquidBridge over a 4x4 world, given a readback that counted 100
	## particles and ten spawn requests of 7, an entry each, answers
	## pool_room() = 256 - 100 - 10 - 48 = 98, and the last cover of (100,
	## 10) with it is the capacity. Break: leave the splits' reserve out
	## of the cover or of the room (a split appends past what the last
	## compaction covers, or the two no longer make the capacity), or hold
	## the cover to the base (the spawned particles are in no dispatch).
	var got: Array = [A.covers(100, 10, 16, 256), A.covers(200, 10, 16, 256), A.covers(250, 10, 16, 256), A.covers(0, 0, 16, 256)]
	var expected: Array = [PackedInt32Array([100, 110, 158]), PackedInt32Array([200, 210, 256]), PackedInt32Array([250, 256, 256]),
		PackedInt32Array([0, 0, 48])]
	var world := CellWorld.new(4, 4)
	var bridge := LiquidBridge.new(world, L.props())
	bridge.readback = BridgeReadback.new()
	bridge.readback.live = 100
	for _n in range(10):
		world.spawn_requests.append(_request(5, H.WATER, LIQUID, 7, 2))
	var room := bridge.pool_room()
	var ok := got == expected and room == 98 and A.covers(100, 10, 16, 256)[2] + room == 256
	var msg := "expected the covers %s of (100, 10), (200, 10), (250, 10) and (0, 0) on 16 cells and 256 slots, and the last cover of the first with the room the bridge answers for 100 particles and ten entries, 98, to be the capacity; got %s, room %d" % [
		str(expected), str(got), room]
	return H.result("apply_covers", ok, msg)


static func _test_wakes_terms() -> Dictionary:
	## The wake as the CPU knows it (design 6.4; ruling R29): the twin's
	## apply wakes on a spigot that is on, on a spawn it was handed, taken
	## or not, on a REMOVE among the edits, and on a merge or a split,
	## which is the device's to say (its stage sets the wake word). wakes
	## is the first three: an off event with no edit and no request does
	## not wake; on alone does; one request alone does; a remove alone
	## does, a remove of nothing too (the twin asks the kind, not the
	## amount); an energy edit, a scale_solute and an add_solute together
	## do not. Break: drop a term, or wake on any edit (a heated pool at
	## rest never sleeps).
	var none: Array[Dictionary] = []
	var one: Array[Dictionary] = [_request(5, H.WATER, LIQUID, 7, 2)]
	var off := _event(false, 0, 0, H.WATER, 0)
	var on := _event(true, 100_000, 100_000, H.WATER, 524_288)
	var remove := LiquidEdits.new()
	remove.add_remove(5, H.WATER, LIQUID, 0, 10)
	var quiet := LiquidEdits.new()
	quiet.add_set_energy(5, 700)
	quiet.add_scale_solute(5, 4, 1, 3)
	quiet.add_add_solute(5, H.WATER, 4, 50)
	var got: Array[bool] = [A.wakes(LiquidEdits.new(), none, off), A.wakes(LiquidEdits.new(), none, on), A.wakes(LiquidEdits.new(), one, off),
		A.wakes(remove, none, off), A.wakes(quiet, none, off)]
	var ok := got == [false, true, true, true, false]
	var msg := "expected the wake of nothing handed, the spigot on, one request, a remove of nothing and three edits that are no remove = [false, true, true, true, false]; got %s" % str(got)
	return H.result("apply_wakes_terms", ok, msg)
