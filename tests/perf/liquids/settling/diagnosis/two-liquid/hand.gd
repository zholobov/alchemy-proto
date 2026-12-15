extends SceneTree
## Diagnosis seat: a hand-built interface on a bare twin (14x7, ring walled;
## mercury floor row y 5 over x 1..12, water row y 4, air above).
## godot --path . --headless --script <this> -- [--water=q] [--bead=a,b,...] [--xb=3]
##   [--pocket=a,b,...] [--xp=9] [--ticks=60] [--boundary=on|off] [--r24=on|off] [--size=on|off]
## The bead is mercury particles in (xb, 4); the pocket is water particles in (xp, 5),
## whose mercury is short by their sum. Prints the stage's own choice for the pairs of
## the bead and of the pocket before the run, then a line a tick, then the end.

const L := preload("res://tests/unit/liquid_test_helpers.gd")
const H := preload("res://tests/unit/cell_test_helpers.gd")
const ONE := FixedMath.FRAC_ONE
const POS := FixedMath.POS_ONE
const SUBSTEPS := LiquidConstants.SUBSTEPS_PER_TICK
const KIND_NAMES: PackedStringArray = ["NONE", "MOVE_AB", "MOVE_BA", "SWAP", "EXCHANGE", "SHARE", "XSHARE", "CHANGE"]
const W := 14
const HGT := 7
const YW := 4
const YM := 5


func _ints(text: String) -> Array[int]:
	var out: Array[int] = []
	for part in text.split(",", false):
		out.append(int(part))
	return out


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return
	var opts := {}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			opts[arg.substr(2, arg.find("=") - 2)] = arg.substr(arg.find("=") + 1)
	var water := int(opts.get("water", "786432"))
	var bead := _ints(str(opts.get("bead", "40000")))
	var pocket := _ints(str(opts.get("pocket", "40000")))
	var xb := int(opts.get("xb", "3"))
	var xp := int(opts.get("xp", "9"))
	var ticks := int(opts.get("ticks", "60"))
	var waters := _ints(str(opts.get("waters", "")))
	var show_p := str(opts.get("p", "off")) == "on"
	var boundary := str(opts.get("boundary", "on")) == "on"
	LiqMass.r24 = str(opts.get("r24", "on")) != "off"
	LiquidTwinSolver.size_rule = str(opts.get("size", "on")) != "off"
	print("HAND water %d bead %s at (%d,%d) pocket %s at (%d,%d) boundary %s r24 %s size %s" % [water, bead, xb, YW, pocket, xp, YM, boundary, LiqMass.r24, LiquidTwinSolver.size_rule])
	var props := SettlingScenes._registry()
	var hg := props.id_of("Mercury")
	var wa := props.id_of("Water")
	var solver := SettlingScenes._twin(W, HGT, props, L.state(W, HGT).obstacle.duplicate())
	var s := solver.state
	var liquid := LiquidConstants.KIND_LIQUID
	var short := 0
	for a in pocket:
		short += a
	for x in range(1, W - 1):
		var hg_amounts: Array[int] = []
		for k in range(8):
			hg_amounts.append(ONE / 8)
		if x == xp and short > 0:
			var left := ONE - short
			hg_amounts.clear()
			while left > 0:
				hg_amounts.append(mini(left, ONE / 8))
				left -= mini(left, ONE / 8)
		_lay(s, x, YM, hg, hg_amounts)
		if x == xp:
			_lay(s, x, YM, wa, pocket, hg_amounts.size())
		var w_amounts: Array[int] = []
		var wleft := water if waters.is_empty() else waters[x - 1]
		while wleft > 0:
			w_amounts.append(mini(wleft, ONE / 8))
			wleft -= mini(wleft, ONE / 8)
		_lay(s, x, YW, wa, w_amounts)
		if x == xb:
			_lay(s, x, YW, hg, bead, w_amounts.size())
	# the hydrostatic pressure as the well lays it (a start; the solve converges)
	for x in range(1, W - 1):
		if (water if waters.is_empty() else waters[x - 1]) >= LiquidConstants.FLUID_FILL_Q:
			s.p[YW * W + x] = (LiquidConstants.GRAVITY_SUBSTEP_Q * props.density_q[wa]) >> FixedMath.FRAC_SHIFT
	L.settle_fields(s)
	_decide(s, YW * W + xb, YW * W + xb + 1, true, "the bead's pair to the right")
	_decide(s, YW * W + xb - 1, YW * W + xb, true, "the bead's pair to the left")
	_decide(s, YW * W + xb, YM * W + xb, false, "the bead's pair down")
	_decide(s, YM * W + xp, YM * W + xp + 1, true, "the pocket's pair to the right")
	_decide(s, YW * W + xp, YM * W + xp, false, "the pocket's pair up")
	var tally := LiqSettleTally.new()
	solver.settle_tally = tally
	var before := tally.taken.duplicate()
	var no_spawns: Array[Dictionary] = []
	var asleep := 0
	for tick in range(ticks):
		var r0 := solver.substeps_run()
		for k in range(SUBSTEPS):
			solver.run_substeps(k, 1)
			s.clear_escaped()
		var ran := solver.substeps_run() - r0
		var took := PackedStringArray()
		for k in range(1, KIND_NAMES.size()):
			var d: int = tally.taken[k] - before[k]
			if d > 0:
				took.append("%s %d" % [KIND_NAMES[k], d])
		before = tally.taken.duplicate()
		var mv := _moving(s)
		print("T %d ran %d live %d moving %d top %d | %s | Hg y4: %s | W y5: %s | iface %d" % [tick, ran, s.live, mv[0], mv[1], " ".join(took), _row(s, hg, YW), _row(s, wa, YM),
			SettlingMeasure.interface_row(s)])
		if show_p:
			var ps := PackedStringArray()
			var ts := ""
			for x in range(1, W - 1):
				ps.append(str(s.p[YM * W + x]))
				ts += "F" if s.type[YW * W + x] == LiquidConstants.TYPE_FLUID else "."
			print("   p y5: %s | caps y4: %s | W y4: %s" % [" ".join(ps), ts, _row(s, wa, YW)])
		if boundary:
			solver.apply(LiquidEdits.new(), no_spawns, s.spigot.duplicate(), tick + 1)
		asleep = asleep + 1 if ran == 0 else 0
		if asleep >= 6:
			print("REST at tick %d" % (tick - 5))
			break
	print("END Hg y4: %s | Hg y5: %s | W y4: %s | W y5: %s | particles of Hg in y4: %s | iface %d | hash %d" % [_row(s, hg, YW), _row(s, hg, YM), _row(s, wa, YW), _row(s, wa, YM), _parts(s, hg, YW),
		SettlingMeasure.interface_row(s), solver.state_hash()])
	quit(0)


func _lay(s: LiquidState, x: int, y: int, sub: int, amounts: Array[int], from_slot: int = 0) -> void:
	var slot := from_slot
	for a in amounts:
		var k := slot % 8
		L.add(s, x * POS + SettlingScenes.SINK_SUB_X[k % 2], y * POS + SettlingScenes.SINK_SUB_Y[3 - k / 2], 0, 0, sub, LiquidConstants.KIND_LIQUID, a, 0)
		slot += 1


func _decide(s: LiquidState, a: int, b: int, horizontal: bool, title: String) -> void:
	## The stage's own first choice on the pair as laid, and the pair's reading.
	LiqCellLists.run(s)
	var pair := LiqSettlePair.new(s, a, b, horizontal)
	var best := LiqSettle.choose(pair, s, true, null)
	print("PAIR %s: a (%d,%d) b (%d,%d) fills %d %d rho %s sums_a %s sums_b %s loud %s | choice %s dcomp %d dgrav %d valued %d" % [title, a % W, a / W, b % W, b / W, pair.fill_a, pair.fill_b,
		pair.rho, pair.sums_a, pair.sums_b, pair.loud, KIND_NAMES[best.kind], best.dcomp, best.dgrav, best.valued])
	if pair.rho.size() == 2:
		# every lone particle of the dense class: its whole move and its exchange with as much of the light class
		for side in range(2):
			for i in pair.members(side):
				if pair.class_at(i) != 0:
					continue
				var m := pair.amount_of(i)
				var way := 1 if side == 0 else -1
				var other := pair.sums_b[1] if side == 0 else pair.sums_a[1]
				var move := LiqSettlePotential.transfer(pair.rho, pair.sums_a, pair.sums_b, 0, way * m, pair.hh_a)
				var line := "    dense particle p%d amount %d on side %d: whole move dgrav %d" % [i, m, side, move]
				if other >= m:
					line += ", with %d of the light class back dgrav %d" % [m, LiqSettlePotential.transfer_pair(pair.rho, pair.sums_a, pair.sums_b, 0, way * m, 1, -way * m, pair.hh_a)]
					line += ", half of it with as much back dgrav %d" % LiqSettlePotential.transfer_pair(pair.rho, pair.sums_a, pair.sums_b, 0, way * (m / 2), 1, -way * (m / 2), pair.hh_a)
				print(line)
				break


func _moving(s: LiquidState) -> Array[int]:
	var n := 0
	var top := 0
	for i in range(s.live):
		if s.particle(i, LiquidConstants.W_AMOUNT) == 0:
			continue
		var v := maxi(absi(s.particle(i, LiquidConstants.W_VEL_X)), absi(s.particle(i, LiquidConstants.W_VEL_Y)))
		if v > 0:
			n += 1
		top = maxi(top, v)
	return [n, top]


func _row(s: LiquidState, sub: int, y: int) -> String:
	var amt := PackedInt64Array()
	amt.resize(W)
	for i in range(s.live):
		var a := s.particle(i, LiquidConstants.W_AMOUNT)
		if a > 0 and s.particle(i, LiquidConstants.W_SUBSTANCE) == sub and s.cell_of_particle(i) / W == y:
			amt[s.cell_of_particle(i) % W] += a
	var out := PackedStringArray()
	for x in range(1, W - 1):
		out.append(str(amt[x]))
	return " ".join(out)


func _parts(s: LiquidState, sub: int, y: int) -> String:
	var out := PackedStringArray()
	for i in range(s.live):
		var a := s.particle(i, LiquidConstants.W_AMOUNT)
		if a > 0 and s.particle(i, LiquidConstants.W_SUBSTANCE) == sub and s.cell_of_particle(i) / W == y:
			out.append("p%d@x%d:%d" % [i, s.cell_of_particle(i) % W, a])
	return " ".join(out)
