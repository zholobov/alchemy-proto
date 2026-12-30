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
## LiquidBridge.blob_tested pinned on a scene of its own. And the
## differential of form F1's second half in the build: step 3's two direct
## entries written in LiquidBridge.build's loop and step 1's drop written
## in LiquidBridge._drop_and_list's walk of the bridge's list, held to
## ReferenceBridgeWalks.build, _drop_and_list and _enter_alone (the
## round's-start text of the three) on the crowd, seven rooms and the
## scenes of tests/unit/bridge_build_walks.gd (BridgeBuildWalks: the
## bench, the lone cell, the trio and the scene apart), and the three
## counts LiquidBridge.entered_alone, entered_open and dropped_in_place
## pinned on the scene of rest_direct_paths_write_the_worlds_own_words.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")
const W := preload("res://tests/unit/bridge_walks.gd")
const B := preload("res://tests/unit/bridge_blob_walks.gd")
const G := preload("res://tests/unit/bridge_build_walks.gd")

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
## The witnesses of bridge_build_walks_are_the_reference_walks, in the
## order its list is asserted.
const BUILD_WITNESSES: PackedStringArray = ["crowd: the list not known", "crowd: alone", "crowd: open", "crowd: general: wall",
	"crowd: general: sky", "crowd: general: escaped", "crowd: general: overflow", "crowd: general: no room", "crowd: drop: wall",
	"crowd: drop: alone", "crowd: drop: share", "crowd: general: escaped, else open", "crowd: general: escaped, else alone",
	"crowd: alone, a substance twice", "crowd: general: an overflow entry and no slot", "crowd: drop: six portions",
	"crowd: drop: a liquid portion before another's", "crowd: drop: behind a cell of six portions, a share",
	"crowd: drop: behind a cell of six portions, liquid alone", "crowd: drop: five portions kept beside one liquid",
	"crowd: open beside its own substance under another owner", "crowd: open, no slot in use",
	"crowd: open, no slot in use, behind a cell that holds liquid", "crowd: open, the last free slot taken",
	"crowd: alone, no slot in use", "crowd: general: one slot short", "crowd: alone, an energy in the cell",
	"crowd: open, behind a cell of four merge slots", "crowd: open, before a cell the merge names",
	"crowd: alone, before a cell the merge names", "crowd: alone, behind a cell of four merge slots",
	"crowd: alone, a substance twice in two slots running", "five keys: general: overflow", "five keys: the list not known",
	"five keys: drop: share", "five keys: drop: six portions", "five keys: open", "five keys: drop: no liquid",
	"five keys: open, before a cell the merge names", "no amount: general: no amount", "no amount: the list not known",
	"sky: general: sky", "sky: the list not known", "full cell: general: no room", "full cell: the list not known",
	"full cell: general: one slot short", "full cell: open", "full cell: drop: share",
	"full cell: drop: behind a cell of six portions, a share", "full cell: open, before a cell the merge names",
	"full cell with steam: general: no room", "full cell with steam: the list not known", "full cell with steam: general: one slot short",
	"full cell with steam: open", "full cell with steam: drop: share",
	"full cell with steam: drop: behind a cell of six portions, a share", "full cell with steam: open, before a cell the merge names",
	"hand room: alone", "hand room: drop: alone", "hand room: the list not known", "hand room anew: the list not known",
	"hand room anew: alone", "hand room anew: drop: alone", "bench: the list not known", "bench: alone", "bench: alone, no slot in use",
	"bench: alone, four portions", "bench: alone, a substance twice", "bench: alone at the bound", "bench: alone, an energy in the cell",
	"bench: open", "bench: open, no portion and a fill above the bound", "bench: open, no slot in use",
	"bench: open, the last free slot taken", "bench: open, a substance twice", "bench: open beside its own substance under another owner",
	"bench: open at the bound", "bench: open, a portion above the bound", "bench: open, then the compaction",
	"bench: open, the last slot of no amount", "bench: open, a solvent word held", "bench: general: wall", "bench: general: sky",
	"bench: general: escaped", "bench: general: escaped, else alone", "bench: general: escaped, else open", "bench: general: overflow",
	"bench: general: no amount", "bench: general: no amount in a later slot", "bench: general: no room", "bench: general: one slot short",
	"bench: drop: wall", "bench: drop: dissolved", "bench: drop: alone", "bench: drop: alone light", "bench: drop: share",
	"bench: drop: share equal", "bench: drop: share of no mass", "bench: drop: no liquid", "bench: drop: no liquid, a slot of no amount",
	"bench: drop: a liquid portion before another's", "bench: drop: six portions", "bench: no mark, Q_SAME", "bench: no mark, Q_ORDER",
	"bench: no mark, Q_OPEN_SAME", "bench: no mark, Q_SKY", "bench: marked, Q_ENERGY", "bench: marked, Q_COUNT",
	"bench: marked, Q_SUBSTANCE", "bench: marked, Q_AMOUNT", "bench: marked, Q_SLOT", "bench: marked, Q_SLOT_SUB",
	"bench: marked, Q_OPEN_AMOUNT", "bench: marked, Q_NIL", "bench: alone, a solvent word in a slot it writes",
	"bench: open, a solvent word in the slot it writes", "bench: drop: a solvent word behind the portions, alone",
	"bench: drop: a solvent word behind the portions, share", "bench: drop: a solvent word behind the portions, no liquid",
	"bench: drop: behind a cell of six portions, liquid alone", "bench: drop: behind a cell of six portions, a share",
	"bench: drop: five portions kept beside one liquid", "bench: open, no portion and a substance twice",
	"bench: open, a substance twice behind a solvent word in the first slot", "bench: general: an overflow entry and no slot",
	"bench: open, no slot in use, behind a cell that holds liquid", "bench: open, its one slot of no amount", "bench: no mark, C_FIRST",
	"bench: marked, Q_GONE", "bench: alone, before a cell the merge names", "bench: alone, a substance twice in two slots running",
	"bench: open, behind a cell of four merge slots", "bench: open, before a cell the merge names",
	"bench: alone, behind a cell of four merge slots", "bench: alone at the bound, behind a cell of four merge slots",
	"bench: open, a substance twice in two slots running", "bench: drop: alone, six portions",
	"bench: open, no slot in use and every portion with a solvent word", "bench: marked, Q_CARRIED, by its carried row alone",
	"bench: marked, Q_ESCAPED, by its escaped entry alone", "bench: marked, Q_CLOSED, by the displacement alone",
	"bench: marked, Q_FULL, by the general functions' mark alone", "lone: the list not known", "lone: open", "lone: drop: share",
	"lone: the one fill summed, in the cell of the build before", "trio: the list not known", "trio: alone", "trio: drop: alone",
	"trio: marked, T_SUB", "trio: marked, T_AMT", "trio: no mark, T_FIRST", "trio: a gap before the build", "apart: the list not known",
	"apart: alone", "apart: general: overflow", "apart: general: an overflow entry and no slot", "apart: open",
	"apart: open, a substance twice", "apart: a join at a slot whose word in the first cell is not -1", "apart: drop: alone",
	"apart: drop: a solvent word behind the portions, alone", "apart: drop: share", "apart: alone, no slot in use",
	"apart: listed by an overflow entry alone, the first cell of the index",
	"apart: listed by an overflow entry alone, the last cell of the index"]


static func run_tests() -> Array:
	return [
		_test_bridge_apply_walks_are_the_reference_walks(),
		_test_bridge_shares_in_place_count(),
		_test_bridge_blob_is_the_reference_blob(),
		_test_bridge_blob_tested_count(),
		_test_bridge_build_walks_are_the_reference_walks(),
		_test_bridge_build_paths_count(),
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
	## States outside the design, laid by hand (BridgeBlobWalks' header
	## says why no tick reaches each, where it lays it): C_DISSOLVED's
	## dissolved sand (no writer under src dissolves a portion), which
	## holds rows 8-858, 8-859 and 8-869 (the solvent test read at k, at
	## base, always true); C_ZERO's gas slot of no amount (every writer
	## that empties a portion compacts its cell), which holds rows 8-857
	## (the gas sum read at the cell's first slot) and 8-867 (a slot of
	## amount 0 counted as 1); C_LAST_ZERO's (the same), which holds no row
	## by itself; and C_WALL's air and the merge's water in it (no writer
	## puts a portion in a wall), which holds row 8-824 (the wall test
	## always false). On a tick's states each of those rows is the text's
	## result, so a later change that keeps every reachable result and
	## fails here fails on one of these states: the header says which.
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
	## cell with no portion counted as well; row 8-936 of Task 8's
	## accounting): 8 then 8 against 6 then 0. And the brief's break, the
	## wall test always false (row 8-824): COUNT_WALL is tested as an open
	## cell, 7 then 0 against 6 then 0 (COUNT_WALL, a wall holding a
	## portion, is a state outside the design: BridgeBlobWalks' count
	## scene).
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


static func _test_bridge_build_walks_are_the_reference_walks() -> Dictionary:
	## Form F1's second half in the build against its reference: step 3's
	## two direct entries (LiquidBridge.build: an open cell with no escaped
	## and no overflow entry whose merge slots in use each hold an amount
	## above 0 is entered in the loop, by the first path where it holds no
	## portion and its slots' sum is at or under CellWorld.PORTION_MAX_Q,
	## by the second where its portions and its slots in use fit
	## CellWorld.SLOTS) and step 1's drop written in the walk of the
	## bridge's list (LiquidBridge._drop_and_list: a cell that is no wall
	## and holds no solvent word), held to ReferenceBridgeWalks, whose
	## build, _drop_and_list and _enter_alone are the round's-start text:
	## every cell dropped by LiquidBridge._drop_liquid and entered by
	## _enter_alone or the general functions.
	## Pairs, each a product tick and an observed tick of references
	## (BridgeBuildWalks.observe: PassSpeedHelpers.set_references and an
	## ObservedBridgeBuild, the reference's build with a reader at three
	## places), stepped alike and compared behind every step by
	## BridgeBuildWalks.pair_differs: TestLiquidBridgeRest._differ
	## (everything a tick leaves, its messages among it), the stubs'
	## calls, the bridge's scratch, measures and the words its build's
	## head writes (bridges_differ), the two objects the head keeps, each
	## against its own tick's, the product's three counts against what the
	## observer read off the state at that build, the reference's counts
	## 0 with its bridge a ReferenceBridgeWalks, and the observer's word
	## for the first path against what the reference's _enter_alone
	## answered.
	## The crowd (BridgeWalks.crowd against the rest suite's crowd,
	## observed), five ticks, as bridge_apply_walks_are_the_reference_walks
	## runs it.
	## Seven rooms (BridgeBuildWalks.ROOMS, room()), each for the ticks
	## of the rest suite's own row (ROOM_TICKS): six of the rest suite's,
	## each by its maker, _five_keys (a fifth substance: an overflow
	## entry), _nil_room (a slot of no amount), _sky_drop (a sky cell),
	## _full_cell without and with escaped steam (no free slot),
	## _hand_room(mode, true) (the brief's "a fill at the bound": its
	## bound is the particle pool's, and the room's one cell of water ONE
	## rests, so its pair shows a build that rests; the fill at the
	## portion's bound stands in the bench, C_BOUND and C_AT); and the
	## hand room again with a second readback laid, so that every build
	## of it is made and the spawn entries the full pool refused are
	## handed again on a built readback.
	## The bench (BridgeBuildWalks: the header lays every cell, what the
	## hand does before each build and the two readbacks), six boundaries
	## made by hand (bench_step); behind each, beside pair_differs, the
	## build's messages and the sleeper's marks behind the build compared
	## (noted_differ).
	## The lone cell (BridgeBuildWalks.lone), LONE_STEPS boundaries made by
	## hand (boundary): one cell, the world's first, entered by the second
	## path at every build, the one fill each build sums.
	## The trio (BridgeBuildWalks.trio), TRIO_STEPS boundaries: three
	## cells, one a chunk, entered by the first path at every build; one
	## changes its substance and one its amount from build to build, to
	## the substance and the amount the world's first slot holds, and a
	## tick with no build (gap) stands before the build of step TRIO_GAP.
	## The scene apart (BridgeBuildWalks.apart), APART_STEPS boundaries:
	## four cells, each a state no tick can reach that the bench cannot
	## hold.
	## Witnesses (BUILD_WITNESSES, an exact list: each seen once at the
	## least, and no witness seen that the list does not hold), each led
	## by its scene: what the observer read at each build (read_drops,
	## read_entry: the kind of each drop, the way of each entry, the
	## reasons that send a cell to the general functions, and the states
	## the header names, such as "open, no portion and a fill above the
	## bound" or "drop: five portions kept beside one liquid"), the marks
	## behind the bench's builds (note_marks: "bench: no mark, <cell>" and
	## "bench: marked, <cell>" for the cells of chunk rows 0, 2 and 3),
	## for the lone cell "the one fill summed, in the cell of the build
	## before", the trio's marks and its gap (note_trio) and the scene
	## apart's three (note_apart).
	## States no tick can reach (the helper's header names each beside
	## its cell by its class, says why from the texts of both sides of the
	## bridge, and lists the rows of the task's mutation table each class
	## holds): [dissolved], [stale] and [dangling] (a solvent word other
	## than -1: no statement under src writes one into a world that holds
	## none), [zero] (a portion of amount 0 held at a build: every pass
	## compacts the cell an amount left), [nil], [twice], [order],
	## [over-only] and [over-order] (the merge lays a cell's keys once
	## each, in id order, from the first slot on, with amounts above 0,
	## and an overflow entry behind four slots alone, cell by cell),
	## [spigot] (the spigot's energy with no amount), [held] (a held
	## readback behind an apply that handed spawn entries: the hand room
	## from its tick 7 on) and [apart] (the scene apart). The crowd and
	## the rooms hold states of these classes too: the crowd names a
	## substance twice among a cell's slots and overflow entries
	## ([twice]), gives a cell with no slot an overflow entry
	## ([over-only]) and reverses its overflow list at odd ticks
	## ([over-order]), and _nil_room lays a slot of no amount ([nil]).
	## The task's report proves each row seen on such states alone
	## equivalent on every state a tick can reach.
	## The rows of the task's mutation table that the differential sees
	## on a class's states and on no state a tick can reach (a row under
	## two classes is seen on either alone): [apart] 9-547, 9-550, 9-553,
	## 9-554, 9-555, 9-556, 9-558, 9-566, 9-567, 9-568, 9-914, 9-1010,
	## 9-1329, 9-1332, 9-1333, 9-1360, 9-1361, 9-1370, 9-1373, 9-1424,
	## 9-1425, 9-1430, 9-1529; [dissolved] 9-578; [twice] 9-1, 9-433,
	## 9-439, 9-441, 9-443, 9-446, 9-447, 9-448, 9-468, 9-540, 9-547,
	## 9-550, 9-553, 9-554, 9-555, 9-556, 9-558, 9-562, 9-566, 9-567,
	## 9-568, 9-569, 9-570, 9-597, 9-626, 9-627, 9-1407, 9-1408, 9-1425,
	## 9-1426; [order] 9-496, 9-504; [nil] 9-366, 9-367, 9-369, 9-370,
	## 9-402, 9-512, 9-720, 9-721; [stale] 9-220, 9-457, 9-459, 9-578,
	## 9-580, 9-811, 9-914, 9-1010, 9-1123, 9-1125, 9-1127, 9-1203,
	## 9-1233, 9-1238, 9-1413, 9-1430, 9-1513, 9-1529, 9-1564; [dangling]
	## 9-5, 9-640, 9-642, 9-644, 9-645, 9-647, 9-649, 9-650, 9-667,
	## 9-1434; [zero] 9-5, 9-633, 9-635, 9-637, 9-639, 9-643, 9-645,
	## 9-647, 9-649, 9-650, 9-667, 9-1124, 9-1126, 9-1433; [over-only]
	## 9-1329, 9-1332, 9-1333, 9-1370, 9-1373; [over-order] none;
	## [spigot] 9-136; [held] none; [dissolved+twice] 9-559.
	## Break: the second path taking a cell whose slots would not all fit
	## (`held + used <= CellWorld.SLOTS + 1` in LiquidBridge.build's
	## second condition): 27 difference(s), the first behind crowd tick
	## 1, where the product's counts read [30, 106, 121] against the
	## observer's [30, 105, 121] (a cell of seven portions, the seventh
	## in the next cell's first slot), and the run is invalid by its
	## script errors (CellWorld.compact's index out of bounds on that
	## cell, and the next build's assert that no liquid-owned portion
	## stands behind step 1).
	var differ := PackedStringArray()
	var seen := {}
	var a := {"tick": W.crowd(false), "owes": false}
	var b := {"tick": G.observe(TestLiquidBridgeRest._crowd(TestLiquidBridgeRest.FAST)), "owes": false}
	for n in range(5):
		TestLiquidBridgeRest._tick(a)
		TestLiquidBridgeRest._tick(b)
		G.note(b["tick"], "crowd", seen)
		differ.append_array(G.pair_differs(a["tick"], b["tick"], "crowd tick %d" % n))
	for k in range(G.ROOMS.size()):
		var ra := {"tick": G.room(k), "owes": false}
		var rb := {"tick": G.observe(G.room(k)), "owes": false}
		for n in range(G.ROOM_TICKS[k]):
			TestLiquidBridgeRest._tick(ra)
			TestLiquidBridgeRest._tick(rb)
			G.note(rb["tick"], G.ROOMS[k], seen)
			differ.append_array(G.pair_differs(ra["tick"], rb["tick"], "%s tick %d" % [G.ROOMS[k], n]))
	var pa := G.bench(false)
	var pb := G.bench(true)
	for n in range(G.BENCH_STEPS):
		var na := G.bench_step(pa, n)
		var nb := G.bench_step(pb, n)
		G.note(pb, "bench", seen)
		G.note_marks(nb, n, seen)
		differ.append_array(G.pair_differs(pa, pb, "bench step %d" % n))
		differ.append_array(G.noted_differ(na, nb, "bench step %d" % n))
	var la := G.lone(false)
	var lb := G.lone(true)
	for n in range(G.LONE_STEPS):
		var na := G.boundary(la)
		var nb := G.boundary(lb)
		G.note(lb, "lone", seen)
		if n > 0 and G.lone_fill(lb):
			seen["lone: the one fill summed, in the cell of the build before"] = true
		differ.append_array(G.pair_differs(la, lb, "lone step %d" % n))
		differ.append_array(G.noted_differ(na, nb, "lone step %d" % n))
	var ta := G.trio(false)
	var tb := G.trio(true)
	for n in range(G.TRIO_STEPS):
		if n == G.TRIO_GAP:
			G.gap(ta)
			G.gap(tb)
		var na := G.boundary(ta)
		var nb := G.boundary(tb)
		G.note(tb, "trio", seen)
		G.note_trio(nb, n, tb, seen)
		differ.append_array(G.pair_differs(ta, tb, "trio step %d" % n))
		differ.append_array(G.noted_differ(na, nb, "trio step %d" % n))
	var xa := G.apart(false)
	var xb := G.apart(true)
	for n in range(G.APART_STEPS):
		var na := G.boundary(xa)
		var nb := G.boundary(xb)
		G.note(xb, "apart", seen)
		G.note_apart(n, xb, seen)
		differ.append_array(G.pair_differs(xa, xb, "apart step %d" % n))
		differ.append_array(G.noted_differ(na, nb, "apart step %d" % n))
	var got: Array[int] = []
	var missing := PackedStringArray()
	for name in BUILD_WITNESSES:
		got.append(1 if seen.has(name) else 0)
		if not seen.has(name):
			missing.append(name)
	var unlisted := PackedStringArray()
	for name: String in seen:
		if not BUILD_WITNESSES.has(name):
			unlisted.append(name)
	var ones: Array[int] = []
	ones.resize(BUILD_WITNESSES.size())
	ones.fill(1)
	var ok := differ.is_empty() and got == ones and unlisted.is_empty()
	var msg := "expected no difference behind any step, every witness seen (%d) and no other; got %d difference(s): %s; witnesses %s, missing %s, not listed %s" % [
		BUILD_WITNESSES.size(), differ.size(), "; ".join(differ.slice(0, 4)), str(got), str(missing), str(unlisted)]
	return H.result("bridge_build_walks_are_the_reference_walks", ok, msg)


static func _test_bridge_build_paths_count() -> Dictionary:
	## The three counts of form F1's second half (R2-L5):
	## LiquidBridge.entered_alone and entered_open, the cells the last
	## build entered by its first and by its second direct path, and
	## dropped_in_place, the cells whose liquid the walk of the build's
	## list dropped in its loop; each 0 at the head of every build and 0
	## on a ReferenceBridgeWalks, whose build enters and drops by the
	## general functions.
	## Scene (TestLiquidBridgeRest._direct_scene, the worlds and the
	## readback of rest_direct_paths_write_the_worlds_own_words): an 8 by 8
	## ring world, thirteen cells named by one readback, and a blank
	## readback behind it (the stub hands the two in turn, so both builds
	## are made: rested 0). The bridge builds twice on that world; an
	## ObservedBridgeBuild (the reference's build, which records the way
	## its general functions took for each cell: BridgeBuildWalks'
	## header) builds twice on a copy of it, and the two worlds are alike
	## behind the two builds (state_hash).
	## The first build. No list is known, so the walk of every cell looks
	## for liquid and finds none: no cell is dropped by the walk of a list,
	## dropped_in_place 0. Its list is the thirteen cells the readback
	## names. Each cell's way, and the term that decides it. The paths
	## stand behind one test (the cell open, the escaped cursor's entry not
	## this cell's, no overflow entry for the cell) and a scan of the
	## cell's merge slots (positive: every slot in use holds an amount
	## above 0; fill: their sum; used: their number):
	## - the seven cases (emptied cells; water ONE; water ONE / 2 and
	##   mercury ONE / 4; sand ONE / 8 and water 7/8 ONE; water ONE / 4 and
	##   steam 2; sand, ash, water, gravel; water ONE and water ONE / 4;
	##   steam 2 alone): open, no escaped and no overflow entry, every
	##   amount above 0, no portion held (held == 0) and the fill at most
	##   5/4 ONE, under the bound: the first path, 7. The sixth case
	##   names water in two slots, which no merge does (a state outside
	##   the design: BridgeBuildWalks' header, [twice]); it is counted as a
	##   cell of one slot would be.
	## - the sky cell (water ONE / 2): the test's first term, the mask is
	##   MASK_SKY: neither path; the general functions.
	## - the cell that kept its air (water ONE / 2): the test holds and
	##   the scan is positive; the first path's second term fails (held is
	##   1, the air); the second path's test holds, held + used = 1 + 1 <=
	##   SLOTS: the second path.
	## - the cell with an escaped entry (water ONE / 2; steam 4 escaped):
	##   the test's second term, the cursor's entry is this cell's: the
	##   general functions.
	## - the cell with an overflow entry (water ONE / 2; mercury ONE / 8 in
	##   the overflow): the test's third term, the index names the cell:
	##   the general functions.
	## - the cell with a slot of no amount (water 0, a state outside the
	##   design, [nil]): the scan's positive is false, the first term of
	##   both paths: the general functions, whose _take says the message.
	## - the cell one quantum above the bound (emptied; water
	##   PORTION_MAX_Q and mercury 1): the test holds, positive, held == 0,
	##   and the first path's third term fails (fill is the bound and 1);
	##   the second path's test holds, 0 + 2 <= SLOTS: the second path.
	## So entered_alone 7 and entered_open 2.
	## The second build (the blank readback). Its list is the cells the
	## first build left liquid: the thirteen but the sky cell (its portion
	## left by the sky) and the cell of no amount (nothing entered), 11.
	## None is a wall and none holds a solvent word, so the walk drops each
	## in its loop: dropped_in_place 11 (the observer names the branch of
	## LiquidBridge._drop_liquid each takes: "alone" for the six cases of
	## liquid alone and for the two cells of water and mercury, "alone
	## light" for the steam, whose fine thermal mass is 0, "share" for the
	## cell that kept its air and for the cell the escaped steam entered,
	## each holding gas beside its water). Then every cell of the list
	## passes the test (the readback names nothing) with no slot in use
	## (positive, fill 0, used 0): the nine cells the drop left empty take
	## the first path (held == 0), the two that hold gas the second
	## (held + 0 <= SLOTS): entered_alone 9, entered_open 2.
	## Asserted: [entered_alone, entered_open, dropped_in_place, rested,
	## the reference's three counts] behind each build, [7, 2, 0, 0, 0, 0,
	## 0] and [9, 2, 11, 0, 0, 0, 0]; the observer's reading of the
	## reference's own builds, [the cells its general functions entered
	## with the first path's condition true, with the second's, the cells
	## it dropped that are no wall and hold no solvent word] = [7, 2, 0]
	## and [9, 2, 11], the same figures by another road; the way of each of
	## the thirteen cells at each build and the branch of each drop, by
	## name; the two asserts of a merge slot's kind in build's text (one in
	## each path's loop, the general functions' assert repeated) and the
	## seven asserts of build's body in all (with those two: that a
	## readback was taken, that it is the world's size, that step 1 left
	## no liquid-owned portion, that the escaped list was walked to its
	## end, that every merge slot in use was handed): a failed assert
	## stops a run, so the lines are held by text; the two worlds alike.
	## Break: entered_alone added for the second path's cells as well
	## (`entered_alone += 1` behind `entered_open += 1` in
	## LiquidBridge.build): the product's entered_alone reads 9 behind
	## the first build and 11 behind the second, where 7 and 9 are
	## derived (the counts got: [[9, 2, 0, 0, 0, 0, 0], [7, 2, 0], [11,
	## 2, 11, 0, 0, 0, 0], [9, 2, 11]]); or either assert of a merge
	## slot's kind taken out of LiquidBridge.build: asserts [1, 6]; or
	## another assert of build's body taken out: asserts [2, 6].
	## What the reading of build's text costs a later writer: `asserted`
	## reads the code of build's body (LiquidTestHelpers.body_of, from the
	## line that begins `func build(` to the next line that begins a
	## function; TestStaticGuards.findings reads no comment and no string
	## literal) by two patterns, a line whose code begins with an assert's
	## call, and a line that holds the call of the kind assert with
	## kind_agrees on props, sub and r_kind at at + k as the paths write it.
	## So it fails for a reason other than its rule when an assert is added
	## to build's body or taken out of it (or moved into a helper), when an
	## assert's call stands behind other code on its line, when either
	## kind assert is written otherwise (one of the names props, sub,
	## r_kind, at or k renamed, or other spacing inside the call), or when
	## build itself is renamed (the body read is then empty: [0, 0]). Then
	## count the asserts of build's body and its kind asserts again by
	## reading the text, and change [2, 7] and the list of the asserts
	## above with the edit, when the edit means them.
	var scene := TestLiquidBridgeRest._direct_scene()
	var p: CellProps = scene["p"]
	var a: CellWorld = scene["a"]
	var r: BridgeReadback = scene["r"]
	var cells: Array[int] = []
	cells.assign(scene["cells"])
	cells.append_array(scene["refused"])
	var copy := CellWorld.new(a.width, a.height)
	copy.copy_from(a)
	var bridge := LiquidBridge.new(a, p)
	var was := ObservedBridgeBuild.new(copy, p)
	var stub := StubLiquidSolver.new()
	stub.laid.append(r)
	stub.laid.append(TestLiquidBridgeRest._blank(a))
	var was_stub := StubLiquidSolver.new()
	was_stub.laid.append(r)
	was_stub.laid.append(TestLiquidBridgeRest._blank(a))
	var sleep := ChunkSleep.new(a.width, a.height)
	var was_sleep := ChunkSleep.new(a.width, a.height)
	var counts: Array = []
	var kinds: Array = []
	var asserted: Array[int] = []
	var text := FileAccess.get_file_as_string("res://src/cells/liquid_bridge.gd")
	asserted.append(TestStaticGuards.findings(L.body_of(text, "func build("),
		PackedStringArray(["assert\\(kind_agrees\\(props, sub, r_kind\\[at \\+ k\\]\\),"]), "bridge").size())
	asserted.append(TestStaticGuards.findings(L.body_of(text, "func build("), PackedStringArray(["^\\s*assert\\("]), "bridge").size())
	for n in range(2):
		TestLiquidBridgeRest._built(bridge, stub, sleep)
		TestLiquidBridgeRest._built(was, was_stub, was_sleep)
		counts.append([bridge.entered_alone, bridge.entered_open, bridge.dropped_in_place, 1 if bridge.rested else 0,
			was.entered_alone, was.entered_open, was.dropped_in_place])
		var rec := was.rec
		var entries: Dictionary = rec["entries"]
		var whys: Dictionary = rec["why"]
		var drops: Dictionary = rec["drops"]
		var row: Array = []
		for cell in cells:
			var kind := String(entries.get(cell, "not listed"))
			if kind == "general":
				kind = ", ".join(whys[cell] as PackedStringArray)
			row.append(kind)
		kinds.append(row)
		if n == 1:
			var dropped: Array = []
			for cell in cells:
				dropped.append(String(drops.get(cell, "not listed")))
			kinds.append(dropped)
		counts.append([G.alone(rec), G.opened(rec), G.dropped(rec)])
	var alike := a.state_hash() == copy.state_hash()
	var want_counts: Array = [[7, 2, 0, 0, 0, 0, 0], [7, 2, 0], [9, 2, 11, 0, 0, 0, 0], [9, 2, 11]]
	var want_kinds: Array = [
		["alone", "alone", "alone", "alone", "alone", "alone", "alone", "sky", "open", "escaped", "overflow", "no amount", "open"],
		["alone", "alone", "alone", "alone", "alone", "alone", "alone", "not listed", "open", "open", "alone", "not listed", "alone"],
		["alone", "alone", "alone", "alone", "alone", "alone", "alone light", "not listed", "share", "share", "alone", "not listed", "alone"],
	]
	var ok := counts == want_counts and kinds == want_kinds and asserted == [2, 7] and alike
	var msg := "expected [entered_alone, entered_open, dropped_in_place, rested, the reference's three] and the observer's reading [alone, open, dropped] %s behind the two builds, the thirteen cells' ways %s, the build's two asserts of a slot's kind and its seven asserts in all, and the two worlds alike; got %s, %s, asserts %s, alike %s" % [
		str(want_counts), str(want_kinds), str(counts), str(kinds), str(asserted), str(alike)]
	return H.result("bridge_build_paths_count", ok, msg)
