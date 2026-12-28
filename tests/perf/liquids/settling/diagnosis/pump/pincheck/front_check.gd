extends SceneTree
## Scratch (after B1's review, 2026-12-22): where the particles above
## SIZE_MAX_Q stand in the bare width:16:Oil box at its first tick asleep,
## and what each cell of the film's row is made of.
const SUBSTEPS := LiquidConstants.SUBSTEPS_PER_TICK


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh (CLAUDE.md, Key Commands): under a debugger (-d) a script error with no terminal aborts the engine.")
		quit(2)
		return
	var solver := SettlingScenes.build_twin("width:16:Oil")
	var s := solver.state
	var first := -1
	for tick in range(1, 101):
		var skipped := solver.substeps_skipped()
		solver.run_substeps(0, SUBSTEPS)
		if solver.substeps_skipped() - skipped == SUBSTEPS:
			first = tick
			break
	print("first tick asleep %d | hash %d | live %d" % [first, solver.state_hash(), solver.live_count()])
	var row := SettlingScenes.WIDTH_ROWS - 1
	var by_cell := {}
	for i in range(s.live):
		var a := s.particle(i, LiquidConstants.W_AMOUNT)
		if a <= 0:
			continue
		var cell := s.cell_of_particle(i)
		if not by_cell.has(cell):
			by_cell[cell] = []
		by_cell[cell].append(a)
		if a > LiquidConstants.SIZE_MAX_Q:
			print("ABOVE SIZE_MAX_Q: particle %d of %d q in cell (%d, %d)" % [i, a, cell % s.width, cell / s.width])
	for y in [row, row + 1]:
		for x in range(1, s.width - 1):
			var parts: Array = by_cell.get(y * s.width + x, [])
			parts.sort()
			var total := 0
			for a: int in parts:
				total += a
			print("cell (%d, %d): %d q in %d particle(s): %s" % [x, y, total, parts.size(), str(parts)])
	quit(0)
