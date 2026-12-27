class_name LiquidSettleStates
extends RefCounted
## The states the settle stage is judged on, each a whole LiquidState the
## device can be handed (liquid settling design 2026-11-23, sections 6.1
## to 6.9, 7.3 and 9.1; the settling plan's decision 7 and Task 18;
## amendment 3's Task F8). Not a test: no test_ prefix. The windowed
## stage parity (test_liquid_parity_stages.gd, clause 12) runs the
## device's flat settle stages on these states, a phase's plan and its
## apply, a phase whole and the stage whole, against the twin's.
##
## The states were laid for the stage's first law: its tests' pair
## states under their names, the arithmetic's edges, and six pairs no
## law test laid (guard_closed_by_an_out_particle,
## sink_medium_at_equal_amounts, sink_medium_of_two_substances,
## exchange_tries_tie and the two memo_ten_classes pairs of the settling
## plan's Task 20b), and since Task F9's review two more, the
## dead_pair_alone pairs (dead particles alone, for the device plan's
## clear in a pair of no live particle). They stand as states the solver
## takes. A comment at a state (pass counts, a closed guard, a move that
## crosses) gives what the first law did on it, kept as the reason the
## state was laid; the flat law's course on it, which is not that
## course, is what the parity compares. What each met under the first law (MUST_MEET, NEVER_MET, a
## case's "meets" and "leaves") left with that law in Task F8 (amendment
## 3, Task F6's review A): what the flat law meets on them is counted by the parity itself,
## from the twin's tally (LiqSettleTally, decision 5) and the order
## words of each pair's plan, and the parity fails on a count at 0.
##
## Since Task F8 the states also hold generated pairs of the sweep
## (LiquidSettleSweep, the generator of test_liquid_settle_phase.gd),
## named "sweep <seed>", the seeds of SWEEP_SEEDS: each was picked off
## the twin for what it holds (SWEEP_SEEDS' comment), so that every
## count of decision 5 is above 0 on the device's states (round4 among
## them, which no laid state reaches) and pairs of three and four
## classes with two exchanges made are among them (Task F8's context,
## item 2), and so that the two clauses of S31 that spike 8's set barely
## told apart (liqfall's gravity for a loud pair's single transfers, and
## loudway's leaving out of the exchanges' amounts a particle that moves
## against the way) each change a state's result here.
##
## A case is {"name", "state": the state before the stage, its fields
## formed (LiquidTestHelpers.settle_fields: the cell lists as the stage
## rebuilds them, type, fill_all and dominant of stage 3; a sweep pair's
## by LiquidSettleSweep.fields, the same stages) and its pressures laid
## by hand, "props": the substance table its solver is set up on}.
##
## The fixtures: "h" is LiquidTestHelpers.settle_pair(true), cells 5 and 6
## of a 4 by 3 ring of obstacles, which phase 1 pairs; "v" is
## settle_pair(false), cell 4 over cell 7 of a 3 by 4 ring, which phase 3
## pairs (the upper row 1, odd); "low" is a 3 by 5 ring with cell 4 an
## obstacle, cell 7 over cell 10, which phase 2 pairs (the upper row 2,
## even). A row of a cell is [substance, kind, amounts]; the particles are
## laid in a's rows and then b's, so their indexes run in that order;
## words are [particle, word, value] set before the fields are formed.
## Where the origin test's fixture gives every particle of a vertical
## pair's upper cell a sink credit of POS_ONE (test_liquid_settle.gd and
## test_liquid_settle_change.gd: a paced candidate is then due at once),
## the state is laid with `credit` true.

const L := preload("res://tests/unit/liquid_test_helpers.gd")
const H := preload("res://tests/unit/cell_test_helpers.gd")

const FRAC_ONE := FixedMath.FRAC_ONE
const POS_ONE := FixedMath.POS_ONE
const EIGHTH := FRAC_ONE / 8
const QUIET := LiquidConstants.QUIET_SPEED_Q
const LIQUID := LiquidConstants.KIND_LIQUID
const GAS := LiquidConstants.KIND_GAS
const SEDIMENT := LiquidConstants.KIND_SEDIMENT
const W_VEL_X := LiquidConstants.W_VEL_X
const W_VEL_Y := LiquidConstants.W_VEL_Y
const W_AMOUNT := LiquidConstants.W_AMOUNT
const W_ENERGY := LiquidConstants.W_ENERGY
const W_SOLUTE_A := LiquidConstants.W_SOLUTE_A
const W_SOLUTE_AMT_A := LiquidConstants.W_SOLUTE_AMT_A
const W_SOLUTE_B := LiquidConstants.W_SOLUTE_B
const W_SOLUTE_AMT_B := LiquidConstants.W_SOLUTE_AMT_B
const W_CARRY_X := LiquidConstants.W_CARRY_X
const W_CARRY_Y := LiquidConstants.W_CARRY_Y
const W_SINK_CREDIT := LiquidConstants.W_SINK_CREDIT
const WORD_MAX := LiquidMath.I32_MAX

const DRAWN_SEED := 1812
## The ten liquids of memo_props, densest first, in parts per million of
## water's density: each a class of its own (density_q >> 6).
const MEMO_DENSITIES: Array[int] = [13_000_000, 9_000_000, 7_000_000, 5_000_000, 3_000_000, 2_000_000, 1_500_000, 1_200_000, 1_100_000, 800_000]
## The sweep's seeds laid as states (Task F8; the header), each picked
## off the twin by a scratch scout over the sweep's first 12 000 seeds:
##   0, 7         sediment in a loud pair, a holder with an order;
##   1, 28        four classes, two exchanges made in one pair;
##   47           the same in a paced pair;
##   22, 25, 46, 74  a loud vertical pair whose single transfers take
##                gravity by liqfall (S31's third clause): the result
##                differs with the clause off; 25 also seats a moving
##                receiver;
##   43           a seated receiver that moves (S32's seat);
##   46, 74, 133, 305, 354  loudway (S31's second clause) leaves a
##                particle moving against the way out of the exchange's
##                amounts: the result differs with that part off;
##   192          a receiver moving against its delivery's way;
##   385          a due holder that gave the share and pays against a
##                whole crosser;
##   599          four classes, two exchanges and a walk passing a
##                particle over for its motion (way_skips);
##   2320, 6239, 7710  an exchange whose two walks run a fourth time
##                (the tally's round4: SETTLE_ROUNDS reached).
const SWEEP_SEEDS: Array[int] = [0, 1, 7, 22, 25, 28, 43, 46, 47, 74, 133, 192, 305, 354, 385, 599, 2320, 6239, 7710]


static func eighths(n: int, last: int = EIGHTH) -> Array[int]:
	## n amounts of an eighth of a cell, the last one `last`.
	var amounts: Array[int] = []
	for k in range(n):
		amounts.append(last if k == n - 1 else EIGHTH)
	return amounts


static func run_of(head: Array, count: int, tail: Array = []) -> Array[int]:
	## The amounts of `head`, then `count` eighths, then those of `tail`.
	var amounts: Array[int] = []
	for amount: int in head:
		amounts.append(amount)
	for _k in range(count):
		amounts.append(EIGHTH)
	for amount: int in tail:
		amounts.append(amount)
	return amounts


static func ring(props: CellProps, w: int, h: int) -> LiquidState:
	## A w by h state on the table `props` with a ring of obstacles
	## (LiquidTestHelpers.state's shape on any table).
	var s := LiquidState.new(w, h, props.size())
	s.set_substance_table(props)
	for y in range(h):
		for x in range(w):
			if x == 0 or y == 0 or x == w - 1 or y == h - 1:
				s.obstacle[y * w + x] = 1
	return s


static func fixture(props: CellProps, sort: String) -> LiquidState:
	## The pair fixture `sort` on the table: "h", "v" or "low" (the
	## header).
	if sort == "h":
		return ring(props, 4, 3)
	if sort == "v":
		return ring(props, 3, 4)
	assert(sort == "low", "LiquidSettleStates.fixture: not a fixture's name")
	var s := ring(props, 3, 5)
	s.obstacle[4] = 1
	return s


static func cell_a(sort: String) -> int:
	return 5 if sort == "h" else (4 if sort == "v" else 7)


static func cell_b(sort: String) -> int:
	return 6 if sort == "h" else (7 if sort == "v" else 10)


static func lay_rows(s: LiquidState, cell: int, rows: Array) -> void:
	for row: Array in rows:
		var sub: int = row[0]
		var kind: int = row[1]
		var amounts: Array[int] = []
		amounts.assign(row[2])
		L.lay(s, cell, sub, kind, amounts)


static func set_words(s: LiquidState, words: Array) -> void:
	for row: Array in words:
		var i: int = row[0]
		var word: int = row[1]
		var value: int = row[2]
		s.set_particle(i, word, value)


static func form(s: LiquidState) -> void:
	## The fields the stage reads, formed as a substep forms them before
	## it, and the changed flags lowered.
	L.settle_fields(s)
	s.changed.fill(0)


static func stand(props: CellProps, sort: String, rows_a: Array, rows_b: Array, words: Array = [], credit: bool = false,
		pressures: Array = []) -> LiquidState:
	## The fixture `sort` with a's rows and b's laid, the words set, with
	## `credit` every particle of a vertical pair's upper cell that no
	## word names a credit for given POS_ONE, the fields formed and the
	## two pressures laid ([p of a, p of b]; none: 0).
	var s := fixture(props, sort)
	lay_rows(s, cell_a(sort), rows_a)
	lay_rows(s, cell_b(sort), rows_b)
	set_words(s, words)
	if credit and sort != "h":
		var named := {}
		for row: Array in words:
			if row[1] == W_SINK_CREDIT:
				named[row[0]] = true
		for i in range(s.live):
			if s.cell_of_particle(i) == cell_a(sort) and not named.has(i):
				s.set_particle(i, W_SINK_CREDIT, POS_ONE)
	form(s)
	if pressures.size() == 2:
		s.p[cell_a(sort)] = pressures[0]
		s.p[cell_b(sort)] = pressures[1]
	return s


static func registry_props() -> CellProps:
	## The game's substance table, the registry's files in its order.
	var registry := load("res://src/substance/substance_registry.gd")
	var defs: Array = [null]
	for path: String in registry.SUBSTANCE_PATHS:
		defs.append(load(path) as SubstanceDef)
	return CellProps.from_substances(defs)


static func carried(props: CellProps) -> Array:
	## The substances of the table a liquid particle is of, each with its
	## kind, as [id, kind]: a liquid as KIND_LIQUID, a gas as KIND_GAS, a
	## powder as KIND_SEDIMENT; a solid is no particle's substance.
	var found: Array = []
	for id in range(1, props.size()):
		if props.phase[id] == SubstanceDef.Phase.LIQUID:
			found.append([id, LIQUID])
		elif props.phase[id] == SubstanceDef.Phase.GAS:
			found.append([id, GAS])
		elif props.phase[id] == SubstanceDef.Phase.POWDER:
			found.append([id, SEDIMENT])
	return found


static func _pick(n: int, what: int, at: int) -> int:
	return FixedMath.hash32(DRAWN_SEED, n, what, at)


static func drawn(n: int, props: CellProps) -> LiquidState:
	## Pair n of the drawn pairs, drawn by FixedMath.hash32 under
	## DRAWN_SEED on the table `props` (the registry's): one of the three
	## fixtures (two draws in four the horizontal one), each cell laid
	## with 0 to 7 particles of a palette of one to four of the table's
	## carried substances, each with its kind. The amounts are 1 to
	## FRAC_ONE: by the pair's shape they fill a cell, leave it part full,
	## stand a quantum off a cell, pass it by up to a cell or crowd it
	## with two to four cells; one cell in three is laid in eighths, one
	## particle in sixteen is a single quantum, one in sixteen a whole
	## cell, and one in twenty-four is followed by a dead particle. One
	## particle in four carries a solute (a second key of its class), and
	## every particle an energy, small motion words and a sink credit: 0,
	## POS_ONE, -POS_ONE, or a figure from -POS_ONE to POS_ONE. One pair
	## in six has a particle at the quiet gate or past it (a loud pair),
	## one in six a particle one quantum under it. The fields are formed
	## and the pressures laid by the pair's sort: 0, small, up to 2^20,
	## any positive word, or 2^31 - 1 in one cell and a negative word in
	## the other.
	var ids := carried(props)
	var sorts: Array[String] = ["h", "h", "v", "low"]
	var sort := sorts[_pick(n, 0, 0) % 4]
	var s := fixture(props, sort)
	var shape := _pick(n, 1, 0) % 8
	var palette: Array = []
	for k in range(1 + _pick(n, 2, 0) % 4):
		palette.append(ids[_pick(n, 3, k) % ids.size()])
	var speed_sort := _pick(n, 4, 0) % 6
	var speeds: Array[int] = [QUIET, -QUIET, QUIET + 1 + _pick(n, 5, 0) % QUIET, -WORD_MAX - 1, QUIET - 1, 1 - QUIET]
	var fast_at := -1
	for side in range(2):
		var cell := cell_a(sort) if side == 0 else cell_b(sort)
		var room := FRAC_ONE
		if shape == 0:
			room = 300_000 + _pick(n, 6, side) % 900_000
		elif shape == 1:
			room = FRAC_ONE + _pick(n, 6, side) % 3 - 1
		elif shape == 2:
			room = FRAC_ONE + _pick(n, 6, side) % FRAC_ONE
		elif shape == 3:
			room = (2 + _pick(n, 6, side) % 3) * FRAC_ONE
		var in_eighths := _pick(n, 7, side) % 3 == 0
		var count := _pick(n, 8, side) % 8
		for j in range(count):
			var at := side * 16 + j
			var amount := room
			if j < count - 1:
				amount = mini(room, 1 + _pick(n, 9, at) % maxi(1, 2 * room / count))
				if in_eighths and room >= EIGHTH:
					amount = EIGHTH
			var edge := _pick(n, 10, at) % 16
			if edge == 0:
				amount = 1
			elif edge == 1:
				amount = FRAC_ONE
			amount = mini(mini(amount, room), FRAC_ONE)
			if amount <= 0:
				continue
			room -= amount
			var sub: Array = palette[_pick(n, 11, at) % palette.size()]
			var substance: int = sub[0]
			var kind: int = sub[1]
			var i := L.lay(s, cell, substance, kind, [amount])[0]
			s.set_particle(i, W_ENERGY, _pick(n, 12, at) % 100_000)
			if _pick(n, 13, at) % 4 == 0:
				var solute: Array = ids[_pick(n, 14, at) % ids.size()]
				var solute_id: int = solute[0]
				s.set_particle(i, W_SOLUTE_A, solute_id)
				s.set_particle(i, W_SOLUTE_AMT_A, _pick(n, 15, at) % 5000)
			s.set_particle(i, W_VEL_X, _pick(n, 16, at) % 201 - 100)
			s.set_particle(i, W_VEL_Y, _pick(n, 17, at) % 201 - 100)
			s.set_particle(i, W_CARRY_X, _pick(n, 18, at) % 15 - 7)
			s.set_particle(i, W_CARRY_Y, _pick(n, 19, at) % 15 - 7)
			var credit := 0
			var credit_sort := _pick(n, 20, at) % 5
			if credit_sort == 1:
				credit = POS_ONE
			elif credit_sort == 2:
				credit = -POS_ONE
			elif credit_sort > 2:
				credit = _pick(n, 21, at) % (2 * POS_ONE + 1) - POS_ONE
			s.set_particle(i, W_SINK_CREDIT, credit)
			if fast_at < 0 or _pick(n, 22, at) % 3 == 0:
				fast_at = i
			if _pick(n, 23, at) % 24 == 0:
				L.lay(s, cell, substance, kind, [0])
	form(s)
	## The speed at the gate is laid behind the fields: the stage reads
	## the word alone, and the stages that form the fields are not laid
	## for a speed at a word's end.
	if speed_sort < 2 and fast_at >= 0:
		var speed := speeds[_pick(n, 24, 0) % 4 if speed_sort == 0 else 4 + _pick(n, 24, 0) % 2]
		s.set_particle(fast_at, W_VEL_X if _pick(n, 25, 0) % 2 == 0 else W_VEL_Y, speed)
		s.changed.fill(0)
	var pressure_sort := _pick(n, 26, 0) % 6
	for side in range(2):
		var cell := cell_a(sort) if side == 0 else cell_b(sort)
		var p := 0
		if pressure_sort == 2:
			p = _pick(n, 27, side) % 1000
		elif pressure_sort == 3:
			p = _pick(n, 27, side) % (FRAC_ONE + 1)
		elif pressure_sort == 4:
			p = _pick(n, 27, side) & WORD_MAX
		elif pressure_sort == 5:
			p = WORD_MAX if side == _pick(n, 28, 0) % 2 else -1 - (_pick(n, 27, side) & WORD_MAX)
		s.p[cell] = p
	return s


static func heavy_props() -> CellProps:
	## The fixture's table with "Heavy", a liquid of the top class,
	## 1_048_575 (N8's end): 63_999_999 ppm is density_q 67_108_862, which
	## the shift by SETTLE_RHO_SHIFT takes to 2^20 - 1.
	var p := L.props()
	p.add_ppm("Heavy", SubstanceDef.Phase.LIQUID, 63_999_999, 33_000, 300_000, 1_000_000, Color.WHITE, 1_000_000, 150_000)
	return p


static func light_props() -> CellProps:
	## The fixture's table with "Light", a liquid of steam's class, 9.
	var p := L.props()
	p.add_ppm("Light", SubstanceDef.Phase.LIQUID, 600, 1_000_000, 300_000, 1_000_000, Color.WHITE, 1_000_000, 300_000)
	return p


static func _liq(sub: int, amounts: Array) -> Array:
	return [sub, LIQUID, amounts]


static func _sand(amounts: Array) -> Array:
	return [H.SAND, SEDIMENT, amounts]


static func _steam(amounts: Array) -> Array:
	return [H.STEAM, GAS, amounts]


static func _case(rows: Array[Dictionary], case_name: String, props: CellProps, s: LiquidState) -> void:
	rows.append({"name": case_name, "state": s, "props": props})


static func _put(rows: Array[Dictionary], case_name: String, sort: String, rows_a: Array, rows_b: Array, words: Array = [],
		credit: bool = false, pressures: Array = []) -> void:
	## A case of the fixture `sort` on the fixture's table.
	var props := L.props()
	_case(rows, case_name, props, stand(props, sort, rows_a, rows_b, words, credit, pressures))


static func credits_at(first: int, values: Array) -> Array:
	## Sink credit words for the particles from `first` on.
	var words: Array = []
	for k in range(values.size()):
		words.append([first + k, W_SINK_CREDIT, values[k]])
	return words


static func tracer_rows() -> Array:
	## An eighth of mercury over water, cell over cell (design 6.10's
	## tracer): [a's rows, b's rows].
	return [[_liq(H.MERCURY, [EIGHTH]), _liq(H.WATER, eighths(7))], [_liq(H.WATER, eighths(8))]]


static func grain_rows() -> Array:
	## A grain of sand of 16_573 q over water (design 6.10's exchange with
	## change): [a's rows, b's rows].
	return [[_sand([16_573]), _liq(H.WATER, run_of([114_499], 7))], [_liq(H.WATER, eighths(8))]]


static func cases() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	_level_cases(rows)
	_pair_cases(rows)
	_whole_cases(rows)
	_share_cases(rows)
	_xshare_cases(rows)
	_change_cases(rows)
	_sink_cases(rows)
	_edge_cases(rows)
	_memo_cases(rows)
	_scene_cases(rows)
	_sweep_cases(rows)
	return rows


static func _level_cases(rows: Array[Dictionary]) -> void:
	## The whole moves, the gates and the guard (test_liquid_settle.gd,
	## Tasks 3 and 4).
	var water := H.WATER
	var mercury := H.MERCURY
	_put(rows, "level_three_one", "h", [_liq(water, eighths(3))], [_liq(water, eighths(1))])
	_put(rows, "level_one_three", "h", [_liq(water, eighths(1))], [_liq(water, eighths(3))])
	_put(rows, "level_two_one", "h", [_liq(water, eighths(2))], [_liq(water, eighths(1))])
	_put(rows, "level_one_none", "h", [_liq(water, eighths(1))], [])
	_put(rows, "move_two_classes", "v", [_liq(water, [EIGHTH]), _liq(mercury, [EIGHTH])], [_liq(water, eighths(4))],
		[], true)
	_put(rows, "relief_before_gravity", "v", [_liq(water, eighths(2))], [_liq(water, eighths(9))], [], true)
	var pressed: Array = [[100, 40], [40, 100], [70, 70], [100, -50]]
	for pair: Array in pressed:
		_put(rows, "pressed_%d_%d" % pair, "h", [_liq(water, eighths(9))], [_liq(water, eighths(8))], [], false, pair)
	_put(rows, "sped_three_at_the_gate", "h", [_liq(water, eighths(3))], [_liq(water, [EIGHTH])], [[3, W_VEL_Y, QUIET]])
	_put(rows, "sped_three_under_the_gate", "h", [_liq(water, eighths(3))], [_liq(water, [EIGHTH])],
		[[3, W_VEL_Y, QUIET - 1]])
	_put(rows, "sped_nine_at_the_gate", "h", [_liq(water, eighths(9))], [_liq(water, [EIGHTH])], [[9, W_VEL_X, -QUIET]])
	_put(rows, "sped_nine_under_the_gate", "h", [_liq(water, eighths(9))], [_liq(water, [EIGHTH])], [[9, W_VEL_X, 1 - QUIET]])
	## Order by index: the particles of a laid around one of b, so a's
	## order is not a run of indexes.
	var props := L.props()
	var around := fixture(props, "h")
	L.lay(around, 5, water, LIQUID, [EIGHTH])
	L.lay(around, 6, water, LIQUID, [EIGHTH])
	L.lay(around, 5, water, LIQUID, eighths(2))
	form(around)
	_case(rows, "ties_to_first_around", props, around)
	var u := 16_384
	_put(rows, "ties_across_classes", "h", [_liq(water, [4 * u, 51 * u])], [_liq(mercury, [6 * u, 6 * u])])
	var forty: Array[int] = []
	for _k in range(40):
		forty.append(16_384)
	_put(rows, "pass_cap_forty", "v", [_liq(water, forty)], [], [], true)
	_put(rows, "guard_closed_three", "h", [_liq(mercury, [FRAC_ONE, FRAC_ONE, FRAC_ONE])], [])
	_put(rows, "guard_closed_mixed", "h", [_liq(water, [1]), _liq(mercury, [FRAC_ONE, FRAC_ONE, FRAC_ONE])], [])
	## The guard reads the largest live amount, the out particles among
	## them (N5; LiqSettle.gravity_open: "they stand in the fills"). Cell
	## a holds twenty eighths of water (particles 0 to 19), a whole cell
	## of steam (20), which is out beside the liquids, and forty eighths
	## of mercury (21 to 60): a fill of 60 * 131_072 + 1_048_576 =
	## 8_912_896; b is empty. With the steam's whole cell and mercury's
	## class the guard is closed while the larger fill is at least
	## 2_873_853 (221_185 * 4_971_005 = 1_099_511_740_925, not under
	## 2^40), and it is at every pass: after 31 moves of an eighth a
	## still holds 4_849_664. From the particles that take part the
	## largest amount would be an eighth: (221_184 * 131_072 >> 20) + 1
	## = 27_649, times at most 1_048_576 + 131_072 + 8_912_896 =
	## 10_092_544, is 279_048_749_056, under 2^40: open. So every pass is
	## closed and only relief counts. A move of an eighth from a to b
	## relieves at every pass (at the thirty-second, a's excess is
	## 3_801_088 and b's 3_014_656: 131_072 * (131_072 - 7_602_176 +
	## 6_029_312 + 131_072) is under 0), every eighth of a relieves
	## alike, and the first in a's order crosses: the twenty waters, then
	## twelve mercuries, when the pass cap of 32 ends the pair. (A share
	## is the equalising amount, half the fills' difference, which is
	## over a cell until pass 26 and then an eighth's worth, the whole
	## move's value, which comes first.) Were a pass open, the gravity
	## change would tell the water's move from the mercury's and other
	## particles would cross. No law test of Tasks 3 to 9 lays this pair.
	_put(rows, "guard_closed_by_an_out_particle", "h",
		[_liq(water, eighths(20)), _steam([FRAC_ONE]), _liq(mercury, eighths(40))], [])
	_put(rows, "gas_alone_relieves", "h", [_steam(eighths(9))], [])
	_put(rows, "water_alone_relieves", "h", [_liq(water, eighths(9))], [])
	_put(rows, "gas_beside_liquid", "h", [_steam(eighths(9))], [_liq(water, [EIGHTH])])
	_put(rows, "gas_with_water_in_a", "h", [_steam(eighths(8)), _liq(water, [EIGHTH])], [])
	for late: Array in [[4, 9], [7, 8]]:
		## A gas laid after the fields were formed: the cell's fill of
		## stage 3 does not count it.
		var thin := fixture(props, "v")
		L.lay(thin, 4, H.STEAM, GAS, [EIGHTH])
		L.lay(thin, 7, H.STEAM, GAS, [EIGHTH])
		form(thin)
		var late_cell: int = late[0]
		var late_count: int = late[1]
		L.lay(thin, late_cell, H.STEAM, GAS, eighths(late_count))
		LiqCellLists.run(thin)
		_case(rows, "thin_gas_%d_%d" % late, props, thin)
	for count_b: int in [3, 4]:
		_put(rows, "film_over_%d" % count_b, "v", [_liq(water, [EIGHTH])], [_liq(water, eighths(count_b))], [[0, W_VEL_Y, 5000]])


static func _pair_cases(rows: Array[Dictionary]) -> void:
	## The pair's read (test_liquid_settle_pair.gd, Task 3).
	var water := H.WATER
	var mercury := H.MERCURY
	_put(rows, "classes_by_shift", "h", [_liq(water, [300_000]), _steam([1000])], [_sand([200_000]), _liq(mercury, [EIGHTH])], [], false, [100, -5])
	_put(rows, "dead_particle_absent", "h", [_liq(water, [EIGHTH]), _liq(mercury, [0]), _liq(water, [EIGHTH])], [_liq(water, [EIGHTH])], [[1, W_VEL_X, 100_000]])
	_put(rows, "out_particles_count", "v", [_liq(water, [EIGHTH]), _steam([1000])], [_steam([2000]), _liq(water, [EIGHTH])])
	_put(rows, "one_class_two_keys", "h", [_liq(water, [300_000, 300_000])], [_liq(water, [200_000, 150_000])],
		[[2, W_SOLUTE_A, H.ASH], [2, W_SOLUTE_AMT_A, 1000], [3, W_SOLUTE_A, H.ASH], [3, W_SOLUTE_AMT_A, 1000]])
	_put(rows, "one_class_upright", "v", [_liq(water, [300_000, 300_000])], [_liq(water, [200_000, 150_000])], [[0, W_SINK_CREDIT, 1111], [1, W_SINK_CREDIT, -2222]])
	_put(rows, "flight_over_air", "v", [_liq(water, [EIGHTH])], [])
	## Pairs of open cells that hold particles and none live (Task F9's
	## review, Important 1): dead particles alone, two in a and one in b,
	## in the phase that pairs a with b, so the pair is listed in both
	## cells' runs and skipped by S2 (LiqSettle.pair_runs false). The
	## twin's phase clears its order array and plans nothing here; the
	## device's plan reaches its third clear path (liq_settle_plan's
	## plan_pair: no live particle, both runs' order words cleared). The
	## other phases pair each cell with the ring (the obstacle return).
	_put(rows, "dead_pair_alone", "h", [_liq(water, [0]), _liq(mercury, [0])], [_sand([0])])
	_put(rows, "dead_pair_alone_upright", "v", [_liq(water, [0]), _liq(mercury, [0])], [_sand([0])])


static func _whole_cases(rows: Array[Dictionary]) -> void:
	## The swap and the exchange (test_liquid_settle.gd, Tasks 5 and 6).
	var water := H.WATER
	var mercury := H.MERCURY
	var tracer := tracer_rows()
	var motion: Array = [
		[0, W_VEL_X, 100], [0, W_VEL_Y, 200], [0, W_CARRY_X, 3], [0, W_CARRY_Y, 4], [8, W_VEL_X, 100], [8, W_VEL_Y, 200], [8, W_CARRY_X, 3],
		[8, W_CARRY_Y, 4],
	]
	_put(rows, "tracer_first_swap", "v", tracer[0], tracer[1], motion, true)
	_put(rows, "swap_levels_an_interface", "h", [_liq(mercury, eighths(8))], [_liq(water, eighths(8))])
	_put(rows, "swap_loud_at_the_gate", "v", tracer[0], tracer[1], [[1, W_VEL_X, QUIET]], true)
	_put(rows, "swap_loud_under_the_gate", "v", tracer[0], tracer[1], [[1, W_VEL_X, QUIET - 1]], true)
	_put(rows, "swap_loud_relief", "v", [_liq(mercury, [300_000]), _liq(water, eighths(6))],
		[_liq(water, [262_144, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, 93_216])],
		[[1, W_VEL_X, QUIET]], true)
	var crowd := _liq(mercury, [FRAC_ONE, FRAC_ONE])
	_put(rows, "swap_closed", "v", [_liq(mercury, [300_000]), _liq(water, eighths(5)), crowd],
		[_liq(water, eighths(7)), _liq(mercury, [224_288]), crowd], [], true)
	var one_for_two: Array = [[_liq(mercury, [2 * EIGHTH]), _liq(water, eighths(6))], [_liq(water, eighths(8))]]
	_put(rows, "exchange_one_for_two", "v", one_for_two[0], one_for_two[1], [], true)
	_put(rows, "exchange_one_for_two_even_row", "low", one_for_two[0], one_for_two[1], [], true)
	_put(rows, "three_tries_one_short", "v", [_liq(mercury, [300_000]), _liq(water, [EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, 93_216])],
		[_liq(water, eighths(8, 93_216))], [], true)
	_put(rows, "three_tries_reaching", "v", [_liq(mercury, [300_000]), _liq(water, eighths(5))], [_liq(water, eighths(9, 93_216))], [], true)
	_put(rows, "three_tries_all_short", "v", [_liq(mercury, [FRAC_ONE])], [_liq(water, eighths(5))], [], true)
	_put(rows, "three_classes_below", "v", [_liq(mercury, [2 * EIGHTH])], [_sand([2 * EIGHTH]), _liq(water, eighths(5))], [], true)
	var mixed_b: Array = []
	for _k in range(4):
		mixed_b.append(_sand([EIGHTH]))
		mixed_b.append(_liq(water, [EIGHTH]))
	_put(rows, "three_classes_alternating", "v", [_liq(mercury, [2 * EIGHTH]), _liq(water, eighths(6))], mixed_b, [], true)
	_put(rows, "exchange_from_below", "v", [_liq(mercury, eighths(8))], [_liq(water, [2 * EIGHTH]), _liq(water, eighths(6))], [], true)
	_put(rows, "exchange_loud_at_the_gate", "v", one_for_two[0], one_for_two[1],
		[[1, W_VEL_Y, -QUIET]], true)
	_put(rows, "exchange_loud_under_the_gate", "v", one_for_two[0], one_for_two[1], [[1, W_VEL_Y, 1 - QUIET]], true)
	_put(rows, "exchange_not_in_a_closed_pass", "v", [_liq(mercury, [300_000]), _liq(water, eighths(5)), crowd],
		[_liq(water, eighths(8, 224_288)), crowd], [], true)
	_put(rows, "exchange_needs_two_classes", "v", [_liq(mercury, [300_000, 300_000])], [_liq(mercury, [200_000, 150_000])], [], true)
	_put(rows, "exchange_out_particles_absent", "v", [_liq(mercury, [2 * EIGHTH]), _liq(water, eighths(6))], [_steam([EIGHTH]), _liq(water, eighths(7))], [], true)
	_put(rows, "exchange_out_beside", "h", [_steam([EIGHTH]), _liq(water, eighths(7))], [_liq(mercury, eighths(8))])
	var light := light_props()
	var light_id := light.id_of("Light")
	_case(rows, "group_passes_over_out", light,
		stand(light, "v", [_liq(water, [2 * EIGHTH]), _liq(light_id, eighths(6))], [_steam([EIGHTH]), _liq(light_id, eighths(7))], [], true))
	var u := 65_536
	_put(rows, "swap_exchange_ties", "h", [_liq(water, [3 * u, 2 * u])], [_liq(mercury, [2 * u])])
	_put(rows, "swap_exchange_ties_keyed", "h", [_liq(water, [3 * u, 2 * u, 3 * u])], [_liq(mercury, [2 * u, 4 * u, 2 * u])], [[1, W_SOLUTE_A, H.ASH]])
	for sort: String in ["h", "v"]:
		_put(rows, "valued_" + sort, sort, [_liq(mercury, eighths(2)), _liq(water, eighths(1))], [_liq(water, eighths(4)), _liq(mercury, eighths(1))], [], true)
	_put(rows, "whole_mercury_over_water", "v", [_liq(mercury, [FRAC_ONE])], [_liq(water, eighths(8))], [], true)
	## The tie of an exchange's two tries (S8, S7; the state the review of
	## Task 18 found): no law test lays it, and without it the order of
	## the two tries is held by nothing (the pack with the reaching count
	## tried first equals the twin on every other state). Side by side, u
	## a sixteenth of a cell (65_536): a holds 4 u and 4 u of mercury
	## (particles 0 and 1) and 5 u of water (2); b holds water of 1 u, 2 u,
	## 2 u and 8 u (3 to 6). The waters 2, 3, 4 and 6 carry ash as their
	## first solute and are of one key; particle 5 is of a key no other
	## particle holds. Both cells hold 13 u, no pressure is laid, so a
	## candidate whose net transfer is at most 3 u leaves the compression
	## as it is, 0.
	## In a pair side by side (hh = 0) a cell of M of mercury under W of
	## water holds the gravity rho_m * M^2 + rho_w * W * (2 * M + W) (S6:
	## each class by its own amount and twice what lies under it; the
	## slopes of slope_of are its derivatives). When t of mercury passes
	## from a to b and s of water from b to a it changes by
	##   rho_m * ((M_a - t)^2 + (M_b + t)^2 - M_a^2 - M_b^2)
	##   + 2 * rho_w * t * (W_b - W_a)
	##   + 2 * rho_w * (s^2 - s * (F_b - F_a + 2 * t)),
	## F the two fills. Where the fills are equal the last line is 2 *
	## rho_w * ((s - t)^2 - t^2): the water's sum counts by its distance
	## from the mercury's amount alone, on whichever side of it.
	## S8's walk of b's water for particle 0 (t = 4 u) sums 1 u, 3 u and
	## 5 u and stops at the third particle, whose sum passes 4 u: the
	## tries are the first two (3 u, the count one short) and then the
	## first three (5 u, the reaching count), 1 u either side of 4 u. Each
	## is valued, with M_a = 8 u, M_b = 0, W_a = 5 u and W_b = 13 u,
	##   rho_m * (16 + 16 - 64) u^2 + 2 * rho_w * 4 * 8 u^2
	##   + 2 * rho_w * (1 - 16) u^2 = (-32 * rho_m + 34 * rho_w) * u^2
	##   = (-7_077_888 + 557_056) * 2^32 = -28_006_760_182_710_272,
	## and each leaves the compression as it is (a net of 1 u to b, of 1 u
	## to a). S8 gives the count one short first and S7 gives a tie to the
	## first: the first two cross.
	## The rest of the first pass, by the same formula. A move out of a
	## puts b past a cell (a's least particle is 4 u), and so does the 8 u
	## out of b; a water of 1 u or 2 u out of b raises the gravity (2 *
	## rho_w * s^2). The swap of a mercury for the water of 1 u is (-32 *
	## rho_m + 50 * rho_w) * u^2 = -26_880_860_275_867_648 and for one of
	## 2 u (-32 * rho_m + 40 * rho_w) * u^2 = -27_584_547_717_644_288,
	## both above the tries (s further from t); for the 8 u it puts a past
	## a cell. Out of b, the try of a water of 1 u or 2 u for a's first
	## mercury is that swap again, and the 8 u for both mercuries mirrors
	## the pair: 0. Particle 1's tries are particle 0's, later. No key
	## stands in both cells off its optimum (the ash key's is 0 at equal
	## fills; mercury is in a alone, so no exchange share either). The
	## exchange with change, particle 0 for the first two waters and 1 u
	## of the third, would be valued (-32 * rho_m + 32 * rho_w) * u^2 =
	## -28_147_497_671_065_600, under the tries: it is refused, because
	## particle 5, the giver of the change, has no receiver of its key in
	## a or among the crossing two (S17); out of b, a water's change
	## would be mercury's to give and no mercury stands in b to take it.
	## That is what the solute words are for: without them particle 0's
	## change is taken and the tries' order shows nowhere. The outcome of
	## the first law's stage was derived in the pack's test
	## (settle_pack_equals_twin_on_states, which left with the pack and
	## that law: Task F6).
	## Why a pair side by side: a tie needs the two tries at one distance
	## either side of the particle's amount and both leaving the
	## compression as it is, which equal fills under a cell give. In a
	## vertical pair the upper cell's height stands in its slopes: for a
	## mercury leaving the upper cell the last line's F_b - F_a becomes
	## F_b - F_a - FRAC_ONE, so the tie asks a lower cell a whole cell
	## fuller than the upper, which is over a cell, where the two tries'
	## opposite nets change the compression unlike. No tie was found in
	## a vertical pair by search either (Task 18's and its review's).
	_put(rows, "exchange_tries_tie", "h", [_liq(mercury, [4 * u, 4 * u]), _liq(water, [5 * u])], [_liq(water, [u, 2 * u, 2 * u, 8 * u])],
		[[2, W_SOLUTE_A, H.ASH], [3, W_SOLUTE_A, H.ASH], [4, W_SOLUTE_A, H.ASH], [6, W_SOLUTE_A, H.ASH]])


static func _share_cases(rows: Array[Dictionary]) -> void:
	## The share (test_liquid_settle_share.gd, Task 7).
	var water := H.WATER
	var mercury := H.MERCURY
	var three: Array[int] = [200_000, 200_000, 200_000]
	var two: Array[int] = [200_000, 200_000]
	_put(rows, "share_worked_water", "h", [_liq(water, three)], [_liq(water, two)])
	_put(rows, "share_worked_mercury", "h", [_liq(mercury, three)], [_liq(mercury, two)])
	_put(rows, "share_film", "v", [_liq(mercury, [80_000])], [_liq(mercury, eighths(8, 51_222))])
	_put(rows, "share_remainder_under", "h", [_liq(mercury, [300_000, 100_000])], [_liq(mercury, [200_002])])
	_put(rows, "share_remainder_at", "h", [_liq(mercury, [300_000, 100_000])], [_liq(mercury, [200_000])])
	_put(rows, "share_ceiling_near", "h", [_liq(mercury, [900_000, 400_000])], [_liq(mercury, [FRAC_ONE - 3000])])
	_put(rows, "share_ceiling_smallest", "h", [_liq(mercury, [900_000, 400_000])], [_liq(mercury, [FRAC_ONE, 30_000, 30_000])])
	_put(rows, "share_ceiling_mirrored", "h", [_liq(mercury, [FRAC_ONE - 3000])], [_liq(mercury, [900_000, 400_000])])
	var registry := registry_props()
	var bands: Array = [["Mercury", 202_047, 200_000], ["Oil", 202_047, 200_000], ["Mercury", 202_048, 200_000], ["Oil", 202_048, 200_000],
		["Mercury", 200_000, 202_047], ["Mercury", 200_000, 202_048]]
	for band: Array in bands:
		var sub_name: String = band[0]
		var sub := registry.id_of(sub_name)
		var amount_a: int = band[1]
		var amount_b: int = band[2]
		_case(rows, "share_band_%s_%d_%d" % band, registry, stand(registry, "h", [_liq(sub, [amount_a])], [_liq(sub, [amount_b])]))
	var motion: Array = [[0, W_VEL_X, 100], [0, W_VEL_Y, 200], [0, W_CARRY_X, 3], [0, W_CARRY_Y, 4], [2, W_VEL_X, -50], [2, W_VEL_Y, 60],
		[2, W_CARRY_X, 5], [2, W_CARRY_Y, -6]]
	_put(rows, "share_level", "h", [_liq(mercury, [200_000])], [_liq(mercury, [900_000, 100_000])])
	_put(rows, "share_upright", "v", [_liq(mercury, [200_000])], [_liq(mercury, [900_000, 100_000])], motion)
	_put(rows, "share_books", "h", [_liq(water, three)], [_liq(water, two)],
		[[0, W_ENERGY, 1001], [0, W_SOLUTE_AMT_A, 7], [0, W_SOLUTE_AMT_B, 3], [3, W_ENERGY, 40], [3, W_SOLUTE_AMT_A, 2]])
	_put(rows, "share_with_dead_in_b", "h", [_liq(mercury, [300_000])], [_liq(mercury, [0, 200_000])])
	_put(rows, "share_with_dead_alone", "h", [_liq(mercury, [300_000])], [_liq(mercury, [0])])
	_put(rows, "share_with_dead_in_a", "h", [_liq(mercury, [0, 300_000])], [_liq(mercury, [200_000])])
	_put(rows, "share_two_keys", "h", [_liq(water, [150_000]), _liq(water, [250_000])], [_liq(water, [200_000]), _liq(water, [100_000])], [[1, W_SOLUTE_A, H.ASH], [3, W_SOLUTE_A, H.ASH]])
	_put(rows, "share_ends_film", "v", [_liq(mercury, [80_000])], [_liq(mercury, [FRAC_ONE - 1])])
	_put(rows, "share_ends_quantum", "h", [_liq(mercury, [1])], [_liq(mercury, [600_000])])
	_put(rows, "share_ends_ones", "h", [_liq(mercury, [1, 1, 1])], [_liq(mercury, [1])])
	_put(rows, "share_ends_salted", "h", [_liq(mercury, [1]), _liq(mercury, [FRAC_ONE])], [_liq(mercury, [100_000])],
		[[1, W_SOLUTE_A, H.ASH], [1, W_SOLUTE_AMT_A, 5], [2, W_VEL_X, QUIET]])
	_put(rows, "share_ends_whole", "h", [_liq(mercury, [FRAC_ONE])], [_liq(mercury, [FRAC_ONE])])
	_put(rows, "share_range_words", "h", [_liq(mercury, [1])], [_liq(mercury, [FRAC_ONE - 1])],
		[[0, W_ENERGY, WORD_MAX], [0, W_SOLUTE_A, H.ASH], [0, W_SOLUTE_AMT_A, WORD_MAX], [1, W_SOLUTE_A, H.ASH]])
	_put(rows, "share_range_words_wide", "h", [_liq(mercury, [600_000])], [_liq(mercury, [400_000])],
		[[0, W_ENERGY, WORD_MAX], [0, W_SOLUTE_A, H.ASH], [0, W_SOLUTE_AMT_A, WORD_MAX], [1, W_SOLUTE_A, H.ASH]])
	_put(rows, "share_two_classes_sums", "h", [_liq(mercury, [200_000]), _liq(water, [300_000])], [_liq(mercury, [200_000]), _liq(water, [100_000])])
	_put(rows, "share_over", "h", [_liq(mercury, [900_000, 200_000])], [_liq(mercury, [100_000])])
	_put(rows, "share_over_loud", "h", [_liq(mercury, [900_000, 200_000])], [_liq(mercury, [100_000])],
		[[2, W_VEL_X, QUIET]])
	_put(rows, "share_crowd_closed", "h", [_liq(mercury, [FRAC_ONE, FRAC_ONE, FRAC_ONE, 300_000])], [_liq(mercury, [FRAC_ONE, FRAC_ONE, 100_000])])
	var heavy := heavy_props()
	var heavy_id := heavy.id_of("Heavy")
	_case(rows, "share_heavy_closed", heavy, stand(heavy, "h", [_liq(heavy_id, [900_000, 400_000])], [_liq(heavy_id, [700_000])]))
	_put(rows, "share_out_particles_absent", "h", [_steam([300_000]), _liq(water, [200_000])], [_steam([100_000]), _liq(water, [200_000])])
	_put(rows, "share_whole_amount_ties", "h", [_liq(mercury, [60_000]), _steam(eighths(8))], [_liq(mercury, [100_000])],
		[[9, W_VEL_X, QUIET]])


static func _xshare_cases(rows: Array[Dictionary]) -> void:
	## The exchange share (test_liquid_settle_share.gd, Task 8).
	var water := H.WATER
	var mercury := H.MERCURY
	_put(rows, "xshare_level", "h", [_liq(mercury, [500_000]), _liq(water, [548_576])], [_liq(mercury, [500_000]), _liq(water, [548_576])])
	_put(rows, "xshare_near", "h", [_liq(mercury, [500_001]), _sand([548_575])], [_liq(mercury, [500_000]), _sand([548_576])])
	_put(rows, "xshare_shut", "v", [_liq(mercury, [500]), _liq(water, [1_048_076])], [_liq(mercury, [500_000]), _liq(water, [548_576])])
	var scenes: Array = [
		["h", [700_000], [348_576], [100_000], [948_576]], ["h", [200_000, 250_000, 250_000], [348_576], [100_000], [948_576]],
		["h", [700_000], [348_576], [100_000], [228_576, 240_000, 240_000, 240_000]],
		["h", [150_000, 250_000, 250_000, 50_000], [100_000, 100_000, 148_576], [60_000, 20_000, 20_000], [300_000, 348_576, 300_000]],
		["v", [300_000], [748_576], [950_000], [400_000]], ["v", [300_000], [950_000], [500_000], [548_576]],
		["v", [1023], [1_047_553], [500_000], [548_576]], ["v", [1024], [1_047_552], [500_000], [548_576]],
		["h", [502_047], [546_529], [500_000], [548_576]], ["h", [502_048], [546_528], [500_000], [548_576]],
		["h", [600_001], [448_575], [400_000], [648_576]],
	]
	for at in range(scenes.size()):
		var scene: Array = scenes[at]
		var sort: String = scene[0]
		_put(rows, "xshare_scene_%d" % at, sort, [_liq(mercury, scene[1]), _sand(scene[2])], [_liq(mercury, scene[3]), _sand(scene[4])])
	_put(rows, "xshare_amount_and_bands", "h", [_liq(mercury, [502_048]), _liq(water, [546_528])], [_liq(mercury, [500_000]), _liq(water, [548_576])])
	for lighter: Array in [[water, LIQUID, "water"], [H.SAND, SEDIMENT, "sand"]]:
		var light_sub: int = lighter[0]
		var light_kind: int = lighter[1]
		var light_name: String = lighter[2]
		var rows_a: Array = [_liq(mercury, [300_000]), [light_sub, light_kind, [748_576]]]
		var rows_b: Array = [_liq(mercury, [500_000]), [light_sub, light_kind, [548_576]]]
		_put(rows, "xshare_sorts_" + light_name, "v", rows_a, rows_b)
		_put(rows, "xshare_loud_" + light_name, "v", rows_a, rows_b, [[3, W_VEL_X, QUIET]])
		_put(rows, "xshare_levels_" + light_name, "h", [_liq(mercury, [600_000]), [light_sub, light_kind, [448_576]]],
			[_liq(mercury, [400_000]), [light_sub, light_kind, [648_576]]])
	_put(rows, "xshare_only_when_nothing_lowers_compression", "h", [_liq(mercury, [400_000]), _liq(water, [648_576, 100_000])],
		[_liq(mercury, [600_000]), _liq(water, [348_576])])
	var waters: Array = [
		[400_000, 324_288, 600_000, 224_288, false, false], [400_000, 324_288, 600_000, 224_288, true, false],
		[600_000, 224_288, 400_000, 324_288, false, false], [600_000, 224_288, 400_000, 324_288, false, true],
	]
	for at in range(waters.size()):
		var row: Array = waters[at]
		var salted_a := 1 if row[4] else 2
		var salted_b := 4 if row[5] else 5
		_put(rows, "xshare_two_waters_%d" % at, "h", [_liq(mercury, [row[0]]), _liq(water, [row[1], row[1]])],
			[_liq(mercury, [row[2]]), _liq(water, [row[3], row[3]])],
			[[salted_a, W_SOLUTE_A, H.ASH], [salted_b, W_SOLUTE_A, H.ASH]])
	_put(rows, "xshare_keys_order_and_ties", "h", [_liq(mercury, [400_000]), _sand([300_000]), _liq(water, [348_576])],
		[_liq(mercury, [400_000]), _sand([200_000]), _liq(water, [448_576])])
	## The scene of the nesting of the keys (carry-forward, Task 8's
	## review): the first share's class the outer walk.
	_put(rows, "xshare_keys_nesting", "h", [_sand([8800, 8800, 8800]), _liq(mercury, [500_000]), _liq(water, [261_088, 261_088])],
		[_sand([150]), _liq(mercury, [494_350]), _liq(water, [5000, 549_076])],
		[[5, W_SOLUTE_A, H.ASH], [9, W_SOLUTE_A, H.ASH]])
	_put(rows, "xshare_dead_giver", "v", [_liq(mercury, [100_000]), _sand([948_576])], [_liq(mercury, [500_000]), _sand([548_576])],
		[[0, W_ENERGY, 900], [0, W_VEL_X, 50], [0, W_SINK_CREDIT, 300]])
	_put(rows, "xshare_dead_giver_absent", "h", [_liq(mercury, [0, 400_000]), _sand([648_576])], [_liq(mercury, [600_000]), _sand([448_576])])
	_put(rows, "xshare_out_particles_absent", "h", [_liq(mercury, [600_000]), _steam([448_576])], [_liq(mercury, [400_000]), _steam([648_576])])


static func _change_cases(rows: Array[Dictionary]) -> void:
	## The exchange with change (test_liquid_settle_change.gd, Task 9).
	var water := H.WATER
	var mercury := H.MERCURY
	var grain := grain_rows()
	var eight := _liq(water, eighths(8))
	_put(rows, "change_grain", "v", grain[0], grain[1], [], true)
	_put(rows, "change_grain_even_row", "low", grain[0], grain[1], [], true)
	_put(rows, "change_receiver_smallest", "v", [_liq(mercury, [200_000]), _liq(water, [300_000, 90_000, 360_000, 98_576])], [eight], [[2, W_SOLUTE_A, H.ASH]], true)
	_put(rows, "change_receiver_keyed", "v", [_liq(mercury, [200_000]), _liq(water, [448_576, 400_000])], [eight],
		[[1, W_SOLUTE_A, H.ASH], [2, W_SOLUTE_A, H.ASH]], true)
	_put(rows, "change_receiver_tie", "v", [_liq(mercury, [200_000]), _liq(water, [EIGHTH, EIGHTH, 586_432])], [eight],
		[], true)
	_put(rows, "change_receiver_first", "v", [_liq(mercury, [200_000]), _liq(water, [300_000, 548_576])], [eight],
		[], true)
	_put(rows, "change_receiver_crossing", "v", [_liq(mercury, [300_000]), _liq(water, [748_576])], [_liq(water, [200_000, 50_000, 798_576])], [[1, W_SOLUTE_A, H.ASH]], true)
	_put(rows, "change_ceiling_met", "v", [_liq(mercury, [100_000]), _liq(water, [948_576])], [eight], [], true)
	_put(rows, "change_ceiling_over", "v", [_liq(mercury, [100_000]), _liq(water, [948_577])], [eight], [], true)
	_put(rows, "change_no_receiver_of_the_key", "v", [_liq(mercury, [100_000]), _liq(water, [948_476])], [eight], [[1, W_SOLUTE_A, H.ASH]], true)
	_put(rows, "change_fitting_swap_wins", "v", [_liq(mercury, [EIGHTH]), _liq(water, eighths(7))], [_liq(water, run_of([2 * EIGHTH], 6))], [], true)
	_put(rows, "change_level_small", "h", [_liq(mercury, [300_000, 300_000]), _liq(water, [93_216])], [_liq(water, eighths(5))])
	_put(rows, "change_carries_energy_and_solutes", "v", grain[0], grain[1], [
		[0, W_ENERGY, 77],
		[1, W_SOLUTE_A, H.ASH], [1, W_SOLUTE_B, H.SAND], [1, W_ENERGY, 500], [1, W_SOLUTE_AMT_A, 40], [1, W_SOLUTE_AMT_B, 9],
		[1, W_VEL_X, -50], [1, W_VEL_Y, 60], [1, W_CARRY_X, 5], [1, W_CARRY_Y, -6], [1, W_SINK_CREDIT, -4321],
		[9, W_SOLUTE_A, H.ASH], [9, W_SOLUTE_B, H.SAND], [9, W_ENERGY, 1_000_003], [9, W_SOLUTE_AMT_A, 5000], [9, W_SOLUTE_AMT_B, 7],
		[9, W_VEL_X, 70], [9, W_VEL_Y, -80], [9, W_CARRY_X, -7], [9, W_CARRY_Y, 8], [9, W_SINK_CREDIT, 1234],
	], true)
	_put(rows, "change_loud_at_the_gate", "v", grain[0], grain[1], [[10, W_VEL_Y, -QUIET]], true)
	_put(rows, "change_loud_under_the_gate", "v", grain[0], grain[1], [[10, W_VEL_Y, 1 - QUIET]], true)
	_put(rows, "change_only_when_nothing_lowers_compression", "v", [_sand([16_573]), _liq(water, run_of([114_499], 7, [50_000]))],
		[_liq(water, run_of([], 7, [81_072]))], [], true)
	_put(rows, "change_ends_quantum", "v", [_sand([1]), _liq(water, run_of([131_071], 7))], [eight], [[9, W_ENERGY, 262_143]], true)
	_put(rows, "change_ends_whole", "v", [_sand([16_573]), _liq(water, [1_032_003])], [_liq(water, [FRAC_ONE])], [], true)
	_put(rows, "change_ends_mercury", "v", [_liq(mercury, [FRAC_ONE])], [_liq(water, run_of([], 7, [EIGHTH + 1]))], [], true)
	_put(rows, "change_ends_below", "v", [_liq(mercury, eighths(8))], [_liq(water, [1]), _liq(mercury, run_of([131_071], 7))], [], true)
	_put(rows, "change_from_below", "v", [_liq(mercury, [100_000, 200_000, 250_000, 250_000, 248_576])],
		[_liq(mercury, [50_000]), _liq(water, run_of([2 * EIGHTH], 5, [81_072]))], [], true)
	_put(rows, "change_from_below_three", "v", [_liq(mercury, eighths(8))], [_liq(water, [100_000]), _sand([948_576])], [], true)
	_put(rows, "change_levels_an_interface", "h", [_liq(mercury, [300_000, 300_000]), _liq(water, [448_576])], [eight], [[0, W_VEL_X, 100], [0, W_VEL_Y, 200], [0, W_CARRY_X, 3], [0, W_CARRY_Y, 4]])


static func _sink_cases(rows: Array[Dictionary]) -> void:
	## The sink pace (test_liquid_settle_sink.gd, Task 9's amendment).
	var water := H.WATER
	var mercury := H.MERCURY
	var tracer := tracer_rows()
	var gain_water := 5056
	_put(rows, "sink_tracer_waits", "v", tracer[0], tracer[1])
	_put(rows, "sink_tracer_even_row", "low", tracer[0], tracer[1], [], true)
	var ends: Array = [[-POS_ONE, "credit: accrued from -POS_ONE"], [POS_ONE, "pace: paid in an odd row"],
		[POS_ONE - gain_water, "pace: paid in an odd row"], [POS_ONE - gain_water - 1, "pace: a holder waited"]]
	for end: Array in ends:
		var credit: int = end[0]
		_put(rows, "sink_credit_read_%d" % credit, "v", tracer[0], tracer[1], [[0, W_SINK_CREDIT, credit]])
	var waiting := credits_at(1, [1000, -2000, POS_ONE, -POS_ONE, 5, 6, 7]) + [[8, W_SINK_CREDIT, 4321], [15, W_SINK_CREDIT, -4321]]
	_put(rows, "sink_reset_of_a_non_holder", "v", tracer[0], tracer[1],
		waiting)
	_put(rows, "sink_reset_sorted", "v", [_liq(water, eighths(8))], [_liq(mercury, eighths(8))],
		credits_at(0, [1000, -2000, POS_ONE, -POS_ONE, 5, 6, 7, 8]))
	_put(rows, "sink_reset_moved", "v", [_liq(mercury, [EIGHTH]), _liq(water, [EIGHTH])], [_liq(mercury, eighths(6))],
		credits_at(0, [1111, -2222]))
	_put(rows, "sink_below", "v", [_liq(mercury, eighths(2)), _liq(water, eighths(6))], [_liq(water, [2 * EIGHTH, 2 * EIGHTH, 2 * EIGHTH, 2 * EIGHTH])], [], true)
	_put(rows, "sink_change_below", "v", [_liq(mercury, [400_000]), _liq(water, [648_576])],
		[_liq(water, [500_000, EIGHTH]), _liq(mercury, [417_504])], [], true)
	_put(rows, "sink_gain_water_first", "v", [_liq(mercury, [EIGHTH]), _sand(eighths(7))], [_liq(water, [EIGHTH]), _sand(eighths(7))], [], true)
	_put(rows, "sink_gain_sand_first", "v", [_liq(mercury, [EIGHTH]), _sand(eighths(7))], [_sand(eighths(7)), _liq(water, [EIGHTH])], [], true)
	_put(rows, "sink_not_asked_behind_a_relief", "v", [_liq(mercury, [EIGHTH]), _liq(water, eighths(8))], [_liq(water, eighths(7))])
	## A column of three cells, the pair of the even row over the pair of
	## the odd one.
	var props := L.props()
	var column := ring(props, 3, 6)
	column.obstacle[4] = 1
	lay_rows(column, 7, [_liq(mercury, [EIGHTH]), _liq(water, eighths(8))])
	lay_rows(column, 10, [_liq(water, eighths(7))])
	lay_rows(column, 13, [_liq(water, eighths(8))])
	form(column)
	_case(rows, "sink_column_of_three", props, column)
	_put(rows, "sink_stored_range", "v", [_liq(mercury, eighths(2)), _liq(water, eighths(6))], [_liq(mercury, eighths(7)), _liq(water, [EIGHTH])], credits_at(0, [POS_ONE, 60_000, POS_ONE, POS_ONE, POS_ONE, POS_ONE, POS_ONE, POS_ONE]))
	## The medium between two classes of equal amounts (S18): a full cell
	## of water over a full cell of ash, eight eighths each. The denser
	## class, water, is the more viscous and paces; ash, the lighter, has
	## no viscosity in the fixture's table. No law test of Tasks 3 to 9
	## lays this pair: it is here because the pack's medium at equal
	## amounts read from the lighter class alone was equal to the twin on
	## every other state and on the drawn pairs.
	_put(rows, "sink_medium_at_equal_amounts", "v", [_liq(water, eighths(8))], [[H.ASH, SEDIMENT, eighths(8)]])
	## The medium's amount and its viscosity are read over the live
	## particles, the out ones among them (S18; LiqSettleSink's header):
	## an eighth of steam and seven of mercury over six eighths of Light
	## (a liquid of steam's class, 9, as viscous as water) and a quarter
	## of steam. Class 9 holds nine eighths of the pair with the steams,
	## six without, to mercury's seven: it is the medium by the steams'
	## amounts. By index its particles are a steam (no viscosity in the
	## fixture's table), the six Lights and a steam: its viscosity, the
	## largest of them, is Light's. No law test of Tasks 3 to 9 lays this
	## pair: it is here because a medium read from the particles that
	## take part, and one whose viscosity was its last particle's, were
	## each equal to the twin on every other state and on the drawn
	## pairs.
	var light := light_props()
	var light_id := light.id_of("Light")
	_case(rows, "sink_medium_of_two_substances", light,
		stand(light, "v", [_steam([EIGHTH]), _liq(mercury, eighths(7))], [_liq(light_id, eighths(6)), _steam([2 * EIGHTH])]))
	for lighter: Array in [[water, LIQUID, "water", [668_576]], [H.SAND, SEDIMENT, "sand", [748_576]]]:
		var light_sub: int = lighter[0]
		var light_kind: int = lighter[1]
		var light_name: String = lighter[2]
		_put(rows, "sink_share_cap_" + light_name, "v", [_liq(mercury, [200_000, 180_000]), [light_sub, light_kind, lighter[3]]],
			[[light_sub, light_kind, [500_000, 190_000]], _liq(mercury, [358_576])],
			[[0, W_SOLUTE_A, H.ASH], [3, W_SOLUTE_A, H.ASH]])
	_put(rows, "sink_shares_leave_credits", "v", [_liq(mercury, [80_000])], [_liq(mercury, eighths(8, 51_222))], [[0, W_SINK_CREDIT, -777]])


static func _edge_cases(rows: Array[Dictionary]) -> void:
	## The arithmetic's edges (design 7.3, N1 to N9).
	var water := H.WATER
	var mercury := H.MERCURY
	## A fill at the word's end (N1): 2047 whole cells and one a quantum
	## short, 2^31 - 1 q, beside a single quantum, in cells 105 and 106
	## (the lowest open row, over the ring, so that nothing is in flight)
	## of a 13 by 10 ring, whose 130 cells hold the 2049 slots. The fields
	## are left as a cleared state's (the stages before the settle are
	## not laid for such a fill): the lists alone are formed. The pair is
	## loud by nothing and its guard is closed, so it relieves by whole
	## moves until the pass cap.
	var props := L.props()
	var full := ring(props, 13, 10)
	for k in range(2048):
		L.add(full, POS_ONE + POS_ONE / 2, 8 * POS_ONE + POS_ONE / 2, 0, 0, water, LIQUID, FRAC_ONE if k < 2047 else FRAC_ONE - 1, 0)
	L.add(full, 2 * POS_ONE + POS_ONE / 2, 8 * POS_ONE + POS_ONE / 2, 0, 0, water, LIQUID, 1, 0)
	LiqCellLists.run(full)
	_case(rows, "edge_fill_at_the_words_end", props, full)
	var tops: Array = [[WORD_MAX, 0], [0, WORD_MAX], [WORD_MAX, WORD_MAX], [WORD_MAX, -WORD_MAX - 1]]
	for at in range(tops.size()):
		_put(rows, "edge_pressure_top_%d" % at, "h", [_liq(water, eighths(9))], [_liq(water, eighths(8))], [], false, tops[at])
		_put(rows, "edge_pressure_top_share_%d" % at, "h", [_liq(mercury, [900_000, 400_000])], [_liq(mercury, [FRAC_ONE - 3000])], [], false, tops[at])
	_put(rows, "edge_guard_open", "h", [_liq(mercury, [FRAC_ONE, FRAC_ONE, 776_700])], [])
	_put(rows, "edge_guard_closed", "h", [_liq(mercury, [FRAC_ONE, FRAC_ONE, 776_701])], [])
	_put(rows, "edge_guard_open_upright", "v", [_liq(mercury, [FRAC_ONE, FRAC_ONE, 776_700])], [_liq(water, eighths(8))], [], true)
	var thin := L.thin_props()
	var thin_id := thin.id_of("Thin")
	_case(rows, "edge_class_two_share", thin, stand(thin, "h", [_liq(thin_id, [600_000])], [_liq(thin_id, [400_000])]))
	_case(rows, "edge_class_two_under_water", thin, stand(thin, "v", [_liq(water, [EIGHTH]), _liq(thin_id, eighths(7))], [_liq(thin_id, eighths(8))],
		[], true))
	var heavy := heavy_props()
	var heavy_id := heavy.id_of("Heavy")
	_case(rows, "edge_class_top_over_water", heavy, stand(heavy, "v", [_liq(heavy_id, [2 * EIGHTH]), _liq(water, eighths(6))],
		[_liq(water, eighths(8))], [], true))
	var ends := _both_ends()
	var top_id := ends.id_of("Heavy")
	var low_id := ends.id_of("Thin")
	_case(rows, "edge_class_top_over_class_two", ends, stand(ends, "v", [_liq(top_id, [EIGHTH]), _liq(low_id, eighths(7))],
		[_liq(low_id, eighths(8))], [], true))


static func _both_ends() -> CellProps:
	## The fixture's table with "Thin" (class 2) and "Heavy" (class
	## 1_048_575), the two ends of N8.
	var p := L.thin_props()
	p.add_ppm("Heavy", SubstanceDef.Phase.LIQUID, 63_999_999, 33_000, 300_000, 1_000_000, Color.WHITE, 1_000_000, 150_000)
	return p


static func memo_props() -> CellProps:
	## The fixture's table with ten liquids of ten classes, "Memo0" (the
	## densest) to "Memo9" (the lightest), for a pair of ten classes, more
	## than any other state here holds (laid at the settling plan's Task
	## 20b for the first law's device form, whose slopes' memo held eight;
	## the flat law's plan keeps SETTLE_CLASSES = 24 classes a pair, and
	## the pair stands as a state of many classes): heat capacity
	## 100_000 ppm (the densest's product with its density_q, 13_631_488 *
	## 104_857, is under 2^42), viscosity 100_000 ppm (104_857, under SHARE_PACE_Q: unpaced).
	var p := L.props()
	for k in range(MEMO_DENSITIES.size()):
		p.add_ppm("Memo%d" % k, SubstanceDef.Phase.LIQUID, MEMO_DENSITIES[k], 100_000, 300_000, 1_000_000, Color.WHITE, 1_000_000, 100_000)
	return p


static func memo_classes(props: CellProps) -> Array[int]:
	## The classes of memo_props' ten liquids, densest first.
	var classes: Array[int] = []
	for k in range(MEMO_DENSITIES.size()):
		classes.append(props.density_q[props.id_of("Memo%d" % k)] >> LiquidConstants.SETTLE_RHO_SHIFT)
	return classes


static func memo_state(sort: String) -> LiquidState:
	## A pair of the ten classes of memo_props, both cells full (FRAC_ONE
	## each, so that no move and no swap of unequal amounts is valued under
	## (0, 0)): in a, a quarter of a cell of the densest and three
	## thirty-seconds of each of the next eight, densest first; in b eight
	## eighths of the lightest. The fixture "v" with every particle of the
	## upper cell given a sink credit of POS_ONE, or "h".
	var props := memo_props()
	var ids: Array[int] = []
	for k in range(MEMO_DENSITIES.size()):
		ids.append(props.id_of("Memo%d" % k))
	var rows_a: Array = [_liq(ids[0], [2 * EIGHTH])]
	for k in range(1, 9):
		rows_a.append(_liq(ids[k], [98_304]))
	return stand(props, sort, rows_a, [_liq(ids[9], eighths(8))], [], true)


static func _memo_cases(rows: Array[Dictionary]) -> void:
	## A pair of ten classes, upright and side by side (the settling plan's
	## Task 20b, laid then for the first law's device form, whose memo held
	## eight classes a pass; that form left with its stage at amendment 3's
	## Task F9): the flat law's plan walks its class loops over ten.
	var props := memo_props()
	_case(rows, "memo_ten_classes_upright", props, memo_state("v"))
	_case(rows, "memo_ten_classes_side_by_side", props, memo_state("h"))


static func _scene_cases(rows: Array[Dictionary]) -> void:
	## Whole scenes: many pairs a phase, pairs at the grid's edges, cells
	## that are no pair's a.
	var water := H.WATER
	var props := L.props()
	var edge := LiquidState.new(3, 3, props.size())
	edge.set_substance_table(props)
	L.lay(edge, 6, water, LIQUID, eighths(3))
	L.lay(edge, 8, water, LIQUID, eighths(4))
	L.lay(edge, 5, water, LIQUID, [EIGHTH])
	L.lay(edge, 2, water, LIQUID, [EIGHTH])
	form(edge)
	_case(rows, "scene_open_edges", props, edge)
	var open := LiquidState.new(4, 4, props.size())
	open.set_substance_table(props)
	for c in range(16):
		L.lay(open, c, water, LIQUID, [EIGHTH])
	LiqCellLists.run(open)
	_case(rows, "scene_open_unformed", props, open)
	var scene := L.state(6, 5)
	L.lay(scene, 19, water, LIQUID, eighths(5))
	L.lay(scene, 20, water, LIQUID, eighths(1))
	L.lay(scene, 21, water, LIQUID, eighths(9))
	L.lay(scene, 22, H.MERCURY, LIQUID, eighths(2))
	L.lay(scene, 22, water, LIQUID, eighths(1))
	L.lay(scene, 13, water, LIQUID, eighths(4))
	L.lay(scene, 14, water, LIQUID, eighths(3))
	L.lay(scene, 14, H.MERCURY, LIQUID, eighths(1))
	L.lay(scene, 15, water, LIQUID, eighths(2))
	L.lay(scene, 7, water, LIQUID, eighths(1))
	L.lay(scene, 8, water, LIQUID, [16_384, 16_384, 16_384, 300_000, 300_000])
	L.lay(scene, 10, H.STEAM, GAS, eighths(1))
	form(scene)
	for c in range(scene.cell_count):
		scene.p[c] = 37 * (c % 7)
	_case(rows, "scene_rooms", props, scene)
	var every := L.every_kind_scene()
	form(every)
	_case(rows, "scene_every_kind", props, every)


static func _sweep_cases(rows: Array[Dictionary]) -> void:
	## The sweep's pairs of SWEEP_SEEDS (the header): each a walled state
	## of the game's substance table with its fields formed.
	var held: Dictionary = LiquidSettleSweep.table()
	var props: CellProps = held["props"]
	for pair_seed in SWEEP_SEEDS:
		var made: Dictionary = LiquidSettleSweep.pair(pair_seed, held)
		var s: LiquidState = made["s"]
		s.changed.fill(0)
		_case(rows, "sweep %d" % pair_seed, props, s)
