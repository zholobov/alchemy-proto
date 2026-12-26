extends SceneTree
## Spike 8, S33 through the boundary (the brief's Step 7: the apply's parity of
## the settling plan's Task 17 in the spike's form). The size rule's walk on the
## device (liq_merge_split, compiled with MS_LONE when the arm in force at the
## solver's setup holds `lone`) against the twin's LiqMergeSplit.run, and the
## boundary's apply whole (LiquidGpuSolver.apply against the twin solver's), word
## for word, under the arm given. Windowed (needs a device). Run from the
## worktree through tests/godot_safe.sh:
##   -- [arm=lz|tree] [hand] [cases]
## hand: the hand-built states below, one or more for each clause of S33 (a
##   state that takes it by each path of the flight test, and a state refused by
##   each of its five conditions, the cap of three and the free-slot rule); each
##   is run as the walk alone and as the apply whole.
## cases: every case of test_liquid_parity_apply's preparation
##   (LiquidApplyStates.cases, sized_cases, the 400 drawn sized states and the
##   width box's boundaries), each at its own stage.
## Prints a line a case with the differing words (0 is equal), the twin's S33
## divisions and flight refusals in it (LiqSpike.lone_splits, lone_flight) and,
## for a hand state, what each live liquid particle meets of the five conditions.

const L := preload("res://tests/unit/liquid_test_helpers.gd")
const H := preload("res://tests/unit/cell_test_helpers.gd")
const ARMS := {"lz": "flat,change,both,paceup,paydue,loudx,liqfall,lone,loudway,rounds4,seatshare", "tree": ""}
const ONE := FixedMath.FRAC_ONE
const WORDS := LiquidConstants.PARTICLE_WORDS
const LIQUID := LiquidConstants.KIND_LIQUID
const GAS := LiquidConstants.KIND_GAS
const SEDIMENT := LiquidConstants.KIND_SEDIMENT
const FLUID := LiquidConstants.TYPE_FLUID
const AIR := LiquidConstants.TYPE_AIR
const SEED := 2111
const TICK := 5
var _started := false
var _cases := 0
var _diff := 0
var _splits := 0
var _flight := 0


func _process(_delta: float) -> bool:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return true
	if _started:
		return false
	_started = true
	var args := OS.get_cmdline_user_args()
	var arm: String = ARMS["lz"]
	for a: String in args:
		if a.begins_with("arm="):
			arm = ARMS[a.substr(4)]
	LiqSpike.set_arm(arm)
	print("LONE arm '%s'" % arm)
	var began := Time.get_ticks_msec()
	if args.has("hand"):
		for row: Array in _hand():
			_run(row[0], LiquidDispatchPlan.MERGE_SPLIT, row[1], L.props(), LiquidEdits.new(), [], TICK, SEED, true)
			_run(row[0], LiquidApplyStates.WHOLE, row[1], L.props(), LiquidEdits.new(), [], TICK, SEED, false)
	if args.has("cases"):
		var cases := LiquidApplyStates.cases()
		cases.append_array(LiquidApplyStates.sized_cases())
		for n in range(LiquidApplyStates.SIZED_DRAWN):
			cases.append(LiquidApplyStates.drawn_sized(n))
		cases.append_array(LiquidApplyStates.box_cases())
		for row: Dictionary in cases:
			var spawns: Array[Dictionary] = row["spawns"]
			_run(row["name"], row["stage"], row["state"], row["props"], row["edits"], spawns, row["tick"], row["seed"], false, row)
	print("LONE TOTAL cases %d, differing words %d, S33 divisions in the twin %d, refused by the flight test alone %d, %d ms (load %s)" % [
		_cases, _diff, _splits, _flight, Time.get_ticks_msec() - began, TestLiquidParityTick.load_average()])
	quit(0)
	return false


func _run(case_name: String, stage: String, s: LiquidState, props: CellProps, edits: LiquidEdits, spawns: Array[Dictionary], tick: int,
		run_seed: int, tell: bool, row: Dictionary = {}) -> void:
	## One case: the twin's stage on a copy (LiquidApplyStates.run_twin's
	## form), the device's from the same state (compare_cases' form), the
	## words that differ counted.
	var twin_row := row if not row.is_empty() else {"name": case_name, "stage": stage, "edits": edits, "spawns": spawns, "tick": tick,
		"seed": run_seed, "props": props}
	var split_was := LiqSpike.lone_splits
	var flight_was := LiqSpike.lone_flight
	var expected := LiquidParity.copy_of(s)
	var conditions := _conditions(expected) if tell else ""
	var result := LiquidApplyStates.run_twin(twin_row, expected)
	var took := LiqSpike.lone_splits - split_was
	var refused := LiqSpike.lone_flight - flight_was
	_splits += took
	_flight += refused
	var gpu := LiquidGpuSolver.new()
	gpu.setup(s.width, s.height, props, run_seed)
	if not gpu.available():
		print("LONE %s: no device" % case_name)
		return
	gpu.upload_state(LiquidParity.stale_fill(s, 7))
	LiquidParity.stand_at(gpu, LiquidParity.twin_over(LiquidParity.copy_of(s), props, run_seed, tick))
	if stage == LiquidApplyStates.WHOLE:
		gpu.apply(edits, spawns, LiquidApplyStates.event_of(twin_row), tick)
	else:
		gpu.run_boundary_stage(stage, edits, spawns)
	var back := gpu.download_state()
	var d := _diff_count(expected, back)
	var first := LiquidParity.compare(expected, back)
	_cases += 1
	_diff += maxi(0, int(d))
	print("LONE %s, %s: differing words %d%s | twin: S33 divisions %d, flight refusals %d, woken %s | live %d -> %d%s" % [case_name, stage, d,
		"" if first == "equal" else " (first: %s)" % first, took, refused, str(result["woken"]), s.live, expected.live,
		"" if conditions == "" else " | " + conditions])
	gpu.cleanup()


static func _diff_count(a: LiquidState, b: LiquidState) -> int:
	## The words that differ over every array of the state's list and the
	## scalars (flat_parity's count; the particles to the twin's live count).
	if a == null or b == null:
		return -1
	var n := 0
	for key in LiquidGpuFrame.SCALARS:
		if a.get(key) != b.get(key):
			n += 1
	for row: Array in LiquidGpuFrame.buffer_rows(a.width, a.height, a.sub_cap, LiquidGpuFrame.capacity_of(a.width, a.height)):
		var name: String = row[0]
		var x: Variant = a.get(name)
		var y: Variant = b.get(name)
		if x == null or y == null or x == y:
			continue
		var size := mini(x.size(), y.size())
		if name == LiquidGpuFrame.PARTICLES:
			size = mini(size, maxi(a.live, b.live) * WORDS)
		elif name == LiquidGpuFrame.CELL_PARTICLES:
			size = mini(size, a.cell_start[a.cell_count])
		for w in range(size):
			if x[w] != y[w]:
				n += 1
		n += absi(x.size() - y.size())
	return n


static func _conditions(s: LiquidState) -> String:
	## For each live liquid particle of the state (the lists current), the
	## five conditions of S33 as the walk would read them first (before any
	## division of the walk): K kind liquid, A alone of its key, M two
	## slivers or more, C the cell under MERGE_ABOVE, F not in flight; a
	## letter in lower case is a condition refused. Particles of another
	## kind are shown by k alone.
	var parts := PackedStringArray()
	for cell in range(s.cell_count):
		var first := s.cell_start[cell]
		var last := s.cell_start[cell + 1]
		var count := 0
		for at in range(first, last):
			if s.particle(s.cell_particles[at], LiquidConstants.W_AMOUNT) > 0:
				count += 1
		for at in range(first, last):
			var i := s.cell_particles[at]
			var amount := s.particle(i, LiquidConstants.W_AMOUNT)
			if amount <= 0:
				continue
			if s.particle(i, LiquidConstants.W_KIND) != LIQUID:
				parts.append("%d:k" % i)
				continue
			var alone := true
			for at2 in range(first, last):
				var j := s.cell_particles[at2]
				if j != i and s.particle(j, LiquidConstants.W_AMOUNT) > 0 and _same_key(s, i, j):
					alone = false
			var flies := LiqSettlePair.in_flight(s, i)
			parts.append("%d:K%s%s%s%s" % [i, "A" if alone else "a", "M" if amount >= 2 * LiquidConstants.SIZE_MIN_Q else "m",
				"C" if count < LiquidConstants.MERGE_ABOVE else "c", "f" if flies else "F"])
	return "conditions " + " ".join(parts)


static func _same_key(s: LiquidState, i: int, j: int) -> bool:
	for word: int in [LiquidConstants.W_SUBSTANCE, LiquidConstants.W_KIND, LiquidConstants.W_SOLUTE_A, LiquidConstants.W_SOLUTE_B]:
		if s.particle(i, word) != s.particle(j, word):
			return false
	return true


static func _blank() -> LiquidState:
	## A 6x6 state of the fixture's table, no obstacle, every cell typed AIR
	## with no fill (so a particle above the floor row is in flight unless
	## its cell is typed otherwise).
	return LiquidApplyStates.blank(6, 6)


static func _keyed(n: int) -> Array[int]:
	## The n-th distinct solute pair: [id a, amount a, id b, amount b].
	return [1 + n % 8, 10, n / 8, 10 if n >= 8 else 0]


static func _listed(s: LiquidState) -> LiquidState:
	LiqCellLists.run(s)
	return s


static func _hand() -> Array[Array]:
	## [name, state] of each hand-built state; cell 14 is (2, 2), cell 20 the
	## one below it, cell 32 (2, 5) is on the floor row.
	var rows: Array[Array] = []
	var w := LiquidConstants.SIZE_MIN_Q * 2
	# Takes S33, the cell typed FLUID: one water of 65 536 q alone in cell 14,
	# and one of exactly two slivers (32 768 q) alone in cell 15 (the least that
	# is divided).
	var s := _blank()
	s.type[14] = FLUID
	s.type[15] = FLUID
	LiquidApplyStates.put(s, 14, H.WATER, LIQUID, 65_536, 3)
	LiquidApplyStates.put(s, 15, H.WATER, LIQUID, w, 3)
	rows.append(["takes: FLUID cell; at two slivers", _listed(s)])
	# Takes S33 by each other path of the flight test: on the floor row (the
	# cell below is off the grid, which carries it), over a FLUID-typed cell,
	# and over a full cell whose majority is denser (carried by the fit test).
	s = _blank()
	LiquidApplyStates.put(s, 32, H.WATER, LIQUID, 65_536, 3)
	s.type[20] = FLUID
	LiquidApplyStates.put(s, 14, H.WATER, LIQUID, 65_536, 3)
	s.fill_all[22] = ONE
	s.dominant[22] = H.MERCURY
	LiquidApplyStates.put(s, 16, H.WATER, LIQUID, 65_536, 3)
	rows.append(["takes: floor row; over FLUID; carried by the fit test", _listed(s)])
	# Refused by the kind: a sand grain (sediment) and a steam bubble (gas),
	# each alone in a FLUID cell.
	s = _blank()
	s.type[14] = FLUID
	s.type[15] = FLUID
	LiquidApplyStates.put(s, 14, H.SAND, SEDIMENT, 65_536, 3)
	LiquidApplyStates.put(s, 15, H.STEAM, GAS, 65_536, 3)
	rows.append(["refused: kind (sediment, gas)", _listed(s)])
	# Refused as not alone of its key: two waters of 65 536 q in a FLUID cell;
	# beside it a water and a water with a solute (two keys) in another, each
	# then alone of its key and divided.
	s = _blank()
	s.type[14] = FLUID
	s.type[15] = FLUID
	LiquidApplyStates.put(s, 14, H.WATER, LIQUID, 65_536, 3)
	LiquidApplyStates.put(s, 14, H.WATER, LIQUID, 65_536, 3)
	LiquidApplyStates.put(s, 15, H.WATER, LIQUID, 65_536, 3)
	LiquidApplyStates.put(s, 15, H.WATER, LIQUID, 65_536, 3, _keyed(0))
	rows.append(["refused: not alone (cell 14); two keys alone (cell 15)", _listed(s)])
	# Refused by the amount: 32 767 q, one under two slivers.
	s = _blank()
	s.type[14] = FLUID
	LiquidApplyStates.put(s, 14, H.WATER, LIQUID, w - 1, 3)
	rows.append(["refused: amount one under two slivers", _listed(s)])
	# Refused by the count: a cell of MERGE_ABOVE (16) live particles, one water
	# of 65 536 q and fifteen of other keys under two slivers; and a cell of 15,
	# two eligible waters of two keys and thirteen small: the first divided
	# (15 < 16), the second refused (15 + 1).
	s = _blank()
	s.type[14] = FLUID
	s.type[15] = FLUID
	LiquidApplyStates.put(s, 14, H.WATER, LIQUID, 65_536, 3)
	for n in range(15):
		LiquidApplyStates.put(s, 14, H.MERCURY, LIQUID, 20_000, 1, _keyed(n))
	LiquidApplyStates.put(s, 15, H.WATER, LIQUID, 65_536, 3)
	LiquidApplyStates.put(s, 15, H.WATER, LIQUID, 65_536, 3, _keyed(0))
	for n in range(13):
		LiquidApplyStates.put(s, 15, H.MERCURY, LIQUID, 20_000, 1, _keyed(n))
	rows.append(["refused: the count (16 in cell 14; the second of cell 15 at 15 + 1)", _listed(s)])
	# Refused by the flight test: a water alone in an AIR cell over an AIR cell
	# with no fill; and one over a full cell whose majority is lighter (steam):
	# not carried, the cell below not FLUID-typed.
	s = _blank()
	LiquidApplyStates.put(s, 14, H.WATER, LIQUID, 65_536, 3)
	s.fill_all[22] = ONE
	s.dominant[22] = H.STEAM
	LiquidApplyStates.put(s, 16, H.WATER, LIQUID, 65_536, 3)
	rows.append(["refused: in flight (over empty AIR; over a full lighter cell)", _listed(s)])
	# The cap of three: four eligible waters of four keys in a FLUID cell: three
	# divided, the fourth not.
	s = _blank()
	s.type[14] = FLUID
	for n in range(4):
		var solutes: Array[int] = [0, 0, 0, 0]
		if n > 0:
			solutes = _keyed(n)
		LiquidApplyStates.put(s, 14, H.WATER, LIQUID, 65_536, 3, solutes)
	rows.append(["the cap of three (four eligible)", _listed(s)])
	# The free-slot rule: a 3x3 state whose pool has one slot free (the dead
	# particles in cell 0), two eligible waters alone in FLUID cells 4 and 5:
	# the first divided, the second not.
	s = LiquidApplyStates.blank(3, 3)
	s.type[4] = FLUID
	s.type[5] = FLUID
	LiquidApplyStates.put(s, 4, H.WATER, LIQUID, 65_536, 3)
	LiquidApplyStates.put(s, 5, H.WATER, LIQUID, 65_536, 3)
	while s.live < s.capacity - 1:
		LiquidApplyStates.put(s, 0, H.WATER, LIQUID, 0, 0)
	rows.append(["the free-slot rule (one slot free, two eligible)", _listed(s)])
	return rows
