class_name LiquidLayer
extends RefCounted
## The liquid layer for the renderer (liquids design 7.6; plan Task 23,
## cut by ruling R167: 23a draws it once a tick from what the CPU already
## holds, the bridge's readback; 23b makes it on the device a frame,
## liq_layer.glsl, the transcription of sums_of and encode, byte for byte
## these bytes). RGBA8 a cell, cell-major, written by encode:
##   R  the cell's dominant substance (the dominant array), 0 when the
##      cell's fill_all is under DRAW_FROM_Q, a sixteenth of a cell
##      (ruling R168). The dominant is taken over every slot, a gas
##      included (R168 (b)): a cell whose largest share is a bubble
##      draws in the gas's colour;
##   G  min(255, floor(fill_all * 255 / FRAC_ONE)): the compose shader
##      draws the partial tone under G / 255 = 0.75, PARTIAL_BELOW_Q; a
##      crowded cell (fill_all above FRAC_ONE) clamps to 255, since a
##      byte stored past 255 wraps;
##   B  the dominant gas or sediment of the readback's slots (any kind
##      other than KIND_LIQUID): the slot of the largest amount, the lower
##      id on a tie (the slots are in substance-id order, so the first of
##      equal amounts);
##   A  the sum of the cell's slots' particle counts, clamped to 255.
## Overflow entries (a fifth key of a cell) are in no channel. sums_of
## forms the two arrays encode takes from a readback alone: fill_all the
## sum of a cell's slots' amounts, every kind (a bubble takes room, as the
## solver's fill_all counts it), and dominant the substance of the
## largest amount summed over the cell's slots, the lower id on a tie, 0
## for an empty cell (the rule of the solver's stage 3, which the
## device's layer reads too). bytes_of is the two together, what the
## twin's prepare_layer fixes and the sandbox draws when it has no
## layer of the device's. Integers
## throughout; nothing here writes the readback.

const SLOTS := LiquidConstants.MERGE_SLOTS
## The fill (FRAC_ONE) from which a cell's liquid is drawn, a display
## constant (ruling R168): a sixteenth of a cell, 65_536. The spigot's
## particles are a twelfth of a cell each (a cell a tick over twelve
## substeps), so a stream of single particles shows. The quarter-cell
## figure, CellRenderer.RENDER_SOLID_Q, is the powder's and stays the
## powder's; the compose shader's darker tone under three quarters of a
## cell is unchanged, so a thin cell draws in the darker tone.
const DRAW_FROM_Q := FixedMath.FRAC_ONE / 16
## The largest value a PackedInt32Array entry holds: a cell's fill is
## stored clamped to it (four slots' sums can pass a word in principle;
## the bridge's build reports a portion past CellWorld.PORTION_MAX_Q long
## before that).
const WORD_MAX := 2_147_483_647


static func encode(rb: BridgeReadback, fill_all: PackedInt32Array, dominant: PackedInt32Array, out: PackedByteArray) -> void:
	## Writes the layer of the header's table into out, which holds
	## width * height * 4 bytes; fill_all and dominant hold one entry a
	## cell (sums_of forms them).
	var n := rb.width * rb.height
	assert(out.size() == n * 4 and fill_all.size() == n and dominant.size() == n,
		"LiquidLayer.encode: out, fill_all or dominant is not sized to the readback's grid")
	for cell in range(n):
		var count := 0
		var b := 0
		var b_amount := 0
		for k in range(SLOTS):
			var at := cell * SLOTS + k
			var sub := rb.slot_substance[at]
			if sub == 0:
				continue
			count += rb.slot_count[at]
			if rb.slot_kind[at] != LiquidConstants.KIND_LIQUID and rb.slot_amount[at] > b_amount:
				b_amount = rb.slot_amount[at]
				b = sub
		var fill := maxi(0, fill_all[cell])
		var o := cell * 4
		out[o] = dominant[cell] if fill >= DRAW_FROM_Q else 0
		out[o + 1] = mini(fill * 255 / FixedMath.FRAC_ONE, 255)
		out[o + 2] = b
		out[o + 3] = mini(count, 255)


static func sums_of(rb: BridgeReadback, fill_all: PackedInt32Array, dominant: PackedInt32Array) -> void:
	## Resizes fill_all and dominant to the readback's grid and forms them
	## as the header says.
	var n := rb.width * rb.height
	fill_all.resize(n)
	dominant.resize(n)
	for cell in range(n):
		var fill := 0
		var best := 0
		var best_amount := 0
		for k in range(SLOTS):
			var at := cell * SLOTS + k
			var sub := rb.slot_substance[at]
			if sub == 0:
				continue
			fill += rb.slot_amount[at]
			var total := 0
			for j in range(SLOTS):
				var other := cell * SLOTS + j
				if rb.slot_substance[other] == sub:
					total += rb.slot_amount[other]
			if total > best_amount or (total == best_amount and best != 0 and sub < best):
				best_amount = total
				best = sub
		fill_all[cell] = mini(fill, WORD_MAX)
		dominant[cell] = best


static func bytes_of(rb: BridgeReadback) -> PackedByteArray:
	## The layer of a readback: sums_of, then encode.
	var fill_all := PackedInt32Array()
	var dominant := PackedInt32Array()
	sums_of(rb, fill_all, dominant)
	var out := PackedByteArray()
	out.resize(rb.width * rb.height * 4)
	encode(rb, fill_all, dominant, out)
	return out
