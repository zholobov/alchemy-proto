class_name LiquidApplyLayout
extends RefCounted
## What the GPU solver's apply brings from the CPU, and the buffers it
## brings it in (liquids design 2026-11-02, sections 3 step 4, 5 and 7.3;
## exact P3, S1, S5; rulings R29, R79, R108 and R120; plan Task 21b): the
## places of the apply's five buffers, the edits packed in the order the
## twin's walk runs them, the spawn entries, the spigot event's words and
## the event that is off, the range check of every word of the three, the
## covers of the live count and the wake as the CPU knows it. Static and
## without a device: LiquidGpuApply writes and records what this class
## forms, the frame sizes the buffers by it, the stages read the places
## through liquid_apply.glslinc, whose constants are this class's by name
## and value (the unit suite holds each), and
## tests/unit/test_liquid_apply_layout.gd reads it headless.
##
## The buffers, none of them state (exact S5: sized once, at setup). The
## push block is full, so a stage's own figures ride as header words of
## the buffer they describe (ruling R120).
##   edits       the edits of one batch. A header of ED_HEADER_WORDS
##               words, ED_ITEMS the batch's items and ED_ROWS its rows;
##               then an item a cell, ED_ITEM_WORDS words, [cell, first
##               row, rows]: the rows of one edited cell, which one
##               invocation walks; then, from edit_rows_base on, the rows,
##               EDIT_ROW_WORDS words each, the kind first:
##                 REMOVE        [0, substance, kind, amount, total]
##                 SET_ENERGY    [1, the energy's low word, high word, 0, 0]
##                 SCALE_SOLUTE  [2, substance, numerator, denominator, 0]
##                 ADD_SOLUTE    [3, solvent, substance, amount, 0]
##               The room is EDIT_ROWS_PER_CELL rows a cell on the average
##               (edit_rows_room) and an item a cell.
##   spawns      the spawn entries. A header of SP_HEADER_WORDS words,
##               SP_COUNT the entries handed (the CPU's), SP_FIRST the
##               slot the first one taken lands in and SP_TAKEN how many
##               the pool took (the device's: the serial part of the spawn
##               stage stores them for its parallel part); then
##               SP_ENTRY_WORDS words an entry, [cell, substance, kind,
##               amount, energy, rank], with room for an entry a slot of
##               the pool: no more can ever be taken.
##   compaction  the compaction's counts. A header of CO_HEADER_WORDS
##               words, CO_OLD the live count the compaction found and
##               CO_NEW the count of the survivors; then a word a block of
##               COMPACT_BLOCK slots: the block's count of survivors, then
##               the count of the survivors before the block.
##   moved       a particle a slot of the pool: the survivors gathered,
##               each at its new index, before they are copied back.
##   splits      the splits' counts. A header of SL_HEADER_WORDS words,
##               SL_FIRST the slot the first half is appended at and
##               SL_FREE the slots the pool has free for them; then a word
##               a cell: the splits the cell is due, then the splits due
##               before it.
##
## The edits (pack_edits; design 7.3; LiqApply). The twin runs a cell's
## edits in the sorted order (LiquidEdits.sort: by cell, kind, a, b) with
## every SET_ENERGY put off to the end of the cell's walk. The rows are
## packed in the order they run, a cell's edits that are no SET_ENERGY in
## the sorted order and then its SET_ENERGY edits, so the stage runs a
## cell's rows as they come. No edit is dropped or cut short: a list past
## the rows' room goes up in more than one batch, the batches applied in
## order, and a batch is cut wherever the room ends, between two rows of
## one cell too, which the order of the rows makes the same walk (a row
## reads the particles as the rows before it left them, and the cell's
## list, which no edit changes). The room is derived from what the bridge
## queues in a tick: at most one SET_ENERGY a cell, the handoff pass's
## removes and the build's removes for a sky cell's merge portions, which
## are a few a cell in the cells they touch and none in most; four a cell
## on the average is past any tick the bridge forms, and a tick past it
## costs a second batch, never an edit. A remove of nothing and an
## add_solute of nothing are rows of zeros behind the kind: the twin
## returns before it reads an operand of either.
##
## The range check (edit_fault, spawn_fault, event_fault; ruling R120).
## The twin stops on an edit, a request or an event it cannot run (the
## asserts of LiqApply, LiqSpawn and LiquidTwinSolver.apply); a stage
## cannot stop, so the solver refuses the whole apply, loudly, before
## anything goes up. Each check reads its list as the twin would and names
## the first fault. What is checked is what the twin asserts on the
## arguments alone and what a word of the buffers must hold (int32); what
## the twin asserts on the state (a remove that finds less than it takes,
## an add_solute with no solvent particle or no free slot, a set_energy on
## an empty cell) cannot be known here: the stages are bounded and stay
## inside their buffers on any state, and store what the twin stores
## wherever the twin does not stop.
##
## The covers (covers; ruling R120 (2); design 5). The live count moves
## four times within an apply and the device alone knows it: the first
## compaction lowers it, the spawns raise it by the entries the pool
## takes, the splits by at most SPLITS_PER_CELL a cell, the last
## compaction lowers it. The CPU sizes each dispatch over the particles by
## a cover, a count never below the device's, and each stage ranges itself
## by the device's own count. Three covers, each held to the capacity: the
## count before the apply (the opening check, the first cell lists, the
## first compaction); that count and the entries handed (the cell lists
## after the spawns); and that with SPLITS_PER_CELL a cell more (the last
## compaction), which is what the solver holds after the apply, the
## reserve LiquidBridge.pool_room() keeps.

## The buffers, under the names the stages declare them by.
const EDITS := "edits"
const SPAWNS := "spawns"
const COMPACTION := "compaction"
const MOVED := "moved"
const SPLITS := "splits"
## The edits' buffer: the header's words, an item's and a row's, and the
## rows a cell has room for on the average.
const ED_HEADER_WORDS := 4
const ED_ITEMS := 0
const ED_ROWS := 1
const ED_ITEM_WORDS := 3
const EDIT_ROW_WORDS := 5
const EDIT_ROWS_PER_CELL := 4
## The kind of a row, LiquidEdits' own values.
const EDIT_REMOVE := LiquidEdits.REMOVE
const EDIT_SET_ENERGY := LiquidEdits.SET_ENERGY
const EDIT_SCALE_SOLUTE := LiquidEdits.SCALE_SOLUTE
const EDIT_ADD_SOLUTE := LiquidEdits.ADD_SOLUTE
## The spawns' buffer: the header's words and an entry's.
const SP_HEADER_WORDS := 4
const SP_COUNT := 0
const SP_FIRST := 1
const SP_TAKEN := 2
const SP_ENTRY_WORDS := 6
const SP_E_CELL := 0
const SP_E_SUBSTANCE := 1
const SP_E_KIND := 2
const SP_E_AMOUNT := 3
const SP_E_ENERGY := 4
const SP_E_RANK := 5
## The compaction's buffer: the header's words and the slots of a block,
## COMPACT_BLOCK = 2^COMPACT_SHIFT, a workgroup of a dispatch over the
## particles.
const CO_HEADER_WORDS := 4
const CO_OLD := 0
const CO_NEW := 1
const COMPACT_BLOCK := 64
const COMPACT_SHIFT := 6
## The splits' buffer: the header's words.
const SL_HEADER_WORDS := 4
const SL_FIRST := 0
const SL_FREE := 1
## The salt of the split's axis draw (LiqMergeSplit's) and the most splits
## one boundary appends in a cell, the reserve of the last cover (ruling
## R123: a bound, which a cell of three or more above SIZE_MAX_Q meets
## under the size rule).
const SPLIT_AXIS_SALT := LiqMergeSplit.SPLIT_AXIS_SALT
const SPLITS_PER_CELL := LiquidConstants.SPLIT_BELOW - 1
## The keys of a spawn request, in the order an entry's first five words
## hold them.
const REQUEST_KEYS: PackedStringArray = ["cell", "substance", "kind", "amount", "energy"]
## How many of the solver's spigot keys an event holds: all but the last,
## the carry, which is the solver's own.
const EVENT_KEY_COUNT := 7


static func edit_rows_room(cells: int) -> int:
	## The rows one batch of edits holds: EDIT_ROWS_PER_CELL a cell.
	return EDIT_ROWS_PER_CELL * cells


static func edit_rows_base(cells: int) -> int:
	## The word of the edits' buffer at which the rows begin, behind the
	## header and an item a cell.
	return ED_HEADER_WORDS + ED_ITEM_WORDS * cells


static func edits_words(cells: int) -> int:
	## The words of the edits' buffer.
	return edit_rows_base(cells) + EDIT_ROW_WORDS * edit_rows_room(cells)


static func spawns_words(capacity: int) -> int:
	## The words of the spawns' buffer: the header and an entry a slot.
	return SP_HEADER_WORDS + SP_ENTRY_WORDS * capacity


static func block_count(capacity: int) -> int:
	## The blocks of COMPACT_BLOCK slots that cover the pool, the last one
	## whole or not.
	return (capacity + COMPACT_BLOCK - 1) / COMPACT_BLOCK


static func compaction_words(capacity: int) -> int:
	## The words of the compaction's buffer: the header and a word a block.
	return CO_HEADER_WORDS + block_count(capacity)


static func moved_words(capacity: int) -> int:
	## The words of the buffer the survivors are gathered in: a particle a
	## slot.
	return capacity * LiquidConstants.PARTICLE_WORDS


static func splits_words(cells: int) -> int:
	## The words of the splits' buffer: the header and a word a cell.
	return SL_HEADER_WORDS + cells


static func rows(width: int, height: int) -> Array[Array]:
	## The apply's five buffers, a row [name, words] each, for the frame's
	## list of the buffers that are no state (LiquidGpuFrame.non_state_rows).
	var cells := width * height
	var capacity := LiquidState.capacity_of(width, height)
	return [
		[EDITS, edits_words(cells)],
		[SPAWNS, spawns_words(capacity)],
		[COMPACTION, compaction_words(capacity)],
		[MOVED, moved_words(capacity)],
		[SPLITS, splits_words(cells)],
	]


static func pack_edits(edits: LiquidEdits, cells: int) -> Array[Array]:
	## The edits as batches for the edits' buffer, [head, rows] each: the
	## head is the header and the items, written from the buffer's first
	## word, and the rows go to edit_rows_base. The caller's edits are
	## sorted in place first, as the twin's apply sorts them. A cell's rows
	## stand in the order they run (the header's paragraph) and a batch is
	## cut where the rows' room ends: the cell's rows that did not fit open
	## the next batch as an item of their own. No edit gives no batch.
	edits.sort()
	var room := edit_rows_room(cells)
	var batches: Array[Array] = []
	var items := PackedInt32Array()
	var packed := PackedInt32Array()
	var n := edits.size()
	var first := 0
	while first < n:
		var cell := edits.cell[first]
		var last := first
		while last < n and edits.cell[last] == cell:
			last += 1
		var order := PackedInt32Array()
		for e in range(first, last):
			if edits.kind[e] != LiquidEdits.SET_ENERGY:
				order.append(e)
		for e in range(first, last):
			if edits.kind[e] == LiquidEdits.SET_ENERGY:
				order.append(e)
		var at := 0
		while at < order.size():
			var held := packed.size() / EDIT_ROW_WORDS
			if held == room:
				batches.append(_batch(items, packed))
				items = PackedInt32Array()
				packed = PackedInt32Array()
				held = 0
			var take := mini(order.size() - at, room - held)
			items.append_array(PackedInt32Array([cell, held, take]))
			for k in range(at, at + take):
				packed.append_array(row_of(edits, order[k]))
			at += take
		first = last
	if not items.is_empty():
		batches.append(_batch(items, packed))
	return batches


static func _batch(items: PackedInt32Array, packed: PackedInt32Array) -> Array:
	## One batch: the header with the counts of the items and the rows,
	## then the items; and the rows.
	var head := PackedInt32Array([items.size() / ED_ITEM_WORDS, packed.size() / EDIT_ROW_WORDS, 0, 0])
	head.append_array(items)
	return [head, packed]


static func row_of(edits: LiquidEdits, e: int) -> PackedInt32Array:
	## The row of edit e: its kind, then its operands as the stage reads
	## them (the header's table). The energy of a SET_ENERGY goes up as its
	## low word, as a 32-bit pattern, and its high word; a REMOVE or an
	## ADD_SOLUTE of nothing as zeros, the twin reading no operand of it.
	var kind := edits.kind[e]
	var a := edits.a[e]
	var b := edits.b[e]
	var c := edits.c[e]
	var row := PackedInt32Array([kind, 0, 0, 0, 0])
	if kind == LiquidEdits.REMOVE and c != 0:
		row = PackedInt32Array([kind, a, b, c, edits.d[e]])
	elif kind == LiquidEdits.SET_ENERGY:
		row = PackedInt32Array([kind, a & LiquidMath.MASK32, (a >> 32) & LiquidMath.MASK32, 0, 0])
	elif kind == LiquidEdits.SCALE_SOLUTE:
		row = PackedInt32Array([kind, a, b, c, 0])
	elif kind == LiquidEdits.ADD_SOLUTE and c != 0:
		row = PackedInt32Array([kind, a, b, c, 0])
	return row


static func edit_fault(edits: LiquidEdits, cells: int) -> String:
	## "" when LiqApply would run every edit of the list on a grid of
	## `cells` cells as far as its arguments say, and each word of it fits
	## the row it goes up in; else the first fault, in the list's order,
	## named by the edit's place in the list as it stands. The checks are
	## the twin's asserts on an edit's arguments (LiqApply.run, _remove,
	## _scale_solute, _add_solute, _set_energy) and the list's own
	## (LiquidEdits' adders: no amount and no energy is negative): the
	## cell on the grid, the kind one of the four; a remove of an amount
	## above 0 with a total at least the amount (so above 0 too), each a
	## word; an energy that is not negative; a rational that is not
	## negative over a positive denominator, each a word; an add of an
	## amount above 0 with a substance above 0, each a word. A remove and
	## an add of nothing are taken whatever their other operands hold: the
	## twin returns before it reads one.
	for e in range(edits.size()):
		var cell := edits.cell[e]
		var kind := edits.kind[e]
		var a := edits.a[e]
		var b := edits.b[e]
		var c := edits.c[e]
		var d := edits.d[e]
		if cell < 0 or cell >= cells:
			return "edit %d: its cell %d is off the grid's %d cells" % [e, cell, cells]
		if kind == LiquidEdits.REMOVE:
			if c == 0:
				continue
			if c < 0:
				return "edit %d: a remove's amount %d is negative" % [e, c]
			if c > d:
				return "edit %d: a remove's amount %d is above its total %d" % [e, c, d]
			if not LiquidMath.fits_i32(d):
				return "edit %d: a remove's total %d does not fit int32" % [e, d]
			if not LiquidMath.fits_i32(a) or not LiquidMath.fits_i32(b):
				return "edit %d: a remove's substance %d or kind %d does not fit int32" % [e, a, b]
		elif kind == LiquidEdits.SET_ENERGY:
			if a < 0:
				return "edit %d: a set_energy's energy %d is negative" % [e, a]
		elif kind == LiquidEdits.SCALE_SOLUTE:
			if b < 0 or c <= 0:
				return "edit %d: a scale_solute's rational %d / %d is not non-negative over positive" % [e, b, c]
			if not LiquidMath.fits_i32(a) or not LiquidMath.fits_i32(b) or not LiquidMath.fits_i32(c):
				return "edit %d: a scale_solute's substance %d, numerator %d or denominator %d does not fit int32" % [e, a, b, c]
		elif kind == LiquidEdits.ADD_SOLUTE:
			if c == 0:
				continue
			if c < 0:
				return "edit %d: an add_solute's amount %d is negative" % [e, c]
			if not LiquidMath.fits_i32(a) or not LiquidMath.fits_i32(b) or not LiquidMath.fits_i32(c):
				return "edit %d: an add_solute's solvent %d, substance %d or amount %d does not fit int32" % [e, a, b, c]
			if b <= 0:
				return "edit %d: an add_solute's substance %d is not above 0" % [e, b]
		else:
			return "edit %d: its kind %d is no kind of edit" % [e, kind]
	return ""


static func spawn_fault(requests: Array[Dictionary], cells: int, sub_cap: int) -> String:
	## "" when LiqSpawn would expand and append every request of the list
	## on a grid of `cells` cells with a table of sub_cap ids, and every
	## word of every entry fits; else the first fault, in the list's order.
	## The checks are LiqSpawn.expand's and run's asserts: a request holds
	## its five keys; the list is sorted by cell (the ranks depend on it);
	## the cell lies on the grid; the substance is an id of the table above
	## 0; the kind is one of the merge's kinds; the amount is above 0 and
	## the energy at least 0; and the largest part of the energy, the first
	## (LiqSpawn.part_of), fits a word (a part of the amount is at most a
	## cell).
	var previous := -1
	for r in range(requests.size()):
		var request := requests[r]
		for key in REQUEST_KEYS:
			if not request.has(key):
				return "spawn request %d lacks %s" % [r, key]
		var cell: int = request["cell"]
		var substance: int = request["substance"]
		var kind: int = request["kind"]
		var amount: int = request["amount"]
		var energy: int = request["energy"]
		if cell < previous:
			return "the spawn requests are not sorted by cell: request %d is of cell %d after cell %d" % [r, cell, previous]
		previous = cell
		if cell < 0 or cell >= cells:
			return "spawn request %d: its cell %d is off the grid's %d cells" % [r, cell, cells]
		if substance <= 0 or substance >= sub_cap:
			return "spawn request %d: its substance %d is no substance of the table's %d" % [r, substance, sub_cap]
		if kind < 0 or kind >= LiquidState.MERGE_KINDS:
			return "spawn request %d: its kind %d is none of the %d kinds" % [r, kind, LiquidState.MERGE_KINDS]
		if amount <= 0 or energy < 0:
			return "spawn request %d: its amount %d is not above 0 or its energy %d is negative" % [r, amount, energy]
		if not LiquidMath.fits_i32(LiqSpawn.part_of(energy, LiqSpawn.parts_of(amount), 0)):
			return "spawn request %d: a part of its energy %d does not fit int32" % [r, energy]
	return ""


static func pack_spawns(entries: Array[Dictionary], capacity: int) -> PackedInt32Array:
	## The spawns' buffer's words for the entries of LiqSpawn.expand: the
	## header, [the entries that go up, 0, 0, 0], then each entry's six
	## words. At most `capacity` entries go up, the first ones: the pool
	## takes the entries in order while a slot is free, so an entry behind
	## as many as the pool has slots is refused whatever the pool holds.
	var count := mini(entries.size(), capacity)
	var words := PackedInt32Array([count, 0, 0, 0])
	for n in range(count):
		var entry := entries[n]
		for key in REQUEST_KEYS:
			var word: int = entry[key]
			words.append(word)
		var rank: int = entry["rank"]
		words.append(rank)
	return words


static func event_keys() -> PackedStringArray:
	## The keys of a spigot event: the solver's spigot keys without the
	## carry, in the order the scalars' buffer holds their words
	## (LiquidGpuFrame.SPIGOT_KEYS); the twin's EVENT_KEYS.
	return LiquidGpuFrame.SPIGOT_KEYS.slice(0, EVENT_KEY_COUNT)


static func event_off() -> Dictionary:
	## A spigot event that is off: every key of event_keys at 0, `on`
	## false. What a caller with no event of its own hands where one is
	## asked for (a stage of the apply run alone is range checked against
	## it: LiquidGpuSolver.run_boundary_stage). It is the cell tick's
	## CellTick.spigot_off() by value, and the unit suite holds the two
	## equal; the solver's side forms its own so that nothing of
	## src/liquids names the class that holds a solver (plan Task 21b's fix
	## round 1, the source review's M4).
	var event := {}
	for key in event_keys():
		event[key] = 0
	event[LiquidGpuFrame.SPIGOT_ON] = false
	return event


static func event_fault(event: Dictionary, width: int, height: int, sub_cap: int) -> String:
	## "" when the solver can take the spigot event on a width by height
	## grid with a table of sub_cap ids; else the first fault: a key the
	## event lacks, a word that fits no int32 (the device holds each as a
	## word, on or off), and, while the event is on, the ranges an uploaded
	## spigot is held to (LiquidStateRange.spigot_words_fault: the
	## substance, the nozzle, the rate).
	for key in event_keys():
		if not event.has(key):
			return "the spigot event lacks %s" % key
	for key in event_keys():
		if key == LiquidGpuFrame.SPIGOT_ON:
			continue
		var word: int = event[key]
		if not LiquidMath.fits_i32(word):
			return "the spigot event's %s %d does not fit int32" % [key, word]
	return LiquidStateRange.spigot_words_fault(event, width, height, sub_cap)


static func event_words(event: Dictionary) -> PackedInt32Array:
	## The event's seven words as the scalars' buffer holds them, in
	## event_keys' order, on as 1 or 0.
	var words := PackedInt32Array()
	for key in event_keys():
		var value: Variant = event[key]
		if value is bool:
			words.append(1 if value else 0)
		else:
			words.append(int(value))
	return words


static func covers(base: int, entries: int, cells: int, capacity: int) -> PackedInt32Array:
	## The three covers of the live count through an apply (the header's
	## paragraph), each held to the capacity: the count before it, `base`;
	## base and the spawn entries handed; and that with SPLITS_PER_CELL a
	## cell more.
	var spawned := mini(capacity, base + entries)
	return PackedInt32Array([mini(capacity, base), spawned, mini(capacity, spawned + SPLITS_PER_CELL * cells)])


static func wakes(edits: LiquidEdits, spawns: Array[Dictionary], spigot: Dictionary) -> bool:
	## Whether the apply wakes the solver as far as the CPU knows (design
	## 6.4; LiquidTwinSolver.apply): a spigot that is on, a spawn request
	## handed, taken or not, or a REMOVE among the edits. The twin's fourth
	## term, a merge or a split, is the device's to say.
	var on: bool = spigot[LiquidGpuFrame.SPIGOT_ON]
	return on or spawns.size() > 0 or edits.kind.has(LiquidEdits.REMOVE)
