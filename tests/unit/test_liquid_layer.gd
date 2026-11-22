class_name TestLiquidLayer
extends RefCounted
## Unit tests for the liquid layer (liquids design 7.6; plan Task 23, cut
## to 23a by ruling R167): LiquidLayer.encode's bytes, the two arrays it
## takes formed from a readback alone (sums_of), and the twin's
## layer_bytes() through encode. Readbacks are laid by hand; every byte
## is derived in the test's comment. Ids are the cell fixture's (AIR 1,
## SAND 2, ASH 3, WATER 4, STEAM 5, IRON 6, GRAVEL 7, MERCURY 8).

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")
const ONE := FixedMath.FRAC_ONE
const SLOTS := LiquidConstants.MERGE_SLOTS


static func run_tests() -> Array:
	return [
		_test_layer_encoding_bytes(),
		_test_layer_encoding_clamps(),
		_test_layer_arrays_from_readback(),
		_test_layer_twin_matches_encode(),
	]


static func _readback(w: int, h: int) -> BridgeReadback:
	## An empty readback of a w by h grid: every slot substance 0, every
	## velocity 0, live 0.
	var rb := BridgeReadback.new()
	rb.width = w
	rb.height = h
	var n := w * h * SLOTS
	rb.slot_substance.resize(n)
	rb.slot_kind.resize(n)
	rb.slot_count.resize(n)
	rb.slot_amount.resize(n)
	rb.slot_energy.resize(n)
	rb.slot_solute_a.resize(n)
	rb.slot_solute_amt_a.resize(n)
	rb.slot_solute_b.resize(n)
	rb.slot_solute_amt_b.resize(n)
	rb.vel_x.resize(w * h)
	rb.vel_y.resize(w * h)
	return rb


static func _slot(rb: BridgeReadback, cell: int, k: int, sub: int, kind: int, count: int, amount: int) -> void:
	## Lays slot k of a cell: its key, its particle count and its amount.
	var at := cell * SLOTS + k
	rb.slot_substance[at] = sub
	rb.slot_kind[at] = kind
	rb.slot_count[at] = count
	rb.slot_amount[at] = amount


static func _cell_bytes(out: PackedByteArray, cell: int) -> Array:
	var o := cell * 4
	return [out[o], out[o + 1], out[o + 2], out[o + 3]]


static func _test_layer_encoding_bytes() -> Dictionary:
	## The plan's three cases and a thin cell, a 4x1 readback, the arrays
	## given by hand; R's threshold is LiquidLayer.DRAW_FROM_Q = FRAC_ONE /
	## 16 = 65_536 (ruling R168). Cell 0: water of fill_all 786_432 in 6
	## particles: R the dominant 4, G floor(786_432 * 255 / 1_048_576) =
	## floor(191.25) = 191, B 0 (no gas, no sediment), A 6: [4, 191, 0, 6].
	## Cell 1: water 200_000 in 2 particles, between a sixteenth and a
	## quarter of a cell: R 4 (it drew 0 under the powder's quarter), G
	## floor(51_000_000 / 1_048_576) = floor(48.6) = 48, A 2: [4, 48, 0, 2].
	## Cell 2: the water of cell 0 and a steam bubble of 131_072 in 1
	## particle: fill_all 917_504, G floor(233_963_520 / 1_048_576) =
	## floor(223.125) = 223, R 4, B the bubble's 5, A 7: [4, 223, 5, 7].
	## Cell 3, the plan's case under the threshold: water 60_000 in 1
	## particle: R 0, G floor(15_300_000 / 1_048_576) = floor(14.59) = 14,
	## A 1: [0, 14, 0, 1]. Break: drop the threshold, or take it at the
	## powder's quarter, or read B from the liquid slots.
	var rb := _readback(4, 1)
	_slot(rb, 0, 0, H.WATER, LiquidConstants.KIND_LIQUID, 6, 786_432)
	_slot(rb, 1, 0, H.WATER, LiquidConstants.KIND_LIQUID, 2, 200_000)
	_slot(rb, 2, 0, H.WATER, LiquidConstants.KIND_LIQUID, 6, 786_432)
	_slot(rb, 2, 1, H.STEAM, LiquidConstants.KIND_GAS, 1, 131_072)
	_slot(rb, 3, 0, H.WATER, LiquidConstants.KIND_LIQUID, 1, 60_000)
	var fill := PackedInt32Array([786_432, 200_000, 917_504, 60_000])
	var dom := PackedInt32Array([H.WATER, H.WATER, H.WATER, H.WATER])
	var out := PackedByteArray()
	out.resize(16)
	LiquidLayer.encode(rb, fill, dom, out)
	var got := [_cell_bytes(out, 0), _cell_bytes(out, 1), _cell_bytes(out, 2), _cell_bytes(out, 3)]
	var want := [[4, 191, 0, 6], [4, 48, 0, 2], [4, 223, 5, 7], [0, 14, 0, 1]]
	return H.result("layer_encoding_bytes", got == want, "expected %s; got %s" % [str(want), str(got)])


static func _test_layer_encoding_clamps() -> Dictionary:
	## The bytes' bounds, R's threshold at its edge and the blue channel's
	## tie, a 5x1 readback. Cell 0: a crowded cell, water 3 * ONE =
	## 3_145_728 in 300 particles: G floor(3 * 255) = 765 clamped to 255, A
	## 300 clamped to 255, R 4: [4, 255, 0, 255] (a byte stored unclamped
	## would wrap to 253 and 44). Cell 1: no slot in use, fill 0, dominant
	## 0: [0, 0, 0, 0]. Cell 2: ash sediment 131_072 in 1 particle (slot 0,
	## id order), water 524_288 in 4 (slot 1), steam 131_072 in 1 (slot
	## 2): fill 786_432, G 191, R 4, B the tie of ash and steam at 131_072
	## to the lower id, 3, A 6: [4, 191, 3, 6]. Cell 3: water at the
	## threshold, DRAW_FROM_Q = 65_536 in 1 particle: R 4, G floor(16_711_680
	## / 1_048_576) = floor(15.94) = 15: [4, 15, 0, 1]. Cell 4: one quantum
	## under it, 65_535: R 0, G floor(16_711_425 / 1_048_576) = 15: [0, 15,
	## 0, 1]. Break: drop either clamp, compare the threshold with > , or
	## let a later equal slot win B.
	var rb := _readback(5, 1)
	_slot(rb, 0, 0, H.WATER, LiquidConstants.KIND_LIQUID, 300, 3 * ONE)
	_slot(rb, 2, 0, H.ASH, LiquidConstants.KIND_SEDIMENT, 1, 131_072)
	_slot(rb, 2, 1, H.WATER, LiquidConstants.KIND_LIQUID, 4, 524_288)
	_slot(rb, 2, 2, H.STEAM, LiquidConstants.KIND_GAS, 1, 131_072)
	_slot(rb, 3, 0, H.WATER, LiquidConstants.KIND_LIQUID, 1, 65_536)
	_slot(rb, 4, 0, H.WATER, LiquidConstants.KIND_LIQUID, 1, 65_535)
	var fill := PackedInt32Array([3 * ONE, 0, 786_432, 65_536, 65_535])
	var dom := PackedInt32Array([H.WATER, 0, H.WATER, H.WATER, H.WATER])
	var out := PackedByteArray()
	out.resize(20)
	LiquidLayer.encode(rb, fill, dom, out)
	var got := [_cell_bytes(out, 0), _cell_bytes(out, 1), _cell_bytes(out, 2), _cell_bytes(out, 3),
		_cell_bytes(out, 4)]
	var want := [[4, 255, 0, 255], [0, 0, 0, 0], [4, 191, 3, 6], [4, 15, 0, 1], [0, 15, 0, 1]]
	var ok := got == want and LiquidLayer.DRAW_FROM_Q == 65_536
	return H.result("layer_encoding_clamps", ok, "expected %s and DRAW_FROM_Q 65536; got %s and %d" % [
		str(want), str(got), LiquidLayer.DRAW_FROM_Q])


static func _test_layer_arrays_from_readback() -> Dictionary:
	## sums_of forms fill_all (the sum of a cell's slots' amounts, every
	## kind: a bubble takes room) and dominant (the substance of the
	## largest amount, ties to the lower id, 0 for an empty cell) from a
	## 5x1 readback alone. Cell 0: water 786_432: fill 786_432, dominant 4.
	## Cell 1: empty: 0, 0. Cell 2: water 524_288 and mercury 524_288:
	## fill 1_048_576, the tie to water, 4. Cell 3: water 262_144 and a
	## steam bubble 393_216: fill 655_360, dominant the steam, 5. Cell 4:
	## water 300_000, steam 400_000, mercury 600_000 (slots in id order:
	## water, steam, mercury): fill 1_300_000, dominant 8. Then bytes_of on
	## the same readback is encode over those arrays: cell 2 [4, 255, 0, n]
	## with G floor(1_048_576 * 255 / 1_048_576) = 255 and n 8 (4 + 4
	## particles). Break: leave the bubble out of the fill, or let the
	## later substance win a tie.
	var rb := _readback(5, 1)
	_slot(rb, 0, 0, H.WATER, LiquidConstants.KIND_LIQUID, 6, 786_432)
	_slot(rb, 2, 0, H.WATER, LiquidConstants.KIND_LIQUID, 4, 524_288)
	_slot(rb, 2, 1, H.MERCURY, LiquidConstants.KIND_LIQUID, 4, 524_288)
	_slot(rb, 3, 0, H.WATER, LiquidConstants.KIND_LIQUID, 2, 262_144)
	_slot(rb, 3, 1, H.STEAM, LiquidConstants.KIND_GAS, 3, 393_216)
	_slot(rb, 4, 0, H.WATER, LiquidConstants.KIND_LIQUID, 3, 300_000)
	_slot(rb, 4, 1, H.STEAM, LiquidConstants.KIND_GAS, 3, 400_000)
	_slot(rb, 4, 2, H.MERCURY, LiquidConstants.KIND_LIQUID, 5, 600_000)
	var fill := PackedInt32Array()
	var dom := PackedInt32Array()
	LiquidLayer.sums_of(rb, fill, dom)
	var want_fill := PackedInt32Array([786_432, 0, 1_048_576, 655_360, 1_300_000])
	var want_dom := PackedInt32Array([H.WATER, 0, H.WATER, H.STEAM, H.MERCURY])
	var bytes := LiquidLayer.bytes_of(rb)
	var cell2: Array = _cell_bytes(bytes, 2) if bytes.size() == 20 else []
	var ok := fill == want_fill and dom == want_dom and bytes.size() == 20 and cell2 == [4, 255, 0, 8]
	var msg := "expected fill %s, dominant %s, 20 bytes with cell 2 [4, 255, 0, 8]; got %s, %s, %d bytes, cell 2 %s" % [
		str(want_fill), str(want_dom), str(fill), str(dom), bytes.size(), str(cell2)]
	return H.result("layer_arrays_from_readback", ok, msg)


static func _test_layer_twin_matches_encode() -> Dictionary:
	## The twin's layer_bytes() is encode over its readback: the 16x12
	## cauldron poured into for 3 ticks of the sandbox's loop (the scenes'
	## spigot at (8, 2) on from tick 0), then layer_bytes(), then the
	## readback the next boundary would take (built anew: substeps ran), its
	## arrays by sums_of and encode. Equal, 16 * 12 * 4 = 768 bytes, at
	## least one cell drawn as water (R 4) with particles in it (A > 0), so
	## the equality is not of two empty layers; and layer_bytes changes
	## nothing the hash reads. Break: draw R from another array than the
	## readback's, or return the base's empty layer.
	var t := L.cauldron(16, 12)
	t.apply_inputs([L.pour(0, 8, true)])
	L.run(t, 3)
	var twin := t.solver as LiquidTwinSolver
	var hash_before := twin.state_hash()
	var layer := twin.layer_bytes()
	var hash_after := twin.state_hash()
	var rb := twin.readback()
	var fill := PackedInt32Array()
	var dom := PackedInt32Array()
	LiquidLayer.sums_of(rb, fill, dom)
	var want := PackedByteArray()
	want.resize(16 * 12 * 4)
	LiquidLayer.encode(rb, fill, dom, want)
	var water_cells := 0
	for cell in range(16 * 12):
		if want[cell * 4] == H.WATER and want[cell * 4 + 3] > 0:
			water_cells += 1
	var ok := layer == want and layer.size() == 768 and water_cells > 0 and hash_before == hash_after
	var msg := "expected the twin's layer equal to encode on its readback, 768 bytes, water cells > 0, the hash unchanged; got equal %s, %d bytes, %d water cells, hash %d then %d" % [
		str(layer == want), layer.size(), water_cells, hash_before, hash_after]
	return H.result("layer_twin_matches_encode", ok, msg)
