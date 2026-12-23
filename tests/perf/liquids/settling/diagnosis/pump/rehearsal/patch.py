import sys
root = sys.argv[1]
p = root + "/tests/perf/liquids/settling/settling_probe.gd"
t = open(p).read()
old = """		if sink and _boundary:
			# The boundary a tick (the header): the walk acts on the pool,
			# and the tracer is followed by its substance and kind from
			# here (the compaction renumbers the particles).
			var live_before := solver.live_count()
			solver.apply(LiquidEdits.new(), no_spawns, s.spigot.duplicate(), tick)
			if solver.live_count() < live_before:
				live_falls += 1
			prev.clear()
			for i in range(s.live):
				if (s.particle(i, LiquidConstants.W_AMOUNT) > 0 and s.particle(i, LiquidConstants.W_SUBSTANCE) == sub
						and s.particle(i, LiquidConstants.W_KIND) == kind):
					prev[i] = s.cell_of_particle(i) / s.width
			tally.watched = _lowest_of(s, sub, kind)
"""
new = """		if _boundary and (sink or scene.begins_with("width:")):
			var live_before := solver.live_count()
			solver.apply(LiquidEdits.new(), no_spawns, s.spigot.duplicate(), tick)
			if solver.live_count() < live_before:
				live_falls += 1
			if solver.live_count() > live_before:
				live_rises += 1
			if sink:
				prev.clear()
				for i in range(s.live):
					if (s.particle(i, LiquidConstants.W_AMOUNT) > 0 and s.particle(i, LiquidConstants.W_SUBSTANCE) == sub
							and s.particle(i, LiquidConstants.W_KIND) == kind):
						prev[i] = s.cell_of_particle(i) / s.width
				tally.watched = _lowest_of(s, sub, kind)
"""
assert t.count(old) == 1
t = t.replace(old, new)
old2 = "	var live_falls := 0\n	var no_spawns: Array[Dictionary] = []\n	_hand_in(solver, tally, 0)\n"
assert t.count(old2) == 1
t = t.replace(old2, "	var live_falls := 0\n	var live_rises := 0\n	var no_spawns: Array[Dictionary] = []\n	_hand_in(solver, tally, 0)\n")
old3 = '		row.merge({"boundary": 1, "live_falls": live_falls})\n'
assert t.count(old3) == 1
t = t.replace(old3, '		row.merge({"boundary": 1, "live_falls": live_falls, "live_rises": live_rises})\n')
open(p, "w").write(t)
q = root + "/tests/perf/liquids/settling/settling_scenes.gd"
u = open(q).read()
old4 = "			return 400 if _box_width(p) <= 33 else 800\n"
assert u.count(old4) == 1
u = u.replace(old4, "			return 400 if _box_width(p) <= 33 else (800 if _box_width(p) <= 64 else 1600)\n")
open(q, "w").write(u)
print("patched")
