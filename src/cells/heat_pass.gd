class_name HeatPass
extends RefCounted
## Conduction between cells, the burner source and boundary relaxation over
## the integer CellWorld (core design section 7 as amended by the exact
## arithmetic design 2026-10-20: the law of 5.3 in the snapshot form of S1,
## the bounded source of 4.5, the floored rate of R4 and the exact sleeping
## of R5 and P5). Energy moves; temperature follows from energy over thermal
## mass. Every body here is integer-only: products stay in 64 bits, divisions
## have non-negative operands and floor (D1, D4), and each chain is written
## in its function's comment. Visits the chunks that are heat-active or that
## transport changed last tick, plus the pairs that cross into chunks it does
## not visit; under rule W4 (by_marks) a run of one cycle passes by a chunk
## that is active only because a neighbour was marked, and under rule W9
## (relax_by_marks) the boundary's relaxation passes by a cell whose chunk
## is neither active nor marked.

## The boundary moves one tenth of a cell's distance from ambient per tick
## (1.0 per second over TICK_HZ 10) as a floored quantum count (R4).
const BOUNDARY_DIVISOR := 10

## Conduction cycles per tick (core design 7.2). Each is a snapshot-apply
## cycle over a 1 / substeps fraction of the tick: the rate divides by
## TICK_HZ * substeps and the quarter clamp applies per cycle, so a
## rate-limited pair conducts about the same per tick whatever the count and
## the dial changes only how far the clamp lets fast materials spread. A
## dial of the tick's scalar state: a save carries it with the burner's
## (exact design P6).
var substeps := 1
## TEMP scale: the absolute temperature a burner cell is held at while the
## burner is on, 800 degrees (527 Celsius) by default. The development dial.
## A temperature source, not a power: design 4.5 bounds every source and a
## fixed power is unbounded.
var burner_temperature_q := 800 * FixedMath.TEMP_ONE
var burner_on := false
## Rule W4 (pass-speed design 2026-12-28, 5.4): a run of one cycle passes
## by a chunk that is not heat-active and is active only because a
## neighbour was marked (_visits), where the sleeper's record says every
## chunk was last visited at one cycle and the run begins with no chunk
## marked since begin_tick (_enter). Off, the pass visits every chunk that
## is heat-active or active. Every result is the same either way, in the
## tick's flow and outside it; _visits says what the rule leans on (the
## writers' marks and the props columns the pass reads) and the remedy for
## code that breaks either lean, ChunkSleep.mark_all().
var by_marks := true
## Rule W9 (pass-speed design 2026-12-28, 16.5): the boundary's relaxation
## passes by a boundary cell whose chunk is neither active nor marked, in a
## call of _relax whose guard holds (_relax says what the guard is and what
## the rule leans on). Off, every listed cell is weighed. Every result is
## the same either way. Not state: nothing hashes or saves it.
var relax_by_marks := true
## Rule W9's count: the boundary cells the last relaxation did not pass by,
## counted before the test of a cell's thermal mass; written once by every
## _relax. Not state: nothing hashes or saves it.
var relaxed_cells := 0
## The chunks the last run's conduction visited, summed over its cycles
## (design E3).
var visited_chunks := 0

## ENERGY scale ledgers (T2), reset at the start of every run: what the burner
## added and removed and what the boundary added and removed this tick, so
## that total energy after == before + burner_energy_in - burner_energy_out
## + boundary_energy_in - boundary_energy_out, to the quantum.
var burner_energy_in := 0
var burner_energy_out := 0
var boundary_energy_in := 0
var boundary_energy_out := 0

## The conductivities the last run's walk formed (_conduct_chunk), summed
## over its cycles: a cell's at most once a cycle, and only for a pair of
## two thermal masses above 0 and two temperatures that the clamp's test
## let through (form F10). Reset in _enter. Not state: nothing hashes or
## saves it.
var conductivities_formed := 0
## Form F10's count: the pairs the last run's walk put out by the clamp's
## test (_conduct_chunk), summed over its cycles: a pair of two thermal
## masses above 0 and two temperatures whose clamp times its temperature
## difference floors to no quantum, passed by before either conductivity
## is formed. Reset in _enter. Not state: nothing hashes or saves it.
var clamped_pairs := 0

## Per-cell scratch sized once (S5), filled by the walk (_conduct_chunk) for
## the cells a substep touches: thermal mass (FRAC), the energy snapshot
## (ENERGY), the temperature derived from the two (TEMP; a pure function of
## the snapshot, 4.1), the summed flux to apply (ENERGY) and, for a cell of a
## pair that needs it, conductivity (FRAC). _stamp holds the id of the
## substep that filled a cell's snapshot, _cond_stamp that of the substep
## that formed its conductivity.
var _cap := PackedInt64Array()
var _energy := PackedInt64Array()
var _temp := PackedInt64Array()
var _cond := PackedInt64Array()
var _delta := PackedInt64Array()
var _stamp := PackedInt64Array()
var _cond_stamp := PackedInt64Array()
## A cell's pairs as the walk lists them, at most four: _pa[i] and _pb[i].
var _pa := PackedInt32Array([0, 0, 0, 0])
var _pb := PackedInt32Array([0, 0, 0, 0])
## The first _touched_n entries are the cells prepped this substep.
var _touched := PackedInt32Array()
var _touched_n := 0
var _substep_id := 0
## heat_active for the next tick, assembled during the run and copied out at
## the end so _visits keeps reading this tick's flags.
var _next_active := PackedInt32Array()
## Whether rule W4 holds for the run under way; _enter sets it once, at the
## run's head, and _visits reads it.
var _rule_on := false
## Rule W9's guard's record, written by every call of _relax: the world,
## the sleeper and the sleeper's ticks it was handed, and a copy of its
## list of boundary cells.
var _relax_world: CellWorld = null
var _relax_sleep: ChunkSleep = null
var _relax_ticks := -1
var _relax_list := PackedInt32Array()


func run(world: CellWorld, props: CellProps, burner_cells: PackedInt32Array,
		boundary_cells: PackedInt32Array, sleep: ChunkSleep) -> void:
	## One heat tick: substeps cycles of conduction over the visited chunks,
	## each a snapshot, the fluxes of every pair over its fraction of the
	## tick, one apply (S1); then the burner, then the boundary. Marks every cell whose energy changed and
	## replaces sleep.heat_active with the chunks where a pair moved at least
	## one quantum or a burner cell changed (R5, P5).
	burner_energy_in = 0
	burner_energy_out = 0
	boundary_energy_in = 0
	boundary_energy_out = 0
	_size_scratch(world.cell_count, sleep.chunk_count)
	_enter(sleep)
	_next_active.fill(0)
	for _step in range(substeps):
		_substep_id += 1
		_touched_n = 0
		for c in range(sleep.chunk_count):
			if _visits(sleep, c):
				visited_chunks += 1
				_conduct_chunk(world, props, sleep, c)
		_apply(world, sleep)
	if burner_on:
		_burn(world, props, burner_cells, sleep)
	_relax(world, props, boundary_cells, sleep)
	_leave(sleep)


func _size_scratch(cell_count: int, chunk_count: int) -> void:
	## Sizes the scratch for the world and tracker once; a resize clears the
	## stamps, so no cell is taken for prepped or for holding its
	## conductivity.
	if _cap.size() != cell_count:
		_cap.resize(cell_count)
		_energy.resize(cell_count)
		_temp.resize(cell_count)
		_cond.resize(cell_count)
		_delta.resize(cell_count)
		_stamp.resize(cell_count)
		_stamp.fill(0)
		_cond_stamp.resize(cell_count)
		_cond_stamp.fill(0)
		_touched.resize(cell_count)
		_substep_id = 0
	if _next_active.size() != chunk_count:
		_next_active.resize(chunk_count)


func _enter(sleep: ChunkSleep) -> void:
	## The head of a run, behind the scratch's sizing. First the sleeper's
	## record of heat's cycles is cleared when more than one begin_tick went
	## by since the last heat run (the sleeper's ticks above heat_ticks + 1):
	## the flags hold one tick's marks, so a begin_tick with no heat run
	## behind it may have spent a mark this pass never saw, and the rule
	## stays off until a run of one cycle has again visited every chunk;
	## the same with by_marks on and off. Then rule W4 is on for the run
	## when the switch is on, the run makes one cycle, the record says every
	## chunk was last visited at one cycle (a pair's flux divides by the
	## cycles, so what a visit at another count found says nothing of this
	## run), and no chunk has been marked since begin_tick: a cell written
	## since then may lie in a chunk the run does not visit, beside a chunk
	## the rule would pass by, and its pair across that border is weighed
	## today by the visit the rule drops. Last, the counts start at 0. The
	## timed double's run calls this where run does.
	if sleep.ticks > sleep.heat_ticks + 1:
		sleep.heat_cycles = 0
	_rule_on = by_marks and substeps == 1 and sleep.heat_cycles == 1 and not sleep.changed.has(1)
	visited_chunks = 0
	conductivities_formed = 0
	clamped_pairs = 0


func _leave(sleep: ChunkSleep) -> void:
	## The end of a run: heat_active becomes the flags the run assembled, the
	## sleeper's record of heat's cycles is kept and the sleeper's count of
	## ticks is left in heat_ticks, all of it the same with by_marks on and
	## off. A run of another count than one cycle writes its count, whatever
	## it visited. A run of one cycle writes 1 only when it visited every
	## chunk; otherwise the record stays as it was, since a chunk the run did
	## not visit was last visited at whatever the record says (a run of two
	## cycles, then a run of one that visits nothing, leaves 2; a record
	## _enter cleared stays 0). The timed double's run calls this where run
	## does.
	for c in range(sleep.chunk_count):
		sleep.heat_active[c] = _next_active[c]
	if substeps != 1:
		sleep.heat_cycles = substeps
	elif visited_chunks == sleep.chunk_count:
		sleep.heat_cycles = 1
	sleep.heat_ticks = sleep.ticks


func _visits(sleep: ChunkSleep, chunk: int) -> bool:
	## Whether the pass visits chunk. A heat-active chunk is visited; a chunk
	## that is not active is not. An active chunk that is not heat-active is
	## visited as well, except under rule W4 (_rule_on) one that begin_tick
	## woke by a neighbour's mark alone (neighbour_woken). Under the rule
	## every pair is at rest (its flux at one cycle is 0 as its cells stand)
	## or has a chunk the run visits: a pair that moved when it was last
	## weighed keeps both its chunks heat-active; a cell written since has
	## its own chunk marked, and that mark either still stands, and then
	## _enter left the rule off, or was spent by the last begin_tick, which
	## made that chunk active by its own mark, not a neighbour's; and a
	## begin_tick that spent a mark with no heat run behind it had _enter
	## clear the record. So no pair of a chunk passed by moves, and a pair
	## it shares with a visited chunk is listed from that side
	## (_conduct_chunk). The rule leans on every writer marking the chunk of
	## each cell it writes, as exact sleeping does, and reads it more
	## strictly: today a cell marked in the neighbouring chunk alone would
	## still be visited. It leans as well on the props columns the pass
	## reads (conductivity_q, heat_capacity_q, density_q) not being written
	## under a live sleeper, which the static guard
	## guard_props_columns_written_by_cell_props_alone
	## (tests/unit/test_static_guards.gd) holds. Code that breaks either lean
	## calls ChunkSleep.mark_all() after its writes: it clears the record of
	## heat's cycles (so the next run has the rule off), makes every chunk
	## heat-active (so that run visits every chunk) and makes the next gas
	## snapshot refresh every cell. The answer for a chunk is one from the
	## first call of a run to the last: the flags read here are written by
	## begin_tick, mark_all and _leave alone, and _rule_on by _enter.
	if sleep.heat_active[chunk] == 1:
		return true
	if sleep.active[chunk] != 1:
		return false
	return not (_rule_on and sleep.neighbour_woken[chunk] == 1)


func _conduct_chunk(world: CellWorld, props: CellProps, sleep: ChunkSleep, chunk: int) -> void:
	## Lists the flux of the right and down pair of every cell in chunk
	## (including the pairs that cross into the chunks to the right and
	## below), plus the left and up pairs that cross in from chunks the pass
	## does not visit, so every cross pair is exchanged exactly once. The
	## arrays are taken into locals once a call, after run has sized the
	## scratch for the world. For each pair, in the order a, b:
	## the snapshot of a cell the substep has not yet touched, from the
	## state at the substep's start: cap = thermal_mass (FRAC; the world's
	## statements written in place), energy (ENERGY), temp = (energy << 22)
	## / cap (TEMP: 2^14 energy over 2^20 capacity to 2^16 temperature,
	## floor; 0 when cap is 0, the cell has no temperature, 4.3), delta 0,
	## and the cell listed as touched. A thermal mass of 0 on either side
	## (the cell holds no energy, 4.3) or a tie moves nothing, and the pair
	## is out before a conductivity is read. Otherwise, with h the cell of
	## higher temperature and c the other so every operand is non-negative
	## (D1), the pair's clamp is formed, once. Form F10 (pass-speed design
	## 2026-12-28, 16.6): a pair whose clamp times diff, shifted right by
	## 22, is 0 is counted in clamped_pairs and passed by before either
	## conductivity is formed. Its flux is (min(k, clamp) * diff) >> 22 with
	## 0 <= min(k, clamp) <= clamp, so it is 0 wherever (clamp * diff) >> 22
	## is; the bound leans on a rate that is not negative, as the law's own
	## chain asks (every conductivity_q at 0 or above, which the test
	## substance_data_conductivities_not_negative holds for the data). The
	## test's product stays in 64 bits, by the walk's own statements:
	## clamp = cap[h] * cap[c] / (4 * (cap[h] + cap[c])) <= cap[h] / 4,
	## and diff <= temp[h] = (energy[h] << 22) / cap[h] (temp[c] is not
	## negative), so clamp * diff <= (energy[h] << 22) / 4, below the
	## energy[h] << 22 the walk already forms for temp[h]. For a pair let
	## through, the conductivity of each of the two that has none this
	## substep is formed (conductivity_of's statements in place; the walk
	## writes nothing a conductivity reads, so formed late it is the
	## snapshot's), counted in conductivities_formed, and the flux (5.3)
	## reads the clamp already formed:
	##   diff  = temp[h] - temp[c]                                 TEMP, > 0
	##   k     = min(cond[h], cond[c]) / (TICK_HZ * substeps)      FRAC per substep, floor
	##   clamp = mul_div(cap[h], cap[c], 4 * (cap[h] + cap[c]))    FRAC, floor: a quarter of
	##                                                             the equalising rate, per substep
	##   rate  = min(k, clamp)                                     FRAC
	##   q     = (rate * diff) >> 22                               2^20 * 2^16 -> 2^14 ENERGY, floor
	##   delta[h] -= q;  delta[c] += q
	## A rate of 0 moves nothing. A pair that moves a quantum keeps both its
	## chunks heat-active for the next tick (R5), each chunk's index (y /
	## CHUNK) * chunks_x + x / CHUNK as ChunkSleep.chunk_of forms it. The
	## pairs put out are counted in a local and added to clamped_pairs once
	## a call.
	var cx0 := (chunk % sleep.chunks_x) * CellWorld.CHUNK
	var cy0 := (chunk / sleep.chunks_x) * CellWorld.CHUNK
	var width := world.width
	var height := world.height
	var x1 := mini(cx0 + CellWorld.CHUNK, width)
	var y1 := mini(cy0 + CellWorld.CHUNK, height)
	var left_sleeps := cx0 > 0 and not _visits(sleep, chunk - 1)
	var up_sleeps := cy0 > 0 and not _visits(sleep, chunk - sleep.chunks_x)
	var sid := _substep_id
	var stamp := _stamp
	var cstamp := _cond_stamp
	var cap_a := _cap
	var en_a := _energy
	var temp_a := _temp
	var cond_a := _cond
	var delta_a := _delta
	var touched := _touched
	var next_active := _next_active
	var w_count := world.count
	var w_sub := world.substance
	var w_amt := world.amount
	var w_mask := world.mask
	var w_wall := world.wall_substance
	var w_energy := world.energy
	var dq := props.density_q
	var hc := props.heat_capacity_q
	var kq := props.conductivity_q
	var div := FixedMath.TICK_HZ * substeps
	var chunks_x := sleep.chunks_x
	var pa := _pa
	var pb := _pb
	var clamped := 0
	for y in range(cy0, y1):
		for x in range(cx0, x1):
			var cell := y * width + x
			var np := 0
			if x + 1 < width:
				pa[np] = cell
				pb[np] = cell + 1
				np += 1
			if y + 1 < height:
				pa[np] = cell
				pb[np] = cell + width
				np += 1
			if x == cx0 and left_sleeps:
				pa[np] = cell - 1
				pb[np] = cell
				np += 1
			if y == cy0 and up_sleeps:
				pa[np] = cell - width
				pb[np] = cell
				np += 1
			for p in range(np):
				var a := pa[p]
				var b := pb[p]
				if stamp[a] != sid:
					stamp[a] = sid
					# In place: CellWorld.thermal_mass
					# In place: CellWorld.thermal_mass_of
					# In place: CellWorld.mass_of
					var m := 0
					var base := a * CellWorld.SLOTS
					for s in range(w_count[a]):
						var i := base + s
						var sub := w_sub[i]
						m += (((w_amt[i] * dq[sub]) >> FixedMath.FRAC_SHIFT) * hc[sub]) >> FixedMath.FRAC_SHIFT
					if w_mask[a] == CellWorld.MASK_WALL:
						var ws := w_wall[a]
						m += (dq[ws] * hc[ws]) >> FixedMath.FRAC_SHIFT
					var e := w_energy[a]
					cap_a[a] = m
					en_a[a] = e
					temp_a[a] = 0 if m == 0 else (e << 22) / m
					delta_a[a] = 0
					touched[_touched_n] = a
					_touched_n += 1
				if stamp[b] != sid:
					stamp[b] = sid
					# In place: CellWorld.thermal_mass
					# In place: CellWorld.thermal_mass_of
					# In place: CellWorld.mass_of
					var m := 0
					var base := b * CellWorld.SLOTS
					for s in range(w_count[b]):
						var i := base + s
						var sub := w_sub[i]
						m += (((w_amt[i] * dq[sub]) >> FixedMath.FRAC_SHIFT) * hc[sub]) >> FixedMath.FRAC_SHIFT
					if w_mask[b] == CellWorld.MASK_WALL:
						var ws := w_wall[b]
						m += (dq[ws] * hc[ws]) >> FixedMath.FRAC_SHIFT
					var e := w_energy[b]
					cap_a[b] = m
					en_a[b] = e
					temp_a[b] = 0 if m == 0 else (e << 22) / m
					delta_a[b] = 0
					touched[_touched_n] = b
					_touched_n += 1
				var cap_h := cap_a[a]
				var cap_c := cap_a[b]
				if cap_h == 0 or cap_c == 0:
					continue
				var t_h := temp_a[a]
				var t_c := temp_a[b]
				if t_h == t_c:
					continue
				var h := a
				var c := b
				if t_h < t_c:
					h = b
					c = a
					var swap := t_h
					t_h = t_c
					t_c = swap
					swap = cap_h
					cap_h = cap_c
					cap_c = swap
				var clamp_q := cap_h * cap_c / (4 * (cap_h + cap_c))
				# In place: the pair's flux (the clamp in the rate's place)
				if (clamp_q * (t_h - t_c)) >> 22 == 0:
					clamped += 1
					continue
				for side in range(2):
					var at := h if side == 0 else c
					if cstamp[at] == sid:
						continue
					cstamp[at] = sid
					conductivities_formed += 1
					# In place: CellWorld.conductivity_of
					var k := 0
					if w_mask[at] == CellWorld.MASK_WALL:
						k = kq[w_wall[at]]
					else:
						var total := 0
						var base := at * CellWorld.SLOTS
						for s in range(w_count[at]):
							var i := base + s
							k += (w_amt[i] * kq[w_sub[i]]) >> FixedMath.FRAC_SHIFT
							total += w_amt[i]
						k = 0 if total == 0 else k * FixedMath.FRAC_ONE / total
					cond_a[at] = k
				var rate := mini(cond_a[h], cond_a[c]) / div
				var q := (mini(rate, clamp_q) * (t_h - t_c)) >> 22
				if q == 0:
					continue
				delta_a[h] -= q
				delta_a[c] += q
				next_active[((h / width) / CellWorld.CHUNK) * chunks_x + (h % width) / CellWorld.CHUNK] = 1
				next_active[((c / width) / CellWorld.CHUNK) * chunks_x + (c % width) / CellWorld.CHUNK] = 1
	clamped_pairs += clamped


func _apply(world: CellWorld, sleep: ChunkSleep) -> void:
	## energy = snapshot + delta for every cell the substep touched (the apply
	## of S1); a cell whose energy changed is marked for chunk sleeping.
	for i in range(_touched_n):
		var cell := _touched[i]
		var d := _delta[cell]
		if d != 0:
			world.energy[cell] = _energy[cell] + d
			sleep.mark_cell(cell)


func _burn(world: CellWorld, props: CellProps, burner_cells: PackedInt32Array, sleep: ChunkSleep) -> void:
	## While the burner is on, each burner cell with a thermal mass is set to
	## energy_at(cap, burner_temperature_q) = (cap * burner_temperature_q) >> 22
	## (ENERGY, floor); a rise is booked as burner_energy_in, a fall as
	## burner_energy_out, and a changed cell is marked and keeps its chunk
	## heat-active. A cell with no thermal mass holds no energy (4.3) and is
	## left alone. Heat reaches the vessel from here by conduction at the
	## law's rate, so no cell can pass the burner's temperature (4.5).
	for cell in burner_cells:
		var cap := world.thermal_mass(cell, props)
		if cap == 0:
			continue
		var target := world.energy_at(cap, burner_temperature_q)
		var e := world.energy[cell]
		if target == e:
			continue
		if target > e:
			burner_energy_in += target - e
		else:
			burner_energy_out += e - target
		world.energy[cell] = target
		sleep.mark_cell(cell)
		_next_active[sleep.chunk_of(cell)] = 1


func _relax(world: CellWorld, props: CellProps, boundary_cells: PackedInt32Array, sleep: ChunkSleep) -> void:
	## Each boundary cell with a thermal mass moves a floored tenth of its
	## distance from target = e_ambient(cap) toward it, the difference formed
	## from the larger side so the division sees a non-negative operand (D1):
	## above the target d = (energy - target) / BOUNDARY_DIVISOR leaves as
	## boundary_energy_out; otherwise d = (target - energy) / BOUNDARY_DIVISOR
	## arrives as boundary_energy_in; a changed cell is marked. Under rule
	## W9 (relax_by_marks; pass-speed design 2026-12-28, 16.5) a cell whose
	## chunk is neither active nor marked is passed by when the guard holds;
	## otherwise every listed cell is weighed, whatever the chunk flags.
	## relaxed_cells counts the cells not passed by.
	# Rule W9's guard: the switch is on and the last call of this pass's
	# _relax was handed the same world object, the same sleeper object and
	# a list equal to this one cell for cell, at the sleeper's ticks one
	# less than now: that relaxation ran exactly one begin_tick ago on the
	# very cells now listed. Another world or sleeper says nothing of this
	# one; a begin_tick with no relaxation behind it may have spent a mark
	# the relaxation never saw; a second call within one tick finds the
	# ticks equal and the rule off. The record is written by every call, the
	# rule on or off, and holds a copy of the list, since a caller may grow
	# its own array in place.
	var by_marks_now := (relax_by_marks and _relax_world == world and _relax_sleep == sleep
		and _relax_ticks == sleep.ticks - 1 and _relax_list == boundary_cells)
	_relax_world = world
	_relax_sleep = sleep
	_relax_ticks = sleep.ticks
	if _relax_list != boundary_cells:
		_relax_list = boundary_cells.duplicate()
	var active := sleep.active
	var changed := sleep.changed
	var weighed := 0
	for cell in boundary_cells:
		# Rule W9, why nothing moves: the cell's chunk is not active, so no
		# cell of it or of a neighbouring chunk was marked between the
		# begin_tick before the last and the last; it is not marked, so none
		# of it has been marked since. Every write marks its chunk, so the
		# cell's slots, energy and mask stand as the relaxation of one tick
		# ago left them, and that relaxation wrote nothing to it (a write of
		# its own would have marked the chunk and made it active now): it
		# found a step of 0 on this very state, and so would this one, its
		# target being the cell's thermal mass at ambient and the props
		# columns it reads not changing under a live sleeper. A cell marked
		# since begin_tick, as this run's conduction and burner mark the
		# cells they change, is weighed. The rule leans on every writer
		# marking the chunk of each cell it writes, as exact sleeping does,
		# and reads it more strictly: a write without its mark is not relaxed
		# toward ambient while its chunk stays neither active nor marked. It
		# leans as well on the props columns the pass reads not being written
		# under a live sleeper, which the static guard
		# guard_props_columns_written_by_cell_props_alone
		# (tests/unit/test_static_guards.gd) holds. Code that breaks either
		# lean calls ChunkSleep.mark_all() after its writes: every chunk is
		# then marked, and the next relaxation passes nothing by.
		if by_marks_now:
			var ch := sleep.chunk_of(cell)
			if active[ch] == 0 and changed[ch] == 0:
				continue
		weighed += 1
		var cap := world.thermal_mass(cell, props)
		if cap == 0:
			continue
		var target := world.e_ambient(cap)
		var e := world.energy[cell]
		var d := 0
		if e > target:
			d = (e - target) / BOUNDARY_DIVISOR
			world.energy[cell] = e - d
			boundary_energy_out += d
		else:
			d = (target - e) / BOUNDARY_DIVISOR
			world.energy[cell] = e + d
			boundary_energy_in += d
		if d != 0:
			sleep.mark_cell(cell)
	relaxed_cells = weighed
