extends SceneTree
## Items 2 and 3: the sealed cell scenes of test_liquid_portion_bound.gd
## run for N ticks, per tick the hash, the live count, the largest and
## least amount, the substeps run, the size rule's clauses at the
## boundary, the books. args: water|dense ticks

const T := preload("res://tests/unit/test_liquid_portion_bound.gd")
const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")
const ONE := FixedMath.FRAC_ONE


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return
	var a := OS.get_cmdline_user_args()
	var which: String = a[0]
	var ticks := int(a[1])
	var t: CellTick
	var sub := H.WATER
	if which == "water":
		var p := L.props()
		t = L.tick_over(L.ring_world(3, 3, p), p)
		T._lay(t, T.SEALED, 33, H.WATER, T.KIND_LIQUID, ONE, T.E_WATER)
	else:
		var p := L.dense_props()
		sub = L.DENSE
		var w := L.ring_world(3, 3, p)
		w.amount[T.SEALED * CellWorld.SLOTS] = 0
		w.compact(T.SEALED)
		w.add_portion(T.SEALED, H.SAND, ONE / 4, T.POWDER)
		w.set_ambient(T.SEALED, p)
		t = L.tick_over(w, p)
		var each := w.ambient_energy_of(ONE, sub, p)
		T._lay(t, T.SEALED, 33, sub, T.KIND_LIQUID, ONE, each)
	var twin := t.solver as LiquidTwinSolver
	var s := twin.state
	print("capacity %d" % s.capacity)
	var books := PackedStringArray()
	var point := L.scene_point(t)
	var ran := 0
	var seen := {}
	for tick in range(ticks):
		var c0 := s.ms_counts.duplicate()
		if tick > 0:
			t.run_substeps()
		var ran_now := twin.substeps_run() - ran
		ran = twin.substeps_run()
		var nbooks := books.size()
		point = L.tick_booked(t, point, books)
		var c1 := s.ms_counts
		var amax := 0
		var amin := 1 << 30
		var kinds := {}
		for i in range(s.live):
			var am := s.particle(i, LiquidConstants.W_AMOUNT)
			amax = maxi(amax, am)
			amin = mini(amin, am)
			kinds[am] = int(kinds.get(am, 0)) + 1
		var h := t.state_hash()
		var first_seen: int = seen.get(h, -1)
		if first_seen < 0:
			seen[h] = tick
		var hist := []
		var keys := kinds.keys()
		keys.sort()
		for k in keys:
			hist.append("%dx%d" % [kinds[k], k])
		print("tick %d: hash %d%s, live %d, amount max %d min %d [%s], substeps run before %d, size rule at this tick's apply: mend %d merge %d split %d, books ok %s, mirror '%s', cell liquid %d, energy %d" % [
			tick, h, ("" if first_seen < 0 else " (seen at tick %d)" % first_seen), s.live, amax, amin, " ".join(hist), ran_now,
			c1[0] - c0[0], c1[1] - c0[1], c1[2] - c0[2], str(books.size() == nbooks), L.mirror_off(t),
			T._liquid_of(t.world, T.SEALED, sub), t.world.energy[T.SEALED]])
	print("failed identities: %s" % str(books))
	quit(0)
