class_name TestBridgeWalks
extends RefCounted
## The differential of form F5 of the pass-speed plan's second round
## (design 2026-12-28, section 15): LiquidBridge._form_set_energy, the
## apply's SET_ENERGY walk, with CellWorld.liquid_energy_share written in
## its loop for a cell that is no wall and holds no dissolved portion, and
## the walk of LiquidBridge._form_mask over the chunks written, with
## is_obstacle written in its loop, held to ReferenceBridgeWalks (the
## round's-start text of the two) on the scenes of tests/unit/bridge_walks.gd
## (BridgeWalks: the rest suite's crowd, a gap in it, and the bench, whose
## boundaries are made by hand), and the walk's count
## LiquidBridge.shares_in_place pinned on a scene of its own. And the
## differential of form F1's first half in the build: LiquidBridge._displace,
## the blob's test written in one walk of a cell's slots and its merge
## slots, with GasDisplacement.run's law by arrays behind it, held to
## ReferenceBridgeWalks._displace (the round's-start text calling
## ReferenceGasDisplacement.run) on the crowd and the blob bench of
## tests/unit/bridge_blob_walks.gd (BridgeBlobWalks), and its count
## LiquidBridge.blob_tested pinned on a scene of its own.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")
const W := preload("res://tests/unit/bridge_walks.gd")
const B := preload("res://tests/unit/bridge_blob_walks.gd")

const ONE := FixedMath.FRAC_ONE
## The witnesses of bridge_apply_walks_are_the_reference_walks, in the
## order its list is asserted.
const WITNESSES: PackedStringArray = ["crowd wall", "crowd alone", "crowd plain share", "crowd two liquids", "crowd refused",
	"crowd four slots", "crowd amount edit", "crowd no edit", "crowd gap",
	"bench other's portion dissolved", "bench liquid's portion dissolved", "bench dissolved in a bubble", "bench alone light",
	"bench plain equal", "bench plain zero", "bench plain share", "bench no liquid", "bench alone marked", "bench alone queued",
	"bench alone still", "bench alone once", "bench marked", "bench queued", "bench still", "bench once marked",
	"bench once after", "bench wall asleep", "bench bound", "bench under", "bench unsettled", "bench dissolved powder",
	"bench two powders", "bench first chunk", "bench slots full", "bench after full", "bench corner", "bench late", "bench low",
	"bench unmarked", "bench active", "bench zero chunk", "bench unmarked right", "bench gap", "bench other sleeper",
	"bench stray", "bench gap still", "bench refused plain", "bench refused general", "bench refused alone", "corner sand"]
## The witnesses of bridge_blob_is_the_reference_blob, in the order its
## list is asserted.
const BLOB_WITNESSES: PackedStringArray = ["blob closed with gas", "blob not closed", "blob no gas", "blob overflow", "blob sky",
	"blob wall", "blob empty", "blob body", "blob dissolved", "blob six slots", "blob gas slot of no amount", "blob bubble",
	"blob liquid's floor", "blob one quantum", "blob one quantum overflow", "blob under the floor", "blob bubble first",
	"blob two givers one exit"]
## LiquidBridge.blob_tested behind each step of the blob bench
## (bridge_blob_is_the_reference_blob derives them).
const BLOB_TESTED: Array[int] = [23, 0, 23]


static func run_tests() -> Array:
	return [
		_test_bridge_apply_walks_are_the_reference_walks(),
		_test_bridge_shares_in_place_count(),
		_test_bridge_blob_is_the_reference_blob(),
		_test_bridge_blob_tested_count(),
	]


static func _test_bridge_apply_walks_are_the_reference_walks() -> Dictionary:
	## Form F5 against its reference. Three pairs, each a product tick and a
	## tick whose passes are the references (PassSpeedHelpers.set_references:
	## its bridge a ReferenceBridgeWalks), stepped alike and compared behind
	## every step (BridgeWalks.pair_differs: TestLiquidBridgeRest._differ,
	## the stubs' calls, the product's shares_in_place against the cells
	## BridgeWalks.observed reads off the state, the reference's 0).
	## The crowd (BridgeWalks.crowd), five ticks (TestLiquidBridgeRest._tick).
	## Its witnesses are read off the state at each apply from the cells of
	## the build's list (BridgeWalks.note_crowd), not named by cell: a wall
	## holding liquid (CROWD_WALL is laid water in every readback), which
	## takes the general function (liquid_energy_share itself, with the
	## wall's own fine thermal mass that the loop's two sums leave out); a
	## cell of liquid alone; a plain share, and one with two liquid-owned
	## portions (the lots of water and mercury); a refused energy above 0
	## (CROWD_FULL's first cell refuses the water laid in it); a cell whose
	## four merge slots all carry energy (the lots of five keys); a cell the
	## batch sent an amount edit for, and one it sent no edit for.
	## The crowd with a gap: the same crowd, ticks 0 and 1, then three ticks
	## with no solver (TestLiquidBridgeRest._away, sand ONE painted as
	## powder into (4, 11) in the first), then ticks 3 and 4: the build of
	## tick 3 finds the sleeper three ticks on (_gapped, "crowd gap"), so
	## that apply walks every cell. Behind the ticks with no solver the
	## counts are not compared (no apply ran: pair_differs' `counted`).
	## The bench (BridgeWalks.bench, BridgeWalks.bench_step: ten steps), for
	## what the crowd does not hold, each witness read off the state at the
	## apply (BridgeWalks.note_bench): the cells the readbacks name, in chunk
	## 3, one of each kind the walk tells apart (a dissolved portion of
	## another owner, of the liquid, in a bubble; liquid alone of fine mass
	## 0; a plain share whose liquid is the whole fine mass, whose whole
	## fine mass is 0, and below it; a cell of the list with no liquid; and
	## liquid alone of mass above 0 four times), each at every step; an
	## amount edit queued for C_MARKED (sent, then its SET_ENERGY at the
	## merge's figure, which only the edit's mark sends), first in the
	## queue at step 0 and behind a SET_ENERGY queued for C_QUEUED at every
	## later step (C_QUEUED's sent once: the walk adds none beside it);
	## C_ONCE's amount edit at step 0 alone, last in the queue (its
	## SET_ENERGY then, none at the steps behind it: the marks are cleared
	## at each walk); C_STILL's four slot energies, each above 0 and no two
	## alike, summed to its figure, so that no edit is sent; a refused
	## energy above 0 on each of the three ways the walk adds to it
	## (BridgeWalks.REFUSED: each cell is filled before the build with five
	## portions of other owners, so that the build enters the readback's
	## water into the sixth slot and refuses its mercury; behind the
	## begin_tick R_PLAIN holds water and air, no wall and no solvent word,
	## and takes the loop's share; R_GENERAL holds sand dissolved in its
	## air, a solvent word, and takes the general function; R_ALONE holds
	## water alone, of fine mass above 0, and takes the energy); and the
	## mask's walks: step 0,
	## the first apply, every cell walked, the wall B_WALL in chunk 4,
	## asleep; step 1, powder laid before the begin_tick in chunks 0, 1 and 2
	## (every chunk active), at the bound POWDER_SOLID_Q and one under it,
	## unsettled, beside a dissolved portion, in two portions, in the last
	## row of chunk 0, and the two cells B_FULL (six slots, its last
	## undissolved sand) and B_AFTER (its first slot undissolved sand) side
	## by side, each under the bound; step 2, settled sand behind the
	## begin_tick in chunk 7 (its last column and last row), chunk 1 (its
	## first column) and chunk 4 (its first row), each of the last two marked
	## and not active with chunk 0 neither, and three cells written with no
	## mark beside chunks 1 and 4 (their entries 0); step 4, sand before the
	## begin_tick in chunk 2, active and not marked, chunk 0 neither; step 5,
	## sand marked in chunk 0 and a cell with no mark beside it in chunk 1;
	## step 6, a gap with sand laid in it (_gapped: every cell walked); step
	## 7, sand marked and the apply handed another sleeper (every cell
	## walked); step 8, liquid laid by hand in a cell outside the build's
	## list (C_STRAY, which the walk does not take); step 9, a gap with
	## nothing laid (every cell walked, no entry changed, no upload).
	## Water's heat capacity is doubled in both ticks' props behind step 7
	## (BridgeWalks.raise_heat_capacity), so the walk of step 8 reads the
	## column as it stands at that apply (_fine_tables at the head of every
	## walk, R2-L9).
	## Then the corner scene (BridgeWalks.corner, 24 by 24), two steps: the
	## first apply, then settled sand laid in CORNER, the last column and
	## last row of the middle chunk, its chunk alone flagged, so that a
	## chunk walk that leaves out a chunk's last column or last row misses
	## it.
	## Two of the bench's states are outside the design (BridgeWalks'
	## header): the cells written with no mark (step 2 and step 5), which
	## hold the chunk walk's chunk test never true and its four bounds
	## loosened by a row or a column (rows 7-234, 7-245, 7-247, 7-253 and
	## 7-255 of the task's accounting), and C_STRAY (step 8), which holds
	## the SET_ENERGY walk over every cell in place of the build's list (row
	## 7-39). Each of those forms is equivalent to the text on every state a
	## tick can reach: an entry in a chunk with no flag already holds
	## is_obstacle's figure (every write marks its chunk), and a cell off
	## the build's list holds no liquid (only a build enters liquid).
	## Asserts: no difference behind any step, and WITNESSES seen, each
	## once at the least, as an exact list.
	## Break: LiquidBridge._form_set_energy forming a portion's fine
	## thermal mass without its low term (amt * _fine_hi[sub] alone): 20
	## differences, the first "crowd tick 0: edits sent".
	var differ := PackedStringArray()
	var seen := {}
	var a := {"tick": W.crowd(false), "owes": false}
	var b := {"tick": W.crowd(true), "owes": false}
	for n in range(5):
		TestLiquidBridgeRest._tick(a)
		TestLiquidBridgeRest._tick(b)
		W.note_crowd(a["tick"], seen)
		differ.append_array(W.pair_differs(a["tick"], b["tick"], "crowd tick %d" % n))
	var ga := {"tick": W.crowd(false), "owes": false}
	var gb := {"tick": W.crowd(true), "owes": false}
	for n in range(5):
		for state: Dictionary in [ga, gb]:
			if n == 2:
				var t: CellTick = state["tick"]
				TestLiquidBridgeRest._away(state, 3, {"type": "paint", "cell": t.world.idx(4, 11), "substance": H.SAND,
					"amount": ONE, "owner": CellWorld.OWNER_POWDER})
			else:
				TestLiquidBridgeRest._tick(state)
		if n == 3 and bool((ga["tick"] as CellTick).bridge.get("_gapped")):
			seen["crowd gap"] = true
		differ.append_array(W.pair_differs(ga["tick"], gb["tick"], "crowd with a gap, step %d" % n, n != 2))
	var pa := W.bench(false)
	var pb := W.bench(true)
	for n in range(W.BENCH_STEPS):
		var before := W.uploads(pa)
		W.bench_step(pa, n)
		W.bench_step(pb, n)
		if n == 7:
			W.raise_heat_capacity(pa)
			W.raise_heat_capacity(pb)
		W.note_bench(pa, n, before, seen)
		differ.append_array(W.pair_differs(pa, pb, "bench step %d" % n))
	var ka := W.corner(false)
	var kb := W.corner(true)
	for n in range(2):
		W.corner_step(ka, n)
		W.corner_step(kb, n)
		if n == 1 and W.corner_seen(ka):
			seen["corner sand"] = true
		differ.append_array(W.pair_differs(ka, kb, "corner step %d" % n))
	var got: Array[int] = []
	var missing := PackedStringArray()
	for name in WITNESSES:
		got.append(1 if seen.has(name) else 0)
		if not seen.has(name):
			missing.append(name)
	var ones: Array[int] = []
	ones.resize(WITNESSES.size())
	ones.fill(1)
	var ok := differ.is_empty() and got == ones
	var msg := "expected no difference behind any step and every witness seen (%d); got %d difference(s): %s; witnesses %s, missing %s" % [
		WITNESSES.size(), differ.size(), "; ".join(differ.slice(0, 4)), str(got), str(missing)]
	return H.result("bridge_apply_walks_are_the_reference_walks", ok, msg)


static func _test_bridge_shares_in_place_count() -> Dictionary:
	## The count of form F5 (R2-L5): LiquidBridge.shares_in_place, the cells
	## of the last apply whose share _form_set_energy formed in its loop.
	## Scene (BridgeWalks.count_scene): an 8 by 8 ring world full of air at
	## ambient under a stub with one readback laid, one tick (run_tick).
	## The build enters the merge's water into five cells: water ONE / 2 into
	## each cell of COUNT_HALF and into COUNT_DISSOLVED, water ONE into
	## COUNT_WHOLE. A cell's room is ONE less its room-taking portions, and
	## gas takes none (CellWorld.is_room_taking), so a cell of air ONE has
	## room ONE: half a cell of water leaves it ONE / 2 > 0, the merge does
	## not close the cell (_closes: room less the merge's room-taking sum
	## at 0 or less), no blob holds it and it keeps its air; a whole cell
	## of water leaves 0, the merge closes COUNT_WHOLE (its liquid ONE at or
	## above LIQ_MIN_Q), and the displacement law (keep 0) moves its air out.
	## Asserted behind the tick: count 2 (water and air) in each cell of
	## COUNT_HALF, count 1 (water) in COUNT_WHOLE, count 3 in
	## COUNT_DISSOLVED with a portion whose solvent word is not -1, and the
	## five cells the bridge's list. The walk then takes, cell by cell:
	## COUNT_HALF's three, no wall, a portion of another owner (the air), no
	## solvent word: the loop's share, three counted; COUNT_WHOLE, liquid
	## alone: the alone path, not counted; COUNT_DISSOLVED, the dissolved
	## sand's solvent word: the general function, not counted. So
	## shares_in_place == 3. A ReferenceBridgeWalks (its _form_set_energy
	## the round's-start text, which writes no count) reads 0.
	## Break: shares_in_place counted on the alone path as well (4).
	var t := W.count_scene(false)
	var ref := W.count_scene(true)
	t.run_tick()
	ref.run_tick()
	var w := t.world
	var counts: Array[int] = []
	for cell in W.COUNT_HALF:
		counts.append(w.count[cell])
	counts.append_array([w.count[W.COUNT_WHOLE], w.count[W.COUNT_DISSOLVED]])
	var dissolved := false
	for s in range(w.count[W.COUNT_DISSOLVED]):
		if w.solvent[W.COUNT_DISSOLVED * CellWorld.SLOTS + s] != -1:
			dissolved = true
	var cells := W.listed(t)
	var want: Array[int] = [W.COUNT_HALF[0], W.COUNT_HALF[1], W.COUNT_HALF[2], W.COUNT_WHOLE, W.COUNT_DISSOLVED]
	want.sort()
	var listed: Array[int] = []
	for cell in cells:
		listed.append(cell)
	var ok: bool = (counts == [2, 2, 2, 1, 3] and dissolved and listed == want and t.bridge.shares_in_place == 3
		and ref.bridge.shares_in_place == 0 and ref.bridge is ReferenceBridgeWalks)
	var msg := "expected counts [2, 2, 2, 1, 3], a dissolved portion, the list %s, shares_in_place 3 and the reference's 0; got %s, %s, %s, %d and %d" % [
		str(want), str(counts), str(dissolved), str(listed), t.bridge.shares_in_place, ref.bridge.shares_in_place]
	return H.result("bridge_shares_in_place_count", ok, msg)


static func _test_bridge_blob_is_the_reference_blob() -> Dictionary:
	## Form F1's first half in the build against its reference: the blob of
	## step 2 (LiquidBridge._displace: CellWorld.gas_quantity, CellWorld.room
	## and LiquidBridge._closes written in one walk of a cell's slots and its
	## merge slots for a build whose readback has no overflow entry, the
	## displacement law by arrays) held to ReferenceBridgeWalks (its
	## _displace the round's-start text calling ReferenceGasDisplacement.run).
	## Two pairs, each a product tick and a tick of references
	## (PassSpeedHelpers.set_references), stepped alike and compared behind
	## every step by TestLiquidBridgeRest._differ (BridgeWalks.pair_differs,
	## with the stubs' calls and Task 7's count), the reference's blob_tested
	## 0 behind every step and its bridge a ReferenceBridgeWalks.
	## The crowd (BridgeWalks.crowd), five ticks (TestLiquidBridgeRest._tick),
	## as bridge_apply_walks_are_the_reference_walks runs it.
	## The blob bench (BridgeBlobWalks: the header lays every cell, the
	## figure behind each and the merge), three steps, each the cells laid
	## (lay_cells) and a boundary (BridgeWalks.boundary) on readback A, B
	## and A. Behind each step the product's blob_tested is BLOB_TESTED[n]:
	## at steps 0 and 2 (readback A, no overflow entry) the walk tests every
	## cell of the build's list that holds a portion and is no wall. The list
	## is the twenty-five cells NAMED: at step 0 no cell holds liquid (the
	## first build walks every cell for it and finds none) and the readback
	## names the twenty-five; at step 2 the cells step 1's build left liquid
	## are among them (no other cell is named, and a merge enters no cell it
	## does not name) and the hand has emptied them of it. Of the
	## twenty-five, C_WALL is a wall and C_EMPTY holds no portion; the
	## twenty-three others hold at least one portion each (the header): 23. At step 1 (readback B, one
	## overflow entry) every cell goes to LiquidBridge._closes and none is
	## counted: 0. BridgeBlobWalks.observed reads the same off the state
	## before each build, and the test asserts it equal as well.
	## Witnesses, read off the state before each build of the bench and the
	## readback the stub hands at it (BridgeBlobWalks.note), by the law
	## functions, as an exact list (BLOB_WITNESSES): a cell of the list with
	## no gas that the merge closes (C_DRY, C_ZERO); one holding gas that the
	## merge does not close (C_OPEN and others); one with an overflow entry,
	## holding gas, that closes (C_OVER under readback B, tested by
	## LiquidBridge._closes itself); one closed and holding gas in a build
	## with no overflow entry (C_CLOSED and others); a sky cell holding gas
	## that the merge would fill (C_SKY, never closed); and a wall holding gas
	## that the merge would fill were it open (C_WALL), a cell with no portion
	## (C_EMPTY), a cell closed by its body's coverage (C_BODY), a cell left
	## open by a dissolved portion's taking no room (C_DISSOLVED), a cell of
	## six portions closed (C_SIX), a gas slot of no amount (C_ZERO and
	## C_LAST_ZERO, at step 0), a bubble in the merge (C_BUBBLE), a cell
	## closed at the liquid's floor LIQ_MIN_Q (C_FLOOR), a cell closed with
	## one quantum of gas in a build with no overflow entry and in one with
	## (C_QUANTUM), a cell whose room closes and whose liquid stands one
	## quantum under the floor (C_UNDER), and a cell whose merge's first slot
	## is a bubble and a later one liquid (C_BUBBLE_FIRST), and two closed
	## cells holding two gases beside one exit that holds neither
	## (C_GIVE_AIR, C_GIVE_STEAM, C_TAKER: the order of the blob's cells
	## within a distance shows in the order of the exit's slots).
	## Laid by hand and not claimed reachable (BridgeBlobWalks' header):
	## C_DISSOLVED's dissolved sand (no writer under src dissolves a
	## portion), the gas slots of no amount of C_ZERO and C_LAST_ZERO (a
	## build's step 1 compacts them away from the second build on) and
	## C_WALL's air (a wall holding a portion).
	## Asserts: no difference behind any step, the counts as above, and
	## BLOB_WITNESSES seen, each once at the least, as an exact list.
	## Break: LiquidBridge._displace's room leaving out a body's coverage:
	## the blob bench differs behind its three steps (behind step 0 by the
	## world's hash, substance, amount, owner, count and energy among
	## others).
	var differ := PackedStringArray()
	var a := {"tick": W.crowd(false), "owes": false}
	var b := {"tick": W.crowd(true), "owes": false}
	for n in range(5):
		TestLiquidBridgeRest._tick(a)
		TestLiquidBridgeRest._tick(b)
		differ.append_array(_blob_pair(a["tick"], b["tick"], "crowd tick %d" % n, -1))
	var seen := {}
	var pa := B.bench(false)
	var pb := B.bench(true)
	var observed: Array[int] = []
	for n in range(B.STEPS):
		B.lay_cells(pa)
		B.lay_cells(pb)
		B.note(pa, n, seen)
		observed.append(B.observed(pa, (pa.solver as StubLiquidSolver).laid[n]))
		W.boundary(pa, Callable(), Callable())
		W.boundary(pb, Callable(), Callable())
		differ.append_array(_blob_pair(pa, pb, "blob bench step %d" % n, BLOB_TESTED[n]))
	var got: Array[int] = []
	var missing := PackedStringArray()
	for name in BLOB_WITNESSES:
		got.append(1 if seen.has(name) else 0)
		if not seen.has(name):
			missing.append(name)
	var ones: Array[int] = []
	ones.resize(BLOB_WITNESSES.size())
	ones.fill(1)
	var ok := differ.is_empty() and got == ones and observed == BLOB_TESTED
	var msg := "expected no difference behind any step, blob_tested %s observed, and every witness seen (%d); got %d difference(s): %s; observed %s; witnesses %s, missing %s" % [
		str(BLOB_TESTED), BLOB_WITNESSES.size(), differ.size(), "; ".join(differ.slice(0, 4)), str(observed), str(got), str(missing)]
	return H.result("bridge_blob_is_the_reference_blob", ok, msg)


static func _blob_pair(a: CellTick, b: CellTick, step: String, tested: int) -> PackedStringArray:
	## BridgeWalks.pair_differs, and the counts of form F1's first half: the
	## reference's blob_tested 0 with its bridge a ReferenceBridgeWalks,
	## and, where `tested` is not -1, the product's equal to it.
	var lines := W.pair_differs(a, b, step)
	var names := PackedStringArray()
	if tested != -1 and a.bridge.blob_tested != tested:
		names.append("blob_tested %d against %d" % [a.bridge.blob_tested, tested])
	if b.bridge.blob_tested != 0 or not (b.bridge is ReferenceBridgeWalks):
		names.append("the reference's blob_tested %d (a ReferenceBridgeWalks: %s)" % [b.bridge.blob_tested, str(b.bridge is ReferenceBridgeWalks)])
	if not names.is_empty():
		lines.append("%s: %s" % [step, ", ".join(names)])
	return lines


static func _test_bridge_blob_tested_count() -> Dictionary:
	## The count of form F1's first half (R2-L5): LiquidBridge.blob_tested,
	## the cells of the last build whose blob test _displace made in its
	## loop: a cell of the build's list that holds a portion and is no wall,
	## in a build whose readback has no overflow entry. Scene
	## (BridgeBlobWalks.count_scene): BridgeWalks.count_scene's 8 by 8 ring
	## world full of air at ambient, its five cells and its readback (water
	## ONE / 2 into each cell of COUNT_HALF and into COUNT_DISSOLVED, water
	## ONE into COUNT_WHOLE), and three cells more named by the readback: the
	## ring's wall COUNT_WALL holding air ONE / 4 laid by hand (water ONE / 2),
	## COUNT_EMPTY emptied of its air (water ONE / 2), COUNT_DRY holding sand
	## ONE / 2 alone (water ONE / 4); a second readback, the first's merge and
	## an overflow entry of water ONE / 2 in COUNT_WHOLE. Two ticks
	## (run_tick); the build of each is made (the readback is another object
	## at each). Asserted before the first tick: COUNT_WALL a wall with one
	## portion, COUNT_EMPTY no portion, COUNT_DRY one portion and no gas.
	## The first build's list: no cell holds liquid (the build walks every
	## cell for it and finds none), so it is the eight cells the readback
	## names. Of them COUNT_HALF's three, COUNT_WHOLE and COUNT_DISSOLVED hold
	## air (and the last its dissolved sand) and COUNT_DRY its sand, none a
	## wall: six tested, each before its gas test (COUNT_DRY has no gas and
	## counts); COUNT_WALL holds a portion and is a wall, COUNT_EMPTY holds
	## none: not tested. So blob_tested == 6 behind the first tick, among
	## them the brief's "fourth laid cell that the merge fills whole over its
	## air", COUNT_WHOLE: its air ONE less no room-taking portion is room ONE,
	## less the merge's ONE is 0, its liquid ONE at or above LIQ_MIN_Q: it
	## closes, holds gas and joins the blob, and the law (keep 0) moves its
	## air out, so that behind the tick it holds the water alone (count 1).
	## The second build's readback has an overflow entry: every cell of its
	## list goes to LiquidBridge._closes and none is tested: blob_tested == 0
	## (the build is made: rested false). A ReferenceBridgeWalks (its
	## _displace the round's-start text, which writes no count) reads 0
	## behind each.
	## Break: blob_tested counted before the cell's first test (a wall and a
	## cell with no portion counted as well): 8 then 8 against 6 then 0.
	var t := B.count_scene(false)
	var ref := B.count_scene(true)
	var w := t.world
	var laid := (w.mask[B.COUNT_WALL] == CellWorld.MASK_WALL and w.count[B.COUNT_WALL] == 1 and w.count[B.COUNT_EMPTY] == 0
		and w.count[B.COUNT_DRY] == 1 and w.gas_quantity(B.COUNT_DRY) == 0)
	t.run_tick()
	ref.run_tick()
	var first := t.bridge.blob_tested
	var ref_first := ref.bridge.blob_tested
	var whole := w.count[W.COUNT_WHOLE]
	t.run_tick()
	ref.run_tick()
	var second := t.bridge.blob_tested
	var ref_second := ref.bridge.blob_tested
	var ok: bool = (laid and first == 6 and whole == 1 and second == 0 and not t.bridge.rested and ref_first == 0
		and ref_second == 0 and ref.bridge is ReferenceBridgeWalks)
	var msg := "expected the cells laid, blob_tested 6 then 0 (the second build made), COUNT_WHOLE count 1 behind the first tick and the reference's 0 and 0; got laid %s, %d then %d (rested %s), count %d, the reference's %d and %d" % [
		str(laid), first, second, str(t.bridge.rested), whole, ref_first, ref_second]
	return H.result("bridge_blob_tested_count", ok, msg)
