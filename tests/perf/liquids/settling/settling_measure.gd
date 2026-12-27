class_name SettlingMeasure
extends RefCounted
## The settling probe's measures (settling design 2026-11-23, 10.2; the
## settling plan's Task 12; rulings R176, R185 and R193): what a scene's
## state reads at a tick, the two readers of a run's series, the fixed
## point and the settle stage run alone on a state. Not a test; a library
## of the probe (tests/perf/liquids/settling/), with no entry point. All
## integers, every amount in FRAC_ONE = 2^20 a cell.
##
## Ported from the spike's spike_measure.gd (tests/perf/liquids/
## settling_spikes/spike-4/spike.diff) and re-read against the design's
## words; where the two differ the design's words are taken, and each
## such place says so below (the task's report lists them):
##   short   the cell above's smallest live particle fits, fill + it <=
##           FRAC_ONE, S16's fit; the spike allowed 256 q of slack, asked
##           for a cell of a sixteenth somewhere above, and did not count
##           a hole as short;
##   spread  the low is over every column whose floor lies under the top;
##           the spike left out the columns within the top rows' largest
##           particle of it;
##   liquid  the surface, the top row, the top rows' largest particle and
##           the unsorted amount read the kinds that are not gas (liquid
##           and sediment, the solver's fill_liquid); the spike read every
##           live particle, a bubble among them (the top row and its
##           largest particle since the settling plan's Task 13, ruling
##           R198e (2): "the largest particle of the top rows" bounds the
##           surface's spread, which reads no gas).
## The spike's own choices that the design's words leave open are kept:
## the pool's top over every wet column when none holds half a cell, the
## top row (its layer row) and the moving count over REST_SPEED_Q. Added
## by Task 13: nonzero (design 10.1's "every particle velocity is 0",
## R198e (1)), the pool's columns and those its top layer reaches (10.1's
## "(n - 1) * (2 * SHARE_MIN_Q - 1) over the pool's n columns where the
## top layer reaches every one of them", read by K2 and the flat clause),
## and two readings of the probe's lines, top_speed and fill_most.
##
## Added by the plan amendment's Task A2 (amendment 1 of the design,
## 8.3, 8.4 and 8.7): asleep_from, amount_above and row_fill_bounds, the
## readings of K10 and of H4's sealed box and trap.
##
## Added by the settling plan's Task 14 (the wired tree's measuring):
## interface_row, design 10.1's one-row interface of scenario 2 as an
## integer (a reading: no gate holds it), and the size rule's readings
## across a boundary, live_by_cell, largest_drop and momentum (the
## measuring's "size rule in motion": what a mend does to a cell's live
## count and to the particles' momentum).
##
## Amended by amendment 3's plan (Task F5): _copy leaves the arrays of
## LiquidState.STAGE_WORK clear.
##
## measure and fixed_point take the scene as the probe builds it: a
## CellTick (its twin's state and its twin), and measure_state and
## fixed_point_of the state or the bare twin of the sets that have no
## world (SettlingScenes' header, ruling R193).

const L := preload("res://tests/unit/liquid_test_helpers.gd")

const ONE := FixedMath.FRAC_ONE
## over's allowance above a cell and its largest particle: twelve spigot
## particles of 87_381 or 87_382 make a cell to within a few quanta
## (the spike's ROUND, the design's 256 q).
const OVER_Q := 256
## hole's and the layer's thresholds: a sixteenth and half a cell.
const SIXTEENTH_Q := FixedMath.FRAC_ONE / 16
const HALF_Q := FixedMath.FRAC_ONE / 2
## Sorted from: a column's unsorted amount at most a 64th of a cell.
const SORTED_Q := FixedMath.FRAC_ONE / 64
## The fixed point's substeps, and the ticks a rest is held.
const FIXED_SUBSTEPS := 24
const REST_HOLD := 20


static func measure(t: CellTick) -> Dictionary:
	## The measures of the tick's twin's state (measure_state).
	return measure_state((t.solver as LiquidTwinSolver).state)


static func measure_state(s: LiquidState) -> Dictionary:
	## The design's measures of the state as it lies, every value an
	## integer:
	##   over             open cells whose fill (every live particle) is
	##                    above FRAC_ONE + their own largest live particle
	##                    + OVER_Q;
	##   holes            open cells under a sixteenth with a cell of a
	##                    sixteenth or more above them in their column;
	##   short            open cells into which the smallest live particle
	##                    of the open cell above fits (fill + it <=
	##                    FRAC_ONE);
	##   spread_q         the pool's top less the lowest column whose floor
	##                    lies under it (surface's comment);
	##   beads_q          the liquid of the columns whose floor is at or
	##                    above the top;
	##   top_row          the highest row holding half a cell or more of
	##                    liquid (no gas), -1 for none (the spike's layer
	##                    row);
	##   top_largest_q    the largest live particle that is not gas of the
	##                    rows from 0 to top_row (design 10.1's "the
	##                    largest particle of the top rows"), 0 for none;
	##   pool_columns     the columns whose floor lies under the pool's top
	##                    (the spread's low reads them: design 10.1's n);
	##   top_reached      those of them whose cell in top_row is open and
	##                    holds liquid (the top layer reaches them);
	##   unsorted_q       the worst column's unsorted amount (unsorted);
	##   unsorted_columns the columns whose unsorted amount is above 0;
	##   live, dead       the slots holding a particle above 0 and at 0
	##                    (a dead one waits for the boundary's compaction);
	##   least_q, largest_q  the least and largest live amount (0 for none);
	##   under_min, above_max  the live under SIZE_MIN_Q, above SIZE_MAX_Q;
	##   moving           the live faster than REST_SPEED_Q on an axis;
	##   nonzero          the live whose velocity is not (0, 0) (design
	##                    10.1's rest: every particle velocity 0);
	##   top_speed        the largest velocity component of a live
	##                    particle, as a magnitude;
	##   fill_most        the largest fill of an open cell;
	##   gas              the live gas particles.
	var fill := PackedInt64Array()
	fill.resize(s.cell_count)
	var largest := PackedInt64Array()
	largest.resize(s.cell_count)
	var smallest := PackedInt64Array()
	smallest.resize(s.cell_count)
	var row_amount := PackedInt64Array()
	row_amount.resize(s.height)
	var liquid_fill := PackedInt64Array()
	liquid_fill.resize(s.cell_count)
	var m := {"live": 0, "dead": 0, "least_q": 0, "largest_q": 0, "under_min": 0, "above_max": 0, "moving": 0, "nonzero": 0, "top_speed": 0,
		"gas": 0}
	for i in range(s.live):
		var a := s.particle(i, LiquidConstants.W_AMOUNT)
		if a == 0:
			m["dead"] += 1
			continue
		_count_particle(s, i, a, m)
		var c := s.cell_of_particle(i)
		fill[c] += a
		if s.particle(i, LiquidConstants.W_KIND) != LiquidConstants.KIND_GAS:
			row_amount[c / s.width] += a
			liquid_fill[c] += a
		largest[c] = maxi(largest[c], a)
		smallest[c] = a if smallest[c] == 0 else mini(smallest[c], a)
	var over := 0
	var fill_most := 0
	for c in range(s.cell_count):
		if s.obstacle[c] == 0:
			fill_most = maxi(fill_most, fill[c])
			if fill[c] > ONE + largest[c] + OVER_Q:
				over += 1
	m["over"] = over
	m["fill_most"] = fill_most
	_holes_and_short(s, fill, smallest, m)
	_top(s, row_amount, m)
	_surface(s, liquid_fill, m)
	_unsorted(s, m)
	return m


static func _count_particle(s: LiquidState, i: int, a: int, m: Dictionary) -> void:
	## One live particle's part of the size and motion counts.
	m["live"] += 1
	m["largest_q"] = maxi(m["largest_q"], a)
	m["least_q"] = a if m["live"] == 1 else mini(m["least_q"], a)
	if a < LiquidConstants.SIZE_MIN_Q:
		m["under_min"] += 1
	if a > LiquidConstants.SIZE_MAX_Q:
		m["above_max"] += 1
	var vx := absi(s.particle(i, LiquidConstants.W_VEL_X))
	var vy := absi(s.particle(i, LiquidConstants.W_VEL_Y))
	if vx > LiquidConstants.REST_SPEED_Q or vy > LiquidConstants.REST_SPEED_Q:
		m["moving"] += 1
	if vx != 0 or vy != 0:
		m["nonzero"] += 1
	m["top_speed"] = maxi(m["top_speed"], maxi(vx, vy))
	if s.particle(i, LiquidConstants.W_KIND) == LiquidConstants.KIND_GAS:
		m["gas"] += 1


static func _holes_and_short(s: LiquidState, fill: PackedInt64Array, smallest: PackedInt64Array, m: Dictionary) -> void:
	## holes and short, column by column from the top; an obstacle does not
	## end what lies above it (a cell under a plate under liquid is a hole).
	var holes := 0
	var short := 0
	for x in range(s.width):
		var seen := false
		for y in range(s.height):
			var c := y * s.width + x
			if s.obstacle[c] == 1:
				continue
			if seen and fill[c] < SIXTEENTH_Q:
				holes += 1
			if y > 0 and s.obstacle[c - s.width] == 0 and smallest[c - s.width] > 0 and fill[c] + smallest[c - s.width] <= ONE:
				short += 1
			if fill[c] >= SIXTEENTH_Q:
				seen = true
	m["holes"] = holes
	m["short"] = short


static func _top(s: LiquidState, row_amount: PackedInt64Array, m: Dictionary) -> void:
	## top_row and top_largest_q, over the particles that are not gas
	## (row_amount holds their amounts alone).
	var top_row := -1
	for y in range(s.height):
		if row_amount[y] >= HALF_Q:
			top_row = y
			break
	var top_largest := 0
	if top_row >= 0:
		for i in range(s.live):
			var a := s.particle(i, LiquidConstants.W_AMOUNT)
			if a > 0 and s.particle(i, LiquidConstants.W_KIND) != LiquidConstants.KIND_GAS and s.cell_of_particle(i) / s.width <= top_row:
				top_largest = maxi(top_largest, a)
	m["top_row"] = top_row
	m["top_largest_q"] = top_largest


static func _surface(s: LiquidState, liquid_fill: PackedInt64Array, m: Dictionary) -> void:
	## The surface (design 10.2): per column its floor, the lowest open
	## cell, at height (height - 1 - y) * ONE, and its liquid (the live
	## particles that are not gas, in any of its cells); it reaches its
	## floor plus its liquid. The pool's top is the highest reach among the
	## columns holding half a cell or more (among every column holding any
	## when none does: the spike's); the spread is the top less the lowest
	## reach among the columns whose floor lies under the top (a dry one at
	## its floor); the liquid of the columns whose floor is at or above the
	## top is beads. A column with no open cell takes no part. The columns
	## whose floor lies under the top are the pool's (pool_columns), and
	## those whose cell in top_row is open and holds liquid (liquid_fill,
	## no gas) are the ones the top layer reaches (top_reached).
	var floor_q := PackedInt64Array()
	floor_q.resize(s.width)
	floor_q.fill(-1)
	var liquid := PackedInt64Array()
	liquid.resize(s.width)
	for x in range(s.width):
		for y in range(s.height - 1, -1, -1):
			if s.obstacle[y * s.width + x] == 0:
				floor_q[x] = (s.height - 1 - y) * ONE
				break
	for i in range(s.live):
		var a := s.particle(i, LiquidConstants.W_AMOUNT)
		if a > 0 and s.particle(i, LiquidConstants.W_KIND) != LiquidConstants.KIND_GAS:
			liquid[s.cell_of_particle(i) % s.width] += a
	var any_half := false
	for x in range(s.width):
		if floor_q[x] >= 0 and liquid[x] >= HALF_Q:
			any_half = true
	var top := -1
	for x in range(s.width):
		if floor_q[x] >= 0 and liquid[x] > 0 and (liquid[x] >= HALF_Q or not any_half):
			top = maxi(top, floor_q[x] + liquid[x])
	var low := top
	var beads := 0
	var columns := 0
	var reached := 0
	var top_row: int = m["top_row"]
	for x in range(s.width):
		if floor_q[x] < 0:
			continue
		if floor_q[x] >= top:
			beads += liquid[x]
		else:
			low = mini(low, floor_q[x] + liquid[x])
			columns += 1
			var c := top_row * s.width + x
			if top_row >= 0 and s.obstacle[c] == 0 and liquid_fill[c] > 0:
				reached += 1
	m["spread_q"] = maxi(0, top - low)
	m["beads_q"] = beads
	m["pool_columns"] = columns
	m["top_reached"] = reached


static func _unsorted(s: LiquidState, m: Dictionary) -> void:
	## The unsorted amount of a column (design 10.2): over its live
	## particles that are not gas, the lesser of the particle's amount and
	## the lighter such particles' amount in the rows strictly below it
	## (lighter: a smaller substance_density), summed; the worst column's
	## kept and the columns above 0 counted.
	var columns: Array[Array] = []
	for x in range(s.width):
		columns.append([])
	for i in range(s.live):
		var a := s.particle(i, LiquidConstants.W_AMOUNT)
		if a == 0 or s.particle(i, LiquidConstants.W_KIND) == LiquidConstants.KIND_GAS:
			continue
		var c := s.cell_of_particle(i)
		var d := s.substance_density[s.particle(i, LiquidConstants.W_SUBSTANCE)]
		columns[c % s.width].append([c / s.width, d, a])
	var worst := 0
	var unsorted_columns := 0
	for parts: Array in columns:
		var amount := 0
		for q: Array in parts:
			var lighter_below := 0
			for r: Array in parts:
				if r[0] > q[0] and r[1] < q[1]:
					lighter_below += r[2]
			amount += mini(q[2], lighter_below)
		worst = maxi(worst, amount)
		if amount > 0:
			unsorted_columns += 1
	m["unsorted_q"] = worst
	m["unsorted_columns"] = unsorted_columns


static func fixed_point(t: CellTick) -> bool:
	## The fixed point of the tick's twin (fixed_point_of).
	return fixed_point_of(t.solver as LiquidTwinSolver)


static func fixed_point_of(solver: LiquidTwinSolver) -> bool:
	## Design 10.2's fixed point, checked on a copy (ruling R197): a scene
	## at rest runs FIXED_SUBSTEPS more substeps with the skip off
	## (substep indices 0 to 11 twice); no substep sets the changed flag
	## and the state hash does not move. The substeps run on a fresh twin
	## whose state is a copy of this one's (_copy: every word the substeps
	## read, the obstacles, the substance table, p, the verdict words and
	## flag), so the twin asked about is left as it was: its state, its
	## counters, its held readback and its wake. The flag a substep wrote
	## is changed[1 - flag] once the driver has flipped it (LiquidTwinSolver's
	## header: LiqClear zeroes the word at the next substep's start). A
	## spigot that is on is no rest (the skip rule never sleeps with it
	## on) and reads false unrun: the copy holds neither the twin's tick
	## nor its run seed, which only the spigot's stage reads.
	var s := solver.state
	var on: bool = s.spigot["on"]
	if on:
		return false
	var copy := LiquidTwinSolver.new()
	copy.state = _copy(s)
	copy.skip_enabled = false
	var c := copy.state
	var h0 := copy.state_hash()
	var flagged := 0
	for k in range(FIXED_SUBSTEPS):
		copy.run_substeps(k % LiquidConstants.SUBSTEPS_PER_TICK, 1)
		if c.changed[1 - c.flag] != 0:
			flagged += 1
	return flagged == 0 and copy.state_hash() == h0


static func rest_tick(asleep: Array[bool], hold: int = REST_HOLD) -> int:
	## At rest (design 10.2): the first tick from which every tick's twelve
	## substeps are skipped, held `hold` ticks: the first index i with
	## asleep[i] to asleep[i + hold] all true (the spikes stopped a run at
	## the tick i + hold, tick - asleep_from >= 20); -1 when none. The
	## series is the run's from its first tick; a tick at or before the
	## scene's stop is the caller's to give as false.
	var run := 0
	for k in range(asleep.size()):
		run = run + 1 if asleep[k] else 0
		if run == hold + 1:
			return k - hold
	return -1


static func sorted_from(unsorted: PackedInt64Array) -> int:
	## Sorted from (design 10.2): the first index from which every entry
	## (the worst column's unsorted amount at a tick) is at most SORTED_Q
	## to the series' end; -1 when the last is over it, or for no series.
	var from := unsorted.size()
	while from > 0 and unsorted[from - 1] <= SORTED_Q:
		from -= 1
	return from if from < unsorted.size() else -1


static func settle_alone(s: LiquidState, substeps: int, each: Callable = Callable()) -> Dictionary:
	## The settle stage run alone on the state (ruling R185; the stage's
	## law suites' form): a substep is LiquidTestHelpers.settle_fields and
	## then LiqSettle.run with a tally, repeated to the first substep that
	## takes nothing and leaves every particle word as it was (a fixed
	## point) or to `substeps`. Run once with the walk in force on the
	## state and once, on a copy made first, with the order of the
	## stage's threads reversed and shuffled (LiqSettle.REVERSED |
	## LiqSettle.SHUFFLED: ruling R412; under the stage's first law the
	## second walk was its PLAIN walk, which left with that law in
	## amendment 3's Task F6). Returns "walk" and "plain" (settle_walk's
	## figures; "plain" keeps its name, the rows' and the gates' key, and
	## is the second walk's) and "equal": whether the two left the same
	## particle words. `each`, when given, is called on the walk
	## in force after every substep (settle_walk's); it reads, and changes
	## no figure.
	var copy := _copy(s)
	var walk := settle_walk(s, substeps, 0, each)
	var plain := settle_walk(copy, substeps, LiqSettle.REVERSED | LiqSettle.SHUFFLED)
	return {"walk": walk, "plain": plain, "equal": s.particles == copy.particles and s.live == copy.live}


static func settle_walk(s: LiquidState, substeps: int, flags: int, each: Callable = Callable()) -> Dictionary:
	## One walk of settle_alone, integers: "ran" (the substeps run),
	## "taking" (those in which the stage passed anything: a single
	## transfer that passed an amount or an exchange made, the tally's
	## transfers and exchanges_made), "last_take" (the last of them,
	## counted from 1; 0 for none), "transfers", "exchanges_made",
	## "passes_closed", "waits", "books_bad" (the tally's, over the run),
	## and "fixed": 1
	## when the run ended at a fixed point (a substep that took nothing and
	## moved no word; when the cap came first, one more substep is run to
	## ask, and its takes are in the counts), else 0. `each`, when given,
	## is called as each(s, k) after the k-th run of the stage (counted
	## from 1, the asking run included), for a reading of the state (the
	## settling probe's grain trail, ruling R200); it is not to change the
	## state.
	var tally := LiqSettleTally.new()
	var ran := 0
	var taking := 0
	var last_take := 0
	var fixed := 0
	while ran <= substeps:
		var before := s.particles.duplicate()
		var taken_before := tally.transfers + tally.exchanges_made
		L.settle_fields(s)
		LiqSettle.run(s, flags, tally)
		if each.is_valid():
			each.call(s, ran + 1)
		var took := tally.transfers + tally.exchanges_made > taken_before
		if not took and s.particles == before:
			fixed = 1
			break
		if ran == substeps:
			break
		ran += 1
		if took:
			taking += 1
			last_take = ran
	return {"ran": ran, "taking": taking, "last_take": last_take, "transfers": tally.transfers, "exchanges_made": tally.exchanges_made,
		"passes_closed": tally.passes_closed, "waits": tally.waits, "books_bad": tally.books_bad, "fixed": fixed}


static func _copy(s: LiquidState) -> LiquidState:
	## A copy of the state: every script variable, arrays duplicated, but
	## the arrays LiquidState.STAGE_WORK names (a stage's working memory,
	## all zero whenever no stage runs: the settle stage's order words), which
	## the copy keeps as LiquidState.new made them, clear (amendment 3's
	## plan, decision 1 and ruling R406: a copy starts clear).
	var c := LiquidState.new(s.width, s.height, s.sub_cap)
	for prop in s.get_property_list():
		var usage: int = prop["usage"]
		if usage & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		var member: String = prop["name"]
		if LiquidState.STAGE_WORK.has(member):
			continue
		var value: Variant = s.get(member)
		if value is Dictionary:
			c.set(member, (value as Dictionary).duplicate(true))
		elif value is PackedInt32Array:
			c.set(member, (value as PackedInt32Array).duplicate())
		else:
			c.set(member, value)
	return c



static func column_amounts(s: LiquidState, substance: int) -> PackedInt64Array:
	## The substance's live amount by column, the walls' columns 0 and
	## width - 1 left out: entry x is grid column x + 1 (the sliver's row
	## place x, 0 the leftmost, where the grain is laid; ruling R200).
	var out := PackedInt64Array()
	out.resize(s.width - 2)
	for i in range(s.live):
		var amount := s.particle(i, LiquidConstants.W_AMOUNT)
		if amount != 0 and s.particle(i, LiquidConstants.W_SUBSTANCE) == substance:
			out[s.cell_of_particle(i) % s.width - 1] += amount
	return out


static func cells_of(s: LiquidState, substance: int) -> PackedInt32Array:
	## The row places (grid column - 1, as column_amounts) of the live
	## particles of the substance with an amount, in particle order.
	var out := PackedInt32Array()
	for i in range(s.live):
		if s.particle(i, LiquidConstants.W_AMOUNT) != 0 and s.particle(i, LiquidConstants.W_SUBSTANCE) == substance:
			out.append(s.cell_of_particle(i) % s.width - 1)
	return out


static func row_steps(start: PackedInt64Array, end: PackedInt64Array) -> Dictionary:
	## A row's levelling between two readings by column (column_amounts;
	## ruling R200): "spread_start" and "spread_end" (the largest column
	## less the smallest), "step_least_end" and "step_most_end" (the least
	## and the most |end[x + 1] - end[x]| over the n - 1 faces),
	## "steps_changed" (the faces whose signed step end[x + 1] - end[x]
	## differs from the start's) and "steps_end" (the n - 1 signed steps at
	## the end, face x between places x and x + 1).
	var changed := 0
	var steps_end := PackedInt64Array()
	var least := -1
	var most := 0
	for x in range(end.size() - 1):
		var step := end[x + 1] - end[x]
		steps_end.append(step)
		if step != start[x + 1] - start[x]:
			changed += 1
		least = absi(step) if least < 0 else mini(least, absi(step))
		most = maxi(most, absi(step))
	return {"spread_start": _spread(start), "spread_end": _spread(end), "step_least_end": maxi(least, 0), "step_most_end": most,
		"steps_changed": changed, "steps_end": steps_end}


static func _spread(a: PackedInt64Array) -> int:
	var lo := a[0]
	var hi := a[0]
	for v in a:
		lo = mini(lo, v)
		hi = maxi(hi, v)
	return hi - lo


static func interface_row(s: LiquidState) -> int:
	## Design 10.1's interface of scenario 2 ("there is a row r such that
	## no cell above it holds a 64th of a cell or more of mercury and no
	## cell below it a 64th or more of water"), read for the densest
	## substance the state holds among its live particles that are not
	## gas, against every lighter such substance taken together: the
	## least row r with no cell in a row above r holding SORTED_Q or more
	## of the densest and no cell in a row below r holding SORTED_Q or
	## more of the lighter ones; -1 when no row is one; -2 when the state
	## holds fewer than two such densities (no interface to read).
	var densest := 0
	var lighter := false
	for i in range(s.live):
		if s.particle(i, LiquidConstants.W_AMOUNT) == 0 or s.particle(i, LiquidConstants.W_KIND) == LiquidConstants.KIND_GAS:
			continue
		var d := s.substance_density[s.particle(i, LiquidConstants.W_SUBSTANCE)]
		if densest != 0 and d != densest:
			lighter = true
		densest = maxi(densest, d)
	if not lighter:
		return -2
	var heavy := PackedInt64Array()
	var light := PackedInt64Array()
	heavy.resize(s.cell_count)
	light.resize(s.cell_count)
	for i in range(s.live):
		var a := s.particle(i, LiquidConstants.W_AMOUNT)
		if a == 0 or s.particle(i, LiquidConstants.W_KIND) == LiquidConstants.KIND_GAS:
			continue
		if s.substance_density[s.particle(i, LiquidConstants.W_SUBSTANCE)] == densest:
			heavy[s.cell_of_particle(i)] += a
		else:
			light[s.cell_of_particle(i)] += a
	var heavy_top := s.height
	var light_bottom := -1
	for c in range(s.cell_count):
		var y := c / s.width
		if heavy[c] >= SORTED_Q:
			heavy_top = mini(heavy_top, y)
		if light[c] >= SORTED_Q:
			light_bottom = maxi(light_bottom, y)
	# A row r is one when heavy_top >= r (no heavy cell above it) and
	# light_bottom <= r (no light cell below it): the least is light_bottom,
	# or row 0 when no cell holds a 64th of the lighter ones.
	var r := maxi(light_bottom, 0)
	return r if r <= heavy_top else -1


static func live_by_cell(s: LiquidState) -> PackedInt32Array:
	## Each cell's count of live particles (amount above 0).
	var counts := PackedInt32Array()
	counts.resize(s.cell_count)
	for i in range(s.live):
		if s.particle(i, LiquidConstants.W_AMOUNT) > 0:
			counts[s.cell_of_particle(i)] += 1
	return counts


static func largest_drop(before: PackedInt32Array, after: PackedInt32Array) -> Array[int]:
	## The cell whose count fell the most between two readings of
	## live_by_cell, the lowest cell on a tie: [the fall, the cell, its
	## count before, its count after]; [0, -1, 0, 0] when no cell's count
	## fell.
	var best: Array[int] = [0, -1, 0, 0]
	for c in range(mini(before.size(), after.size())):
		if before[c] - after[c] > best[0]:
			best = [before[c] - after[c], c, before[c], after[c]]
	return best


static func momentum(s: LiquidState) -> Array[int]:
	## The live particles' momentum by axis, [the sum of amount * vel_x,
	## the sum of amount * vel_y]: an amount under 2^21 by a capped
	## velocity under 2^20, each product under 2^41, their sum inside 64
	## bits for any pool the probe lays.
	var px := 0
	var py := 0
	for i in range(s.live):
		var a := s.particle(i, LiquidConstants.W_AMOUNT)
		px += a * s.particle(i, LiquidConstants.W_VEL_X)
		py += a * s.particle(i, LiquidConstants.W_VEL_Y)
	return [px, py]



static func asleep_from(asleep: Array[bool]) -> int:
	## K10's sleep (amendment 1 of the design, 8.7; the plan amendment's
	## Task A2): the first index of the last unbroken run of true that
	## reaches the series' end, -1 when the last entry is false (or there is
	## none). Over a run's asleep series (a tick wholly skipped, index 0 the
	## start), so a scene that slept and woke again reads the sleep after
	## its last wake, or -1 if it ends awake.
	var from := asleep.size()
	while from > 0 and asleep[from - 1]:
		from -= 1
	return from if from < asleep.size() else -1


static func amount_above(s: LiquidState, substance: int, row: int) -> int:
	## K10's reading (amendment 1, 8.7): the substance's live amount in the
	## rows above `row` (y < row), every kind.
	var n := 0
	for i in range(s.live):
		if s.particle(i, LiquidConstants.W_SUBSTANCE) == substance and s.cell_of_particle(i) / s.width < row:
			n += s.particle(i, LiquidConstants.W_AMOUNT)
	return n


static func row_fill_bounds(s: LiquidState) -> Array:
	## H4's readings of a closed region and of the trap (amendment 1, 8.3
	## and 8.4): for each row that holds an open cell, top to bottom, [the
	## row, the least fill of its open cells, the largest], a fill being
	## every live particle's amount in the cell, gas among them.
	var fill := PackedInt64Array()
	fill.resize(s.cell_count)
	for i in range(s.live):
		fill[s.cell_of_particle(i)] += s.particle(i, LiquidConstants.W_AMOUNT)
	var out := []
	for y in range(s.height):
		var least := -1
		var most := 0
		for x in range(s.width):
			var c := y * s.width + x
			if s.obstacle[c] != 0:
				continue
			least = fill[c] if least < 0 else mini(least, fill[c])
			most = maxi(most, fill[c])
		if least >= 0:
			out.append([y, least, most])
	return out


static func type_flips(before: PackedInt32Array, after: PackedInt32Array, width: int) -> Array:
	## The design's risk 4 (a top row whose cells straddle half a cell
	## carries a whole cell's head or none by turns), read between two
	## substeps' type fields (stage 3's, before and after; the settling
	## plan's Task 15): [the cells whose type turned from TYPE_AIR to
	## TYPE_FLUID or back, those of them in the top row at both, the cell
	## above (none in row 0) TYPE_FLUID in neither field], each in cell
	## order.
	var flipped := PackedInt32Array()
	var top := PackedInt32Array()
	for c in range(after.size()):
		var was := before[c]
		var now := after[c]
		if was == now or not (was in [LiquidConstants.TYPE_AIR, LiquidConstants.TYPE_FLUID]) or not (now in [LiquidConstants.TYPE_AIR,
				LiquidConstants.TYPE_FLUID]):
			continue
		flipped.append(c)
		if c < width or (before[c - width] != LiquidConstants.TYPE_FLUID and after[c - width] != LiquidConstants.TYPE_FLUID):
			top.append(c)
	return [flipped, top]


static func rest_push(s: LiquidState, x_q: int, y_q: int) -> Array:
	## The design's risk 7 (the slack's push on a particle at rest; spike
	## 3's slack probe read it inside stage 13), read from outside the
	## stage (the settling plan's Task 15): the velocity stage 13 gives a
	## particle of velocity 0 at (x_q, y_q) in a TYPE_FLUID cell, before
	## its rest rule, from the state's four face fields as the stage reads
	## them (LiqG2p: the samples of the new field and of the saved one on
	## each axis, the still field's rule, the blend from 0), [x, y]. After
	## a substep the fields are those stage 13 read (no later stage of the
	## substep writes u, v, u_old or v_old), so for a particle at rest
	## when the substep began this is the push it took.
	var pic_x := LiqG2p.sample(s.u, x_q, y_q - LiqG2p.HALF, s.width, s.height - 1, s.width + 1)
	var old_x := LiqG2p.sample(s.u_old, x_q, y_q - LiqG2p.HALF, s.width, s.height - 1, s.width + 1)
	var pic_y := LiqG2p.sample(s.v, x_q - LiqG2p.HALF, y_q, s.width - 1, s.height, s.width)
	var old_y := LiqG2p.sample(s.v_old, x_q - LiqG2p.HALF, y_q, s.width - 1, s.height, s.width)
	if LiqG2p.field_at_rest(pic_x, old_x, pic_y, old_y):
		old_x = pic_x
		old_y = pic_y
	return [LiqG2p._blend(0, pic_x, old_x), LiqG2p._blend(0, pic_y, old_y)]
