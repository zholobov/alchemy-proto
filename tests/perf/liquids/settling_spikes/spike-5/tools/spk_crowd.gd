extends SceneTree
## Spike 5: the flat stage's steps on the crowd (one cell of n slivers,
## the fixture of the Task 20 cost probe's cost_crowd.gd, as laid and
## scaled to the 1 200-sliver cell's amount). Run from the worktree:
##   LIQ_SPIKE=flat timeout 600 godot --path . --headless --script <this file> -- [scaled] 64 256 1200 < /dev/null
## It runs the twin's stages up to the settle stage, then the flat
## stage's four phases, and prints each phase's steps (LiqSpike's
## counters: one step is one iteration of a walk over particles or
## classes in a pair's thread) and the words changed.

const POS_ONE := FixedMath.POS_ONE
var _started := false


func _process(_delta: float) -> bool:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return true
	if _started:
		return false
	_started = true
	var scaled := false
	for arg in OS.get_cmdline_user_args():
		if arg == "scaled":
			scaled = true
			continue
		var count := int(arg)
		var s := _crowd(count, 1200 if scaled else count)
		for stage: Array in LiquidParityScenes.twin_stages():
			if stage[0] == "liq_settle":
				break
			(stage[1] as Callable).call(s)
		var live := 0
		var fill := 0
		for i in range(s.live):
			if s.particle(i, LiquidConstants.W_AMOUNT) > 0:
				live += 1
			fill += s.particle(i, LiquidConstants.W_AMOUNT)
		var tag := ("crowd scaled %d" if scaled else "crowd %d") % count
		print("CROWD %s: live particles %d, their amount %d (FRAC_ONE %d)" % [tag, live, fill, FixedMath.FRAC_ONE])
		var tally := LiqSettleTally.new()
		var books := LiqSettle.books(s)
		for phase in range(4):
			var before := s.particles.duplicate()
			LiqCellLists.run(s)
			LiqSpike.reset()
			var t0 := Time.get_ticks_usec()
			LiqSettleFlat.run_phase(s, phase, 0, tally)
			var us := Time.get_ticks_usec() - t0
			LiqSpike.end_substep()
			var changed := 0
			for w in range(s.live * LiquidConstants.PARTICLE_WORDS):
				if before[w] != s.particles[w]:
					changed += 1
			print("CROWD %s p%d: pair threads %d, steps sum %d, greatest of one thread %d, members most %d, words changed %d, twin %.1f ms" % [tag, phase,
				LiqSpike.threads_total, LiqSpike.steps_total, LiqSpike.steps_most, LiqSpike.members_most, changed, us / 1000.0])
		print("CROWD %s: taken %s, books equal %s" % [tag, str(tally.taken), str(LiqSettle.books(s) == books)])
		var fills := {}
		for i in range(s.live):
			var a := s.particle(i, LiquidConstants.W_AMOUNT)
			if a > 0:
				var c := s.cell_of_particle(i)
				fills[c] = int(fills.get(c, 0)) + a
		print("CROWD %s: fills by cell after one run %s" % [tag, str(fills)])
	quit(0)
	return false


func _crowd(count: int, as_if: int) -> LiquidState:
	var s := LiquidReadbackStates.blank(16, 16)
	var cell := 8 * 16 + 8
	var keys := LiquidReadbackStates.CROWD_KEYS
	for n in range(count):
		var key: Array = keys[n % keys.size()]
		var amount := 0 if n % 50 == 49 else (1000 + n % 7) * as_if / count
		var i := LiquidReadbackStates.put(s, cell, key[0], key[1], amount, (1 << 20) + n)
		var base := i * LiquidConstants.PARTICLE_WORDS
		s.particles[base + LiquidConstants.W_POS_X] = 8 * POS_ONE + LiquidParityScenes.draw(21, n, POS_ONE)
		s.particles[base + LiquidConstants.W_POS_Y] = 8 * POS_ONE + LiquidParityScenes.draw(22, n, POS_ONE)
		if n % 3 == 0:
			s.particles[base + LiquidConstants.W_SOLUTE_A] = 5
			s.particles[base + LiquidConstants.W_SOLUTE_AMT_A] = 10 + n % 11
		if n % 4 == 0:
			s.particles[base + LiquidConstants.W_SOLUTE_B] = 7
			s.particles[base + LiquidConstants.W_SOLUTE_AMT_B] = 20 + n % 13
	return s
