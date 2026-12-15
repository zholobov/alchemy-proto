extends SceneTree
## Scratch (controller, 2026-12-14, R218): a mixed interface row between
## two liquids, to see what a face rule does where the cells of one row
## hold both liquids and lead differently. A box 16 wide in a wall ring;
## two rows of the lower liquid laid full; the interface row laid with
## `a` eighths of the lower liquid in some columns and `b` in the others
## (pattern "half": a in columns 1 to 8, b in 9 to 16; "alt": a in odd
## columns, b in even), the rest of each cell with the upper liquid; two
## rows of the upper liquid full above; two rows of gas above those. A
## line a tick. args: a b pattern ticks [lower upper]
## pattern "one": a in column 8 alone, b in every other. env MIX_BASE: the
## full rows of the lower liquid under the interface row (2 when unset; 0
## puts the interface row on the floor). env MIX_CAPS: the full rows of the
## upper liquid over it (2 when unset; 0 leaves the interface row at the
## free surface). env MIX_BEAD_Q: with pattern "one", column 8 holds one
## particle of that amount of the lower liquid in place of `a` eighths.
## env MIX_LID=1: the row over the interface row is obstacle (use with
## MIX_CAPS=0). env MIX_LOWER_KIND=sediment: the lower substance is laid
## as sediment.
const ROWS := 7
const W := 16
var _mid := 5
var _caps := 2


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	var a := int(args[0])
	var b := int(args[1])
	var pattern := str(args[2])
	var ticks := int(args[3])
	var props := SettlingScenes._registry()
	var lower_name := str(args[4]) if args.size() > 4 else "Mercury"
	var upper_name := str(args[5]) if args.size() > 5 else "Water"
	var lower := props.id_of(lower_name)
	var upper := props.id_of(upper_name)
	var e_lower := CellWorld.new(1, 1).ambient_energy_of(SettlingScenes.EIGHTH, lower, props)
	var e_upper := CellWorld.new(1, 1).ambient_energy_of(SettlingScenes.EIGHTH, upper, props)
	var base := int(OS.get_environment("MIX_BASE")) if OS.get_environment("MIX_BASE") != "" else 2
	var caps := int(OS.get_environment("MIX_CAPS")) if OS.get_environment("MIX_CAPS") != "" else 2
	var mid := ROWS - base
	var bead_q := int(OS.get_environment("MIX_BEAD_Q")) if OS.get_environment("MIX_BEAD_Q") != "" else 0
	_mid = mid
	_caps = caps
	var mask := SettlingScenes._ring(W + 2, ROWS + 2)
	if OS.get_environment("MIX_LID") == "1":
		# a lid: the row over the interface row is obstacle (with MIX_CAPS=0)
		for x in range(1, W + 1):
			mask[(mid - 1) * (W + 2) + x] = 1
	var solver := SettlingScenes._twin(W + 2, ROWS + 2, props, mask)
	var s := solver.state
	var lower_kind := SettlingScenes.SEDIMENT if OS.get_environment("MIX_LOWER_KIND") == "sediment" else SettlingScenes.LIQUID
	for x in range(1, W + 1):
		for r in range(base):
			SettlingScenes._lay_eighths(solver, props, x, ROWS - r, lower, lower_kind, 8)
		var first := (x <= W / 2) if pattern == "half" else ((x == 8) if pattern == "one" else (x % 2 == 1))
		var m := a if first else b
		if bead_q > 0 and first:
			# one particle of bead_q of the lower liquid, low in the cell, and the
			# upper liquid in eighths as far as it fits
			SettlingScenes.L.add(s, x * SettlingScenes.POS + SettlingScenes.POS / 2, mid * SettlingScenes.POS + SettlingScenes.SINK_SUB_Y[3], 0, 0, lower, lower_kind, bead_q, CellWorld.new(1, 1).ambient_energy_of(bead_q, lower, props))
			for slot in range((FixedMath.FRAC_ONE - bead_q) / SettlingScenes.EIGHTH):
				SettlingScenes.L.add(s, x * SettlingScenes.POS + SettlingScenes.SINK_SUB_X[slot % 2], mid * SettlingScenes.POS + SettlingScenes.SINK_SUB_Y[slot / 2], 0, 0, upper, SettlingScenes.LIQUID, SettlingScenes.EIGHTH, e_upper)
			for r in range(caps):
				SettlingScenes._lay_eighths(solver, props, x, mid - 1 - r, upper, SettlingScenes.LIQUID, 8)
			continue
		for slot in range(8):
			var sub := lower if slot >= 8 - m else upper
			SettlingScenes.L.add(s, x * SettlingScenes.POS + SettlingScenes.SINK_SUB_X[slot % 2], mid * SettlingScenes.POS + SettlingScenes.SINK_SUB_Y[slot / 2], 0, 0, sub, lower_kind if sub == lower else SettlingScenes.LIQUID, SettlingScenes.EIGHTH, e_lower if sub == lower else e_upper)
		for r in range(caps):
			SettlingScenes._lay_eighths(solver, props, x, mid - 1 - r, upper, SettlingScenes.LIQUID, 8)
	print("MIX %d|%d eighths of %s (%s) under %s, base %d caps %d, variant %d v0d %s mass %s, live %d" % [a, b, lower_name, pattern, upper_name, base, caps, LiqNormalise.diag_variant(), OS.get_environment("DIAG_V0D"), OS.get_environment("DIAG_MASS"), solver.live_count()])
	var first_sleep := -1
	var worst_u := 0
	var moved_ticks := 0
	for t in range(ticks):
		var skipped0 := solver.substeps_skipped()
		var u_tick := 0
		for k in range(LiquidConstants.SUBSTEPS_PER_TICK):
			solver.run_substeps(k, 1)
			for y in range(maxi(1, mid - caps), ROWS + 1):
				for x in range(2, W + 1):
					u_tick = maxi(u_tick, absi(s.u[y * (s.width + 1) + x]))
		worst_u = maxi(worst_u, u_tick)
		if solver.substeps_skipped() - skipped0 == LiquidConstants.SUBSTEPS_PER_TICK:
			if first_sleep < 0:
				first_sleep = t
		else:
			first_sleep = -1
			moved_ticks += 1
		if t < 6 or t % 10 == 9 or t == ticks - 1:
			print("tick %d | largest u face this tick %d | %s" % [t, u_tick, _line(s, lower, mid)])
	print("END first tick of the last sleep %d | ticks not wholly skipped %d | largest u face %d | %s" % [first_sleep, moved_ticks, worst_u, _line(s, lower, mid)])
	quit(0)


func _line(s: LiquidState, lower: int, mid: int) -> String:
	var nonzero := 0
	var fastest := 0
	var up := 0
	var col := PackedInt32Array()
	col.resize(s.width)
	var midrow := PackedInt32Array()
	midrow.resize(s.width)
	for i in range(s.live):
		var amount := s.particle(i, LiquidConstants.W_AMOUNT)
		if amount == 0:
			continue
		var c := s.cell_of_particle(i)
		var vx := s.particle(i, LiquidConstants.W_VEL_X)
		var vy := s.particle(i, LiquidConstants.W_VEL_Y)
		if vx != 0 or vy != 0:
			nonzero += 1
		fastest = maxi(fastest, maxi(absi(vx), absi(vy)))
		if s.particle(i, LiquidConstants.W_SUBSTANCE) == lower:
			col[c % s.width] += amount
			if c / s.width == mid:
				midrow[c % s.width] += amount
			if c / s.width < mid:
				up += amount
	var m := ""
	var d := ""
	var lo := 1 << 30
	var hi := 0
	for x in range(1, W + 1):
		m += " %d" % (midrow[x] / 1024)
		d += "L" if s.dominant[mid * s.width + x] == lower else "u"
		lo = mini(lo, col[x])
		hi = maxi(hi, col[x])
	return "nonzero %d fastest %d | lower liquid above the interface row %d q | lower liquid a column, spread %d q | interface row /1024:%s | leads: %s" % [nonzero, fastest, up, hi - lo, m, d]
