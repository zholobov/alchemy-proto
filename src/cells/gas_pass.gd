class_name GasPass
extends RefCounted
## One gas tick over the integer cell world (gas design 4.5 as amended by the
## exact arithmetic design 2026-10-20): the field snapshot, pile links,
## buoyant advection, diffusion, trapping, pooling and the sky reset, in that
## order, each step reading one consistent state. GasField holds the per-cell
## caches, the bodies and the definitions of tau, capacity, pressure and the
## density index, GasPooling levels the bodies and GasAdvection walks the
## parcels; this class keeps the constants of its own two transports, the
## run order, the two flux-list transports (links and diffusion), the trap
## and the sky reset with its GasLedger entries. Every quantity is an integer
## at its design scale and every body here is integer-only: products stay in
## 64 bits, divisions have non-negative operands and floor (D1, D4), each
## chain is written in its function's comment, energy follows matter by the
## fine thermal-mass chain (R2) and there is no dust threshold (R3). Every
## cell a step changes is marked for chunk sleeping and touched for the
## field, and each tick ends with the touched cells refreshed, so no stale
## cache survives into the next tick, and with the spawn requests in their
## canonical order. The scratch lists are members with fill counts, grown
## only upward (ruling R28). Under rule W10 (snap_by_marks) the snapshot
## does not refresh a chunk that only a neighbour's mark woke, while the
## pass's chain of looks stands (_look).

## Diffusion moves a fiftieth of the smaller quantity of a pair per unit of
## mole fraction difference each tick: 0.2 per second over TICK_HZ (design
## 4.4's DIFF_RATE), applied as a division (R4).
const DIFF_DIVISOR := 50
## A pile link moves (perm_pair >> PORE_SHIFT) of the equalising transfer: a
## quarter at full permeability, 2.5 per second over TICK_HZ (design 4.3's
## PORE_RATE) as a shift (R4); a lower permeability throttles the link and 0
## seals it.
const PORE_SHIFT := 2
## A link moves at most a quarter of the equalising transfer (design 4.3's
## EQUALISE_FRACTION), so four neighbours cannot push a cell past any of
## them; the clamp is implied by PORE_SHIFT because the pair permeability is
## at most FRAC_ONE, so no link exceeds q_eq >> EQUALISE_SHIFT.
const EQUALISE_SHIFT := 2

## Per-cell caches and bodies of the world the pass last ran on: null until
## the first run, built afresh with the two steps below when another world
## arrives.
var field: GasField = null
## The buoyant advection step; null until the first run (its carries live in
## the world, P6).
var advection: GasAdvection = null
## The body levelling step; null until the first run.
var pooling: GasPooling = null
## What left and entered through the sky this tick; cleared by every run.
var ledger := GasLedger.new()
## Rule W3: diffusion reads the field's cached sole gas of a pair's two cells
## before it hands the pair to _list_diffusion, and passes the pair by when
## both hold the same one gas (such a pair can exchange nothing). false hands
## every pair to the listing, as before the rule.
var sole_first := true
## The pairs the last run's diffusion did not hand to the listing (0 with
## sole_first false); set to 0 at the head of every run.
var same_sole_pairs := 0
## The calls of _list_link the last run's links made: a free cell's toward
## each in-bounds pile neighbour, a pile's toward each in-bounds
## neighbour; set to 0 at the head of every run.
var link_calls := 0
## The calls of _list_diffusion the last run's diffusion made: the pairs
## formed, not passed by under rule W3, whose two cells diffuse; set to 0
## at the head of every run.
var diffusion_calls := 0
## Rule W2, handed to the advection before every run
## (GasAdvection.pass_by_dead): a substep passes by a column segment with no
## live cell. false walks every segment, as before the rule.
var pass_by_dead := true
## Rule W10 (pass-speed design 2026-12-28, 16.5): the snapshot does not
## refresh the cells of a chunk that only a neighbour's mark woke
## (ChunkSleep.neighbour_woken 1 and changed 0) while the pass's chain of
## looks stands (_look says what the chain is, _snapshot what the rule
## leans on); it still lists them for the tick's sweeps. false refreshes
## every active or changed chunk, as before the rule. Every result is the
## same either way. Not state: nothing hashes or saves it.
var snap_by_marks := true
## Rule W10's count: the cells of the chunks the last snapshot passed by;
## set to 0 at the head of every _snapshot, so a run that returns before
## its snapshot (no chunk active) leaves the last snapshot's figure. Not
## state: nothing hashes or saves it.
var snap_passed := 0
## The world the field, advection and pooling were built for, told apart by
## identity, not size: a run on another world builds all three again.
var _world: CellWorld = null
## Rule W10's chain of looks (_look): whether no begin_tick has gone by
## unseen since run last refreshed the field whole, and the record of the
## last look, the world, the sleeper and the sleeper's ticks it was handed.
## false when the pass is made; _start_chain alone sets it true, a look out
## of sequence sets it false, and it then stays false until run next
## refreshes a field whole. Kept with snap_by_marks on and off.
var _chain_stands := false
var _look_world: CellWorld = null
var _look_sleep: ChunkSleep = null
var _look_ticks := -1

## Cells of the active chunks, rows top-down and x ascending, listed by the
## snapshot for the tick's sweeps; _active_n filled.
var _active_cells := PackedInt32Array()
var _active_n := 0
## Cells of the active and changed chunks, in the snapshot's order, listed
## for its one GasField.refresh_list; _refresh_n filled. Sized in _snapshot,
## grown only upward.
var _refresh_cells := PackedInt32Array()
var _refresh_n := 0
## The flux list of the step being applied, one entry per move: source cell,
## destination cell, substance (-1 for the source's whole mix) and quantity
## (FRAC); _flux_n filled.
var _src := PackedInt32Array()
var _dst := PackedInt32Array()
var _sub := PackedInt32Array()
var _qty := PackedInt64Array()
var _flux_n := 0
## The gas slots of the pair being diffused, one scan per cell: substance,
## amount and solvent of each gas-owned slot in slot order, side 0 (cell a)
## at offset 0 and side 1 (cell b) at offset SLOTS; _tab_n per side.
var _tab_sub := PackedInt32Array()
var _tab_amt := PackedInt64Array()
var _tab_solv := PackedInt32Array()
var _tab_n := PackedInt32Array([0, 0])
## Substance ids of the pair being diffused, each once; _union_n filled.
var _union := PackedInt32Array()
var _union_n := 0


func run(world: CellWorld, props: CellProps, sky_cells: PackedInt32Array, sleep: ChunkSleep) -> void:
	## One gas tick (design 4.5): the ledger, same_sole_pairs, link_calls
	## and diffusion_calls are cleared; a new world (another object than
	## the last run's, whatever its size) gets a field refreshed whole, with
	## a fresh advection and pooling, and rule W10's chain of looks starts
	## there (_start_chain); nothing happens while no chunk is active, but
	## the chain's look (_look). Then the snapshot of the
	## active and changed chunks, the pile links, advection, diffusion,
	## trapping, a refresh of the touched cells, pooling, the sky reset, a
	## last refresh and the canonical sort of the spawn requests (the trap
	## appends gas requests for closed cells).
	ledger.clear()
	same_sole_pairs = 0
	link_calls = 0
	diffusion_calls = 0
	if world != _world:
		field = GasField.new(world)
		advection = GasAdvection.new()
		pooling = GasPooling.new()
		field.refresh_all(world, props)
		_world = world
		_start_chain(world, sleep)
	if _active_cells.size() < world.cell_count:
		_active_cells.resize(world.cell_count)
	if _tab_sub.size() < 2 * CellWorld.SLOTS:
		_tab_sub.resize(2 * CellWorld.SLOTS)
		_tab_amt.resize(2 * CellWorld.SLOTS)
		_tab_solv.resize(2 * CellWorld.SLOTS)
		_union.resize(2 * CellWorld.SLOTS)
	if sleep.active_count() == 0:
		_look(world, sleep)
		return
	_snapshot(world, props, sleep)
	_links(world, props, sleep)
	advection.pass_by_dead = pass_by_dead
	advection.run(world, props, field, sleep)
	_diffusion(world, props, sleep)
	_trap_closed(world, props, sleep)
	field.refresh_touched(world, props)
	pooling.run(world, props, field, sleep, ledger)
	_reset_sky(world, props, sky_cells, sleep)
	field.refresh_touched(world, props)
	world.sort_spawn_requests()


func _start_chain(world: CellWorld, sleep: ChunkSleep) -> void:
	## Rule W10's chain of looks starts: run has just refreshed the field
	## whole for a new world, so every cell's seven words are current. Sets
	## the flag and writes the record as a look would (this world, this
	## run's sleeper, its ticks), before the run's own look. Nothing else
	## sets the flag. The timed double's run calls this where run does.
	_chain_stands = true
	_look_world = world
	_look_sleep = sleep
	_look_ticks = sleep.ticks


func _look(world: CellWorld, sleep: ChunkSleep) -> void:
	## A look of rule W10's chain: the head of every _snapshot, and run's
	## return with no chunk active (the timed double's run calls this where
	## run does); made with snap_by_marks on and off. A look that is not on
	## the recorded world and the recorded sleeper, at the sleeper's ticks
	## equal to the record's (a second look within one tick, or the first
	## behind _start_chain) or one more, sets the flag false; then the
	## record is written. Nothing here sets the flag true: a chain once
	## broken stays broken until run next refreshes a field whole.
	# What the chain keeps: while the flag stands, behind every look each
	# cell's seven words in the field are current unless its chunk has been
	# marked since the last begin_tick. Behind the whole refresh every word
	# is current. From one look to the next in sequence, every write marks
	# its cell's chunk: a mark the begin_tick between the two spent made
	# that chunk active by its own mark, and the later look is then a
	# snapshot, which refreshes it (a return with no chunk active says that
	# begin_tick spent no mark); a mark that still stands is the exception
	# named, and a snapshot refreshes that chunk as well. A cell of any
	# other chunk has not been written since the earlier look, where its
	# words were current, and the field's words are written by refreshes
	# alone, each from the world as it then is.
	# Why each clause: a begin_tick with no look behind it (ticks above the
	# record's by more than one) may have spent a mark no snapshot saw, and
	# the snapshot behind it refreshes the active and changed chunks alone,
	# so it does not put right a chunk that sleeps then; ticks below the
	# record's are no sequence; another sleeper's flags say nothing of the
	# writes this one's marks told of; another world's cells are not the
	# cells the words were read from.
	if (_look_world != world or _look_sleep != sleep
			or (sleep.ticks != _look_ticks and sleep.ticks != _look_ticks + 1)):
		_chain_stands = false
	_look_world = world
	_look_sleep = sleep
	_look_ticks = sleep.ticks


func _snapshot(world: CellWorld, props: CellProps, sleep: ChunkSleep) -> void:
	## Step 1 of the tick (design 4.1): refreshes every cell of every chunk
	## that is active (marked last tick, the sandbox's paint included) or
	## changed (this tick's heat and powder marks), lists the active chunks'
	## cells for the sweeps, rows top-down and x ascending, and rebuilds the
	## bodies when a refresh changed a kind. The cells to refresh are listed
	## in the same walk and refreshed by one GasField.refresh_list (rule W5:
	## a refresh reads the world alone and writes its own cell, so refreshing
	## after the walk gives what a refresh in the walk gave). The call is a
	## look of rule W10's chain (_look). Under rule W10 (snap_by_marks;
	## pass-speed design 2026-12-28, 16.5), while the chain stands behind
	## that look, the cells of a chunk that only a neighbour's mark woke are
	## listed for the sweeps and not refreshed; snap_passed counts them, from
	## 0 at every call.
	field.begin_tick()
	_active_n = 0
	_refresh_n = 0
	if _refresh_cells.size() < world.cell_count:
		_refresh_cells.resize(world.cell_count)
	_look(world, sleep)
	var by_marks_now := snap_by_marks and _chain_stands
	snap_passed = 0
	var woken := sleep.neighbour_woken
	var w := world.width
	for y in range(world.height):
		var row := y * w
		var chunk_row := (y / CellWorld.CHUNK) * sleep.chunks_x
		for cx in range(sleep.chunks_x):
			var c := chunk_row + cx
			var active := sleep.active[c] == 1
			if not active and sleep.changed[c] == 0:
				continue
			var x_end := mini((cx + 1) * CellWorld.CHUNK, w)
			# Rule W10, why the words stand current: begin_tick gave the
			# chunk neighbour_woken 1, so the chunk itself was not marked
			# between the begin_tick before the last and the last; its
			# changed is 0, so it has not been marked since. The chain stands
			# behind this call's look, so the look before it was at this tick
			# or at the one before, and by what the chain keeps (_look) every
			# cell of the chunk had its seven words current behind that look,
			# the chunk not being marked then, and has not been written
			# since: a refresh would write the words again as they stand. The
			# chunk is active (one neither active nor changed went by above),
			# so its cells are listed for the sweeps as the walk below lists
			# them. A chunk this tick's heat or powder marked is refreshed, as
			# before the rule. The rule leans on every writer marking the
			# chunk of each cell it writes, as exact sleeping does, and reads
			# it more strictly: a write without its mark keeps the cell's
			# seven words as they stood at its last refresh while its chunk is
			# woken by a neighbour alone, where until this rule a mark next
			# door had the cell refreshed. It leans as well on the props
			# columns a refresh reads (density_q, heat_capacity_q,
			# permeability_q, phase) not being written under a live sleeper,
			# which the static guard
			# guard_props_columns_written_by_cell_props_alone
			# (tests/unit/test_static_guards.gd) holds. Code that breaks either
			# lean calls ChunkSleep.mark_all() after its writes: every chunk
			# is then marked, and the next snapshot refreshes every cell.
			# Last, the rule leans on a refresh reading and writing its own
			# cell alone (GasField.refresh_cell and refresh_list read no word
			# of a neighbour), as refresh_touched has leaned since round 1;
			# gas_field_refresh_reads_its_own_cell_alone
			# (tests/unit/test_gas_field.gd) holds it.
			if by_marks_now and woken[c] == 1 and sleep.changed[c] == 0:
				for x in range(cx * CellWorld.CHUNK, x_end):
					_active_cells[_active_n] = row + x
					_active_n += 1
				snap_passed += x_end - cx * CellWorld.CHUNK
				continue
			for x in range(cx * CellWorld.CHUNK, x_end):
				var cell := row + x
				_refresh_cells[_refresh_n] = cell
				_refresh_n += 1
				if active:
					_active_cells[_active_n] = cell
					_active_n += 1
	field.refresh_list(world, props, _refresh_cells, _refresh_n)
	if field.kinds_changed:
		field.rebuild_bodies(world)


func _clear_fluxes() -> void:
	## Empties the flux list for the next step; the buffers are kept.
	_flux_n = 0


func _push(src: int, dst: int, sub: int, q: int) -> void:
	## Lists one move of q from src to dst: of substance sub, or of the whole
	## gas mix when sub is -1. The list grows by doubling and never shrinks.
	if _flux_n == _src.size():
		var n := maxi(64, 2 * _src.size())
		_src.resize(n)
		_dst.resize(n)
		_sub.resize(n)
		_qty.resize(n)
	_src[_flux_n] = src
	_dst[_flux_n] = dst
	_sub[_flux_n] = sub
	_qty[_flux_n] = q
	_flux_n += 1


func _links(world: CellWorld, props: CellProps, sleep: ChunkSleep) -> void:
	## Step 2 (design 4.3): lists every pile link once from the snapshot, then
	## applies the list and refreshes the touched cells. From each active free
	## or pile cell c and each in-bounds 4-neighbour n (right, down, left, up)
	## of kind free or pile: a pile c pairs with a free n always, and with a
	## pile n when n is right or down of c or n's chunk sleeps; a free c pairs
	## with a pile n only when n's chunk sleeps. Free-free pairs are pooling's.
	## A free cell reads its neighbours' kinds here, through a local taken
	## once, and hands _list_link a pile neighbour alone (the free side of
	## _list_link's rule asks a pile, so a call toward any other kind lists
	## nothing); a pile cell hands it each in-bounds neighbour; each call is
	## counted in link_calls. Each listed quantity is applied as a fraction
	## of the source's live gas quantity (_move_fraction), so a cell feeding
	## several links gives each its own flux; a pair is touched for the
	## refresh only when something moved.
	_clear_fluxes()
	var w := world.width
	var kind := field.kind
	var n_cells := field.cell_count
	for a in range(_active_n):
		var cell := _active_cells[a]
		var kc := kind[cell]
		if kc == GasField.KIND_FREE:
			var xf := cell % w
			# In place: GasPass._list_link
			if xf + 1 < w and kind[cell + 1] == GasField.KIND_PILE:
				link_calls += 1
				_list_link(sleep, cell, cell + 1, kc, true)
			# In place: GasPass._list_link
			if cell + w < n_cells and kind[cell + w] == GasField.KIND_PILE:
				link_calls += 1
				_list_link(sleep, cell, cell + w, kc, true)
			# In place: GasPass._list_link
			if xf > 0 and kind[cell - 1] == GasField.KIND_PILE:
				link_calls += 1
				_list_link(sleep, cell, cell - 1, kc, false)
			# In place: GasPass._list_link
			if cell >= w and kind[cell - w] == GasField.KIND_PILE:
				link_calls += 1
				_list_link(sleep, cell, cell - w, kc, false)
			continue
		if kc != GasField.KIND_PILE:
			continue
		var x := cell % w
		if x + 1 < w:
			link_calls += 1
			_list_link(sleep, cell, cell + 1, kc, true)
		if cell + w < n_cells:
			link_calls += 1
			_list_link(sleep, cell, cell + w, kc, true)
		if x > 0:
			link_calls += 1
			_list_link(sleep, cell, cell - 1, kc, false)
		if cell >= w:
			link_calls += 1
			_list_link(sleep, cell, cell - w, kc, false)
	for k in range(_flux_n):
		var src := _src[k]
		var dst := _dst[k]
		if _move_fraction(world, props, sleep, src, dst, _qty[k]):
			field.touch(src)
			field.touch(dst)
	field.refresh_touched(world, props)


func _list_link(sleep: ChunkSleep, c: int, n: int, kc: int, forward: bool) -> void:
	## Lists the link c-n when the pair rule of _links emits it from c
	## (forward: n is right or down of c) and the snapshot moves something.
	## The pair permeability is the smaller of the two, 0 sealing the link;
	## the pair is oriented from the higher cached pressure h to the lower l,
	## so the difference is formed non-negative (D1), and one under
	## PRESSURE_EPS_Q is left alone; else the quantity is
	##   dp   = pressure(h) - pressure(l)                             FRAC
	##   q_eq = mul_div(dp, mul_div(C_c, C_n, C_c + C_n), FRAC_ONE)   FRAC, floor: the transfer that equalises the pair
	##   q    = ((perm_pair >> PORE_SHIFT) * q_eq) >> FRAC_SHIFT      FRAC, floor: a quarter at full permeability
	## listed from h to l when it is at least one quantum. dp times the
	## harmonic capacity stays in 64 bits while dp is below 2^32 (a pressure
	## difference of 4096 atmospheres) against a capacity below 2^31.
	var kn := field.kind[n]
	if kn != GasField.KIND_FREE and kn != GasField.KIND_PILE:
		return
	var listed: bool
	if kc == GasField.KIND_PILE:
		listed = kn == GasField.KIND_FREE or forward or not sleep.is_active(n)
	else:
		listed = kn == GasField.KIND_PILE and not sleep.is_active(n)
	if not listed:
		return
	var perm_pair := mini(field.perm[c], field.perm[n])
	if perm_pair <= 0:
		return
	var p_c := field.pressure(c)
	var p_n := field.pressure(n)
	var h := c if p_c >= p_n else n
	var l := n if p_c >= p_n else c
	var dp := p_c - p_n if p_c >= p_n else p_n - p_c
	if dp < GasField.PRESSURE_EPS_Q:
		return
	var c_c := field.capacity[c]
	var c_n := field.capacity[n]
	var q_eq := FixedMath.mul_div(dp, FixedMath.mul_div(c_c, c_n, c_c + c_n), FixedMath.FRAC_ONE)
	var q := ((perm_pair >> PORE_SHIFT) * q_eq) >> FixedMath.FRAC_SHIFT
	if q > 0:
		_push(h, l, -1, q)


func _move_fraction(world: CellWorld, props: CellProps, sleep: ChunkSleep, src: int, dst: int, q: int) -> bool:
	## Applies a listed quantity q as a fraction of the source's live gas
	## quantity Q_src: every gas portion of src moves
	##   m_i = (amount_i * q) / Q_src   FRAC, floor (R1: the remainder stays)
	## into dst through CellWorld.move_amount, which caps m_i at the portion
	## (a source drained by an earlier flux gives what it has) and carries
	## the energy by the fine chain (R2); marks and compacts both cells when
	## something moved. Returns whether it did. amount_i * q stays in 64 bits
	## for both below 2^31 (the range table).
	var q_src := world.gas_quantity(src)
	if q_src <= 0:
		return false
	var base := src * CellWorld.SLOTS
	var moved := false
	for s in range(world.count[src]):
		var i := base + s
		if world.owner[i] != CellWorld.OWNER_GAS:
			continue
		var m := (world.amount[i] * q) / q_src
		if m <= 0:
			continue
		if world.move_amount(src, s, dst, m, props) >= 0:
			moved = true
	if not moved:
		return false
	sleep.mark_cell(src)
	sleep.mark_cell(dst)
	world.compact(src)
	world.compact(dst)
	return true


static func _diffuses(k: int) -> bool:
	## Whether a cell of kind k takes part in diffusion: free, pile or sky.
	return k == GasField.KIND_FREE or k == GasField.KIND_PILE or k == GasField.KIND_SKY


func _diffusion(world: CellWorld, props: CellProps, sleep: ChunkSleep) -> void:
	## Step 4 (design 4.4): lists the diffusion fluxes of every pair with an
	## active cell from the live world, then applies them. Pairs are generated
	## as plan 1 did: right and down from each active cell, left and up when
	## that neighbour's chunk sleeps; both cells free, pile or sky. Rule W3
	## (sole_first): a pair whose two cells' cached sole gas is the same
	## substance (0 or above) can exchange nothing and is counted in
	## same_sole_pairs instead of being listed; the field's sole is current
	## here, the links having ended with refresh_touched and every advection
	## exchange having refreshed its two cells. The field's kinds and soles
	## and the sleeper's flags are read through locals taken once, a pair is
	## handed to _list_diffusion only when its other cell diffuses too (the
	## first return of _list_diffusion lists nothing for any other pair),
	## the test after rule W3's as before, and each call is counted in
	## diffusion_calls. A flux that moved marks, compacts and touches both
	## cells.
	_clear_fluxes()
	var w := world.width
	var kind := field.kind
	var sole := field.sole
	var n_cells := field.cell_count
	var active := sleep.active
	var chunks_x := sleep.chunks_x
	for a in range(_active_n):
		var cell := _active_cells[a]
		var kc := kind[cell]
		# In place: GasPass._diffuses
		if kc != GasField.KIND_FREE and kc != GasField.KIND_PILE and kc != GasField.KIND_SKY:
			continue
		var x := cell % w
		var mine := sole[cell]
		var rule := sole_first and mine >= 0
		if x + 1 < w:
			if rule and mine == sole[cell + 1]:
				same_sole_pairs += 1
			else:
				var kn := kind[cell + 1]
				# In place: GasPass._list_diffusion
				# In place: GasPass._diffuses
				if kn == GasField.KIND_FREE or kn == GasField.KIND_PILE or kn == GasField.KIND_SKY:
					diffusion_calls += 1
					_list_diffusion(world, cell, cell + 1)
		if cell + w < n_cells:
			if rule and mine == sole[cell + w]:
				same_sole_pairs += 1
			else:
				var kn := kind[cell + w]
				# In place: GasPass._list_diffusion
				# In place: GasPass._diffuses
				if kn == GasField.KIND_FREE or kn == GasField.KIND_PILE or kn == GasField.KIND_SKY:
					diffusion_calls += 1
					_list_diffusion(world, cell, cell + w)
		# In place: ChunkSleep.is_active
		if x > 0 and active[(cell / w / CellWorld.CHUNK) * chunks_x + (x - 1) / CellWorld.CHUNK] != 1:
			if rule and mine == sole[cell - 1]:
				same_sole_pairs += 1
			else:
				var kn := kind[cell - 1]
				# In place: GasPass._list_diffusion
				# In place: GasPass._diffuses
				if kn == GasField.KIND_FREE or kn == GasField.KIND_PILE or kn == GasField.KIND_SKY:
					diffusion_calls += 1
					_list_diffusion(world, cell - 1, cell)
		# In place: ChunkSleep.is_active
		if cell >= w and active[((cell - w) / w / CellWorld.CHUNK) * chunks_x + x / CellWorld.CHUNK] != 1:
			if rule and mine == sole[cell - w]:
				same_sole_pairs += 1
			else:
				var kn := kind[cell - w]
				# In place: GasPass._list_diffusion
				# In place: GasPass._diffuses
				if kn == GasField.KIND_FREE or kn == GasField.KIND_PILE or kn == GasField.KIND_SKY:
					diffusion_calls += 1
					_list_diffusion(world, cell - w, cell)
	for k in range(_flux_n):
		var src := _src[k]
		var dst := _dst[k]
		if _move_substance(world, props, src, dst, _sub[k], _qty[k]):
			sleep.mark_cell(src)
			sleep.mark_cell(dst)
			world.compact(src)
			world.compact(dst)
			field.touch(src)
			field.touch(dst)


func _list_diffusion(world: CellWorld, a: int, b: int) -> void:
	## Lists the diffusion fluxes of the pair a-b (a the left or upper cell).
	## The pair permeability scales the flux and 0 blocks it; a pair whose two
	## cells each hold a single gas portion of the same substance has nothing
	## to mix and is skipped before any quantity is read (the common pair of
	## an atmosphere, two cheap scans); otherwise each cell's gas slots are
	## scanned once into the pair tables (ruling R28), which give the gas
	## quantities Q_a and Q_b, the substance union and each substance's
	## amount; a cell without gas takes no part. Per substance of the union,
	## from the side with the higher mole fraction to the other:
	##   scale = ((min(Q_a, Q_b) * perm_pair) >> FRAC_SHIFT) / DIFF_DIVISOR   FRAC, floor
	##   x_a   = mul_div(q_a_s, FRAC_ONE, Q_a), x_b likewise                  FRAC, floor
	##   d     = (scale * (x_hi - x_lo)) >> FRAC_SHIFT                        FRAC, floor
	## listed when d is at least one quantum (R3: no MOVE_EPS). min(Q_a, Q_b)
	## times perm_pair stays in 64 bits for a quantity below 2^43.
	if not _diffuses(field.kind[a]) or not _diffuses(field.kind[b]):
		return
	var perm_pair := mini(field.perm[a], field.perm[b])
	if perm_pair <= 0:
		return
	var sole_a := _sole_gas(world, a)
	if sole_a >= 0 and sole_a == _sole_gas(world, b):
		return
	var qa := _scan_gas(world, a, 0)
	var qb := _scan_gas(world, b, 1)
	if qa <= 0 or qb <= 0:
		return
	var scale := ((mini(qa, qb) * perm_pair) >> FixedMath.FRAC_SHIFT) / DIFF_DIVISOR
	_union_n = 0
	_collect_union(0)
	_collect_union(1)
	for u in range(_union_n):
		var sub := _union[u]
		var xa := FixedMath.mul_div(_tab_amount(0, sub), FixedMath.FRAC_ONE, qa)
		var xb := FixedMath.mul_div(_tab_amount(1, sub), FixedMath.FRAC_ONE, qb)
		if xa > xb:
			var d := (scale * (xa - xb)) >> FixedMath.FRAC_SHIFT
			if d >= 1:
				_push(a, b, sub, d)
		elif xb > xa:
			var d := (scale * (xb - xa)) >> FixedMath.FRAC_SHIFT
			if d >= 1:
				_push(b, a, sub, d)


static func _sole_gas(world: CellWorld, cell: int) -> int:
	## The substance of the cell's one gas portion, or -1 when it holds none
	## or several; reads no amount.
	var found := -1
	var base := cell * CellWorld.SLOTS
	for s in range(world.count[cell]):
		var i := base + s
		if world.owner[i] == CellWorld.OWNER_GAS:
			if found >= 0:
				return -1
			found = world.substance[i]
	return found


func _scan_gas(world: CellWorld, cell: int, side: int) -> int:
	## Fills side's pair table with the cell's gas-owned slots in slot order
	## and returns their quantity, the sum CellWorld.gas_quantity gives.
	var off := side * CellWorld.SLOTS
	var n := 0
	var q := 0
	var base := cell * CellWorld.SLOTS
	for s in range(world.count[cell]):
		var i := base + s
		if world.owner[i] != CellWorld.OWNER_GAS:
			continue
		var a := world.amount[i]
		q += a
		_tab_sub[off + n] = world.substance[i]
		_tab_amt[off + n] = a
		_tab_solv[off + n] = world.solvent[i]
		n += 1
	_tab_n[side] = n
	return q


func _collect_union(side: int) -> void:
	## Appends side's substances to the union, once each, in slot order.
	var off := side * CellWorld.SLOTS
	for k in range(_tab_n[side]):
		var sub := _tab_sub[off + k]
		var listed := false
		for u in range(_union_n):
			if _union[u] == sub:
				listed = true
				break
		if not listed:
			_union[_union_n] = sub
			_union_n += 1


func _tab_amount(side: int, sub: int) -> int:
	## Amount of sub on side: its first solvent-free gas slot, as
	## CellWorld.find_portion with the default solvent finds it; 0 when there
	## is none.
	var off := side * CellWorld.SLOTS
	for k in range(_tab_n[side]):
		if _tab_sub[off + k] == sub and _tab_solv[off + k] == -1:
			return _tab_amt[off + k]
	return 0


func _move_substance(world: CellWorld, props: CellProps, src: int, dst: int, sub: int, q: int) -> bool:
	## Moves q of one gas substance with its energy by the fine chain (R2);
	## returns whether it moved.
	var s := world.find_portion(src, sub, CellWorld.OWNER_GAS)
	if s < 0 or q <= 0:
		return false
	return world.move_amount(src, s, dst, q, props) >= 0


func _trap_closed(world: CellWorld, props: CellProps, sleep: ChunkSleep) -> void:
	## Step 5: every active cell of kind closed hands its gas to the liquid
	## solver as spawn requests; a cell that gave something is touched, so the
	## refresh reads it without its gas.
	for a in range(_active_n):
		var cell := _active_cells[a]
		if field.kind[cell] == GasField.KIND_CLOSED and _trap(world, props, sleep, cell):
			field.touch(cell)


func _trap(world: CellWorld, props: CellProps, sleep: ChunkSleep, cell: int) -> bool:
	## Gas in a closed cell becomes solver particles (spec 6.5): one request
	## per gas portion, in slot order, with that portion's quantity and
	##   e = energy_share(cell, thermal_mass_fine_of(amount, sub))   ENERGY, R2, from the cell as it then is
	## as {cell, substance, kind KIND_GAS, amount, energy}, the energy taken
	## from the cell and the amount zeroed before the next portion is read,
	## so nothing is relabelled (spec 13.3); the cell is compacted (R3: the
	## pass that empties a slot drops it) and marked when it gave something.
	## Returns whether anything was trapped.
	var trapped := false
	var base := cell * CellWorld.SLOTS
	for s in range(world.count[cell]):
		var i := base + s
		if world.owner[i] != CellWorld.OWNER_GAS or world.amount[i] <= 0:
			continue
		var sub := world.substance[i]
		var amt := world.amount[i]
		var e := world.energy_share(cell, world.thermal_mass_fine_of(amt, sub, props), props)
		world.spawn_requests.append({
			"cell": cell, "substance": sub, "kind": CellWorld.KIND_GAS, "amount": amt, "energy": e,
		})
		world.energy[cell] -= e
		world.amount[i] = 0
		trapped = true
	if trapped:
		world.compact(cell)
		sleep.mark_cell(cell)
	return trapped


func _reset_sky(world: CellWorld, props: CellProps, sky_cells: PackedInt32Array, sleep: ChunkSleep) -> void:
	## Step 7 (design 4.2): every listed cell is rewritten to exactly
	## FRAC_ONE of air at ambient (to no gas at all when props has no air),
	## and the ledger books the difference, not the content. Per gas portion
	## in slot order the net is the amount minus its target (FRAC_ONE for
	## air, 0 otherwise):
	##   net > 0: left net of sub with energy_share(cell, thermal_mass_fine_of(net, sub))   ENERGY, R2, from
	##            the cell as it then is, the share taken from the cell before the next portion is read
	##   net < 0: entered -net of air with ambient_energy_of(-net, air)                      ENERGY
	## a missing air portion counts FRAC_ONE entered with ambient_energy_of(FRAC_ONE, air). Then the
	## cell's energy becomes the ambient figure of what it holds, set_ambient's
	##   e_after  = e_ambient(thermal_mass(cell))   ENERGY: ambient_energy_of(FRAC_ONE, air) = 1378 for a cell of air alone
	##   residual = e_before - e_after - e_left + e_entered
	## booked as energy left when positive (the retained matter's cooling to
	## ambient, and the floors of the shares) or entered when negative (its
	## warming), so that energy_net() == e_before - e_after exactly. A cell is
	## marked and touched when an amount or its energy changed.
	var air := props.air_id
	for cell in sky_cells:
		var e_before := world.energy[cell]
		var e_left := 0
		var e_entered := 0
		var changed := false
		var has_air := false
		var base := cell * CellWorld.SLOTS
		for s in range(world.count[cell]):
			var i := base + s
			if world.owner[i] != CellWorld.OWNER_GAS:
				continue
			var sub := world.substance[i]
			var target := FixedMath.FRAC_ONE if sub == air else 0
			var net := world.amount[i] - target
			if sub == air:
				has_air = true
			if net > 0:
				var e_out := world.energy_share(cell, world.thermal_mass_fine_of(net, sub, props), props)
				world.energy[cell] -= e_out
				ledger.add_left(sub, net, e_out)
				e_left += e_out
				changed = true
			elif net < 0:
				var e_in := world.ambient_energy_of(-net, air, props)
				ledger.add_entered(sub, -net, e_in)
				e_entered += e_in
				changed = true
			world.amount[i] = target
		world.compact(cell)
		if not has_air and air > 0 and world.add_portion(cell, air, FixedMath.FRAC_ONE, CellWorld.OWNER_GAS) >= 0:
			var e_in := world.ambient_energy_of(FixedMath.FRAC_ONE, air, props)
			ledger.add_entered(air, FixedMath.FRAC_ONE, e_in)
			e_entered += e_in
			changed = true
		world.set_ambient(cell, props)
		var e_after := world.energy[cell]
		var residual := e_before - e_after - e_left + e_entered
		if residual > 0:
			ledger.energy_left += residual
		elif residual < 0:
			ledger.energy_entered -= residual
		if changed or e_after != e_before:
			sleep.mark_cell(cell)
			field.touch(cell)
