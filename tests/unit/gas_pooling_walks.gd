class_name GasPoolingWalks
extends RefCounted
## A test helper, not a suite (no test_ prefix): the scene, the readers and
## the comparisons of pooling_walks_are_the_reference_walks
## (tests/unit/test_gas_pooling.gd), the differential of form F4's pooling
## (round 2: GasPooling._classify_and_collect, _remove_surplus, _distribute
## and _deliver_fast against ReferenceGasPooling's round's-start text). The
## test's comment says what each body lays and which path it takes.
##
## differential() runs three gas passes side by side, each on its own copy
## of the scene's world with its own sleeper: the product GasPass, a
## ReferenceGasPass, and a second ReferenceGasPass whose pooling is an
## ObservedGasPooling (observe), the reference pooling with read before its
## run and read_behind after it. read walks the pooling's laws over a copy
## of the world the run meets, through the world's own law functions, and
## flags each witness a body shows (NAMES), counts the deliveries the
## product must count (one for each eligible deficit cell of each body
## that reaches its distribution) and lists the cells and chunks one note
## alone reaches; read_behind looks those up in the sleeper and the
## field's touched list. After every run (compare): the product against
## the reference and the reference against its observer by runs_differ
## (the worlds and sleepers, PassSpeedHelpers.worlds_differ; the fields,
## fields_differ; the two ledgers; overflow_count; spawn_requests; and
## what the pooling leaves readable behind a run: its deltas, the pool's
## substances, amounts and energy); the product's fast_deliveries against
## the count read derived; the reference's and the observer's 0. The two
## side lists (_surplus, _deficit and their counts) are not compared: the
## product forms them for every body and the reference for a body that
## triggered, so behind a last body that did not trigger they differ by
## design, and nothing reads them outside a body that triggered. The
## scene's world runs TICKS ticks (begin_tick on the world and on the
## sleeper; at tick 0 chunk ASLEEP set asleep behind begin_tick), then the
## second world runs SECOND_TICKS ticks, its first run compared as well
## with a fresh GasPass's on a copy.
##
## direct() holds the branches of the new text that no run reaches, each
## on a state laid by hand: _classify_and_collect of a GasPooling beside a
## ReferenceGasPooling's _classify and then _collect_sides over one field,
## _remove_surplus and _distribute of a GasPooling beside a
## ReferenceGasPooling's, and _deliver_fast beside _deliver, each pair on
## two copies of one world with the pooling's members written alike
## (X_NAMES; the test's comment says why no run reaches each). It also
## runs three small worlds whole, GasPooling.run beside
## ReferenceGasPooling.run (the witnesses b_*): bodies a run does reach,
## which tell apart statements of _pool_body that the scene's bodies do
## not.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const P := preload("res://tests/unit/pass_speed_helpers.gd")
const ONE := FixedMath.FRAC_ONE
const GAS := CellWorld.OWNER_GAS
const LIQUID := CellWorld.OWNER_LIQUID
const POWDER := CellWorld.OWNER_POWDER
const BODY := CellWorld.OWNER_BODY_BASE
const SLOTS := CellWorld.SLOTS
const EPS := GasField.PRESSURE_EPS_Q
## Ticks of the scene's world, the chunk set asleep at tick 0, ticks of the
## second world.
const TICKS := 5
const ASLEEP := 2
const SECOND_TICKS := 2
## Water that leaves a cell the room R_MIN_Q: its capacity is then 52_428
## at ambient, a twentieth of an empty cell's.
const FILL := ONE - CellWorld.R_MIN_Q

## The witnesses of the runs, in the order the test's comment gives them.
const NAMES: PackedStringArray = [
	"asleep", "quiet", "at_band", "over_by_one", "by_deficit", "by_surplus", "first_only", "last_only",
	"small_band", "zero_delta_gas", "past_end", "before_start", "ineligible",
	"second_share_afresh", "gas_behind_other", "zero_share", "part_share", "pool_first", "pool_later", "pool_adds",
	"two_emptied", "plain_keeps", "plain_moves", "plain_tail", "plain_full", "general_acts", "general_keeps",
	"give_zero_sealed", "pool_empty_sky", "empty_entry", "zero_q_absent", "merge_first", "merge_later",
	"new_in_empty", "new_behind", "other_owner_passed", "two_entries", "takes_all", "takes_part",
	"later_delivery", "sky_gives_deficit", "sky_gives_pool", "sky_rest_all", "sky_rest_part", "sky_covered",
	"nothing_received", "touch_giver_alone", "touch_taker_alone", "mark_giver_alone", "mark_taker_alone",
	"mark_later_giver_alone", "mark_later_taker_alone", "second_world", "second_larger",
]
## The witnesses of the states laid by hand.
const X_NAMES: PackedStringArray = [
	"c_all_surplus", "c_all_deficit", "c_sides",
	"x_missing_index", "x_stale_surplus_entry", "x_wall_cell", "x_gives_nothing", "x_junk_kept", "x_junk_cleared",
	"x_junk_substance", "x_no_mass", "x_whole_mass", "x_small_mass", "x_solute_first", "x_solute_last",
	"x_all_dissolved", "x_heavy_gas", "x_one_quantum", "x_second_cell",
	"y_take_and_note", "y_two_cells_total", "y_nothing_received", "y_moved_not_total", "y_sky_rest",
	"y_sky_covered", "y_no_air", "y_one_quantum",
	"v_guard", "v_clamp", "v_refused", "v_new_slot_junk", "v_other_owner_and_dissolved", "v_entry_beyond_count",
	"v_zero_q_absent", "v_no_mass", "v_heavy_gas", "v_last_slot", "v_guard_below", "v_second_cell",
	"b_sealed_no_air", "b_sky_lists_air", "b_last_cell_exits",
]

## The scene's map, a string a row. '#' an iron wall; '~' sky (air ONE,
## MASK_SKY); '_' an empty open cell; '.' air ONE; '2' and '3' air 2 ONE
## and 3 ONE; the letters as _lay gives them; every cell at ambient for
## what it holds, 'H' and 'm' aside.
const MAIN_MAP: PackedStringArray = [
	"########################",
	"########################",
	"########################",
	"#######2_###############",
	"########################",
	"#################fgg####",
	"########################",
	"##############fgg#######",
	"########################",
	"#P_R_S_________________#",
	"########################",
	"#K_G___________________#",
	"########################",
	"#hH#m_#3F_#qQ#bB#oO#uvv#",
	"########################",
	"#ggf#z_c#t_#k2y#########",
	"########################",
	"#~_3#~__e###############",
	"########################",
	"#~_.#~j_n###############",
	"########################",
	"##############vuv#######",
	"########################",
	"########################",
]
## The second world's map, 20 by 17: a room of two rows (34 cells, more
## than any body of the scene) with air in its upper row alone, a
## levelling pair, and a pair in the ragged last chunk row.
const SECOND_MAP: PackedStringArray = [
	"####################",
	"#3_____3__________##",
	"#_________________##",
	"####################",
	"####################",
	"####################",
	"#######2_###########",
	"####################",
	"####################",
	"####################",
	"#m_#################",
	"####################",
	"####################",
	"####################",
	"####################",
	"####################",
	"################2_##",
]


static func _lay(w: CellWorld, c: int, ch: String) -> void:
	## The portions of a map's letter, in slot order.
	match ch:
		"2":
			w.add_portion(c, H.AIR, 2 * ONE, GAS)
		"3":
			w.add_portion(c, H.AIR, 3 * ONE, GAS)
		".":
			w.add_portion(c, H.AIR, ONE, GAS)
		"f":
			w.add_portion(c, H.AIR, ONE - 6000, GAS)
		"g":
			w.add_portion(c, H.AIR, ONE + 3000, GAS)
		"u":
			w.add_portion(c, H.AIR, ONE + 6000, GAS)
		"v":
			w.add_portion(c, H.AIR, ONE - 3000, GAS)
		"q":
			w.add_portion(c, H.AIR, ONE + 1000, GAS)
		"Q":
			w.add_portion(c, H.AIR, ONE - 1000, GAS)
		"b":
			w.add_portion(c, H.AIR, ONE + EPS, GAS)
		"B":
			w.add_portion(c, H.AIR, ONE - EPS, GAS)
		"o":
			w.add_portion(c, H.AIR, ONE + EPS + 1, GAS)
		"O":
			w.add_portion(c, H.AIR, ONE - EPS - 1, GAS)
		"h":
			w.add_portion(c, H.AIR, ONE + 419_430, GAS)
		"H":
			w.add_portion(c, H.SAND, ONE / 5, POWDER)
		"m":
			w.add_portion(c, H.AIR, ONE, GAS)
			w.add_portion(c, H.STEAM, ONE, GAS)
		"F":
			for k in range(SLOTS):
				w.add_portion(c, H.IRON, ONE / 100, BODY + k)
		"z":
			w.add_portion(c, H.AIR, 600_000, GAS)
			w.add_portion(c, H.STEAM, 448_577, GAS)
		"c":
			w.add_portion(c, H.AIR, ONE / 2 - 1, GAS)
		"t":
			w.add_portion(c, H.STEAM, 1, GAS)
			w.add_portion(c, H.AIR, 2 * ONE, GAS)
		"k":
			w.add_portion(c, H.WATER, 1000, LIQUID)
			w.add_portion(c, H.AIR, 500, LIQUID)
			w.add_portion(c, H.AIR, 400_000, GAS)
		"y":
			w.add_portion(c, H.WATER, 1000, LIQUID)
			w.add_portion(c, H.AIR, 300, LIQUID)
		"e":
			w.add_portion(c, H.AIR, ONE + 300_000, GAS)
		"j":
			w.add_portion(c, H.AIR, 300_001, GAS)
		"n":
			w.add_portion(c, H.AIR, ONE, GAS)
			w.add_portion(c, H.STEAM, ONE + 1, GAS)
		"P":
			w.add_portion(c, H.AIR, 150, GAS)
			w.add_portion(c, H.WATER, FILL, LIQUID)
			w.add_portion(c, H.STEAM, 120, GAS)
		"R":
			w.add_portion(c, H.WATER, FILL, LIQUID)
			w.add_portion(c, H.AIR, 40, GAS)
		"S":
			w.add_portion(c, H.AIR, 30, GAS)
			w.add_portion(c, H.WATER, 400_000, LIQUID)
			w.add_portion(c, H.MERCURY, FILL - 700_000, LIQUID)
			for k in range(3):
				w.add_portion(c, H.IRON, 100_000, BODY + k)
		"G":
			w.add_portion(c, H.AIR, 280, GAS)
			w.add_portion(c, H.WATER, FILL, LIQUID)
			w.add_portion(c, H.ASH, 20_000, LIQUID, 1)
			w.add_portion(c, H.STEAM, 3, GAS)
		"K":
			w.add_portion(c, H.WATER, 1000, LIQUID)
			w.add_portion(c, H.ASH, 500, LIQUID, 0)
			w.add_portion(c, H.AIR, 100, GAS)


static func world_of(rows: PackedStringArray, p: CellProps) -> CellWorld:
	## The world a map lays, every cell's energy at ambient for what it
	## holds; then 'H' at 586 degrees absolute and 'm' at 333.
	var w := CellWorld.new(rows[0].length(), rows.size())
	for y in range(w.height):
		for x in range(w.width):
			var c := w.idx(x, y)
			var ch := rows[y][x]
			if ch == "#":
				w.mask[c] = CellWorld.MASK_WALL
				w.wall_substance[c] = H.IRON
			elif ch == "~":
				w.mask[c] = CellWorld.MASK_SKY
				w.add_portion(c, H.AIR, ONE, GAS)
			elif ch != "_":
				_lay(w, c, ch)
	w.reset_energy_ambient(p)
	for y in range(w.height):
		for x in range(w.width):
			var c := w.idx(x, y)
			if rows[y][x] == "H":
				w.energy[c] = w.energy_at(w.thermal_mass(c, p), 586 * FixedMath.TEMP_ONE)
			elif rows[y][x] == "m":
				w.energy[c] = w.energy_at(w.thermal_mass(c, p), 333 * FixedMath.TEMP_ONE)
	return w


static func sky_cells(w: CellWorld) -> PackedInt32Array:
	## The cells of the world's mask sky, ascending.
	var out := PackedInt32Array()
	for c in range(w.cell_count):
		if w.mask[c] == CellWorld.MASK_SKY:
			out.append(c)
	return out


static func new_record() -> Dictionary:
	## A record of an observer's sequence: one flag a witness of NAMES and
	## where each was first seen; the deliveries the last read derived; the
	## notes it listed for read_behind; the largest active body read; the
	## hash of the world each read met; a name _see was handed that NAMES
	## does not hold.
	var seen: Dictionary[String, int] = {}
	var where: Dictionary[String, String] = {}
	for witness in NAMES:
		seen[witness] = 0
		where[witness] = ""
	return {"seen": seen, "where": where, "at": "", "want": 0, "pending": [], "largest": 0,
		"met": PackedInt64Array(), "unknown": ""}


static func flags(rec: Dictionary, names: PackedStringArray) -> PackedInt32Array:
	## The record's flags in the order of names.
	var seen: Dictionary = rec["seen"]
	var out := PackedInt32Array()
	for witness in names:
		out.append(int(seen.get(witness, 0)))
	return out


static func missing(rec: Dictionary, names: PackedStringArray) -> String:
	## The names whose flag is 0, for a test's message.
	var seen: Dictionary = rec["seen"]
	var out := PackedStringArray()
	for witness in names:
		if int(seen.get(witness, 0)) == 0:
			out.append(witness)
	return ", ".join(out)


static func _see(rec: Dictionary, witness: String, w: CellWorld, c: int) -> void:
	## Flags the witness seen, noting where first.
	var seen: Dictionary = rec["seen"]
	if not seen.has(witness):
		rec["unknown"] = witness
		return
	if int(seen[witness]) == 0:
		seen[witness] = 1
		var where: Dictionary = rec["where"]
		where[witness] = "%s (%d, %d)" % [rec["at"], w.cell_x(c), w.cell_y(c)]


static func _share_of(e: int, s: int, c: int) -> int:
	## R2's share of an energy e for a fine thermal mass s out of c: 0 when
	## c is 0, all of it when s reaches c, else the floored quotient
	## (CellWorld.energy_share's and GasPooling._pool_energy_share's chain).
	if c == 0:
		return 0
	if s >= c:
		return e
	return FixedMath.mul_div_wide(e, s, c)


static func _delta_at(f: GasField, cell: int, pr: int) -> int:
	## A cell's delta at body pressure pr: Q - (pr * C) >> 20.
	return f.quantity[cell] - ((pr * f.capacity[cell]) >> FixedMath.FRAC_SHIFT)


static func read(w: CellWorld, p: CellProps, f: GasField, s: ChunkSleep, rec: Dictionary) -> void:
	## The pooling's laws walked over a copy of w, body by body in the
	## field's order, as GasPooling.run walks them: the active test, the
	## pressure, the deltas and the trigger from the field's caches; the
	## sides; the pool's substances and the slot check; the removal slot by
	## slot (CellWorld.energy_share, thermal_mass_fine_of, compact) and the
	## distribution cell by cell (find_portion, add_portion,
	## add_with_energy), each on the copy as it then stands. Flags the
	## witnesses each body shows, sets rec["want"] to the deliveries the
	## distributions make and rec["pending"] to the notes one statement
	## alone makes: a cell touched by the removal's note alone or by the
	## delivery's alone, and a chunk not yet changed that the removals'
	## notes alone or the deliveries' alone reach (a cell of a sealed body
	## whose pool keeps matter or energy behind its distribution may be
	## noted by the return as well, and a sky-adjacent cell of a sky body
	## whose pool keeps matter by the exits: those are left out); and the
	## same for a chunk whose noted cells are none of them the first
	## surplus cell, or the first eligible deficit cell, of its body.
	var copy := CellWorld.new(w.width, w.height)
	copy.copy_from(w)
	var met: PackedInt64Array = rec["met"]
	met.append(w.state_hash())
	var want := 0
	var givers := PackedInt32Array()
	var takers := PackedInt32Array()
	var others: Dictionary[int, bool] = {}
	var later: Dictionary[int, bool] = {}
	var delta := PackedInt64Array()
	delta.resize(w.cell_count)
	var air := p.air_id
	for b in range(f.body_count):
		var start := f.body_start[b]
		var stop := start + f.body_size[b]
		var sky := f.body_touches_sky[b] == 1
		var sum_q := 0
		var sum_c := 0
		var active := false
		for k in range(start, stop):
			var cell := f.body_cells[k]
			sum_q += f.quantity[cell]
			sum_c += f.capacity[cell]
			active = active or s.is_active(cell)
		var pr := ONE if sky else FixedMath.mul_div(sum_q, ONE, sum_c)
		var first := f.body_cells[start]
		var last := f.body_cells[stop - 1]
		var surplus := PackedInt32Array()
		var deficit := PackedInt32Array()
		var out_cells := PackedInt32Array()
		var at_band := false
		var over_by_one := true
		var zero_gas := -1
		for k in range(start, stop):
			var cell := f.body_cells[k]
			var d := _delta_at(f, cell, pr)
			delta[cell] = d
			var band := (EPS * f.capacity[cell]) >> FixedMath.FRAC_SHIFT
			if absi(d) > band:
				out_cells.append(cell)
				over_by_one = over_by_one and absi(d) == band + 1
			elif absi(d) == band and band > 0:
				at_band = true
			if d > 0:
				surplus.append(cell)
			elif d < 0:
				deficit.append(cell)
			elif f.quantity[cell] > 0 and zero_gas < 0:
				zero_gas = cell
		if not active:
			if not out_cells.is_empty():
				_see(rec, "asleep", w, first)
			continue
		rec["largest"] = maxi(int(rec["largest"]), stop - start)
		if out_cells.is_empty():
			if not surplus.is_empty() or not deficit.is_empty():
				_see(rec, "quiet", w, first)
			if at_band:
				_see(rec, "at_band", w, first)
			continue
		if over_by_one:
			_see(rec, "over_by_one", w, out_cells[0])
		var all_below := true
		var all_above := true
		for cell in out_cells:
			all_below = all_below and delta[cell] < 0
			all_above = all_above and delta[cell] > 0
		if all_below:
			_see(rec, "by_deficit", w, out_cells[0])
		if all_above:
			_see(rec, "by_surplus", w, out_cells[0])
		if out_cells.size() == 1 and stop - start >= 2:
			var only := out_cells[0]
			if only == first:
				_see(rec, "first_only", w, only)
			if only == last:
				_see(rec, "last_only", w, only)
			if f.capacity[only] < ONE and absi(delta[only]) <= EPS:
				_see(rec, "small_band", w, only)
		if zero_gas >= 0:
			_see(rec, "zero_delta_gas", w, zero_gas)
		if stop < f.body_cells.size() and _delta_at(f, f.body_cells[stop], pr) != 0:
			_see(rec, "past_end", w, last)
		if start > 0 and _delta_at(f, f.body_cells[start - 1], pr) != 0:
			_see(rec, "before_start", w, first)
		if not sky and surplus.is_empty():
			continue
		var subs := PackedInt32Array()
		for cell in surplus:
			for sl in range(copy.count[cell]):
				var i := cell * SLOTS + sl
				if copy.owner[i] == GAS and not subs.has(copy.substance[i]):
					subs.append(copy.substance[i])
		if sky and air > 0 and not subs.has(air):
			subs.append(air)
		var eligible := PackedInt32Array()
		var d_sum := 0
		var refused := -1
		for cell in deficit:
			if copy.can_take(cell, subs, GAS, subs.size()):
				eligible.append(cell)
				d_sum -= delta[cell]
				if refused >= 0:
					_see(rec, "ineligible", w, refused)
			elif refused < 0:
				refused = cell
		if not sky and eligible.is_empty():
			continue
		var pool := PackedInt64Array()
		pool.resize(subs.size())
		pool.fill(0)
		var pool_e := 0
		var moved := 0
		for cell in surplus:
			var given := _read_removal(copy, p, f, rec, w, cell, delta[cell], subs, pool)
			pool_e += int(rec["e_out"])
			if given > 0:
				givers.append(cell)
				moved += given
				if cell != surplus[0]:
					later[cell] = true
		var pool_left := moved
		var nth := 0
		for cell in eligible:
			want += 1
			var deficit_q := -delta[cell]
			var give := mini(deficit_q, pool_left) if sky else FixedMath.mul_div(deficit_q, moved, d_sum)
			var received := 0
			if give <= 0 or pool_left <= 0:
				if sky:
					_see(rec, "pool_empty_sky", w, cell)
				elif pool_left > 0:
					_see(rec, "give_zero_sealed", w, cell)
			else:
				if sky and give == deficit_q and give < pool_left:
					_see(rec, "sky_gives_deficit", w, cell)
				if sky and give == pool_left and give < deficit_q:
					_see(rec, "sky_gives_pool", w, cell)
				received = _read_delivery(copy, p, rec, w, cell, give, pool_left, subs, pool, pool_e)
				pool_e -= int(rec["e_out"])
				if nth >= 1 and received > 0 and pool_left != moved:
					_see(rec, "later_delivery", w, cell)
			pool_left = 0
			for held in pool:
				pool_left += held
			if sky and air > 0 and deficit_q > received:
				var rest := deficit_q - received
				_see(rec, "sky_rest_all" if received == 0 else "sky_rest_part", w, cell)
				if copy.add_with_energy(cell, air, rest, GAS, copy.ambient_energy_of(rest, air, p)) >= 0:
					received += rest
			elif sky:
				_see(rec, "sky_covered", w, cell)
			if received > 0:
				takers.append(cell)
				if cell != eligible[0]:
					later[cell] = true
			elif not sky:
				_see(rec, "nothing_received", w, cell)
			nth += 1
		if sky:
			if pool_left > 0:
				for k in range(start, stop):
					if f.sky_adjacent[f.body_cells[k]] == 1:
						others[f.body_cells[k]] = true
		elif pool_left > 0 or pool_e > 0:
			for cell in surplus:
				others[cell] = true
			for cell in eligible:
				others[cell] = true
	rec["want"] = want
	rec["pending"] = _alone(s, givers, takers, others, later)


static func _read_removal(copy: CellWorld, p: CellProps, f: GasField, rec: Dictionary, w: CellWorld, cell: int,
		d: int, subs: PackedInt32Array, pool: PackedInt64Array) -> int:
	## One surplus cell's removal on the copy, by the law functions: every
	## gas slot's share of the delta d out of the cached quantity, its
	## energy share from the cell as it then stands, the pool's entry
	## raised; then the compaction. Flags the removal's witnesses; returns
	## what the cell gave and leaves the energy it gave in rec["e_out"].
	var q := f.quantity[cell]
	var base := cell * SLOTS
	var held := copy.count[cell]
	var given := 0
	var e_out := 0
	var shares := 0
	var c_first := 0
	var other_before := false
	var zero_before := false
	var first_gas_emptied := false
	var gas_slots := 0
	var fresh := PackedInt32Array()
	for sl in range(held):
		var i := base + sl
		if copy.owner[i] != GAS:
			other_before = true
			continue
		gas_slots += 1
		var share := FixedMath.mul_div(copy.amount[i], d, q)
		if share <= 0:
			zero_before = zero_before or copy.amount[i] > 0
			continue
		var sub := copy.substance[i]
		var c := copy.thermal_mass_fine(cell, p)
		var sm := copy.thermal_mass_fine_of(share, sub, p)
		var e := copy.energy_share(cell, sm, p)
		if shares == 0:
			c_first = c
		elif _share_of(copy.energy[cell], sm, c_first) != e:
			_see(rec, "second_share_afresh", w, cell)
		if c != 0 and sm < c and e > 0:
			_see(rec, "part_share", w, cell)
		if other_before:
			_see(rec, "gas_behind_other", w, cell)
		if zero_before:
			_see(rec, "zero_share", w, cell)
		if gas_slots >= 2 and first_gas_emptied:
			_see(rec, "two_emptied", w, cell)
		var at := subs.find(sub)
		_see(rec, "pool_first" if at == 0 else "pool_later", w, cell)
		if pool[at] > 0 and not fresh.has(at):
			_see(rec, "pool_adds", w, cell)
		fresh.append(at)
		if gas_slots == 1 and share == copy.amount[i]:
			first_gas_emptied = true
		copy.amount[i] -= share
		copy.energy[cell] -= e
		pool[at] += share
		e_out += e
		given += share
		shares += 1
	rec["e_out"] = e_out
	if given == 0:
		return 0
	var dissolved := false
	var emptied := false
	var moves_other := false
	for sl in range(held):
		var i := base + sl
		if copy.solvent[i] != -1:
			dissolved = true
		if copy.amount[i] == 0:
			emptied = true
		elif emptied and copy.owner[i] != GAS:
			moves_other = true
	if dissolved:
		_see(rec, "general_acts" if emptied else "general_keeps", w, cell)
	elif not emptied:
		_see(rec, "plain_keeps", w, cell)
	else:
		_see(rec, "plain_moves" if moves_other else "plain_tail", w, cell)
		if held == SLOTS:
			_see(rec, "plain_full", w, cell)
	copy.compact(cell)
	return given


static func _read_delivery(copy: CellWorld, p: CellProps, rec: Dictionary, w: CellWorld, cell: int, give: int,
		pool_left: int, subs: PackedInt32Array, pool: PackedInt64Array, pool_e: int) -> int:
	## One delivery of give (above 0, out of a pool_left above 0) on the
	## copy, by the law functions: every pool entry's floored part merged
	## into the cell's portion of its key or added as a new one
	## (find_portion, add_portion), then the pool's energy share for the
	## fine thermal mass delivered out of the pool's before the give. Flags
	## the delivery's witnesses; returns what the cell received and leaves
	## the energy it took in rec["e_out"].
	give = mini(give, pool_left)
	var c_pool := 0
	for k in range(subs.size()):
		c_pool += copy.thermal_mass_fine_of(pool[k], subs[k], p)
	var received := 0
	var s_given := 0
	var entries := 0
	for k in range(subs.size()):
		var held := pool[k]
		if held <= 0:
			for later in range(k + 1, subs.size()):
				if pool[later] > 0:
					_see(rec, "empty_entry", w, cell)
			continue
		var q := FixedMath.mul_div(give, held, pool_left)
		var sub := subs[k]
		var slot := copy.find_portion(cell, sub, GAS)
		if q <= 0:
			if slot < 0:
				_see(rec, "zero_q_absent", w, cell)
			continue
		if slot == 0:
			_see(rec, "merge_first", w, cell)
		elif slot > 0:
			_see(rec, "merge_later", w, cell)
		elif copy.count[cell] == 0:
			_see(rec, "new_in_empty", w, cell)
		else:
			_see(rec, "new_behind", w, cell)
		for sl in range(copy.count[cell]):
			var i := cell * SLOTS + sl
			if copy.substance[i] == sub and copy.owner[i] != GAS and (slot < 0 or sl < slot):
				_see(rec, "other_owner_passed", w, cell)
		copy.add_portion(cell, sub, q, GAS)
		pool[k] = held - q
		received += q
		s_given += copy.thermal_mass_fine_of(q, sub, p)
		entries += 1
	rec["e_out"] = 0
	if received == 0:
		return 0
	if entries >= 2:
		_see(rec, "two_entries", w, cell)
	var e := _share_of(pool_e, s_given, c_pool)
	if c_pool > 0 and s_given >= c_pool and e > 0:
		_see(rec, "takes_all", w, cell)
	elif e > 0:
		_see(rec, "takes_part", w, cell)
	copy.energy[cell] += e
	rec["e_out"] = e
	return received


static func _alone(s: ChunkSleep, givers: PackedInt32Array, takers: PackedInt32Array,
		others: Dictionary[int, bool], later: Dictionary[int, bool]) -> Array:
	## The notes one statement alone makes, each [witness, cell, chunk]: a
	## giver or a taker no other note reaches (the touch), and for a chunk
	## not yet changed whose noted cells are givers alone, or takers alone,
	## none of them reached by another note, its first such cell (the mark);
	## and, when none of such a chunk's noted cells is the first surplus
	## cell or the first eligible deficit cell of its body (`later` holds
	## the cells that are not), the mark of a later giver or a later taker.
	var pending: Array = []
	var by_chunk: Dictionary[int, int] = {}
	var led: Dictionary[int, bool] = {}
	for cell in givers:
		by_chunk[s.chunk_of(cell)] = int(by_chunk.get(s.chunk_of(cell), 0)) | 1
		if not others.has(cell):
			pending.append(["touch_giver_alone", cell, -1])
		if not later.has(cell):
			led[s.chunk_of(cell)] = true
	for cell in takers:
		by_chunk[s.chunk_of(cell)] = int(by_chunk.get(s.chunk_of(cell), 0)) | 2
		if not others.has(cell):
			pending.append(["touch_taker_alone", cell, -1])
		if not later.has(cell):
			led[s.chunk_of(cell)] = true
	for cell: int in others:
		by_chunk[s.chunk_of(cell)] = int(by_chunk.get(s.chunk_of(cell), 0)) | 4
	for cell in givers:
		var chunk := s.chunk_of(cell)
		if by_chunk[chunk] == 1 and s.changed[chunk] == 0:
			pending.append(["mark_giver_alone", cell, chunk])
			if not led.has(chunk):
				pending.append(["mark_later_giver_alone", cell, chunk])
	for cell in takers:
		var chunk := s.chunk_of(cell)
		if by_chunk[chunk] == 2 and s.changed[chunk] == 0:
			pending.append(["mark_taker_alone", cell, chunk])
			if not led.has(chunk):
				pending.append(["mark_later_taker_alone", cell, chunk])
	return pending


static func read_behind(w: CellWorld, f: GasField, s: ChunkSleep, rec: Dictionary) -> void:
	## Behind the pooling's run: each note read listed is looked up, a touch
	## in the field's touched list, a mark in the sleeper's changed flags,
	## and its witness flagged when it is there.
	var pending: Array = rec["pending"]
	for note: Array in pending:
		var cell: int = note[1]
		var chunk: int = note[2]
		if chunk < 0:
			if f.touched.has(cell):
				_see(rec, note[0], w, cell)
		elif s.changed[chunk] == 1:
			_see(rec, note[0], w, cell)


static func observe(o: GasPass, w: CellWorld, p: CellProps, rec: Dictionary) -> void:
	## Puts an ObservedGasPooling writing rec in the pass's pooling's
	## place: the pass first makes its helpers for w by a run of its own
	## with no chunk active (GasPass.run makes them for a new world and
	## returns before its first step), which leaves w as it was.
	var none := ChunkSleep.new(w.width, w.height)
	none.active.fill(0)
	o.run(w, p, PackedInt32Array(), none)
	var observer := ObservedGasPooling.new()
	observer.rec = rec
	o.pooling = observer


static func runs_differ(ga: GasPass, gb: GasPass, wa: CellWorld, wb: CellWorld, sa: ChunkSleep,
		sb: ChunkSleep, whole := true) -> String:
	## "" when two gas runs left the same: the worlds and sleepers
	## (PassSpeedHelpers.worlds_differ), the fields (fields_differ), the two
	## ledgers, overflow_count, the spawn requests, and what the two
	## poolings leave readable: the pool's energy, its count of substances
	## and, with whole, the deltas, the pool's substances and its amounts
	## as arrays (without, the first _pool_n of the pool's two arrays, for
	## a pass against a fresh one, whose arrays have not grown alike); else
	## what differs.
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
	if wa.overflow_count != wb.overflow_count:
		return "overflow_count %d against %d" % [wa.overflow_count, wb.overflow_count]
	if wa.spawn_requests != wb.spawn_requests:
		return "spawn_requests %s against %s" % [str(wa.spawn_requests), str(wb.spawn_requests)]
	var pa := ga.pooling
	var pb := gb.pooling
	if pa._pool_energy != pb._pool_energy:
		return "the pool's energy %d against %d" % [pa._pool_energy, pb._pool_energy]
	if pa._pool_n != pb._pool_n:
		return "the pool's count %d against %d" % [pa._pool_n, pb._pool_n]
	if whole and pa._delta != pb._delta:
		return "the deltas"
	if whole and (pa._pool_subs != pb._pool_subs or pa._pool_amount != pb._pool_amount):
		return "the pool %s %s against %s %s" % [str(pa._pool_subs), str(pa._pool_amount), str(pb._pool_subs),
			str(pb._pool_amount)]
	if not whole and (pa._pool_subs.slice(0, pa._pool_n) != pb._pool_subs.slice(0, pb._pool_n)
			or pa._pool_amount.slice(0, pa._pool_n) != pb._pool_amount.slice(0, pb._pool_n)):
		return "the pool's entries"
	return ""


static func compare(gp: GasPass, rp: GasPass, op: GasPass, worlds: Array[CellWorld], sleeps: Array[ChunkSleep],
		rec: Dictionary) -> String:
	## The comparisons behind one run of the three passes (worlds and
	## sleeps in the order gp, rp, op): "" when every one holds, else the
	## first that does not.
	var what := runs_differ(gp, rp, worlds[0], worlds[1], sleeps[0], sleeps[1])
	if what != "":
		return what
	what = runs_differ(rp, op, worlds[1], worlds[2], sleeps[1], sleeps[2])
	if what != "":
		return "the observed reference: " + what
	if gp.pooling.fast_deliveries != int(rec["want"]):
		return "fast_deliveries %d against %d derived" % [gp.pooling.fast_deliveries, rec["want"]]
	if rp.pooling.fast_deliveries != 0 or op.pooling.fast_deliveries != 0:
		return "the reference's fast_deliveries %d, its observer's %d" % [rp.pooling.fast_deliveries,
			op.pooling.fast_deliveries]
	if str(rec["unknown"]) != "":
		return "a witness no list holds: %s" % rec["unknown"]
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


static func differential() -> Dictionary:
	## The sequence of the class's comment. Returns {compared (the runs
	## compared), first (the first difference, "none" when none), rec (the
	## observer's record), deliveries (the product's fast_deliveries behind
	## every run), made_ok (whether, behind every run, the reference's
	## pooling was a ReferenceGasPooling, the observer's an
	## ObservedGasPooling and the product's neither), primed_ok (whether
	## each of observe's runs left its world's hash as it was), as_laid
	## (whether the pooling of tick 0 met the scene's world as laid: the
	## gas pass's earlier steps had changed nothing)}.
	var p := H.make_props()
	var gp := GasPass.new()
	var rp := ReferenceGasPass.new()
	var op := ReferenceGasPass.new()
	var rec := new_record()
	var first := ""
	var made := true
	var compared := 0
	var deliveries := PackedInt32Array()
	var worlds := _copies(MAIN_MAP, p, 3)
	var sleeps := _sleepers(worlds)
	var sky := sky_cells(worlds[0])
	var h0 := worlds[2].state_hash()
	var laid := h0
	observe(op, worlds[2], p, rec)
	var primed := worlds[2].state_hash() == h0
	for tick in range(TICKS):
		for k in range(3):
			worlds[k].begin_tick()
			sleeps[k].begin_tick()
			if tick == 0:
				sleeps[k].active[ASLEEP] = 0
		rec["at"] = "tick %d" % tick
		gp.run(worlds[0], p, sky, sleeps[0])
		rp.run(worlds[1], p, sky, sleeps[1])
		op.run(worlds[2], p, sky, sleeps[2])
		made = (made and rp.pooling is ReferenceGasPooling and not (rp.pooling is ObservedGasPooling)
			and op.pooling is ObservedGasPooling and not (gp.pooling is ReferenceGasPooling))
		compared += 1
		deliveries.append(gp.pooling.fast_deliveries)
		var what := compare(gp, rp, op, worlds, sleeps, rec)
		if what != "" and first == "":
			first = "tick %d: %s" % [tick, what]
	var largest_main := int(rec["largest"])
	var worlds2 := _copies(SECOND_MAP, p, 4)
	var sleeps2 := _sleepers(worlds2)
	var sky2 := sky_cells(worlds2[0])
	var fresh := GasPass.new()
	h0 = worlds2[2].state_hash()
	observe(op, worlds2[2], p, rec)
	primed = primed and worlds2[2].state_hash() == h0
	for tick in range(SECOND_TICKS):
		for k in range(4):
			worlds2[k].begin_tick()
			sleeps2[k].begin_tick()
		rec["at"] = "the second world's tick %d" % tick
		h0 = worlds2[0].state_hash()
		gp.run(worlds2[0], p, sky2, sleeps2[0])
		rp.run(worlds2[1], p, sky2, sleeps2[1])
		op.run(worlds2[2], p, sky2, sleeps2[2])
		made = (made and rp.pooling is ReferenceGasPooling and not (rp.pooling is ObservedGasPooling)
			and op.pooling is ObservedGasPooling and not (gp.pooling is ReferenceGasPooling))
		compared += 1
		deliveries.append(gp.pooling.fast_deliveries)
		var three: Array[CellWorld] = [worlds2[0], worlds2[1], worlds2[2]]
		var three_s: Array[ChunkSleep] = [sleeps2[0], sleeps2[1], sleeps2[2]]
		var what := compare(gp, rp, op, three, three_s, rec)
		if what != "" and first == "":
			first = "the second world's tick %d: %s" % [tick, what]
		if tick == 0:
			fresh.run(worlds2[3], p, sky2, sleeps2[3])
			var fresh_what := runs_differ(gp, fresh, worlds2[0], worlds2[3], sleeps2[0], sleeps2[3], false)
			if (what == "" and fresh_what == "" and gp.pooling.fast_deliveries == fresh.pooling.fast_deliveries
					and worlds2[0].state_hash() != h0):
				_see(rec, "second_world", worlds2[0], 0)
			if int(rec["largest"]) > largest_main:
				_see(rec, "second_larger", worlds2[0], 0)
	var met: PackedInt64Array = rec["met"]
	return {"compared": compared, "first": first if first != "" else "none", "rec": rec, "deliveries": deliveries,
		"made_ok": made, "primed_ok": primed, "as_laid": met.size() == compared and met[0] == laid}


static func _pooling_for(w: CellWorld, as_reference: bool) -> GasPooling:
	## A pooling with its deltas sized for w, all 0, as GasPooling.run sizes
	## them: the product's, or the reference's.
	var g: GasPooling = ReferenceGasPooling.new() if as_reference else GasPooling.new()
	g._delta.resize(w.cell_count)
	g._delta.fill(0)
	return g


static func _hand_differ(ga: GasPooling, gb: GasPooling, wa: CellWorld, wb: CellWorld, sa: ChunkSleep, sb: ChunkSleep,
		fa: GasField, fb: GasField) -> String:
	## "" when two direct calls left the same: the worlds and sleepers
	## (PassSpeedHelpers.worlds_differ), overflow_count, the two fields'
	## touched lists, the pool's amounts (the whole array) and its energy.
	var what := P.worlds_differ(wa, wb, sa, sb)
	if what != "":
		return what
	if wa.overflow_count != wb.overflow_count:
		return "overflow_count %d against %d" % [wa.overflow_count, wb.overflow_count]
	if fa.touched != fb.touched:
		return "touched %s against %s" % [str(fa.touched), str(fb.touched)]
	if ga._pool_amount != gb._pool_amount:
		return "the pool's amounts %s against %s" % [str(ga._pool_amount), str(gb._pool_amount)]
	if ga._pool_energy != gb._pool_energy:
		return "the pool's energy %d against %d" % [ga._pool_energy, gb._pool_energy]
	return ""


static func _removal_world(case: String, p: CellProps) -> CellWorld:
	## The world of a removal laid by hand, 3 by 1 and open, its surplus
	## cell cell 0, or cell 1 in x_second_cell (_removal_cell), every cell at
	## ambient for what it holds unless the case says otherwise (direct's
	## comment gives each).
	var w := CellWorld.new(3, 1)
	match case:
		"x_missing_index":
			w.add_portion(0, H.AIR, 600_000, GAS)
			w.add_portion(0, H.STEAM, 400_000, GAS)
			w.add_portion(2, H.AIR, ONE, GAS)
			w.wall_substance[0] = H.IRON
		"x_wall_cell":
			w.mask[0] = CellWorld.MASK_WALL
			w.wall_substance[0] = H.IRON
			w.add_portion(0, H.AIR, ONE, GAS)
			w.add_portion(0, H.STEAM, ONE, GAS)
		"x_gives_nothing":
			w.add_portion(0, H.AIR, 3, GAS)
			w.add_portion(0, H.STEAM, 3, GAS)
		"x_junk_kept":
			w.add_portion(0, H.AIR, ONE, GAS)
			w.add_portion(0, H.SAND, 100_000, POWDER)
			w.solvent[SLOTS - 1] = 3
		"x_junk_cleared":
			w.add_portion(0, H.AIR, 1000, GAS)
			w.add_portion(0, H.SAND, 100_000, POWDER)
			w.solvent[SLOTS - 1] = 3
		"x_junk_substance":
			w.add_portion(0, H.AIR, ONE, GAS)
			w.add_portion(0, H.SAND, 100_000, POWDER)
			w.substance[SLOTS - 2] = H.STEAM
		"x_no_mass", "x_one_quantum":
			w.add_portion(0, H.AIR, 3, GAS)
		"x_heavy_gas":
			w.add_portion(0, H.IRON, 300_000, GAS)
			w.add_portion(0, H.AIR, 500_000, GAS)
			w.add_portion(0, H.WATER, 100_000, LIQUID)
		"x_whole_mass":
			w.add_portion(0, H.AIR, ONE, GAS)
			w.add_portion(0, H.STEAM, ONE, GAS)
		"x_small_mass":
			w.add_portion(0, H.AIR, 10, GAS)
			w.add_portion(0, H.STEAM, 7, GAS)
		"x_all_dissolved":
			w.add_portion(0, H.AIR, 1000, GAS, 1)
			w.add_portion(0, H.WATER, 1000, LIQUID, 0)
		"x_solute_first":
			w.add_portion(0, H.ASH, 500, LIQUID, 2)
			w.add_portion(0, H.AIR, 1000, GAS)
			w.add_portion(0, H.WATER, 1000, LIQUID)
		"x_solute_last":
			w.add_portion(0, H.AIR, 1000, GAS)
			w.add_portion(0, H.WATER, 1000, LIQUID)
			w.add_portion(0, H.ASH, 500, LIQUID, 1)
		"x_second_cell":
			w.add_portion(0, H.WATER, 1000, LIQUID)
			w.add_portion(0, H.ASH, 500, LIQUID, 0)
			w.add_portion(1, H.AIR, 1000, GAS)
			w.add_portion(1, H.SAND, 100_000, POWDER)
			w.solvent[2 * SLOTS - 1] = 3
	w.reset_energy_ambient(p)
	if case == "x_wall_cell":
		w.energy[0] = 1 << 50
	elif case == "x_no_mass":
		w.energy[0] = 5
	elif case == "x_small_mass":
		w.energy[0] = 1000
	return w


static func _removal_cell(case: String) -> int:
	## The surplus cell of a removal laid by hand: cell 0, and cell 1 in
	## x_second_cell, whose slot indexes have a cell term above 0.
	return 1 if case == "x_second_cell" else 0


static func _removal(case: String, p: CellProps, d: int, subs: PackedInt32Array) -> Dictionary:
	## One removal laid by hand, run by the product's _remove_surplus on one
	## copy of the case's world and by the reference's on another: the
	## case's cell (_removal_cell) the one surplus cell with delta d, the
	## surplus list holding cell 2 behind its count with a delta of 1000 (a
	## stale entry), the pool's substances subs with ASH behind their
	## count, the pool's amounts four entries of 7 and its energy 99 before
	## the call (stale figures). Returns
	## {what (the first difference of the two, "" when none: the two
	## returns, then _hand_differ), moved (the reference's return), world,
	## before (its world behind and before the call), pooling, field, sleep
	## (the reference's)}.
	var worlds: Array[CellWorld] = [_removal_world(case, p), _removal_world(case, p)]
	var before := _removal_world(case, p)
	var cell := _removal_cell(case)
	var gs: Array[GasPooling] = []
	var fs: Array[GasField] = []
	var ss: Array[ChunkSleep] = []
	var moved := PackedInt64Array()
	for k in range(2):
		var w := worlds[k]
		var g := _pooling_for(w, k == 1)
		var f := GasField.new(w)
		f.refresh_all(w, p)
		var s: ChunkSleep = H.awake(w)
		g._delta[cell] = d
		g._delta[2] = 1000
		g._surplus = PackedInt32Array([cell, 2])
		g._surplus_n = 1
		g._pool_subs = subs.duplicate()
		g._pool_subs.append(H.ASH)
		g._pool_n = subs.size()
		g._pool_amount = PackedInt64Array([7, 7, 7, 7])
		g._pool_energy = 99
		moved.append(g._remove_surplus(w, p, f, s))
		gs.append(g)
		fs.append(f)
		ss.append(s)
	var what := ""
	if moved[0] != moved[1]:
		what = "moved %d against %d" % [moved[0], moved[1]]
	else:
		what = _hand_differ(gs[0], gs[1], worlds[0], worlds[1], ss[0], ss[1], fs[0], fs[1])
	return {"what": what, "moved": moved[1], "world": worlds[1], "before": before, "pooling": gs[1], "field": fs[1],
		"sleep": ss[1]}


static func _classification(p: CellProps, pressure: int, fresh: bool) -> Dictionary:
	## One classification laid by hand, by the product's
	## _classify_and_collect on one pooling and by the reference's _classify
	## and then _collect_sides on another, over one field: a world 11 by 1
	## at ambient, cells 0 and 1 air ONE, cell 2 an iron wall, cells 3 to 7
	## air 300_000 | air 1 | air ONE | air 2 ONE | air 500_000, cell 8 an
	## iron wall, cells 9 and 10 air ONE; the segment of the body of cells
	## 3 to 7 (the field's second of three: entries 2 to 6 of body_cells,
	## the first body's cells before it and the third's behind it) at the
	## pressure handed, each cell's capacity ONE. Before the call every delta
	## holds 77 and, unless fresh, each side list holds seven entries of
	## cell 1 with a count of 7 (stale figures); fresh, the lists are empty.
	## Returns {what (the first difference: the two returns, the deltas,
	## and for a return of true the two counts and the lists up to them),
	## ret (the reference's return), pooling (the reference's), start, stop}.
	var w := CellWorld.new(11, 1)
	for cell: int in [2, 8]:
		w.mask[cell] = CellWorld.MASK_WALL
		w.wall_substance[cell] = H.IRON
	var amounts := {0: ONE, 1: ONE, 3: 300_000, 4: 1, 5: ONE, 6: 2 * ONE, 7: 500_000, 9: ONE, 10: ONE}
	for cell: int in amounts:
		w.add_portion(cell, H.AIR, int(amounts[cell]), GAS)
	w.reset_energy_ambient(p)
	var f := GasField.new(w)
	f.refresh_all(w, p)
	f.rebuild_bodies(w)
	var start := -1
	var stop := -1
	for b in range(f.body_count):
		if f.body_cells[f.body_start[b]] == 3:
			start = f.body_start[b]
			stop = start + f.body_size[b]
	var gs: Array[GasPooling] = []
	var ret: Array[bool] = []
	for k in range(2):
		var g := _pooling_for(w, k == 1)
		g._delta.fill(77)
		if not fresh:
			g._surplus = PackedInt32Array([1, 1, 1, 1, 1, 1, 1])
			g._deficit = PackedInt32Array([1, 1, 1, 1, 1, 1, 1])
			g._surplus_n = 7
			g._deficit_n = 7
		if k == 0:
			ret.append(g._classify_and_collect(f, start, stop, pressure))
		else:
			var triggered: bool = g._classify(f, start, stop, pressure)
			g._collect_sides(f, start, stop)
			ret.append(triggered)
		gs.append(g)
	var what := ""
	if ret[0] != ret[1]:
		what = "returned %s against %s" % [str(ret[0]), str(ret[1])]
	elif gs[0]._delta != gs[1]._delta:
		what = "the deltas %s against %s" % [str(gs[0]._delta), str(gs[1]._delta)]
	elif gs[0]._surplus_n != gs[1]._surplus_n or gs[0]._deficit_n != gs[1]._deficit_n:
		what = "the sides' counts %d, %d against %d, %d" % [gs[0]._surplus_n, gs[0]._deficit_n, gs[1]._surplus_n,
			gs[1]._deficit_n]
	elif (gs[0]._surplus.slice(0, gs[0]._surplus_n) != gs[1]._surplus.slice(0, gs[1]._surplus_n)
			or gs[0]._deficit.slice(0, gs[0]._deficit_n) != gs[1]._deficit.slice(0, gs[1]._deficit_n)):
		what = "the sides %s, %s against %s, %s" % [str(gs[0]._surplus), str(gs[0]._deficit), str(gs[1]._surplus),
			str(gs[1]._deficit)]
	return {"what": what, "ret": ret[1], "pooling": gs[1], "start": start, "stop": stop}


static func _sides(g: GasPooling) -> Array:
	## A pooling's two side lists up to their counts.
	return [g._surplus.slice(0, g._surplus_n), g._deficit.slice(0, g._deficit_n)]


static func _slot(w: CellWorld, cell: int, sl: int) -> Array:
	## A slot's four words: substance, amount, owner, solvent.
	var i := cell * SLOTS + sl
	return [w.substance[i], w.amount[i], w.owner[i], w.solvent[i]]


static func _distribution(p: CellProps, cells: PackedInt32Array, deltas: PackedInt64Array, subs: PackedInt32Array,
		amounts: PackedInt64Array, energy: int, sky: bool, moved: int, d_sum: int) -> Dictionary:
	## One distribution laid by hand on an empty open 3 by 1 world, run by
	## the product's _distribute on one copy and by the reference's on
	## another: the eligible deficit cells and their deltas (cell 2 behind
	## the list's count, a stale entry, with a delta of -500 unless it is
	## listed), the pool's substances (STEAM behind their count), its
	## amounts (an entry of 7 behind the count) and its energy. Returns
	## {what, world, pooling, field, sleep, ledger (the reference's), fast
	## (the product's fast_deliveries behind the call)}.
	var worlds: Array[CellWorld] = [CellWorld.new(3, 1), CellWorld.new(3, 1)]
	var gs: Array[GasPooling] = []
	var fs: Array[GasField] = []
	var ss: Array[ChunkSleep] = []
	var ls: Array[GasLedger] = []
	for k in range(2):
		var w := worlds[k]
		var g := _pooling_for(w, k == 1)
		var f := GasField.new(w)
		f.refresh_all(w, p)
		var s: ChunkSleep = H.awake(w)
		var ledger := GasLedger.new()
		g._delta[2] = -500
		for n in range(cells.size()):
			g._delta[cells[n]] = deltas[n]
		g._deficit = cells.duplicate()
		g._deficit.append(2)
		g._deficit_n = cells.size()
		g._pool_subs = subs.duplicate()
		g._pool_subs.append(H.STEAM)
		g._pool_n = subs.size()
		g._pool_amount = amounts.duplicate()
		g._pool_amount.append(7)
		g._pool_energy = energy
		g._distribute(w, p, f, s, ledger, sky, moved, d_sum)
		gs.append(g)
		fs.append(f)
		ss.append(s)
		ls.append(ledger)
	var what := _hand_differ(gs[0], gs[1], worlds[0], worlds[1], ss[0], ss[1], fs[0], fs[1])
	if what == "" and (ls[0].entered != ls[1].entered or ls[0].energy_entered != ls[1].energy_entered
			or ls[0].left != ls[1].left or ls[0].energy_left != ls[1].energy_left):
		what = "ledger %s %d against %s %d" % [str(ls[0].entered), ls[0].energy_entered, str(ls[1].entered),
			ls[1].energy_entered]
	if what == "" and gs[1].fast_deliveries != 0:
		what = "the reference's fast_deliveries %d" % gs[1].fast_deliveries
	return {"what": what, "world": worlds[1], "pooling": gs[1], "field": fs[1], "sleep": ss[1], "ledger": ls[1],
		"fast": gs[0].fast_deliveries}


static func _delivery_world(case: String) -> CellWorld:
	## The world of a delivery laid by hand, 3 by 1 and open, the cell
	## delivered to cell 0, or cell 1 in v_second_cell (_delivery_cell;
	## direct's comment gives each); no energy.
	var w := CellWorld.new(3, 1)
	match case:
		"v_refused":
			w.add_portion(0, H.AIR, 100, GAS)
			for k in range(SLOTS - 1):
				w.add_portion(0, H.IRON, ONE / 100, BODY + k)
		"v_new_slot_junk":
			w.add_portion(0, H.WATER, 1000, LIQUID)
			w.solvent[1] = 0
		"v_last_slot":
			for k in range(SLOTS - 1):
				w.add_portion(0, H.IRON, ONE / 100, BODY + k)
		"v_other_owner_and_dissolved":
			w.add_portion(0, H.AIR, 500, LIQUID)
			w.add_portion(0, H.WATER, 1000, LIQUID)
			w.add_portion(0, H.AIR, 200, GAS, 1)
			w.add_portion(0, H.STEAM, 50, GAS)
		"v_second_cell":
			w.add_portion(0, H.ASH, 500, LIQUID, 1)
			w.add_portion(0, H.WATER, 1000, LIQUID)
			w.add_portion(1, H.AIR, 100, GAS)
			w.solvent[SLOTS + 1] = 0
	return w


static func _delivery_cell(case: String) -> int:
	## The cell a delivery laid by hand is made to: cell 0, and cell 1 in
	## v_second_cell, whose slot indexes have a cell term above 0.
	return 1 if case == "v_second_cell" else 0


static func _delivery(case: String, p: CellProps, give: int, pool_left: int, subs: PackedInt32Array,
		amounts: PackedInt64Array, n: int, energy: int) -> Dictionary:
	## One delivery laid by hand to the case's cell (_delivery_cell) of its
	## world, by _deliver_fast on one copy and by _deliver on another, each
	## of a GasPooling of its own with the pool's substances and amounts as
	## given, its count n (entries behind n are stale figures) and its
	## energy. Returns {what (the first difference: the two returns, then
	## _hand_differ), received (_deliver's return), world, before (its
	## world behind and before the call), pooling (_deliver's)}.
	var worlds: Array[CellWorld] = [_delivery_world(case), _delivery_world(case)]
	var before := _delivery_world(case)
	var cell := _delivery_cell(case)
	var gs: Array[GasPooling] = []
	var fs: Array[GasField] = []
	var ss: Array[ChunkSleep] = []
	var got := PackedInt64Array()
	for k in range(2):
		var w := worlds[k]
		var g := _pooling_for(w, false)
		var f := GasField.new(w)
		f.refresh_all(w, p)
		var s: ChunkSleep = H.awake(w)
		g._pool_subs = subs.duplicate()
		g._pool_n = n
		g._pool_amount = amounts.duplicate()
		g._pool_energy = energy
		if k == 0:
			got.append(g._deliver_fast(w, p, cell, give, pool_left))
		else:
			got.append(g._deliver(w, p, cell, give, pool_left))
		gs.append(g)
		fs.append(f)
		ss.append(s)
	var what := ""
	if got[0] != got[1]:
		what = "received %d against %d" % [got[0], got[1]]
	else:
		what = _hand_differ(gs[0], gs[1], worlds[0], worlds[1], ss[0], ss[1], fs[0], fs[1])
	return {"what": what, "received": got[1], "world": worlds[1], "before": before, "pooling": gs[1]}


static func _whole_world(case: String, p: CellProps) -> CellWorld:
	## The world of a whole run laid by hand, every cell at ambient for
	## what it holds (direct's comment gives each).
	var w: CellWorld
	if case == "b_sealed_no_air":
		w = CellWorld.new(2, 1)
		w.add_portion(0, H.STEAM, 2 * ONE, GAS)
		for k in range(SLOTS - 1):
			w.add_portion(1, H.IRON, ONE / 100, BODY + k)
	elif case == "b_sky_lists_air":
		w = CellWorld.new(1, 3)
		w.mask[0] = CellWorld.MASK_SKY
		w.add_portion(0, H.AIR, ONE, GAS)
		w.add_portion(1, H.STEAM, 2 * ONE, GAS)
		for k in range(SLOTS - 1):
			w.add_portion(2, H.IRON, ONE / 100, BODY + k)
	else:
		w = CellWorld.new(2, 2)
		for cell in range(2):
			w.mask[cell] = CellWorld.MASK_SKY
			w.add_portion(cell, H.AIR, ONE, GAS)
		w.add_portion(2, H.AIR, 3 * ONE, GAS)
		w.add_portion(3, H.AIR, ONE, GAS)
	w.reset_energy_ambient(p)
	return w


static func _whole(case: String, p: CellProps) -> Dictionary:
	## One whole run laid by hand: GasPooling.run on one copy of the case's
	## world and ReferenceGasPooling.run on another, each with a field
	## refreshed whole, every chunk awake, and a ledger of its own. Returns
	## {what (the first difference: _hand_differ, then the two ledgers,
	## then the reference's fast_deliveries against 0), world, field,
	## ledger (the reference's), before (its world before the run)}.
	var worlds: Array[CellWorld] = [_whole_world(case, p), _whole_world(case, p)]
	var before := _whole_world(case, p)
	var gs: Array[GasPooling] = []
	var fs: Array[GasField] = []
	var ss: Array[ChunkSleep] = []
	var ls: Array[GasLedger] = []
	for k in range(2):
		var w := worlds[k]
		var g: GasPooling = ReferenceGasPooling.new() if k == 1 else GasPooling.new()
		var f := GasField.new(w)
		f.refresh_all(w, p)
		var s: ChunkSleep = H.awake(w)
		var ledger := GasLedger.new()
		g.run(w, p, f, s, ledger)
		gs.append(g)
		fs.append(f)
		ss.append(s)
		ls.append(ledger)
	var what := _hand_differ(gs[0], gs[1], worlds[0], worlds[1], ss[0], ss[1], fs[0], fs[1])
	if what == "" and (ls[0].entered != ls[1].entered or ls[0].energy_entered != ls[1].energy_entered
			or ls[0].left != ls[1].left or ls[0].energy_left != ls[1].energy_left):
		what = "ledger %s %d %s %d against %s %d %s %d" % [str(ls[0].entered), ls[0].energy_entered, str(ls[0].left),
			ls[0].energy_left, str(ls[1].entered), ls[1].energy_entered, str(ls[1].left), ls[1].energy_left]
	if what == "" and gs[1].fast_deliveries != 0:
		what = "the reference's fast_deliveries %d" % gs[1].fast_deliveries
	return {"what": what, "world": worlds[1], "field": fs[1], "ledger": ls[1], "before": before}


static func _hand(rec: Dictionary, case: String, r: Dictionary, reached: bool) -> void:
	## Books one case laid by hand: its witness when the reference's side
	## shows the branch reached, and the pair's first difference.
	var seen: Dictionary = rec["seen"]
	if reached:
		seen[case] = 1
	if str(r["what"]) != "" and str(rec["first"]) == "":
		rec["first"] = "%s: %s" % [case, r["what"]]


static func direct() -> Dictionary:
	## The states laid by hand and the three small worlds run whole (the
	## test's comment derives each figure).
	## Returns {seen (one flag a name of X_NAMES, 1 when the reference's
	## side shows the case's branch reached), first (the first difference
	## of a pair, "" when none)}.
	var p := H.make_props()
	var seen: Dictionary[String, int] = {}
	for witness in X_NAMES:
		seen[witness] = 0
	var rec := {"seen": seen, "first": ""}
	var air_steam := PackedInt32Array([H.AIR, H.STEAM])
	var none := PackedInt32Array()
	var r := _classification(p, 0, true)
	var g: GasPooling = r["pooling"]
	var segment: bool = int(r["start"]) == 2 and int(r["stop"]) == 7
	_hand(rec, "c_all_surplus", r, segment and bool(r["ret"]) and _sides(g) == [PackedInt32Array([3, 4, 5, 6, 7]), none]
		and g._delta == PackedInt64Array([77, 77, 77, 300_000, 1, ONE, 2 * ONE, 500_000, 77, 77, 77]))
	r = _classification(p, 3 * ONE, true)
	g = r["pooling"]
	_hand(rec, "c_all_deficit", r, bool(r["ret"]) and _sides(g) == [none, PackedInt32Array([3, 4, 5, 6, 7])]
		and g._delta == PackedInt64Array([77, 77, 77, 300_000 - 3 * ONE, 1 - 3 * ONE, -2 * ONE, -ONE, 500_000 - 3 * ONE,
			77, 77, 77]))
	r = _classification(p, ONE, false)
	g = r["pooling"]
	_hand(rec, "c_sides", r, bool(r["ret"]) and _sides(g) == [PackedInt32Array([6]), PackedInt32Array([3, 4, 7])]
		and g._delta == PackedInt64Array([77, 77, 77, 300_000 - ONE, 1 - ONE, 0, ONE, 500_000 - ONE, 77, 77, 77]))
	r = _removal("x_missing_index", p, 500_000, PackedInt32Array([H.STEAM, H.SAND]))
	g = r["pooling"]
	var w: CellWorld = r["world"]
	var f: GasField = r["field"]
	var s: ChunkSleep = r["sleep"]
	_hand(rec, "x_missing_index", r, g._pool_amount == PackedInt64Array([200_000, 0, 7, 300_007])
		and g._pool_energy != 99 and int(r["moved"]) == 500_000 and f.touched == PackedInt32Array([0])
		and s.changed[0] == 1 and w.wall_substance[0] == H.IRON and w.mask[0] != CellWorld.MASK_WALL)
	var laid: CellWorld = r["before"]
	_hand(rec, "x_stale_surplus_entry", r, _slot(w, 2, 0) == [H.AIR, ONE, GAS, -1] and laid.thermal_mass(2, p) == 301
		and laid.e_ambient(301) == 1378 and laid.energy[2] == 1378 and w.energy[2] == 1378)
	r = _removal("x_wall_cell", p, ONE, air_steam)
	w = r["world"]
	var was: CellWorld = r["before"]
	var s_air := was.thermal_mass_fine_of(ONE / 2, H.AIR, p)
	var c_open := was.thermal_mass_fine_of(ONE, H.AIR, p) + was.thermal_mass_fine_of(ONE, H.STEAM, p)
	var c_wall := c_open + was.thermal_mass_fine_of(ONE, H.IRON, p)
	var e_air := FixedMath.mul_div_wide(1 << 50, s_air, c_wall)
	var s_steam := was.thermal_mass_fine_of(ONE / 2, H.STEAM, p)
	var c_then := c_wall - was.thermal_mass_fine_of(ONE, H.AIR, p) + s_air
	var e_steam := FixedMath.mul_div_wide((1 << 50) - e_air, s_steam, c_then)
	g = r["pooling"]
	_hand(rec, "x_wall_cell", r, was.thermal_mass_fine(0, p) == c_wall and c_wall == 930_166_595
		and c_open == 631_213 and e_air == 187_110_416_924 and e_steam == 194_907_995_803
		and w.energy[0] == (1 << 50) - e_air - e_steam and g._pool_energy == e_air + e_steam)
	r = _removal("x_gives_nothing", p, 1, air_steam)
	w = r["world"]
	f = r["field"]
	s = r["sleep"]
	was = r["before"]
	_hand(rec, "x_gives_nothing", r, int(r["moved"]) == 0 and f.touched.is_empty() and s.changed[0] == 0
		and w.state_hash() == was.state_hash())
	r = _removal("x_junk_kept", p, ONE / 2, air_steam)
	w = r["world"]
	_hand(rec, "x_junk_kept", r, int(r["moved"]) == ONE / 2 and w.count[0] == 2 and w.solvent[SLOTS - 1] == 3)
	r = _removal("x_junk_cleared", p, 1000, air_steam)
	w = r["world"]
	_hand(rec, "x_junk_cleared", r, int(r["moved"]) == 1000 and w.count[0] == 1 and w.solvent[SLOTS - 1] == -1
		and _slot(w, 0, 0) == [H.SAND, 100_000, POWDER, -1] and _slot(w, 0, 1) == [0, 0, CellWorld.OWNER_NONE, -1])
	r = _removal("x_junk_substance", p, ONE / 2, air_steam)
	w = r["world"]
	_hand(rec, "x_junk_substance", r, int(r["moved"]) == ONE / 2 and w.count[0] == 2
		and _slot(w, 0, SLOTS - 2) == [H.STEAM, 0, CellWorld.OWNER_NONE, -1])
	r = _removal("x_no_mass", p, 3, air_steam)
	w = r["world"]
	g = r["pooling"]
	was = r["before"]
	_hand(rec, "x_no_mass", r, int(r["moved"]) == 3 and w.count[0] == 0 and w.energy[0] == 5 and g._pool_energy == 0
		and was.thermal_mass_fine(0, p) == 0)
	r = _removal("x_whole_mass", p, 2 * ONE, air_steam)
	w = r["world"]
	g = r["pooling"]
	was = r["before"]
	_hand(rec, "x_whole_mass", r, int(r["moved"]) == 2 * ONE and w.count[0] == 0 and w.energy[0] == 0
		and was.energy[0] > 0 and g._pool_energy == was.energy[0])
	r = _removal("x_small_mass", p, 10, air_steam)
	w = r["world"]
	g = r["pooling"]
	_hand(rec, "x_small_mass", r, int(r["moved"]) == 9 and _slot(w, 0, 0) == [H.AIR, 5, GAS, -1]
		and _slot(w, 0, 1) == [H.STEAM, 3, GAS, -1] and w.energy[0] == 500 and g._pool_energy == 500
		and g._pool_amount == PackedInt64Array([5, 4, 7, 7]))
	r = _removal("x_all_dissolved", p, 1000, air_steam)
	w = r["world"]
	was = r["before"]
	_hand(rec, "x_all_dissolved", r, was.solvent[0] == 1 and was.solvent[1] == 0 and int(r["moved"]) == 1000
		and w.count[0] == 0 and _slot(w, 0, 0) == [0, 0, CellWorld.OWNER_NONE, -1]
		and _slot(w, 0, 1) == [0, 0, CellWorld.OWNER_NONE, -1])
	r = _removal("x_solute_first", p, 1000, air_steam)
	w = r["world"]
	_hand(rec, "x_solute_first", r, w.count[0] == 2 and _slot(w, 0, 0) == [H.ASH, 500, LIQUID, 1]
		and _slot(w, 0, 1) == [H.WATER, 1000, LIQUID, -1])
	r = _removal("x_solute_last", p, 1000, air_steam)
	w = r["world"]
	_hand(rec, "x_solute_last", r, w.count[0] == 2 and _slot(w, 0, 0) == [H.WATER, 1000, LIQUID, -1]
		and _slot(w, 0, 1) == [H.ASH, 500, LIQUID, 0])
	r = _removal("x_heavy_gas", p, 400_000, PackedInt32Array([H.IRON, H.AIR]))
	w = r["world"]
	g = r["pooling"]
	was = r["before"]
	var iron_high := (p.density_q[H.IRON] * p.heat_capacity_q[H.IRON]) >> CellWorld.FINE_SHIFT
	var s_iron := was.thermal_mass_fine_of(150_000, H.IRON, p)
	var c_first := was.thermal_mass_fine(0, p)
	var e_iron := FixedMath.mul_div_wide(was.energy[0], s_iron, c_first)
	var c_second := c_first - was.thermal_mass_fine_of(300_000, H.IRON, p) + s_iron
	var e_light := FixedMath.mul_div_wide(was.energy[0] - e_iron, was.thermal_mass_fine_of(250_000, H.AIR, p), c_second)
	_hand(rec, "x_heavy_gas", r, iron_high == 886 and int(r["moved"]) == 400_000
		and was.thermal_mass_of(300_000, H.IRON, p) == 259_709 and was.thermal_mass_of(500_000, H.AIR, p) == 143
		and was.thermal_mass_of(100_000, H.WATER, p) == 100_000 and was.thermal_mass(0, p) == 359_852
		and was.e_ambient(359_852) == 1_647_447 and was.energy[0] == 1_647_447
		and c_first == 368_489_627 and e_iron == 594_488 and e_light == 329
		and g._pool_amount == PackedInt64Array([150_000, 250_000, 7, 7]) and g._pool_energy == e_iron + e_light
		and w.energy[0] == was.energy[0] - e_iron - e_light and _slot(w, 0, 0) == [H.IRON, 150_000, GAS, -1]
		and _slot(w, 0, 1) == [H.AIR, 250_000, GAS, -1])
	r = _removal("x_one_quantum", p, 1, air_steam)
	w = r["world"]
	f = r["field"]
	s = r["sleep"]
	_hand(rec, "x_one_quantum", r, int(r["moved"]) == 1 and _slot(w, 0, 0) == [H.AIR, 2, GAS, -1]
		and f.touched == PackedInt32Array([0]) and s.changed[0] == 1)
	r = _removal("x_second_cell", p, 1000, air_steam)
	w = r["world"]
	was = r["before"]
	f = r["field"]
	s = r["sleep"]
	g = r["pooling"]
	_hand(rec, "x_second_cell", r, was.solvent[2 * SLOTS - 1] == 3 and _slot(was, 0, 1) == [H.ASH, 500, LIQUID, 0]
		and int(r["moved"]) == 1000 and w.count[1] == 1 and _slot(w, 1, 0) == [H.SAND, 100_000, POWDER, -1]
		and _slot(w, 1, 1) == [0, 0, CellWorld.OWNER_NONE, -1] and w.solvent[2 * SLOTS - 1] == -1
		and w.count[0] == 2 and _slot(w, 0, 0) == [H.WATER, 1000, LIQUID, -1]
		and _slot(w, 0, 1) == [H.ASH, 500, LIQUID, 0] and f.touched == PackedInt32Array([1]) and s.changed[0] == 1
		and g._pool_amount == PackedInt64Array([1000, 0, 7, 7]))
	var one_cell := PackedInt32Array([0])
	r = _distribution(p, one_cell, PackedInt64Array([-1000]), air_steam, PackedInt64Array([600, 300]), 50, false, 900,
		1000)
	w = r["world"]
	g = r["pooling"]
	f = r["field"]
	s = r["sleep"]
	_hand(rec, "y_take_and_note", r, _slot(w, 0, 0) == [H.AIR, 600, GAS, -1] and _slot(w, 0, 1) == [H.STEAM, 300, GAS, -1]
		and w.energy[0] == 50 and w.count[2] == 0 and g._pool_amount == PackedInt64Array([0, 0, 7])
		and g._pool_energy == 0 and f.touched == one_cell and s.changed[0] == 1 and int(r["fast"]) == 1)
	r = _distribution(p, PackedInt32Array([0, 1]), PackedInt64Array([-400, -400]), air_steam,
		PackedInt64Array([600, 300]), 50, false, 900, 800)
	w = r["world"]
	_hand(rec, "y_two_cells_total", r, _slot(w, 0, 0) == [H.AIR, 300, GAS, -1] and _slot(w, 0, 1) == [H.STEAM, 150, GAS, -1]
		and _slot(w, 1, 0) == [H.AIR, 300, GAS, -1] and _slot(w, 1, 1) == [H.STEAM, 150, GAS, -1]
		and int(r["fast"]) == 2)
	r = _distribution(p, one_cell, PackedInt64Array([-1]), air_steam, PackedInt64Array([3, 2]), 50, false, 5, 10)
	w = r["world"]
	f = r["field"]
	s = r["sleep"]
	g = r["pooling"]
	_hand(rec, "y_nothing_received", r, w.count[0] == 0 and f.touched.is_empty() and s.changed[0] == 0
		and g._pool_energy == 50 and int(r["fast"]) == 1)
	r = _distribution(p, one_cell, PackedInt64Array([-450]), air_steam, PackedInt64Array([600, 200]), 0, false, 900,
		900)
	w = r["world"]
	g = r["pooling"]
	_hand(rec, "y_moved_not_total", r, _slot(w, 0, 0) == [H.AIR, 300, GAS, -1]
		and _slot(w, 0, 1) == [H.STEAM, 100, GAS, -1] and g._pool_amount == PackedInt64Array([300, 100, 7]))
	r = _distribution(p, one_cell, PackedInt64Array([-1000]), PackedInt32Array([H.AIR]), PackedInt64Array([300]), 0,
		true, 300, 1000)
	w = r["world"]
	var ledger: GasLedger = r["ledger"]
	_hand(rec, "y_sky_rest", r, _slot(w, 0, 0) == [H.AIR, 1000, GAS, -1] and int(ledger.entered.get(H.AIR, 0)) == 700
		and w.count[0] == 1)
	r = _distribution(p, one_cell, PackedInt64Array([-300]), PackedInt32Array([H.AIR]), PackedInt64Array([300]), 0,
		true, 300, 300)
	w = r["world"]
	ledger = r["ledger"]
	_hand(rec, "y_sky_covered", r, _slot(w, 0, 0) == [H.AIR, 300, GAS, -1] and w.count[0] == 1
		and ledger.entered.is_empty())
	var fume := CellProps.new()
	var fume_id := fume.add_ppm("Fume", SubstanceDef.Phase.GAS, 1200, 240_000, 20_000, 0, Color(0.8, 0.8, 0.9), 1_000_000)
	r = _distribution(fume, one_cell, PackedInt64Array([-1000]), PackedInt32Array([fume_id]), PackedInt64Array([300]),
		0, true, 300, 1000)
	w = r["world"]
	ledger = r["ledger"]
	_hand(rec, "y_no_air", r, fume.air_id == 0 and _slot(w, 0, 0) == [fume_id, 300, GAS, -1] and w.count[0] == 1
		and ledger.entered.is_empty())
	r = _distribution(p, one_cell, PackedInt64Array([-1]), PackedInt32Array([H.AIR]), PackedInt64Array([1]), 0, false,
		1, 1)
	w = r["world"]
	f = r["field"]
	s = r["sleep"]
	_hand(rec, "y_one_quantum", r, _slot(w, 0, 0) == [H.AIR, 1, GAS, -1] and w.count[0] == 1 and f.touched == one_cell
		and s.changed[0] == 1 and int(r["fast"]) == 1)
	r = _delivery("v_guard", p, 5, 0, PackedInt32Array([H.AIR]), PackedInt64Array([5]), 1, 9)
	w = r["world"]
	g = r["pooling"]
	_hand(rec, "v_guard", r, int(r["received"]) == 0 and w.count[0] == 0 and g._pool_amount == PackedInt64Array([5])
		and g._pool_energy == 9)
	r = _delivery("v_clamp", p, 12, 6, air_steam, PackedInt64Array([4, 2]), 2, 9)
	w = r["world"]
	g = r["pooling"]
	_hand(rec, "v_clamp", r, int(r["received"]) == 6 and _slot(w, 0, 0) == [H.AIR, 4, GAS, -1]
		and _slot(w, 0, 1) == [H.STEAM, 2, GAS, -1] and g._pool_amount == PackedInt64Array([0, 0]))
	r = _delivery("v_refused", p, 900, 900, PackedInt32Array([H.STEAM, H.AIR]), PackedInt64Array([300, 600]), 2, 268)
	w = r["world"]
	g = r["pooling"]
	_hand(rec, "v_refused", r, int(r["received"]) == 600 and w.overflow_count == 1 and w.count[0] == SLOTS
		and _slot(w, 0, 0) == [H.AIR, 700, GAS, -1] and g._pool_amount == PackedInt64Array([300, 0])
		and w.count[1] == 0 and w.energy[0] == 176 and g._pool_energy == 92)
	r = _delivery("v_new_slot_junk", p, 300, 300, PackedInt32Array([H.AIR]), PackedInt64Array([300]), 1, 0)
	w = r["world"]
	was = r["before"]
	_hand(rec, "v_new_slot_junk", r, was.solvent[1] == 0 and w.count[0] == 2 and _slot(w, 0, 1) == [H.AIR, 300, GAS, -1])
	r = _delivery("v_other_owner_and_dissolved", p, 330, 330, air_steam, PackedInt64Array([300, 30]), 2, 0)
	w = r["world"]
	_hand(rec, "v_other_owner_and_dissolved", r, w.count[0] == 5 and _slot(w, 0, 0) == [H.AIR, 500, LIQUID, -1]
		and _slot(w, 0, 2) == [H.AIR, 200, GAS, 1] and _slot(w, 0, 3) == [H.STEAM, 80, GAS, -1]
		and _slot(w, 0, 4) == [H.AIR, 300, GAS, -1])
	r = _delivery("v_entry_beyond_count", p, 300, 300, air_steam, PackedInt64Array([300, 40]), 1, 1000)
	w = r["world"]
	g = r["pooling"]
	_hand(rec, "v_entry_beyond_count", r, int(r["received"]) == 300 and w.count[0] == 1 and w.energy[0] == 1000
		and g._pool_amount == PackedInt64Array([0, 40]) and g._pool_energy == 0)
	r = _delivery("v_zero_q_absent", p, 300, 1002, air_steam, PackedInt64Array([1000, 2]), 2, 0)
	w = r["world"]
	g = r["pooling"]
	_hand(rec, "v_zero_q_absent", r, int(r["received"]) == 299 and w.count[0] == 1
		and g._pool_amount == PackedInt64Array([701, 2]))
	r = _delivery("v_no_mass", p, 3, 3, PackedInt32Array([H.AIR]), PackedInt64Array([3]), 1, 9)
	w = r["world"]
	g = r["pooling"]
	_hand(rec, "v_no_mass", r, int(r["received"]) == 3 and w.energy[0] == 0 and g._pool_energy == 9
		and w.thermal_mass_fine(0, p) == 0)
	r = _delivery("v_heavy_gas", p, 450, 900, PackedInt32Array([H.IRON, H.AIR]), PackedInt64Array([300, 600]), 2, 1000)
	w = r["world"]
	g = r["pooling"]
	var s_heavy := w.thermal_mass_fine_of(150, H.IRON, p) + w.thermal_mass_fine_of(300, H.AIR, p)
	var c_heavy := w.thermal_mass_fine_of(300, H.IRON, p) + w.thermal_mass_fine_of(600, H.AIR, p)
	var e_heavy := FixedMath.mul_div(1000, s_heavy, c_heavy)
	_hand(rec, "v_heavy_gas", r, s_heavy == 133_059 and c_heavy == 266_118 and int(r["received"]) == 450
		and e_heavy == 500
		and w.energy[0] == e_heavy and g._pool_energy == 1000 - e_heavy and _slot(w, 0, 0) == [H.IRON, 150, GAS, -1]
		and _slot(w, 0, 1) == [H.AIR, 300, GAS, -1] and g._pool_amount == PackedInt64Array([150, 300]))
	r = _delivery("v_last_slot", p, 300, 300, PackedInt32Array([H.AIR]), PackedInt64Array([300]), 1, 0)
	w = r["world"]
	was = r["before"]
	_hand(rec, "v_last_slot", r, was.count[0] == SLOTS - 1 and int(r["received"]) == 300 and w.count[0] == SLOTS
		and _slot(w, 0, SLOTS - 1) == [H.AIR, 300, GAS, -1] and w.overflow_count == 0)
	r = _delivery("v_guard_below", p, 5, -1, PackedInt32Array([H.AIR]), PackedInt64Array([5]), 1, 9)
	w = r["world"]
	g = r["pooling"]
	_hand(rec, "v_guard_below", r, int(r["received"]) == 0 and w.count[0] == 0
		and g._pool_amount == PackedInt64Array([5]) and g._pool_energy == 9)
	r = _delivery("v_second_cell", p, 330, 330, air_steam, PackedInt64Array([300, 30]), 2, 0)
	w = r["world"]
	was = r["before"]
	_hand(rec, "v_second_cell", r, was.solvent[SLOTS + 1] == 0 and _slot(was, 1, 0) == [H.AIR, 100, GAS, -1]
		and int(r["received"]) == 330 and w.count[1] == 2 and _slot(w, 1, 0) == [H.AIR, 400, GAS, -1]
		and _slot(w, 1, 1) == [H.STEAM, 30, GAS, -1] and w.count[0] == 2 and _slot(w, 0, 0) == [H.ASH, 500, LIQUID, 1]
		and _slot(w, 0, 1) == [H.WATER, 1000, LIQUID, -1])
	r = _whole("b_sealed_no_air", p)
	w = r["world"]
	was = r["before"]
	_hand(rec, "b_sealed_no_air", r, was.count[1] == SLOTS - 1 and w.overflow_count == 0
		and _slot(w, 0, 0) == [H.STEAM, 1_075_460, GAS, -1] and w.count[1] == SLOTS
		and _slot(w, 1, SLOTS - 1) == [H.STEAM, 1_021_692, GAS, -1])
	r = _whole("b_sky_lists_air", p)
	w = r["world"]
	ledger = r["ledger"]
	_hand(rec, "b_sky_lists_air", r, w.overflow_count == 1 and w.count[2] == SLOTS - 1 and w.gas_quantity(2) == 0
		and w.count[1] == 1 and _slot(w, 1, 0) == [H.STEAM, ONE, GAS, -1] and int(ledger.left.get(H.STEAM, 0)) == ONE
		and ledger.entered.is_empty())
	r = _whole("b_last_cell_exits", p)
	w = r["world"]
	f = r["field"]
	ledger = r["ledger"]
	_hand(rec, "b_last_cell_exits", r, f.body_cells == PackedInt32Array([2, 3]) and f.sky_adjacent[3] == 1
		and _slot(w, 2, 0) == [H.AIR, ONE, GAS, -1] and _slot(w, 3, 0) == [H.AIR, ONE, GAS, -1]
		and int(ledger.left.get(H.AIR, 0)) == 2 * ONE and f.touched.has(3))
	return rec
