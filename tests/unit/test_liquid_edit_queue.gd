class_name TestLiquidEditQueue
extends RefCounted
## Unit tests for what the bridge's edit queue can hold (liquids design
## 2026-11-02, 7.3 and 7.4; ruling R137 of the plan's ledger): the twin's
## apply stops on three asserts about the solver's state (LiqApply: a
## remove that finds less than it takes, an ADD_SOLUTE with no particle of
## the solvent or no free solute slot, a SET_ENERGY above 0 on a cell with
## no live particle), where the device's stage stores what its arithmetic
## gives. Each test here shows that the bridge, the one writer of the
## queue, cannot form the edit that trips one, on a scene with both of the
## queue's writers at work (the build's removes for the merge portions of
## a sky cell, a key in several places among them, and the handoff pass's
## removes for sediment at rest) and with the apply's SET_ENERGY edits.
## The scene's figures are read from the queue the apply sent and from the
## twin's particles, never recomputed by the bridge's own functions;
## every assertion is an integer equality, and each test names the
## vacuity it guards against.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const ONE := FixedMath.FRAC_ONE
const POS_ONE := FixedMath.POS_ONE
const HALF := FixedMath.POS_ONE / 2
const GAS := CellWorld.OWNER_GAS
const KIND_LIQUID := LiquidConstants.KIND_LIQUID
const KIND_SEDIMENT := LiquidConstants.KIND_SEDIMENT
const REMOVE := LiquidEdits.REMOVE
const SET_ENERGY := LiquidEdits.SET_ENERGY
const W_AMOUNT := LiquidConstants.W_AMOUNT
const W_SUBSTANCE := LiquidConstants.W_SUBSTANCE
const W_KIND := LiquidConstants.W_KIND
const W_SOLUTE_A := LiquidConstants.W_SOLUTE_A
const W_SOLUTE_AMT_A := LiquidConstants.W_SOLUTE_AMT_A
## The scene's cells in the 8x8 world: the sky cell (3, 0) and three cells
## of the bottom open row over the floor wall, (2, 6), (3, 6) and (4, 6).
const SKY := 3
const FILM := 50
const MIXED := 51
const GRAINS := 52
const TICKS := 3


static func run_tests() -> Array:
	return [
		_test_queue_removes_ask_what_the_particles_hold(),
		_test_queue_holds_no_solute_edit(),
		_test_queue_set_energy_finds_live_particles(),
	]


static func _scene() -> CellTick:
	## The queue's scene: the 8x8 world with an iron ring, its top row open
	## to the sky from x 1 to 6, air ONE at ambient in every open and sky
	## cell, a bare vessel and a twin solver (run seed 42) whose particles
	## are laid at rest, each at its ambient energy:
	##   the sky cell 3   water as the merge reports a key in two places:
	##                    100_000 carrying sand as its solute, 100_000
	##                    carrying ash and 300_000 plain in the slot,
	##                    500_000, and 150_000 carrying gravel, a third
	##                    solute id, logged apart (650_000 in all); and
	##                    mercury 150_000
	##   cell 50          a film of water, 100_000, sharing its cell with
	##                    the air
	##   cell 51          water 200_000 with sand 150_000 and ash 50_000 as
	##                    sediment: the sand rests, the water carries the
	##                    ash (50_000 * 524_288 is under 200_000 * 2^20)
	##   cell 52          sand 150_000 as sediment and nothing else: its
	##                    rest leaves the cell no liquid-owned portion
	## Every cell of the bottom row holds under half a cell, so its
	## particles are carried by the floor and rest from the first substep.
	var p := L.props()
	var w := CellWorld.new(8, 8)
	for cell in range(w.cell_count):
		var x := w.cell_x(cell)
		var y := w.cell_y(cell)
		if x == 0 or y == 0 or x == 7 or y == 7:
			w.mask[cell] = CellWorld.MASK_WALL
			w.wall_substance[cell] = H.IRON
	for x in range(1, 7):
		w.mask[x] = CellWorld.MASK_SKY
		w.wall_substance[x] = 0
	H.fill_air(w, p)
	var solver := LiquidTwinSolver.new()
	solver.setup(8, 8, p, 42)
	var mask := PackedInt32Array()
	mask.resize(w.cell_count)
	for cell in range(w.cell_count):
		mask[cell] = 1 if w.mask[cell] == CellWorld.MASK_WALL else 0
	solver.set_obstacles(mask)
	var t := CellTick.new(w, p, Vessel.new())
	t.solver = solver
	_lay(t, SKY, H.WATER, KIND_LIQUID, 100_000, H.SAND)
	_lay(t, SKY, H.WATER, KIND_LIQUID, 100_000, H.ASH)
	_lay(t, SKY, H.WATER, KIND_LIQUID, 300_000, 0)
	_lay(t, SKY, H.WATER, KIND_LIQUID, 150_000, H.GRAVEL)
	_lay(t, SKY, H.MERCURY, KIND_LIQUID, 150_000, 0)
	_lay(t, FILM, H.WATER, KIND_LIQUID, 100_000, 0)
	_lay(t, MIXED, H.WATER, KIND_LIQUID, 200_000, 0)
	_lay(t, MIXED, H.SAND, KIND_SEDIMENT, 150_000, 0)
	_lay(t, MIXED, H.ASH, KIND_SEDIMENT, 50_000, 0)
	_lay(t, GRAINS, H.SAND, KIND_SEDIMENT, 150_000, 0)
	return t


static func _lay(t: CellTick, cell: int, sub: int, kind: int, amount: int, solute: int) -> void:
	## One particle at rest one quantum above the floor of the cell, at its
	## centre column, at its ambient energy, carrying 5 quanta of `solute`
	## in its first solute slot when the id is above 0.
	var s := (t.solver as LiquidTwinSolver).state
	var i := L.add(s, t.world.cell_x(cell) * POS_ONE + HALF, (t.world.cell_y(cell) + 1) * POS_ONE - 1, 0, 0, sub, kind, amount,
		t.world.ambient_energy_of(amount, sub, t.props))
	if solute > 0:
		s.particles[i * LiquidConstants.PARTICLE_WORDS + W_SOLUTE_A] = solute
		s.particles[i * LiquidConstants.PARTICLE_WORDS + W_SOLUTE_AMT_A] = 5


static func _held(t: CellTick) -> Dictionary:
	## What the twin's live particles hold, read from the particles
	## themselves: {[cell, substance, kind]: the summed amount}.
	var s := (t.solver as LiquidTwinSolver).state
	var held := {}
	for i in range(s.live):
		var amount := s.particle(i, W_AMOUNT)
		if amount == 0:
			continue
		var key := [s.cell_of_particle(i), s.particle(i, W_SUBSTANCE), s.particle(i, W_KIND)]
		held[key] = int(held.get(key, 0)) + amount
	return held


static func _live_in(t: CellTick, cell: int) -> int:
	## The twin's live particles in the cell.
	var s := (t.solver as LiquidTwinSolver).state
	var n := 0
	for i in range(s.live):
		if s.particle(i, W_AMOUNT) > 0 and s.cell_of_particle(i) == cell:
			n += 1
	return n


static func _trace() -> Array:
	## The scene run for TICKS ticks by the sequence of
	## LiquidTestHelpers.run_to_hash_point; per tick a dictionary: "before",
	## what the particles held as the tick began (_held: nothing moves
	## between there and the apply), "edits", the batch the apply sent as
	## [cell, kind, a, b, c, d] rows, "after", what the particles hold at
	## the hash point, and "live", the live particles of each cell an edit
	## named, {cell: count}, there.
	var t := _scene()
	var ticks := []
	for tick in range(TICKS):
		if tick > 0:
			t.run_substeps()
		var before := _held(t)
		t.run_tick()
		var edits := []
		var live := {}
		for i in range(t.bridge.sent.size()):
			var sent := t.bridge.sent
			edits.append([sent.cell[i], sent.kind[i], sent.a[i], sent.b[i], sent.c[i], sent.d[i]])
			live[sent.cell[i]] = _live_in(t, sent.cell[i])
		ticks.append({"before": before, "edits": edits, "after": _held(t), "live": live})
	return ticks


static func _test_queue_removes_ask_what_the_particles_hold() -> Dictionary:
	## The bridge cannot queue a remove that finds less than it takes
	## (LiqApply._remove's last assert). A remove's total d is the key's
	## whole amount in the cell as the merge reported it, and the removes
	## of one key in one cell ask d between them: the build queues one for
	## each place the merge reports a key of a sky cell in, each with its
	## own row's amount (LiquidBridge._leave_by_sky, _merge_key_amount),
	## and the handoff pass one for a sediment portion at rest, c = d = the
	## portion (HandoffPass._rest), which is every merge row of that key
	## joined (a key enters whole or is refused whole: add_portion merges
	## into the portion its first row made). Nothing moves between the
	## readback and the apply (design 3; the bridge's apply asserts that a
	## build preceded it), so the particles hold exactly d and the walk
	## ends at 0. Read on the scene (_scene), from the batch each apply
	## sent and from the particles as each tick began: for every key with a
	## remove, the removes' amounts sum to their total, which is what the
	## particles of that key held in that cell, and after the apply none of
	## it is left. Pinned by the scene's laying: tick 0 sends three removes
	## in the sky cell, two of them of one key (water, 500_000 and 150_000
	## of 650_000) and the mercury's 150_000; tick 1 the two rests, sand
	## 150_000 of cell 51 and of cell 52; tick 2 none: five removes, four
	## keys, one key in two places (the vacuity guards). Break: give a
	## sky slot's remove the slot's amount as its total (the second finds
	## less than it takes and the twin stops), or rest half a portion.
	var wrong := PackedStringArray()
	var removes := []
	var keys := 0
	var shared := 0
	var ticks := _trace()
	for tick in range(ticks.size()):
		var before: Dictionary = ticks[tick]["before"]
		var after: Dictionary = ticks[tick]["after"]
		var asked := {}
		var totals := {}
		for row: Array in ticks[tick]["edits"]:
			if int(row[1]) != REMOVE:
				continue
			removes.append([tick, row[0], row[2], row[3], row[4], row[5]])
			var key := [row[0], row[2], row[3]]
			if asked.has(key):
				shared += 1
			asked[key] = int(asked.get(key, 0)) + int(row[4])
			if totals.has(key) and int(totals[key]) != int(row[5]):
				wrong.append("tick %d key %s: two totals, %d and %d" % [tick, str(key), int(totals[key]), int(row[5])])
			totals[key] = int(row[5])
		for key: Array in asked:
			keys += 1
			var held := int(before.get(key, 0))
			if int(asked[key]) != int(totals[key]) or int(totals[key]) != held:
				wrong.append("tick %d key %s: the removes ask %d of a total %d and the particles held %d" % [tick, str(key), int(asked[key]),
					int(totals[key]), held])
			if after.has(key):
				wrong.append("tick %d key %s: %d is left after the apply" % [tick, str(key), int(after[key])])
	var want := [
		[0, SKY, H.WATER, KIND_LIQUID, 500_000, 650_000], [0, SKY, H.WATER, KIND_LIQUID, 150_000, 650_000],
		[0, SKY, H.MERCURY, KIND_LIQUID, 150_000, 150_000],
		[1, MIXED, H.SAND, KIND_SEDIMENT, 150_000, 150_000], [1, GRAINS, H.SAND, KIND_SEDIMENT, 150_000, 150_000],
	]
	var ok := wrong.is_empty() and removes == want and keys == 4 and shared == 1
	var msg := "expected the removes [tick, cell, substance, kind, amount, total] = %s, four keys with one in two places, each key's removes summing to their total and to what its particles held, none of it left; got %s, %d keys, %d shared, %d wrong: %s" % [
		str(want), str(removes), keys, shared, wrong.size(), "; ".join(wrong)]
	return H.result("queue_removes_ask_what_the_particles_hold", ok, msg)


static func _test_queue_holds_no_solute_edit() -> Dictionary:
	## The bridge cannot queue an ADD_SOLUTE, so neither of its two asserts
	## (no particle of the solvent, no free solute slot) can be tripped by
	## a tick, nor a SCALE_SOLUTE: the two are the chemistry design's,
	## defined so that the struct has room (design 7.3), and no source
	## writes one. The guard reads the code of every .gd file under
	## res://src (comments and string literals removed,
	## TestStaticGuards.scan_dir): the adders' names, add_add_solute( and
	## add_scale_solute(, stand in their own definitions in
	## liquid_edits.gd, two lines, and nowhere else, and the queue's other
	## way in, LiquidEdits._add, is called by that file alone. It proves
	## itself on a fixture line that queues one. And on the scene, with
	## both of the queue's writers and the apply at work: every edit sent
	## is a REMOVE or a SET_ENERGY, with both kinds seen (five removes and,
	## pinned by replay, the SET_ENERGY edits of the three films at tick 0
	## and of cell 51 at tick 1). Break: queue a solute edit from a pass.
	var patterns: PackedStringArray = ["\\badd_add_solute\\(", "\\badd_scale_solute\\(", "\\._add\\("]
	var fixture := "\tbridge.edits.add_add_solute(cell, solvent, sub, amount)\n\tbridge.edits._add(cell, 3, 0, 0, 0, 0)\n\tvar n := edits.size()\n"
	var proof := TestStaticGuards.findings(fixture, patterns, "fixture").size()
	var found := PackedStringArray()
	var scanned := 0
	for dir in TestStaticGuards.dirs_under("res://src/"):
		var here: Dictionary = TestStaticGuards.scan_dir(dir, "", PackedStringArray(), patterns, dir)
		found.append_array(here["found"])
		scanned += (here["scanned"] as PackedStringArray).size()
	var elsewhere := PackedStringArray()
	for line in found:
		if not line.begins_with("res://src/liquids/liquid_edits.gd:") or not line.contains("func add_"):
			elsewhere.append(line)
	var kinds := {}
	var energies := []
	var ticks := _trace()
	for tick in range(ticks.size()):
		for row: Array in ticks[tick]["edits"]:
			kinds[int(row[1])] = int(kinds.get(int(row[1]), 0)) + 1
			if int(row[1]) == SET_ENERGY:
				energies.append([tick, row[0]])
	var want_energies := [[0, FILM], [0, MIXED], [0, GRAINS], [1, MIXED]]
	var ok := proof == 2 and found.size() == 2 and elsewhere.is_empty() and scanned > 20 and kinds == {REMOVE: 5, SET_ENERGY: 4} and energies == want_energies
	var msg := "expected the guard to find the two queueing lines of its fixture and, in the %d sources under res://src, the adders' two definitions alone; the scene's edits by kind {0: 5, 1: 4} with the SET_ENERGY edits [tick, cell] = %s; got %d in the fixture, %d finding(s), elsewhere %s, kinds %s, %s" % [
		scanned, str(want_energies), proof, found.size(), str(elsewhere), str(kinds), str(energies)]
	return H.result("queue_holds_no_solute_edit", ok, msg)


static func _test_queue_set_energy_finds_live_particles() -> Dictionary:
	## The bridge cannot queue a SET_ENERGY above 0 for a cell without a
	## live particle (LiqApply._set_energy's assert). The apply forms the
	## edit for a cell that holds an OWNER_LIQUID portion as the passes
	## left it (LiquidBridge._holds_liquid), and a liquid-owned portion is
	## in the world only through the build's merge of particles that
	## stand in that cell; the tick's removes take a key whose portion has
	## left the liquid's ownership in the same breath (a rest re-owns it,
	## a sky cell takes none), so a cell still holding a liquid-owned
	## portion at the apply holds live particles after the removes. Read
	## on the scene: every SET_ENERGY the applies sent names a cell with at
	## least one live particle at the hash point, and the cells a tick's
	## removes emptied were sent none: the sky cell at tick 0, whose five
	## particles all die, and cell 52 at tick 1, whose sand rests whole
	## (its only liquid-owned portion: the vacuity guard, with the four
	## SET_ENERGY edits of queue_holds_no_solute_edit). The live counts are
	## the hash point's, after the boundary's split: at tick 0 cell 50
	## holds its one film, cell 51 four (its water of 200_000, above the
	## spawn amount in a cell of three, split in two) and cell 52 two (the
	## sand's halves). Cell 51 at tick 1 is the edit after an amount edit:
	## its sand dies and the SET_ENERGY lands on the water's two halves and
	## the ash, three live particles. Break: send the SET_ENERGY of every
	## cell an amount edit touched (cell 52's lands on no particle and the
	## twin stops).
	var wrong := PackedStringArray()
	var landed := []
	var emptied := []
	var ticks := _trace()
	for tick in range(ticks.size()):
		var live: Dictionary = ticks[tick]["live"]
		var energy_cells := {}
		for row: Array in ticks[tick]["edits"]:
			if int(row[1]) != SET_ENERGY:
				continue
			energy_cells[int(row[0])] = true
			landed.append([tick, row[0], int(live[int(row[0])])])
			if int(live[int(row[0])]) < 1:
				wrong.append("tick %d: SET_ENERGY %d on cell %d, which holds no live particle" % [tick, int(row[2]), int(row[0])])
		for cell: int in live:
			if int(live[cell]) == 0:
				emptied.append([tick, cell])
				if energy_cells.has(cell):
					wrong.append("tick %d: cell %d was emptied and sent a SET_ENERGY" % [tick, cell])
	var want_landed := [[0, FILM, 1], [0, MIXED, 4], [0, GRAINS, 2], [1, MIXED, 3]]
	var want_emptied := [[0, SKY], [1, GRAINS]]
	var ok := wrong.is_empty() and landed == want_landed and emptied == want_emptied
	var msg := "expected the SET_ENERGY edits [tick, cell, live particles there] = %s and the cells the removes emptied [tick, cell] = %s, none of them sent one; got %s, %s, %d wrong: %s" % [
		str(want_landed), str(want_emptied), str(landed), str(emptied), wrong.size(), "; ".join(wrong)]
	return H.result("queue_set_energy_finds_live_particles", ok, msg)
