class_name LiquidReadbackLayout
extends RefCounted
## The layout of the GPU solver's readback buffer and its unpacking
## (liquids design 2026-11-02, sections 3 step 1, 7.2 and 10.3; rulings
## R88 and R108; plan Task 21a). At the tick boundary the device packs
## everything the readback needs into one buffer, `readback`, and the
## solver reads it with one call after one wait (R88: a read call costs
## about 0.15 ms whatever its size, so one read of every field is cheaper
## than a read per field). This class is the one place the buffer's shape
## is written for the CPU: the header's words, where each region begins,
## how many words are read, and the BridgeReadback a read unpacks to. The
## stages form the same places from the same constants
## (liquid_readback.glslinc: every constant there is one of this class's
## under the same name, held equal by the unit suite) and the windowed
## parity holds what they write to the twin's merge, field for field.
## Static and without a device.
##
## The buffer, in int32 words. `cells` is width * height and `slots` is
## cells * MERGE_SLOTS.
##   the header, RB_HEADER_WORDS words:
##     RB_LIVE             the device's live count;
##     RB_CHANGED          changed[1 - flag], the verdict of the last
##                         substep run (LiqMerge.run's `changed`);
##     RB_SPIGOT_SUBSTANCE the spigot's substance;
##     RB_SPIGOT_AMOUNT, RB_SPIGOT_ENERGY
##                         the spigot sums of the tick's substeps;
##     RB_SPAWNS_TAKEN     how many spawn entries the last apply took
##                         (ruling R108). No stage of the readback writes
##                         it: the apply's spawn stage stores it there
##                         (plan Task 21b) and it stands until the next
##                         apply, as the twin's count does. Every apply
##                         that is dispatched first writes RB_NOT_TAKEN
##                         there, whether or not it hands an entry (ruling
##                         R154 (6)), a word no count is: it stands when a
##                         fault halted that apply before its spawn stage,
##                         and is then read as no entry taken
##                         (spawns_taken; ruling R140: the count the apply
##                         before left belongs to another list);
##     RB_OVERFLOW_COUNT   the overflow entries the merge logged, counted
##                         by atomic adds; more than the list's room when
##                         the list did not hold them all;
##     RB_ESCAPED_COUNT    the entries of the escaped list;
##     RB_WHOLE            1 when the buffer holds the whole readback: both
##                         lists fit their room and the dispatches covered
##                         every particle slot the device holds. Only then
##                         is the escaped list written and were the
##                         escaped and the spigot sums cleared;
##     RB_NONCE            the word chosen for the build (the seal of
##                         LiquidGpuFrame's header; ruling R140): the
##                         stage that writes the header stores there the
##                         word its push block carries, and the frame
##                         believes a read of the buffer only when it
##                         brings the word chosen for it. It is the
##                         frame's alone: unpack does not read it and no
##                         BridgeReadback holds it;
##     RB_DRIVER           the eight words of the substep driver's buffer
##                         (LiquidSubstepDriver) from here on;
##   the slots, RB_SLOT_REGIONS regions of `slots` words, a column of
##   BridgeReadback each, slot k of cell c at c * MERGE_SLOTS + k: the
##   substance, the kind and the count one word a slot; the amount, the
##   energy and the four solute columns two words a slot, the low word
##   first, the pattern of a 64-bit value (PackedByteArray.to_int64_array
##   reads a region as the column); an unused slot is zero in every word;
##   the velocity field, vel_x then vel_y, a word a cell;
##   the escaped list, RB_ESCAPED_REGIONS regions of list_room entries:
##   the cell and the substance a word an entry, the amount and the energy
##   two; the first RB_ESCAPED_COUNT entries are the list, cell ascending
##   then substance ascending, as the twin's;
##   the overflow list, list_room entries of RB_OVERFLOW_WORDS words: the
##   key the entries are ordered by (RB_O_KEY), the cell, the substance,
##   the kind, the amount, the energy's two words and the four solute
##   words. The device writes the entries in whatever order its threads
##   reserve them, each with its key, and unpack puts them in the twin's
##   order by it: a particle logged for a third solute id has its index
##   as its key, a fifth key the capacity plus its place in the merge
##   scratch, so the particles come first in index order and the fifth
##   keys after them in cell order, then id order, then kind order
##   (LiqMerge's header);
##   read_words ends here: what follows is the stages' scratch, never
##   read: the count of escaped entries of each row of the grid, a word a
##   row, from which a row finds where its entries begin.
## A list holds as many entries as the grid has cells (list_room). A
## readback whose lists hold more is not whole: the solver then reads the
## state back and runs the twin's merge over it, the slow road, exact by
## construction. The buffer is 79 words a cell and 32 (read_words): 2.2
## MB for the sandbox's 96 by 72 cells.

## The header.
const RB_HEADER_WORDS := 32
const RB_LIVE := 0
const RB_CHANGED := 1
const RB_SPIGOT_SUBSTANCE := 2
const RB_SPIGOT_AMOUNT := 3
const RB_SPIGOT_ENERGY := 4
const RB_SPAWNS_TAKEN := 5
const RB_OVERFLOW_COUNT := 6
const RB_ESCAPED_COUNT := 7
const RB_WHOLE := 8
const RB_NONCE := 9
const RB_DRIVER := 16
## The word an apply that hands spawn entries writes to RB_SPAWNS_TAKEN
## before its dispatches: no count of entries taken, which is 0 or more.
const RB_NOT_TAKEN := -1
## The slot columns, each the region it begins at, in regions of `slots`
## words; a 64-bit column takes two.
const RB_SLOT_SUBSTANCE := 0
const RB_SLOT_KIND := 1
const RB_SLOT_COUNT := 2
const RB_SLOT_AMOUNT := 3
const RB_SLOT_ENERGY := 5
const RB_SLOT_SOLUTE_A := 7
const RB_SLOT_SOLUTE_AMT_A := 9
const RB_SLOT_SOLUTE_B := 11
const RB_SLOT_SOLUTE_AMT_B := 13
const RB_SLOT_REGIONS := 15
## The escaped list's columns, in regions of list_room entries.
const RB_ESCAPED_CELL := 0
const RB_ESCAPED_SUBSTANCE := 1
const RB_ESCAPED_AMOUNT := 2
const RB_ESCAPED_ENERGY := 4
const RB_ESCAPED_REGIONS := 6
## An overflow entry's words.
const RB_OVERFLOW_WORDS := 11
const RB_O_KEY := 0
const RB_O_CELL := 1
const RB_O_SUBSTANCE := 2
const RB_O_KIND := 3
const RB_O_AMOUNT := 4
const RB_O_ENERGY_LO := 5
const RB_O_ENERGY_HI := 6
const RB_O_SOLUTE_A := 7
const RB_O_SOLUTE_AMT_A := 8
const RB_O_SOLUTE_B := 9
const RB_O_SOLUTE_AMT_B := 10
## The word a solute claim holds while no particle has made it (the
## largest signed word: every particle index is under it).
const RB_NONE := 2147483647
const WORD_BYTES := 4


static func slots_of(cells: int) -> int:
	## The merge slots of a grid of `cells` cells.
	return cells * LiquidConstants.MERGE_SLOTS


static func list_room(cells: int) -> int:
	## The entries each of the two lists holds: one a cell.
	return cells


static func slot_base(cells: int, region: int) -> int:
	## The first word of the slot column that begins at `region`.
	return RB_HEADER_WORDS + region * slots_of(cells)


static func vel_base(cells: int) -> int:
	## The first word of vel_x; vel_y begins `cells` words on.
	return slot_base(cells, RB_SLOT_REGIONS)


static func escaped_base(cells: int, region: int) -> int:
	## The first word of the escaped list's column that begins at
	## `region`.
	return vel_base(cells) + 2 * cells + region * list_room(cells)


static func overflow_base(cells: int) -> int:
	## The first word of the overflow list.
	return escaped_base(cells, RB_ESCAPED_REGIONS)


static func read_words(cells: int) -> int:
	## The words the solver reads: everything up to the stages' scratch.
	return overflow_base(cells) + RB_OVERFLOW_WORDS * list_room(cells)


static func row_base(cells: int) -> int:
	## The first word of the stages' scratch, a word a row of the grid.
	return read_words(cells)


static func buffer_words(width: int, height: int) -> int:
	## The words of the buffer for a width by height grid.
	return read_words(width * height) + height


static func word(bytes: PackedByteArray, at: int) -> int:
	## The signed word at word `at` of the bytes read.
	return bytes.decode_s32(at * WORD_BYTES)


static func is_whole(bytes: PackedByteArray) -> bool:
	## Whether the bytes read hold the whole readback (RB_WHOLE).
	return word(bytes, RB_WHOLE) != 0


static func spawns_taken(bytes: PackedByteArray) -> int:
	## How many spawn entries the last apply took, as the bytes read hold
	## it (RB_SPAWNS_TAKEN): the count its spawn stage stored, and 0 for
	## RB_NOT_TAKEN, the word an apply that handed entries wrote before a
	## fault halted it: that apply ran not at all and took none.
	return taken_of(word(bytes, RB_SPAWNS_TAKEN))


static func taken_of(held: int) -> int:
	## The count of spawn entries taken that the word of RB_SPAWNS_TAKEN
	## stands for: the word itself, and 0 for RB_NOT_TAKEN (spawns_taken).
	return 0 if held == RB_NOT_TAKEN else held


static func driver_words(bytes: PackedByteArray) -> PackedInt32Array:
	## The eight words of the substep driver as the readback read them.
	return _words(bytes, RB_DRIVER, LiquidSubstepDriver.WORDS)


static func unpack(bytes: PackedByteArray, width: int, height: int, capacity: int) -> BridgeReadback:
	## The BridgeReadback of the bytes of a whole readback (is_whole) of a
	## width by height grid whose particle pool holds `capacity` slots:
	## the header's fields, each column a slice of the bytes, the escaped
	## list its first RB_ESCAPED_COUNT entries and the overflow list its
	## entries in the twin's order (the header).
	var cells := width * height
	var slots := slots_of(cells)
	var r := BridgeReadback.new()
	r.width = width
	r.height = height
	r.live = word(bytes, RB_LIVE)
	r.changed = word(bytes, RB_CHANGED) != 0
	r.spigot_substance = word(bytes, RB_SPIGOT_SUBSTANCE)
	r.spigot_amount = word(bytes, RB_SPIGOT_AMOUNT)
	r.spigot_energy = word(bytes, RB_SPIGOT_ENERGY)
	r.spawns_taken = spawns_taken(bytes)
	r.slot_substance = _words(bytes, slot_base(cells, RB_SLOT_SUBSTANCE), slots)
	r.slot_kind = _words(bytes, slot_base(cells, RB_SLOT_KIND), slots)
	r.slot_count = _words(bytes, slot_base(cells, RB_SLOT_COUNT), slots)
	r.slot_amount = _pairs(bytes, slot_base(cells, RB_SLOT_AMOUNT), slots)
	r.slot_energy = _pairs(bytes, slot_base(cells, RB_SLOT_ENERGY), slots)
	r.slot_solute_a = _pairs(bytes, slot_base(cells, RB_SLOT_SOLUTE_A), slots)
	r.slot_solute_amt_a = _pairs(bytes, slot_base(cells, RB_SLOT_SOLUTE_AMT_A), slots)
	r.slot_solute_b = _pairs(bytes, slot_base(cells, RB_SLOT_SOLUTE_B), slots)
	r.slot_solute_amt_b = _pairs(bytes, slot_base(cells, RB_SLOT_SOLUTE_AMT_B), slots)
	r.vel_x = _words(bytes, vel_base(cells), cells)
	r.vel_y = _words(bytes, vel_base(cells) + cells, cells)
	var escaped := word(bytes, RB_ESCAPED_COUNT)
	r.escaped_cell = _words(bytes, escaped_base(cells, RB_ESCAPED_CELL), escaped)
	r.escaped_substance = _words(bytes, escaped_base(cells, RB_ESCAPED_SUBSTANCE), escaped)
	r.escaped_amount = _pairs(bytes, escaped_base(cells, RB_ESCAPED_AMOUNT), escaped)
	r.escaped_energy = _pairs(bytes, escaped_base(cells, RB_ESCAPED_ENERGY), escaped)
	r.overflow = _overflow(bytes, cells, capacity)
	return r


static func _overflow(bytes: PackedByteArray, cells: int, capacity: int) -> Array[Dictionary]:
	## The overflow list of the bytes read, in the twin's order: the
	## entries ordered by their keys, a key under `capacity` a particle
	## logged with its four solute words, any other a fifth key.
	var count := word(bytes, RB_OVERFLOW_COUNT)
	var base := overflow_base(cells)
	var order: Array[int] = []
	for n in range(count):
		order.append(n)
	order.sort_custom(func(a: int, b: int) -> bool:
		return word(bytes, base + a * RB_OVERFLOW_WORDS + RB_O_KEY) < word(bytes, base + b * RB_OVERFLOW_WORDS + RB_O_KEY))
	var entries: Array[Dictionary] = []
	for n in order:
		var at := base + n * RB_OVERFLOW_WORDS
		var entry := {"cell": word(bytes, at + RB_O_CELL), "substance": word(bytes, at + RB_O_SUBSTANCE), "kind": word(bytes, at + RB_O_KIND),
			"amount": word(bytes, at + RB_O_AMOUNT),
			"energy": LiquidMath.to_i64(word(bytes, at + RB_O_ENERGY_HI), word(bytes, at + RB_O_ENERGY_LO))}
		if word(bytes, at + RB_O_KEY) < capacity:
			entry["solute_a"] = word(bytes, at + RB_O_SOLUTE_A)
			entry["solute_amt_a"] = word(bytes, at + RB_O_SOLUTE_AMT_A)
			entry["solute_b"] = word(bytes, at + RB_O_SOLUTE_B)
			entry["solute_amt_b"] = word(bytes, at + RB_O_SOLUTE_AMT_B)
		entries.append(entry)
	return entries


static func _words(bytes: PackedByteArray, at: int, count: int) -> PackedInt32Array:
	## `count` words of the bytes from word `at` on, as a column of words.
	return bytes.slice(at * WORD_BYTES, (at + count) * WORD_BYTES).to_int32_array()


static func _pairs(bytes: PackedByteArray, at: int, count: int) -> PackedInt64Array:
	## `count` two-word values of the bytes from word `at` on, the low
	## word first, as a column of 64-bit values.
	return bytes.slice(at * WORD_BYTES, (at + 2 * count) * WORD_BYTES).to_int64_array()
