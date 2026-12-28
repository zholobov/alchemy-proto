class_name TestLiquidParityLayer
extends RefCounted
## Integration test, windowed (liquids design 2026-11-02, 7.6; exact S1 and
## S6; rulings R167 and R168; plan Task 23b, C1 to C3 and C5): the GPU
## solver's liquid layer against the twin's. prepare_layer() then
## layer_bytes() on the device must hand, byte for byte, the twin's layer
## of the same state (LiquidLayer.bytes_of over a merge of it); asking
## must move the state on both alike (the merge's scratch alone, left as a
## readback's merge leaves it) and take no flow; and the pair costs six
## dispatches and one read, none at all for a pool the CPU knows at rest.
## No byte, hash or figure is pinned but the hand-laid cells' bytes, which
## the comment derives: every other expected value is the twin's. Six
## clauses:
##  1. The scenes. Each of the thirteen states of LiquidParityScenes (two
##     with the spigot on), the device put where the scene's twin stands,
##     then the layer asked right away and after every two substeps of the
##     tick (the sandbox's frames: six points inside the tick), on the
##     device and on a twin beside it: the two layers equal, each
##     width * height * 4 bytes. Behind the twelve substeps the state the
##     device holds is the layered twin's (LiquidParity.compare: every
##     array, the merge's scratch among them), a twin that ran the same
##     substeps and asked no layer differs from it in nothing but the
##     scratch's eight rows (the second form of C2: both solvers move the
##     scratch alike, nothing else moves), and the readback built after
##     it is the unlayered twin's, field for field, its flows whole (a
##     layer takes none). The device's readback buffer is the same, word
##     for word but the seal's (RB_NONCE, which a plain read of it
##     stamps), before and after a layer: the layer writes its own merge
##     buffer. Between them the scenes must show a layer with a drawn cell
##     and one with none, and a layer that the CPU knew could not have
##     changed (a scene at rest) besides layers made.
##  2. The cells laid by hand (layer_cells), one state: one quantum under
##     DRAW_FROM_Q and at it; a crowded cell (G and A clamped to 255); a
##     cell of 260 particles of a small fill (A clamped, G small); G's
##     floor; a tie of totals between two liquids (the lower id); B from a
##     gas slot, from a sediment slot and from a tie of the two (the lower
##     id); a fifth key, the overflow entry, the largest amount in its
##     cell, which is in no channel (R and G are the four slots'); one
##     substance in two slots of a cell (a liquid and a gas of it), whose
##     two amounts R sums against a third slot larger than either; an
##     empty cell; a cell under an obstacle. The device's layer equals the
##     twin's, and the twin's bytes of those cells are the ones derived in
##     layer_cells' comment (the guard that the cells say what they are
##     laid for).
##  3. The counts (C5). A prepare that prepares records the layer's six
##     dispatches (LiquidDispatchPlan.layer_rows) and reads nothing; the
##     first layer_bytes behind it is one read, a second none; a pool at
##     rest that the CPU knows asleep (calm_at_rest stood asleep) records
##     no substep, and its prepare answers false with no dispatch and its
##     layer_bytes no read, handing the layer prepared before it; neither
##     its substeps nor its prepare submits anything.
##  4. What drops a layer: before any prepare, after an upload and after a
##     load, layer_bytes is empty with no read.
##  5. A lost solver (the frame's seam fails the layer's read): the read
##     is one error that names layer_bytes and loses the solver; then
##     layer_bytes is empty with no read and no line, and prepare_layer
##     refuses once, one line, and then in silence, recording nothing.
##  6. The one submission (C3; device_submits, counted on the CPU), on
##     the first scene, every call of substeps one that records: before
##     any layer a call of substeps is one submit; the first prepare is
##     one; then a call of substeps behind a prepare is none and the
##     prepare behind it one, so the substeps and the layer go out
##     together; and an open list always has a door: of two calls of
##     substeps with no prepare between, the first is none and the second
##     one (the first's list), and a settle behind a call is one.

const L := preload("res://tests/unit/liquid_test_helpers.gd")
const H := preload("res://tests/unit/cell_test_helpers.gd")
const TEST_NAME := "liquid_parity_layer"
const SUBSTEPS := LiquidConstants.SUBSTEPS_PER_TICK
## Substeps a frame in the sandbox, so a tick's layers are asked at six
## points and once before them.
const FRAME_SUBSTEPS := 2
## The seed of the hand-laid state's twin and device.
const HAND_SEED := 2_311
## The scene stood asleep for clause 3.
const AT_REST := "calm_at_rest"
## The eight rows of the merge's scratch, the one place a layer writes the
## state.
const SCRATCH: PackedStringArray = ["merge_amount", "merge_energy_lo", "merge_energy_hi", "merge_count", "merge_solute_a",
	"merge_solute_amt_a", "merge_solute_b", "merge_solute_amt_b"]
const MUST_SEE: PackedStringArray = ["a drawn cell", "a layer with no drawn cell", "a layer made", "a layer standing"]


static func run_test(_tree: SceneTree) -> Dictionary:
	var skip := LiquidParity.device_or_skip()
	if not skip.is_empty():
		skip["name"] = TEST_NAME
		return skip
	return check(prepare())


static func prepare() -> Dictionary:
	## The scenes and the hand-laid state, built once.
	return {"scenes": LiquidParityScenes.scenes(), "cells": layer_cells()}


static func layer_cells() -> Dictionary:
	## The hand-laid state of clause 2, an 8 by 6 grid with the wall ring
	## (L.state), and the bytes the twin's layer must give at its cells.
	## Water is 4, steam 5, ash 3, mercury 8, air 1; ONE = FRAC_ONE =
	## 1_048_576. Cell by cell:
	##   9   water 65_535 in 1: under DRAW_FROM_Q: R 0, G floor(65_535 *
	##       255 / ONE) = 15, A 1: [0, 15, 0, 1];
	##   10  water 65_536 in 1: at it: [4, 15, 0, 1];
	##   11  water 270 * 20_000 = 5_400_000 in 270: G and A clamped:
	##       [4, 255, 0, 255];
	##   12  water 260 * 100 = 26_000 in 260: G floor(26_000 * 255 / ONE)
	##       = 6, R 0 (under DRAW_FROM_Q), A clamped: [0, 6, 0, 255];
	##   13  water 6 * 131_072 = 786_432 in 6: G floor(191.25) = 191:
	##       [4, 191, 0, 6];
	##   14  water 262_144 in 2 and mercury 262_144 in 2: a tie of totals,
	##       R the lower id 4, G floor(524_288 * 255 / ONE) = 127.5 -> 127:
	##       [4, 127, 0, 4];
	##   17  water 524_288 in 4 and steam gas 131_072 in 1: fill 655_360,
	##       G 159 (159.375), R 4, B 5: [4, 159, 5, 5];
	##   18  ash sediment 131_072 in 1 and water 524_288 in 4: [4, 159, 3, 5];
	##   19  ash sediment 131_072 in 1, water 524_288 in 4 and steam gas
	##       131_072 in 1: B the tie of ash and steam to the first slot, ash
	##       3; fill 786_432, G 191: [4, 191, 3, 6];
	##   20  five keys: air gas 65_536 (1 particle), ash sediment 65_536
	##       (1), water liquid 131_072 (1), steam gas 65_536 (1) and
	##       mercury liquid 524_288 (4), the fifth key in id order, so in
	##       the overflow list: R water 4 (mercury, the largest, is in no
	##       channel), fill the four slots' 327_680, G 79 (79.69), B the
	##       first of the three non-liquid slots of 65_536, air 1, A 4: [4,
	##       79, 1, 4];
	##   21  empty: [0, 0, 0, 0];
	##   22  water liquid 131_072 in 1, water gas 131_072 in 1 and mercury
	##       liquid 196_608 in 1: three slots (the merge keys a slot by
	##       substance and kind), water's two summed for R, 262_144, over
	##       mercury's 196_608: R 4 (a slot alone would give mercury, 8);
	##       fill 458_752, G floor(458_752 * 255 / ONE) = floor(111.56) =
	##       111; B the water gas slot, 4; A 3: [4, 111, 4, 3];
	##   0   the corner, under the wall ring's obstacle: water 300_000 in
	##       2: G 72 (72.96), R 4: [4, 72, 0, 2].
	## The pool's capacity is 48 * 16 = 768 slots; 571 are laid.
	var s := L.state(8, 6)
	var liquid := LiquidConstants.KIND_LIQUID
	var gas := LiquidConstants.KIND_GAS
	var sediment := LiquidConstants.KIND_SEDIMENT
	L.lay(s, 9, H.WATER, liquid, [65_535])
	L.lay(s, 10, H.WATER, liquid, [65_536])
	L.lay(s, 11, H.WATER, liquid, _many(270, 20_000))
	L.lay(s, 12, H.WATER, liquid, _many(260, 100))
	L.lay(s, 13, H.WATER, liquid, _many(6, 131_072))
	L.lay(s, 14, H.WATER, liquid, _many(2, 131_072))
	L.lay(s, 14, H.MERCURY, liquid, _many(2, 131_072))
	L.lay(s, 17, H.WATER, liquid, _many(4, 131_072))
	L.lay(s, 17, H.STEAM, gas, [131_072])
	L.lay(s, 18, H.ASH, sediment, [131_072])
	L.lay(s, 18, H.WATER, liquid, _many(4, 131_072))
	L.lay(s, 19, H.ASH, sediment, [131_072])
	L.lay(s, 19, H.WATER, liquid, _many(4, 131_072))
	L.lay(s, 19, H.STEAM, gas, [131_072])
	L.lay(s, 20, H.AIR, gas, [65_536])
	L.lay(s, 20, H.ASH, sediment, [65_536])
	L.lay(s, 20, H.WATER, liquid, [131_072])
	L.lay(s, 20, H.STEAM, gas, [65_536])
	L.lay(s, 20, H.MERCURY, liquid, _many(4, 131_072))
	L.lay(s, 22, H.WATER, liquid, [131_072])
	L.lay(s, 22, H.WATER, gas, [131_072])
	L.lay(s, 22, H.MERCURY, liquid, [196_608])
	L.lay(s, 0, H.WATER, liquid, [150_000, 150_000])
	var want := {9: [0, 15, 0, 1], 10: [4, 15, 0, 1], 11: [4, 255, 0, 255], 12: [0, 6, 0, 255], 13: [4, 191, 0, 6], 14: [4, 127, 0, 4],
		17: [4, 159, 5, 5], 18: [4, 159, 3, 5], 19: [4, 191, 3, 6], 20: [4, 79, 1, 4], 21: [0, 0, 0, 0], 22: [4, 111, 4, 3],
		0: [4, 72, 0, 2]}
	return {"state": s, "want": want}


static func _many(n: int, amount: int) -> Array[int]:
	var amounts: Array[int] = []
	for _i in range(n):
		amounts.append(amount)
	return amounts


static func cell_bytes(layer: PackedByteArray, cell: int) -> Array:
	## A cell's four bytes of a layer; empty past its end.
	if layer.size() < (cell + 1) * 4:
		return []
	return [layer[cell * 4], layer[cell * 4 + 1], layer[cell * 4 + 2], layer[cell * 4 + 3]]


static func ask(gpu: LiquidGpuSolver, twin: LiquidTwinSolver, label: String, failures: PackedStringArray, seen: Dictionary) -> Array[int]:
	## A layer asked of both, compared byte for byte; returns [prepared on
	## the device (1 or 0), dispatches its prepare recorded, reads of its
	## first layer_bytes, reads of a second]. A device that prepares none
	## must hand the layer it prepared before, which must still be the
	## twin's.
	var recorded := gpu.dispatches_recorded()
	var reads := gpu.device_reads()
	var made := gpu.prepare_layer()
	var cost_dispatches := gpu.dispatches_recorded() - recorded
	var prepare_reads := gpu.device_reads() - reads
	reads = gpu.device_reads()
	var got := gpu.layer_bytes()
	var first_reads := gpu.device_reads() - reads
	reads = gpu.device_reads()
	var again := gpu.layer_bytes()
	var second_reads := gpu.device_reads() - reads
	if not twin.prepare_layer():
		failures.append("%s: the twin prepared no layer" % label)
	var want := twin.layer_bytes()
	if got != want or again != got or want.size() != twin.state.cell_count * 4:
		var first := -1
		for i in range(mini(got.size(), want.size())):
			if got[i] != want[i]:
				first = i
				break
		failures.append("%s: the layers differ (%d and %d bytes, again equal %s, first differing byte %d, cell %d: twin %s, gpu %s)" % [
			label, want.size(), got.size(), str(again == got), first, first / 4, str(cell_bytes(want, first / 4)), str(cell_bytes(got, first / 4))])
	if prepare_reads != 0:
		failures.append("%s: the prepare read the device %d time(s)" % [label, prepare_reads])
	var drawn := false
	for cell in range(want.size() / 4):
		drawn = drawn or want[cell * 4] != 0
	LiquidParity.count(seen, "a drawn cell" if drawn else "a layer with no drawn cell")
	LiquidParity.count(seen, "a layer made" if made else "a layer standing")
	return [1 if made else 0, cost_dispatches, first_reads, second_reads]


static func readback_words(gpu: LiquidGpuSolver) -> PackedInt32Array:
	## The device's readback buffer whole, its seal's word set to 0 (a
	## plain read of the buffer stamps it).
	var frame: LiquidGpuFrame = gpu.get(LiquidParity.SOLVER_FRAME)
	var words := frame.read(LiquidGpuFrame.READBACK, LiquidReadbackLayout.buffer_words(frame.grid_width(), frame.grid_height()))
	if words.size() > LiquidReadbackLayout.RB_NONCE:
		words[LiquidReadbackLayout.RB_NONCE] = 0
	return words


static func compare_scene(scene: Dictionary, failures: PackedStringArray, seen: Dictionary) -> Array[int]:
	## Clause 1 on one scene. Returns [the layers compared, 1 when the
	## solver was released].
	var scene_name: String = scene["name"]
	var start: LiquidTwinSolver = scene["start"]
	var gpu := LiquidGpuSolver.new()
	gpu.setup(start.state.width, start.state.height, scene["props"], scene["run_seed"])
	if not gpu.available():
		failures.append("%s: the solver has no device after setup" % scene_name)
		return [0, 1]
	var twin := LiquidParity.twin_copy(start)
	var plain := LiquidParity.twin_copy(start)
	LiquidParity.stand_at(gpu, twin)
	var compared := 0
	var buffer_before := readback_words(gpu)
	var cost := ask(gpu, twin, "%s before its substeps" % scene_name, failures, seen)
	compared += 1
	if cost != [1, LiquidDispatchPlan.layer_rows().size(), 1, 0]:
		failures.append("%s before its substeps: [prepared, dispatches, reads, reads again] = %s, not [1, 6, 1, 0]" % [scene_name, str(cost)])
	var buffer_after := readback_words(gpu)
	if buffer_before != buffer_after or buffer_before.is_empty():
		failures.append("%s: the readback buffer changed under a layer (%d words, then %d)" % [scene_name, buffer_before.size(), buffer_after.size()])
	for first in range(0, SUBSTEPS, FRAME_SUBSTEPS):
		gpu.run_substeps(first, FRAME_SUBSTEPS)
		twin.run_substeps(first, FRAME_SUBSTEPS)
		plain.run_substeps(first, FRAME_SUBSTEPS)
		var label := "%s after %d substep(s)" % [scene_name, first + FRAME_SUBSTEPS]
		var step := ask(gpu, twin, label, failures, seen)
		compared += 1
		var wanted_dispatches := LiquidDispatchPlan.layer_rows().size() if step[0] == 1 else 0
		if step[1] != wanted_dispatches or step[2] != step[0] or step[3] != 0:
			failures.append("%s: [prepared, dispatches, reads, reads again] = %s" % [label, str(step)])
	var held := LiquidParity.compare(twin.state, gpu.download_state())
	if held != "equal":
		failures.append("%s, the state behind the layers: %s" % [scene_name, held])
	var moved := LiquidParity.differing(plain.state, twin.state)
	for array_name in moved:
		if not SCRATCH.has(array_name):
			failures.append("%s: a layer moved `%s` (not the merge's scratch)" % [scene_name, array_name])
	var expected := plain.readback()
	var got := gpu.readback()
	var difference := LiquidParity.compare_readbacks(expected, got)
	if difference != "equal":
		failures.append("%s, the readback behind the layers against the unlayered twin's: %s" % [scene_name, difference])
	gpu.cleanup()
	return [compared, 0 if gpu.available() else 1]


static func compare_cells(cells: Dictionary, failures: PackedStringArray) -> int:
	## Clause 2. Returns the cells whose bytes were held to the comment's.
	var s: LiquidState = cells["state"]
	var want: Dictionary = cells["want"]
	var twin := LiquidParity.twin_over(LiquidParity.copy_of(s), L.props(), HAND_SEED, 0)
	var gpu := LiquidGpuSolver.new()
	gpu.setup(s.width, s.height, L.props(), HAND_SEED)
	if not gpu.available():
		failures.append("cells: the solver has no device after setup")
		return 0
	LiquidParity.stand_at(gpu, twin)
	var seen := {}
	ask(gpu, twin, "the hand-laid cells", failures, seen)
	var layer := twin.layer_bytes()
	var held := 0
	for cell: int in want:
		var got := cell_bytes(layer, cell)
		if got != want[cell]:
			failures.append("the hand-laid cell %d: the twin's bytes %s, not %s" % [cell, str(got), str(want[cell])])
		else:
			held += 1
	var overflowed := twin.readback().overflow.size()
	if overflowed != 1:
		failures.append("the hand-laid cells: %d overflow entries in the twin's readback, not cell 20's one fifth key" % overflowed)
	gpu.cleanup()
	return held


static func compare_counts(scenes: Array[Dictionary], failures: PackedStringArray, seen: Dictionary) -> Array[int]:
	## Clause 3 at rest and clause 4. Returns [prepared at rest (1 or 0),
	## the prepare at rest's dispatches, its layer's reads, the substeps
	## the CPU skipped, the reads of the three empty layers of clause 4,
	## the submits of the call of substeps at rest, those of the layer
	## asked behind it].
	var start: LiquidTwinSolver = null
	var scene: Dictionary = {}
	for row in scenes:
		if row["name"] == AT_REST:
			scene = row
			start = row["start"]
	if start == null:
		failures.append("counts: no scene %s" % AT_REST)
		return []
	var gpu := LiquidGpuSolver.new()
	gpu.setup(start.state.width, start.state.height, scene["props"], scene["run_seed"])
	var empty_reads := 0
	var reads := gpu.device_reads()
	var before_any := gpu.layer_bytes()
	empty_reads += gpu.device_reads() - reads
	var twin := LiquidParity.twin_copy(start)
	twin.set(LiquidParity.TWIN_ASLEEP, true)
	twin.set(LiquidParity.TWIN_WOKEN, false)
	LiquidParity.stand_at(gpu, twin)
	ask(gpu, twin, "%s stood asleep" % AT_REST, failures, seen)
	var skipped := gpu.substeps_skipped()
	var submits := gpu.device_submits()
	gpu.run_substeps(0, FRAME_SUBSTEPS)
	var rest_submits := gpu.device_submits() - submits
	twin.run_substeps(0, FRAME_SUBSTEPS)
	skipped = gpu.substeps_skipped() - skipped
	submits = gpu.device_submits()
	var rest := ask(gpu, twin, "%s at rest" % AT_REST, failures, seen)
	var rest_layer_submits := gpu.device_submits() - submits
	LiquidParity.stand_at(gpu, twin)
	reads = gpu.device_reads()
	var after_upload := gpu.layer_bytes()
	empty_reads += gpu.device_reads() - reads
	gpu.prepare_layer()
	gpu.layer_bytes()
	gpu.load(twin.save())
	reads = gpu.device_reads()
	var after_load := gpu.layer_bytes()
	empty_reads += gpu.device_reads() - reads
	if not before_any.is_empty() or not after_upload.is_empty() or not after_load.is_empty():
		failures.append("counts: a layer before any prepare (%d bytes), after an upload (%d) or after a load (%d)" % [
			before_any.size(), after_upload.size(), after_load.size()])
	gpu.cleanup()
	return [rest[0], rest[1], rest[2], skipped, empty_reads, rest_submits, rest_layer_submits]


static func compare_lost(scenes: Array[Dictionary], counter: ErrorCounter, failures: PackedStringArray) -> Array[int]:
	## Clause 5. Returns [lines of the failed read, reads and lines of the
	## layer asked of the lost solver, lines of the two prepares,
	## dispatches they recorded].
	var scene: Dictionary = scenes[0]
	var start: LiquidTwinSolver = scene["start"]
	var gpu := LiquidGpuSolver.new()
	gpu.setup(start.state.width, start.state.height, scene["props"], scene["run_seed"])
	LiquidParity.stand_at(gpu, LiquidParity.twin_copy(start))
	gpu.prepare_layer()
	TestLiquidLostRead.seam(gpu, 0, 1)
	var from := counter.count()
	var failed := gpu.layer_bytes()
	var failed_said := counter.logged(from)
	TestLiquidLostRead.seam(gpu, 0, 0)
	from = counter.count()
	var reads := gpu.device_reads()
	var lost_layer := gpu.layer_bytes()
	var lost_reads := gpu.device_reads() - reads
	var lost_said := counter.logged(from).size()
	from = counter.count()
	var recorded := gpu.dispatches_recorded()
	var first := gpu.prepare_layer()
	var second := gpu.prepare_layer()
	var prepared_said := counter.logged(from)
	var prepared_dispatches := gpu.dispatches_recorded() - recorded
	var named := failed_said.size() == 1 and failed_said[0].contains("LiquidGpuSolver.layer_bytes") and gpu.lost() != ""
	if not named or not failed.is_empty() or not lost_layer.is_empty() or first or second:
		failures.append("lost: the failed read said %s (lost `%s`), %d and %d bytes handed, prepares %s and %s" % [
			str(failed_said), gpu.lost(), failed.size(), lost_layer.size(), str(first), str(second)])
	if prepared_said.size() != 1 or not prepared_said[0].contains("LiquidGpuSolver.prepare_layer"):
		failures.append("lost: the two prepares said %s, not one refusal" % str(prepared_said))
	gpu.cleanup()
	return [failed_said.size(), lost_reads, lost_said, prepared_said.size(), prepared_dispatches]


static func compare_submits(scenes: Array[Dictionary], failures: PackedStringArray) -> Array[int]:
	## Clause 6. Returns the submits of [a call of substeps before any
	## layer, the first prepare, a call of substeps behind it, the prepare
	## behind that call, the first of two calls with no prepare between,
	## the second, a settle behind a call]. Each call of substeps must
	## record (the scene moves), or the count would say nothing.
	var scene: Dictionary = scenes[0]
	var start: LiquidTwinSolver = scene["start"]
	var gpu := LiquidGpuSolver.new()
	gpu.setup(start.state.width, start.state.height, scene["props"], scene["run_seed"])
	LiquidParity.stand_at(gpu, LiquidParity.twin_copy(start))
	var counts: Array[int] = []
	var first := 0
	for step: String in ["substeps", "prepare", "substeps", "prepare", "substeps", "substeps", "settle"]:
		var submits := gpu.device_submits()
		var recorded := gpu.dispatches_recorded()
		if step == "substeps":
			gpu.run_substeps(first, FRAME_SUBSTEPS)
			first += FRAME_SUBSTEPS
			if gpu.dispatches_recorded() == recorded:
				failures.append("submits: the call of substeps %d recorded nothing" % counts.size())
		elif step == "prepare":
			if not gpu.prepare_layer():
				failures.append("submits: the prepare %d prepared nothing" % counts.size())
		else:
			gpu.settle()
		counts.append(gpu.device_submits() - submits)
	gpu.run_substeps(first, FRAME_SUBSTEPS)
	gpu.cleanup()
	return counts


static func check(prepared: Dictionary) -> Dictionary:
	var failures := PackedStringArray()
	var scenes: Array[Dictionary] = prepared["scenes"]
	var seen := {}
	var compared := 0
	var released := 0
	for scene in scenes:
		var got := compare_scene(scene, failures, seen)
		compared += got[0]
		released += got[1]
	var cells := compare_cells(prepared["cells"], failures)
	var counts := compare_counts(scenes, failures, seen)
	var submits := compare_submits(scenes, failures)
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	var lost := compare_lost(scenes, counter, failures)
	OS.remove_logger(counter)
	var unseen := PackedStringArray()
	for what in MUST_SEE:
		if not seen.has(what):
			unseen.append(what)
	if not unseen.is_empty():
		failures.append("the scenes never showed %s (seen %s)" % [str(unseen), str(seen)])
	var wanted_layers := scenes.size() * (1 + SUBSTEPS / FRAME_SUBSTEPS)
	var ok := (failures.is_empty() and compared == wanted_layers and released == scenes.size() and scenes.size() == 13 and cells == 13
		and counts == [0, 0, 0, FRAME_SUBSTEPS, 0, 0, 0] and lost == [1, 0, 0, 1, 0] and submits == [1, 1, 0, 1, 0, 1, 1])
	var msg := "expected the device's layer the twin's at %d points of the thirteen scenes (%d compared), the state behind them the layered twin's and moved from the unlayered one's in the scratch alone, the readback the unlayered twin's, the readback buffer unwritten by a layer, the thirteen hand-laid cells the comment's (%d), at rest [prepared, dispatches, reads, substeps skipped, reads of the empty layers, the substeps' submits, the layer's submits] = [0, 0, 0, 2, 0, 0, 0] (got %s), a lost solver's [read's lines, reads, lines, prepares' lines, dispatches] = [1, 0, 0, 1, 0] (got %s), the submits of [substeps before any layer, the first prepare, substeps behind it, the prepare behind them, the first of two calls of substeps, the second, a settle] = [1, 1, 0, 1, 0, 1, 1] (got %s), the solvers released (%d of %d), and the scenes to show %s (seen %s); failures: %s" % [
		wanted_layers, compared, cells, str(counts), str(lost), str(submits), released, scenes.size(), str(MUST_SEE), str(seen),
		"none" if failures.is_empty() else "; ".join(failures.slice(0, 12))]
	return {"name": TEST_NAME, "pass": ok, "msg": msg}
