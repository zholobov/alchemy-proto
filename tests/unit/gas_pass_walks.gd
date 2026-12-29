class_name GasPassWalks
extends RefCounted
## A test helper, not a suite (no test_ prefix): the scenes, the observer,
## the witness readers and the comparisons of the two differentials of the
## gas pass's walks (round 2: form F4's links, GasPass._links, and form F8,
## GasPass._diffusion, each against ReferenceGasPass's round's-start text),
## gas_links_walk_is_the_reference_walk and
## gas_diffusion_walk_is_the_reference_walk in tests/unit/test_gas_pass.gd,
## whose comments say what each scene lays and why.
##
## differential(scene) runs two sequences, sole_first true and then false.
## In each, four passes run side by side, each on its own copy of the
## scene's world with its own sleeper: the product GasPass and a
## ReferenceGasPass, each by its own run; and an observer of each, a
## ReferenceGasPass and a GasPass, each run by observed_pass, which repeats
## GasPass.run's statements (with ReferenceGasPass.run's making of the
## helpers for the reference) and reads, between the steps, the witnesses
## on the state each walk meets (link_witnesses before _links,
## diffusion_witnesses before _diffusion), the calls each walk must make
## by the rules of _list_link and _list_diffusion (want_link_calls,
## want_diffusion_calls) and the two flux lists each walk leaves (the
## link list right behind _links, the pair list right behind _diffusion).
## After every run (compare): the product against the reference, the
## reference against its observer and the product against its observer by
## runs_differ (the worlds and sleepers, PassSpeedHelpers.worlds_differ;
## the fields, fields_differ; the two ledgers; same_sole_pairs;
## spawn_requests; the flux list's count and its four arrays whole, so
## the diffusion's pair list and what the links' longer list left beyond
## it are compared); the two observers' link lists; the product's
## link_calls and diffusion_calls against its observer's and against the
## calls the reference's observer derived from the state its walks met;
## the reference's two counts 0. The scene's world runs TICKS ticks
## (begin_tick on the world and on the sleeper; for the first FORCED the
## scene's chunks set asleep and the others awake behind begin_tick),
## then the second world of the scene runs SECOND_TICKS ticks (chunk 4,
## and for the diffusion chunk 6 too, set asleep behind every
## begin_tick), its first run compared as well
## with a fresh GasPass's on a copy (the second-world witness).

const H := preload("res://tests/unit/cell_test_helpers.gd")
const P := preload("res://tests/unit/pass_speed_helpers.gd")
const ONE := FixedMath.FRAC_ONE
const GAS := CellWorld.OWNER_GAS
## The two scenes.
const LINKS := 0
const DIFFUSION := 1
## Ticks of the scene's world, of which the first FORCED have the scene's
## chunks set asleep; ticks of the second world.
const TICKS := 10
const FORCED := 7
const SECOND_TICKS := 4
## Air in a full sand cell (capacity R_MIN_Q = 52_428 at ambient) at
## pressure ONE, 2 ONE and 4 ONE.
const AIR_P1 := 52_428
const AIR_P2 := 104_856
const AIR_P4 := 209_712
## The sides in the walks' order; a witness of a side is its base plus the
## side.
const RIGHT := 0
const DOWN := 1
const LEFT := 2
const UP := 3
## The links' witnesses (L_COUNT of them).
## An active free cell beside an in-bounds pile on the side, the pile's
## chunk active: the call made, the free side listing nothing.
const L_FREE_AWAKE := 0
## The same with the pile's chunk asleep, the link in the list.
const L_FREE_ASLEEP := 4
## An active pile beside a free cell on the side, the link in the list.
const L_PILE_FREE := 8
## An active pile beside a pile right (+0) or down (+1), the link in the list.
const L_PILE_FWD := 12
## An active pile beside a pile left (+0) or up (+1) whose chunk sleeps,
## the link in the list.
const L_PILE_ASLEEP := 14
## An active pile beside a pile left (+0) or up (+1) whose chunk is active
## (the other pile lists the pair forward).
const L_PILE_AWAKE := 16
## An active pile beside a wall; beside a closed cell.
const L_PILE_WALL := 18
const L_PILE_CLOSED := 19
## An active sky cell beside a pile whose chunk sleeps and which
## _list_link's chain would list (perm, PRESSURE_EPS_Q, q above 0).
const L_SKY := 20
## An active wall cell; an active closed cell.
const L_WALL_CELL := 21
const L_CLOSED_CELL := 22
## An active free cell beside a pile across the cell next to the grid's
## edge: right at x = width - 2, down at y = height - 2, left at x = 1, up
## at y = 1 (a bound tightened by one drops the call).
const L_FREE_EDGE := 23
## An active pile at x = width - 2, y = height - 2, x = 1, y = 1.
const L_PILE_EDGE := 27
## An active free cell on the grid's edge whose neighbour past the edge
## would be read by a bound loosened by one: right, x = width - 1 and the
## next cell the grid's end or a pile; down, y = height - 1 (past the
## grid's end); left, x = 0 and the cell before it (the last cell for
## cell 0, as GDScript reads index -1) a pile; up, y = 0 and the cell a
## row back (wrapping to the last row) a pile.
const L_FREE_OUT := 31
## An active pile on the grid's edge: x = width - 1, y = height - 1, x =
## 0, y = 0.
const L_PILE_OUT := 35
## The first and the last cell the snapshot listed making a call.
const L_FIRST := 39
const L_LAST := 40
## An active free cell two of whose links are in the list.
const L_FREE_TWO := 41
## An active free cell whose right and down links toward sleeping piles
## are both in the list, the right's first; one whose left and up links
## are, the left's first (the order of the walk).
const L_FREE_RD := 42
const L_FREE_LU := 43
## The second world: its first run equal to a fresh GasPass's.
const L_SECOND := 44
const L_COUNT := 45
## The diffusion's witnesses (D_COUNT of them).
## An active cell of kind free (+0), pile (+1) or sky (+2) whose pair is
## in the list; an active closed (+3) or wall (+4) cell.
const D_CELL := 0
## A pair formed on the side (right, down; left and up toward a sleeping
## chunk) and not passed by, the neighbour of kind free, pile or sky (the
## pair in the list) or closed or wall (no call): D_KIND + 4 * k + side,
## k 0 free, 1 pile, 2 sky, 3 closed, 4 wall.
const D_KIND := 5
## A pair formed on the side and passed by (rule W3).
const D_PASSED := 25
## A pair in the list on the side whose cell's sole is a substance and
## the neighbour's another or -1.
const D_OTHER_SOLE := 29
## A pair in the list whose two cells' sole are -1.
const D_BOTH_MIXED := 33
## A left (+0) or up (+1) neighbour whose chunk is active, both cells
## diffusing, the pair in the list (formed by the neighbour forward).
const D_BACK_AWAKE := 34
## A left pair in the list in chunk row 1 or below; an up pair in the
## list whose upper cell is in chunk row 1 or below; a left pair in the
## list in chunk column 2 or right; an up pair in the list in chunk column
## 2 or right.
const D_LEFT_ROW1 := 36
const D_UP_ROW1 := 37
const D_LEFT_COL2 := 38
const D_UP_COL2 := 39
## A right pair called at x = width - 2; a down pair called at y = height
## - 2.
const D_EDGE_RIGHT := 40
const D_EDGE_DOWN := 41
## An active diffusing cell at x = width - 1, the last cell or one whose
## next cell diffuses and is not passed by (a right bound loosened by one
## calls that pair or reads past the grid); an active diffusing cell in
## the last row (a down bound loosened by one reads past the grid).
const D_OUT_RIGHT := 42
const D_OUT_DOWN := 43
## The first and the last cell the snapshot listed forming a pair
## (handed on or passed by).
const D_FIRST := 44
const D_LAST := 45
## An active cell whose left and up pairs are both in the list, the
## left pair's entries before the up pair's (the order of the walk).
const D_CORNER := 46
## The second world: its first run equal to a fresh GasPass's.
const D_SECOND := 47
const D_COUNT := 48

## The scenes' maps, a string a row: '.' air ONE; 's' steam ONE; '~' sky
## (air ONE, MASK_SKY); '#' an iron wall; 'w' closed (water ONE as
## liquid, no gas); piles, sand ONE as powder with: 'p' air AIR_P1
## (pressure ONE), 'P' air AIR_P2 (2 ONE), 'Q' air AIR_P4 (4 ONE), 'q'
## steam AIR_P1 (ONE), 'm' air AIR_P1 and steam AIR_P1 (2 ONE, two gas
## portions); every cell at ambient for what it holds.
const LINKS_MAP: PackedStringArray = [
	".......P~...P...........",
	".......QP...............",
	"...........P............",
	"........................",
	".............QP.........",
	".......P....smp.........",
	".........P..P...P.......",
	"...P.Q.P.#..w.P.P.......",
	"P....p..PPP....P.......P",
]
const LINKS_SECOND_MAP: PackedStringArray = [
	".P..........P.......",
	"................P...",
	"....................",
	"...................P",
	"....................",
	".P..................",
	"....................",
	"....................",
	"....................",
	"....................",
	"P..............P....",
	"....................",
	"..................P.",
	"....................",
	"....................",
	"..P.................",
	".....P..............",
]
const DIFFUSION_MAP: PackedStringArray = [
	"........s..sssss........",
	"........sp.sssss........",
	".......ps~.sssss........",
	".......~sw..p~w#........",
	".......ws#.....q........",
	".......#s...............",
	".......ss.~.............",
	"........s.s.....sq~w#...",
	"........s.........sss...",
]
const DIFFUSION_SECOND_MAP: PackedStringArray = [
	"..................s.",
	"....................",
	"....................",
	"....................",
	"....................",
	"....................",
	"s...................",
	"....................",
	"....................",
	"....................",
	"...............s....",
	"....................",
	"....................",
	"....................",
	"....................",
	"..s.....s.s.........",
	".......s............",
]


static func world_of(rows: PackedStringArray, p: CellProps) -> CellWorld:
	## The world a map lays (the legend above), every cell's energy then
	## set to ambient for what it holds.
	var w := CellWorld.new(rows[0].length(), rows.size())
	for y in range(w.height):
		for x in range(w.width):
			var c := w.idx(x, y)
			var ch := rows[y][x]
			if ch == "#":
				w.mask[c] = CellWorld.MASK_WALL
				w.wall_substance[c] = H.IRON
				continue
			if ch == "~":
				w.mask[c] = CellWorld.MASK_SKY
				w.add_portion(c, H.AIR, ONE, GAS)
			elif ch == ".":
				w.add_portion(c, H.AIR, ONE, GAS)
			elif ch == "s":
				w.add_portion(c, H.STEAM, ONE, GAS)
			elif ch == "w":
				w.add_portion(c, H.WATER, ONE, CellWorld.OWNER_LIQUID)
			else:
				w.add_portion(c, H.SAND, ONE, CellWorld.OWNER_POWDER)
				if ch == "p" or ch == "m":
					w.add_portion(c, H.AIR, AIR_P1, GAS)
				elif ch == "P":
					w.add_portion(c, H.AIR, AIR_P2, GAS)
				elif ch == "Q":
					w.add_portion(c, H.AIR, AIR_P4, GAS)
				if ch == "q" or ch == "m":
					w.add_portion(c, H.STEAM, AIR_P1, GAS)
	w.reset_energy_ambient(p)
	return w


static func sky_cells(w: CellWorld) -> PackedInt32Array:
	## The cells of the world's mask sky, ascending.
	var out := PackedInt32Array()
	for c in range(w.cell_count):
		if w.mask[c] == CellWorld.MASK_SKY:
			out.append(c)
	return out


static func set_asleep(s: ChunkSleep, asleep: PackedInt32Array) -> void:
	## Every chunk active but those listed, which are set not active.
	for c in range(s.chunk_count):
		s.active[c] = 0 if asleep.has(c) else 1


static func new_record() -> Dictionary:
	## A record of an observer's sequence: the links' and the diffusion's
	## witnesses (one flag each), where each was first seen, and the last
	## run's derived calls and lists.
	var seen_l := PackedInt32Array()
	seen_l.resize(L_COUNT)
	seen_l.fill(0)
	var seen_d := PackedInt32Array()
	seen_d.resize(D_COUNT)
	seen_d.fill(0)
	var where_l := PackedStringArray()
	where_l.resize(L_COUNT)
	var where_d := PackedStringArray()
	where_d.resize(D_COUNT)
	return {"seen_l": seen_l, "seen_d": seen_d, "where_l": where_l, "where_d": where_d, "want_link_calls": 0,
		"want_diffusion_calls": 0, "link_list": [], "diffusion_list": [], "at": ""}


static func _see(rec: Dictionary, walk: String, k: int, w: CellWorld, c: int) -> void:
	## Flags witness k of the walk ("l" or "d") seen, noting where first.
	var seen: PackedInt32Array = rec["seen_" + walk]
	if seen[k] == 0:
		seen[k] = 1
		var where: PackedStringArray = rec["where_" + walk]
		where[k] = "%s (%d, %d)" % [rec["at"], w.cell_x(c), w.cell_y(c)]


static func _neighbour(w: CellWorld, c: int, side: int) -> int:
	## The in-bounds 4-neighbour of c on the side, -1 when it is off the
	## grid.
	var x := c % w.width
	if side == RIGHT:
		return c + 1 if x + 1 < w.width else -1
	if side == DOWN:
		return c + w.width if c + w.width < w.cell_count else -1
	if side == LEFT:
		return c - 1 if x > 0 else -1
	return c - w.width if c >= w.width else -1


static func _wrapped(w: CellWorld, c: int) -> int:
	## The cell GDScript reads at index c of a cell array, c at least
	## -cell_count: c itself, or c + cell_count for a negative c.
	return c + w.cell_count if c < 0 else c


static func would_list(f: GasField, c: int, n: int) -> bool:
	## Whether _list_link, past its pair rule, lists the pair c-n: its chain
	## (a pair permeability above 0, a pressure difference of at least
	## PRESSURE_EPS_Q, a quantity of at least one quantum).
	var perm_pair := mini(f.perm[c], f.perm[n])
	if perm_pair <= 0:
		return false
	var dp := absi(f.pressure(c) - f.pressure(n))
	if dp < GasField.PRESSURE_EPS_Q:
		return false
	var c_c := f.capacity[c]
	var c_n := f.capacity[n]
	var q_eq := FixedMath.mul_div(dp, FixedMath.mul_div(c_c, c_n, c_c + c_n), FixedMath.FRAC_ONE)
	return ((perm_pair >> GasPass.PORE_SHIFT) * q_eq) >> FixedMath.FRAC_SHIFT > 0


static func link_witnesses(o: GasPass, w: CellWorld, s: ChunkSleep, rec: Dictionary) -> Array:
	## Before _links, over the cells the snapshot listed: the links'
	## witnesses that the state shows alone, the calls of _list_link the
	## walk must make (want_link_calls: a free cell's toward each in-bounds
	## pile neighbour, a pile's toward each in-bounds neighbour; _list_link
	## lists nothing past that, the free side's rule asking a pile, the
	## kind test a free or pile neighbour) and the [witness, c, n] whose
	## pair must then be in the link list.
	var f := o.field
	var width := w.width
	var height := w.height
	var calls := 0
	var pending := []
	for a in range(o._active_n):
		var c := o._active_cells[a]
		var kc := f.kind[c]
		var x := c % width
		var y := c / width
		if kc == GasField.KIND_WALL:
			_see(rec, "l", L_WALL_CELL, w, c)
		elif kc == GasField.KIND_CLOSED:
			_see(rec, "l", L_CLOSED_CELL, w, c)
		elif kc == GasField.KIND_SKY:
			for side in range(4):
				var n := _neighbour(w, c, side)
				if n >= 0 and f.kind[n] == GasField.KIND_PILE and not s.is_active(n) and would_list(f, c, n):
					_see(rec, "l", L_SKY, w, c)
		if kc != GasField.KIND_FREE and kc != GasField.KIND_PILE:
			continue
		var calls_before := calls
		var asleep_piles := 0
		var asleep_at := [-1, -1, -1, -1]
		var edge := [x == width - 2, y == height - 2, x == 1, y == 1]
		for side in range(4):
			var n := _neighbour(w, c, side)
			if n < 0:
				continue
			var kn := f.kind[n]
			var asleep := not s.is_active(n)
			if kc == GasField.KIND_FREE:
				if kn != GasField.KIND_PILE:
					continue
				calls += 1
				if edge[side]:
					_see(rec, "l", L_FREE_EDGE + side, w, c)
				if asleep:
					pending.append([L_FREE_ASLEEP + side, c, n])
					asleep_piles += 1
					asleep_at[side] = n
				else:
					_see(rec, "l", L_FREE_AWAKE + side, w, c)
				continue
			calls += 1
			if kn == GasField.KIND_FREE:
				pending.append([L_PILE_FREE + side, c, n])
			elif kn == GasField.KIND_PILE:
				if side == RIGHT or side == DOWN:
					pending.append([L_PILE_FWD + side, c, n])
				elif asleep:
					pending.append([L_PILE_ASLEEP + side - LEFT, c, n])
				else:
					_see(rec, "l", L_PILE_AWAKE + side - LEFT, w, c)
			elif kn == GasField.KIND_WALL:
				_see(rec, "l", L_PILE_WALL, w, c)
			elif kn == GasField.KIND_CLOSED:
				_see(rec, "l", L_PILE_CLOSED, w, c)
		if calls > calls_before and a == 0:
			_see(rec, "l", L_FIRST, w, c)
		if calls > calls_before and a == o._active_n - 1:
			_see(rec, "l", L_LAST, w, c)
		if asleep_piles >= 2:
			pending.append([L_FREE_TWO, c, -1])
		if asleep_at[RIGHT] >= 0 and asleep_at[DOWN] >= 0:
			pending.append([L_FREE_RD, c, asleep_at[RIGHT], asleep_at[DOWN]])
		if asleep_at[LEFT] >= 0 and asleep_at[UP] >= 0:
			pending.append([L_FREE_LU, c, asleep_at[LEFT], asleep_at[UP]])
		if kc == GasField.KIND_PILE:
			for side in range(4):
				if edge[side]:
					_see(rec, "l", L_PILE_EDGE + side, w, c)
			var out := [x == width - 1, y == height - 1, x == 0, y == 0]
			for side in range(4):
				if out[side]:
					_see(rec, "l", L_PILE_OUT + side, w, c)
			continue
		if x == width - 1 and (c + 1 == w.cell_count or f.kind[c + 1] == GasField.KIND_PILE):
			_see(rec, "l", L_FREE_OUT + RIGHT, w, c)
		if y == height - 1:
			_see(rec, "l", L_FREE_OUT + DOWN, w, c)
		if x == 0 and f.kind[_wrapped(w, c - 1)] == GasField.KIND_PILE:
			_see(rec, "l", L_FREE_OUT + LEFT, w, c)
		if y == 0 and f.kind[_wrapped(w, c - width)] == GasField.KIND_PILE:
			_see(rec, "l", L_FREE_OUT + UP, w, c)
	rec["want_link_calls"] = calls
	return pending


static func _pairs_of(list: Array) -> Dictionary:
	## The unordered cell pairs of a flux list, as "low,high" keys.
	var pairs := {}
	for e: Array in list:
		pairs["%d,%d" % [mini(e[0], e[1]), maxi(e[0], e[1])]] = true
	return pairs


static func _listed(pairs: Dictionary, c: int, n: int) -> bool:
	return pairs.has("%d,%d" % [mini(c, n), maxi(c, n)])


static func _first_entry(list: Array, c: int, n: int) -> int:
	## The index of the first entry of a flux list between c and n, either
	## way; -1 when there is none.
	for i in range(list.size()):
		var e: Array = list[i]
		if (e[0] == c and e[1] == n) or (e[0] == n and e[1] == c):
			return i
	return -1


static func _listed_from(list: Array, c: int) -> int:
	## The entries of a flux list with c as source or destination.
	var n := 0
	for e: Array in list:
		if e[0] == c or e[1] == c:
			n += 1
	return n


static func flux_list(o: GasPass) -> Array:
	## The flux list the pass's last step left: [source, destination,
	## substance, quantity] an entry, in list order.
	var list := []
	for k in range(o._flux_n):
		list.append([o._src[k], o._dst[k], o._sub[k], o._qty[k]])
	return list


static func diffusion_witnesses(o: GasPass, w: CellWorld, s: ChunkSleep, rec: Dictionary) -> Array:
	## Before _diffusion, over the cells the snapshot listed: the
	## diffusion's witnesses that the state shows alone, the calls of
	## _list_diffusion the walk must make (want_diffusion_calls: each pair
	## the round's-start walk forms, right and down, left and up toward a
	## sleeping chunk (ChunkSleep.is_active), from a cell that diffuses
	## (GasPass._diffuses), not passed by under rule W3 and whose other
	## cell diffuses; _list_diffusion lists nothing for any other) and the
	## [witnesses, a, b, the walking cell] whose pair must then be in the
	## pair list.
	var f := o.field
	var width := w.width
	var height := w.height
	var calls := 0
	var pending := []
	for a in range(o._active_n):
		var c := o._active_cells[a]
		var kc := f.kind[c]
		var x := c % width
		var y := c / width
		if kc == GasField.KIND_CLOSED:
			_see(rec, "d", D_CELL + 3, w, c)
		elif kc == GasField.KIND_WALL:
			_see(rec, "d", D_CELL + 4, w, c)
		if not GasPass._diffuses(kc):
			continue
		var mine := f.sole[c]
		var rule := o.sole_first and mine >= 0
		var own := 0 if kc == GasField.KIND_FREE else (1 if kc == GasField.KIND_PILE else 2)
		var left_called := false
		for side in range(4):
			var n := _neighbour(w, c, side)
			if n < 0:
				continue
			var kn := f.kind[n]
			if side >= LEFT and s.is_active(n):
				if GasPass._diffuses(kn):
					pending.append([[D_BACK_AWAKE + side - LEFT], n, c, c])
				continue
			if a == 0:
				_see(rec, "d", D_FIRST, w, c)
			if a == o._active_n - 1:
				_see(rec, "d", D_LAST, w, c)
			if rule and mine == f.sole[n]:
				_see(rec, "d", D_PASSED + side, w, c)
				continue
			if not GasPass._diffuses(kn):
				if kn == GasField.KIND_CLOSED:
					_see(rec, "d", D_KIND + 12 + side, w, c)
				elif kn == GasField.KIND_WALL:
					_see(rec, "d", D_KIND + 16 + side, w, c)
				continue
			calls += 1
			if side == RIGHT and x == width - 2:
				_see(rec, "d", D_EDGE_RIGHT, w, c)
			if side == DOWN and y == height - 2:
				_see(rec, "d", D_EDGE_DOWN, w, c)
			var k := 0 if kn == GasField.KIND_FREE else (1 if kn == GasField.KIND_PILE else 2)
			var ws := [D_CELL + own, D_KIND + 4 * k + side]
			if mine >= 0 and f.sole[n] != mine:
				ws.append(D_OTHER_SOLE + side)
			if mine < 0 and f.sole[n] < 0:
				ws.append(D_BOTH_MIXED)
			if side == LEFT and y / CellWorld.CHUNK >= 1:
				ws.append(D_LEFT_ROW1)
			if side == LEFT and x / CellWorld.CHUNK >= 2:
				ws.append(D_LEFT_COL2)
			if side == UP and (y - 1) / CellWorld.CHUNK >= 1:
				ws.append(D_UP_ROW1)
			if side == UP and x / CellWorld.CHUNK >= 2:
				ws.append(D_UP_COL2)
			if side == LEFT:
				left_called = true
			if side == UP and left_called:
				pending.append([[D_CORNER], c - 1, c, c, n, c])
			if side >= LEFT:
				pending.append([ws, n, c, c])
			else:
				pending.append([ws, c, n, c])
		if x == width - 1 and (c + 1 == w.cell_count
				or (GasPass._diffuses(f.kind[c + 1]) and not (rule and mine == f.sole[c + 1]))):
			_see(rec, "d", D_OUT_RIGHT, w, c)
		if y == height - 1:
			_see(rec, "d", D_OUT_DOWN, w, c)
	rec["want_diffusion_calls"] = calls
	return pending


static func observed_pass(o: GasPass, w: CellWorld, p: CellProps, sky: PackedInt32Array, s: ChunkSleep,
		rec: Dictionary, at: String) -> void:
	## GasPass.run's statements, with ReferenceGasPass.run's making of the
	## helpers when o is a ReferenceGasPass, the witnesses read before each
	## walk (link_witnesses, diffusion_witnesses) and looked up in its list
	## behind it, and the two lists kept in rec.
	rec["at"] = at
	rec["want_link_calls"] = 0
	rec["want_diffusion_calls"] = 0
	rec["link_list"] = []
	rec["diffusion_list"] = []
	o.ledger.clear()
	o.same_sole_pairs = 0
	o.link_calls = 0
	o.diffusion_calls = 0
	if w != o._world:
		if o is ReferenceGasPass:
			o.field = ReferenceGasField.new(w)
			o.advection = ReferenceGasAdvection.new()
			o.pooling = ReferenceGasPooling.new()
		else:
			o.field = GasField.new(w)
			o.advection = GasAdvection.new()
			o.pooling = GasPooling.new()
		o.field.refresh_all(w, p)
		o._world = w
	if o._active_cells.size() < w.cell_count:
		o._active_cells.resize(w.cell_count)
	if o._tab_sub.size() < 2 * CellWorld.SLOTS:
		o._tab_sub.resize(2 * CellWorld.SLOTS)
		o._tab_amt.resize(2 * CellWorld.SLOTS)
		o._tab_solv.resize(2 * CellWorld.SLOTS)
		o._union.resize(2 * CellWorld.SLOTS)
	if s.active_count() == 0:
		return
	o._snapshot(w, p, s)
	var links_pending := link_witnesses(o, w, s, rec)
	o._links(w, p, s)
	var link_list := flux_list(o)
	rec["link_list"] = link_list
	var link_pairs := _pairs_of(link_list)
	for e: Array in links_pending:
		if e[0] == L_FREE_TWO:
			if _listed_from(link_list, e[1]) >= 2:
				_see(rec, "l", e[0], w, e[1])
		elif e[0] == L_FREE_RD or e[0] == L_FREE_LU:
			var at_first := _first_entry(link_list, e[1], e[2])
			var at_second := _first_entry(link_list, e[1], e[3])
			if at_first >= 0 and at_second > at_first:
				_see(rec, "l", e[0], w, e[1])
		elif _listed(link_pairs, e[1], e[2]):
			_see(rec, "l", e[0], w, e[1])
	o.advection.pass_by_dead = o.pass_by_dead
	o.advection.run(w, p, o.field, s)
	var diffusion_pending := diffusion_witnesses(o, w, s, rec)
	o._diffusion(w, p, s)
	var diffusion_list := flux_list(o)
	rec["diffusion_list"] = diffusion_list
	var diffusion_pairs := _pairs_of(diffusion_list)
	for e: Array in diffusion_pending:
		if e.size() == 6:
			var at_left := _first_entry(diffusion_list, e[1], e[2])
			var at_up := _first_entry(diffusion_list, e[4], e[5])
			if at_left >= 0 and at_up > at_left:
				_see(rec, "d", D_CORNER, w, e[3])
		elif _listed(diffusion_pairs, e[1], e[2]):
			for k: int in e[0]:
				_see(rec, "d", k, w, e[3])
	o._trap_closed(w, p, s)
	o.field.refresh_touched(w, p)
	o.pooling.run(w, p, o.field, s, o.ledger)
	o._reset_sky(w, p, sky, s)
	o.field.refresh_touched(w, p)
	w.sort_spawn_requests()


static func runs_differ(ga: GasPass, gb: GasPass, wa: CellWorld, wb: CellWorld, sa: ChunkSleep,
		sb: ChunkSleep, whole := true) -> String:
	## "" when two gas runs left the same: the worlds and sleepers
	## (PassSpeedHelpers.worlds_differ), the fields (fields_differ), the two
	## ledgers, same_sole_pairs, the spawn requests and the flux list (its
	## count and, with whole, its four arrays whole, the stale entries past
	## the count included; without, its entries up to the count, for a pass
	## against a fresh one, whose arrays have not grown alike); else what
	## differs.
	var what := P.worlds_differ(wa, wb, sa, sb)
	if what != "":
		return what
	what = P.fields_differ(ga.field, gb.field)
	if what != "":
		return "field " + what
	var la := ga.ledger
	var lb := gb.ledger
	if (la.left != lb.left or la.entered != lb.entered or la.energy_left != lb.energy_left
			or la.energy_entered != lb.energy_entered):
		return "ledger %s %s %d %d against %s %s %d %d" % [str(la.left), str(la.entered), la.energy_left,
			la.energy_entered, str(lb.left), str(lb.entered), lb.energy_left, lb.energy_entered]
	if ga.same_sole_pairs != gb.same_sole_pairs:
		return "same_sole_pairs %d against %d" % [ga.same_sole_pairs, gb.same_sole_pairs]
	if wa.spawn_requests != wb.spawn_requests:
		return "spawn_requests %s against %s" % [str(wa.spawn_requests), str(wb.spawn_requests)]
	if ga._flux_n != gb._flux_n:
		return "flux count %d against %d" % [ga._flux_n, gb._flux_n]
	if whole and (ga._src != gb._src or ga._dst != gb._dst or ga._sub != gb._sub or ga._qty != gb._qty):
		return "flux arrays"
	if not whole and flux_list(ga) != flux_list(gb):
		return "flux list"
	return ""


static func compare(gp: GasPass, rp: GasPass, op: GasPass, qp: GasPass, worlds: Array[CellWorld],
		sleeps: Array[ChunkSleep], rec: Dictionary, rec_q: Dictionary) -> String:
	## The comparisons behind one run of the four passes (worlds and sleeps
	## in the order gp, rp, op, qp): "" when every one holds, else the
	## first that does not.
	var what := runs_differ(gp, rp, worlds[0], worlds[1], sleeps[0], sleeps[1])
	if what != "":
		return what
	what = runs_differ(rp, op, worlds[1], worlds[2], sleeps[1], sleeps[2])
	if what != "":
		return "the observed reference: " + what
	what = runs_differ(gp, qp, worlds[0], worlds[3], sleeps[0], sleeps[3])
	if what != "":
		return "the observed product: " + what
	if rec_q["link_list"] != rec["link_list"]:
		return "link lists %s against %s" % [str(rec_q["link_list"]), str(rec["link_list"])]
	if gp.link_calls != qp.link_calls or gp.diffusion_calls != qp.diffusion_calls:
		return "the product's counts %d, %d against its observer's %d, %d" % [gp.link_calls, gp.diffusion_calls,
			qp.link_calls, qp.diffusion_calls]
	if gp.link_calls != int(rec["want_link_calls"]):
		return "link_calls %d against %d derived" % [gp.link_calls, rec["want_link_calls"]]
	if gp.diffusion_calls != int(rec["want_diffusion_calls"]):
		return "diffusion_calls %d against %d derived" % [gp.diffusion_calls, rec["want_diffusion_calls"]]
	if rp.link_calls != 0 or rp.diffusion_calls != 0 or op.link_calls != 0 or op.diffusion_calls != 0:
		return "the reference's counts %d, %d, its observer's %d, %d" % [rp.link_calls, rp.diffusion_calls,
			op.link_calls, op.diffusion_calls]
	return ""


static func _copies(rows: PackedStringArray, p: CellProps, n: int) -> Array[CellWorld]:
	var out: Array[CellWorld] = []
	for _k in range(n):
		out.append(world_of(rows, p))
	return out


static func _sleepers(worlds: Array[CellWorld]) -> Array[ChunkSleep]:
	var out: Array[ChunkSleep] = []
	for w in worlds:
		out.append(ChunkSleep.new(w.width, w.height))
	return out


static func differential(scene: int) -> Dictionary:
	## The two sequences of the scene (the class's comment), sole_first
	## true then false. Returns {compared (the runs compared), firsts (the
	## first difference of each sequence, "none" when none), lists (the
	## scene's walk's witnesses of each sequence), where (where each was
	## first seen in the first sequence), second_ok (sequences whose second
	## world's first run equalled a fresh pass's), made_ok (sequences in
	## which, behind every run, the reference's advection was a
	## ReferenceGasAdvection and the product's not)}.
	var p := H.make_props()
	var main := LINKS_MAP if scene == LINKS else DIFFUSION_MAP
	var second := LINKS_SECOND_MAP if scene == LINKS else DIFFUSION_SECOND_MAP
	var asleep := PackedInt32Array([0, 2, 4]) if scene == LINKS else PackedInt32Array([0, 2, 3])
	var asleep2 := PackedInt32Array([4]) if scene == LINKS else PackedInt32Array([4, 6])
	var walk := "l" if scene == LINKS else "d"
	var second_k := L_SECOND if scene == LINKS else D_SECOND
	var out := {"compared": 0, "firsts": PackedStringArray(), "lists": [], "where": PackedStringArray(),
		"second_ok": 0, "made_ok": 0}
	for rule_on: bool in [true, false]:
		var gp := GasPass.new()
		var rp := ReferenceGasPass.new()
		var op := ReferenceGasPass.new()
		var qp := GasPass.new()
		var passes: Array[GasPass] = [gp, rp, op, qp]
		for each in passes:
			each.sole_first = rule_on
		var rec := new_record()
		var rec_q := new_record()
		var first := ""
		var made := true
		var worlds := _copies(main, p, 4)
		var sleeps := _sleepers(worlds)
		var sky := sky_cells(worlds[0])
		for tick in range(TICKS):
			for k in range(4):
				worlds[k].begin_tick()
				sleeps[k].begin_tick()
				if tick < FORCED:
					set_asleep(sleeps[k], asleep)
			gp.run(worlds[0], p, sky, sleeps[0])
			rp.run(worlds[1], p, sky, sleeps[1])
			observed_pass(op, worlds[2], p, sky, sleeps[2], rec, "tick %d" % tick)
			observed_pass(qp, worlds[3], p, sky, sleeps[3], rec_q, "tick %d" % tick)
			made = made and rp.advection is ReferenceGasAdvection and not (gp.advection is ReferenceGasAdvection)
			out["compared"] += 1
			var what := compare(gp, rp, op, qp, worlds, sleeps, rec, rec_q)
			if what != "" and first == "":
				first = "tick %d: %s" % [tick, what]
		var worlds2 := _copies(second, p, 5)
		var sleeps2 := _sleepers(worlds2)
		var sky2 := sky_cells(worlds2[0])
		var fresh := GasPass.new()
		fresh.sole_first = rule_on
		for tick in range(SECOND_TICKS):
			for k in range(5):
				worlds2[k].begin_tick()
				sleeps2[k].begin_tick()
				set_asleep(sleeps2[k], asleep2)
			var h0 := worlds2[0].state_hash()
			gp.run(worlds2[0], p, sky2, sleeps2[0])
			rp.run(worlds2[1], p, sky2, sleeps2[1])
			observed_pass(op, worlds2[2], p, sky2, sleeps2[2], rec, "the second world's tick %d" % tick)
			observed_pass(qp, worlds2[3], p, sky2, sleeps2[3], rec_q, "the second world's tick %d" % tick)
			made = made and rp.advection is ReferenceGasAdvection and not (gp.advection is ReferenceGasAdvection)
			out["compared"] += 1
			var four: Array[CellWorld] = [worlds2[0], worlds2[1], worlds2[2], worlds2[3]]
			var four_s: Array[ChunkSleep] = [sleeps2[0], sleeps2[1], sleeps2[2], sleeps2[3]]
			var what := compare(gp, rp, op, qp, four, four_s, rec, rec_q)
			if what != "" and first == "":
				first = "the second world's tick %d: %s" % [tick, what]
			if tick == 0:
				fresh.run(worlds2[4], p, sky2, sleeps2[4])
				var fresh_what := runs_differ(gp, fresh, worlds2[0], worlds2[4], sleeps2[0], sleeps2[4], false)
				if (what == "" and fresh_what == "" and gp.link_calls == fresh.link_calls
						and gp.diffusion_calls == fresh.diffusion_calls and worlds2[0].state_hash() != h0):
					out["second_ok"] += 1
					_see(rec, walk, second_k, worlds2[0], 0)
		if made:
			out["made_ok"] += 1
		out["lists"].append(rec["seen_" + walk])
		out["firsts"].append(first if first != "" else "none")
		if out["where"].is_empty():
			out["where"] = rec["where_" + walk]
	return out
