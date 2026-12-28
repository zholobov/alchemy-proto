extends SceneTree
## Scratch probe (not of the tree): the sandbox's world with the CPU twin
## attached, the spigot pouring one liquid for some ticks, then left alone.
## Prints the liquid layer as the sandbox draws it, the solver's motion and
## what the cells that draw empty under the pool's surface hold.
## Args after "--": liquid pour_ticks total_ticks every aim_dx_cells

const ONE := FixedMath.FRAC_ONE
const POS := FixedMath.POS_ONE

var props: CellProps
var world: CellWorld
var vessel: Vessel
var tick: CellTick
var solver: LiquidTwinSolver


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh (CLAUDE.md, Key Commands): under a debugger (-d) a script error with no terminal aborts the engine.")
		quit(2)
		return
	var a := OS.get_cmdline_user_args()
	var liquid_name: String = a[0] if a.size() > 0 else "Mercury"
	var pour := int(a[1]) if a.size() > 1 else 60
	var total := int(a[2]) if a.size() > 2 else 200
	var every := int(a[3]) if a.size() > 3 else 50
	var aim_dx := int(a[4]) if a.size() > 4 else 0
	var no_pit := a.size() > 5 and a[5] == "nopit"
	var registry := load("res://src/substance/substance_registry.gd")
	var defs: Array = [null]
	for path: String in registry.SUBSTANCE_PATHS:
		defs.append(load(path) as SubstanceDef)
	props = CellProps.from_substances(defs)
	world = CellWorld.new()
	vessel = Vessel.build(world, props.id_of("Iron Ingot"))
	if no_pit:
		var pit := world.idx(world.width / 2, world.height - 2)
		world.mask[pit] = CellWorld.MASK_WALL
		world.wall_substance[pit] = props.id_of("Iron Ingot")
		print("the pit cell (%d, %d) is walled off" % [world.width / 2, world.height - 2])
	for cell in range(world.cell_count):
		if world.mask[cell] != CellWorld.MASK_WALL:
			world.add_portion(cell, props.air_id, ONE, CellWorld.OWNER_GAS)
	world.reset_energy_ambient(props)
	tick = CellTick.new(world, props, vessel)
	solver = LiquidTwinSolver.new()
	solver.setup(world.width, world.height, props, tick.run_seed)
	tick.solver = solver
	var liquid := props.id_of(liquid_name)
	var nozzle := SandboxSpigot.nozzle_of(world, vessel)
	var aim := SandboxSpigot.aim_of(nozzle, nozzle + Vector2i(aim_dx * POS, 30 * POS))
	print("=== pour probe: %s, pour %d ticks, run %d, aim %s, nozzle cell (%d, %d), rim_y %d ===" % [
		liquid_name, pour, total, aim, nozzle.x / POS, nozzle.y / POS, vessel.rim_y])
	var t0 := Time.get_ticks_msec()
	for n in range(total):
		var events: Array = []
		if n < pour:
			events.append(SandboxSpigot.event(tick.tick_index, nozzle, aim, liquid, true))
		elif n == pour:
			events.append(SandboxSpigot.event(tick.tick_index, nozzle, aim, liquid, false))
		tick.apply_inputs(events)
		tick.run_tick()
		tick.run_substeps(0, LiquidConstants.SUBSTEPS_PER_TICK)
		for line in tick.messages:
			print("  message at tick %d: %s" % [n, line])
		if (n + 1) % every == 0 or n == total - 1:
			_snapshot(n + 1, liquid, (n + 1) % (every * 2) == 0 or n == total - 1)
			print("  (%.1f s so far)" % (float(Time.get_ticks_msec() - t0) / 1000.0))
	quit(0)


func _snapshot(n: int, liquid: int, with_map: bool) -> void:
	var rb: BridgeReadback = tick.bridge.readback
	if rb == null:
		print("tick %d: no readback" % n)
		return
	var fill := PackedInt32Array()
	var dom := PackedInt32Array()
	LiquidLayer.sums_of(rb, fill, dom)
	var st := solver.state
	var moving := 0
	var top_speed := 0
	var by_kind := [0, 0, 0]
	var liquid_sum := 0
	for i in range(st.live):
		var o := i * LiquidConstants.PARTICLE_WORDS
		var vx := absi(st.particles[o + LiquidConstants.W_VEL_X])
		var vy := absi(st.particles[o + LiquidConstants.W_VEL_Y])
		by_kind[st.particles[o + LiquidConstants.W_KIND]] += 1
		if st.particles[o + LiquidConstants.W_SUBSTANCE] == liquid:
			liquid_sum += st.particles[o + LiquidConstants.W_AMOUNT]
		if vx > LiquidConstants.REST_SPEED_Q or vy > LiquidConstants.REST_SPEED_Q:
			moving += 1
		top_speed = maxi(top_speed, maxi(vx, vy))
	print("--- tick %d: particles %d (liquid %d, gas %d, sediment %d), moving %d, top speed %d (rest %d), asleep %s, liquid in particles %.3f cells ---" % [
		n, st.live, by_kind[0], by_kind[1], by_kind[2], moving, top_speed, LiquidConstants.REST_SPEED_Q, solver._asleep, float(liquid_sum) / float(ONE)])
	# The cells that draw empty, or as a gas, with drawn liquid above them in
	# their column: what the player sees as holes under the surface.
	var holes := PackedInt32Array()
	var crowded := 0
	var worst := 0
	for x in range(world.width):
		var seen_liquid := false
		for y in range(world.height):
			var cell := world.idx(x, y)
			if world.mask[cell] == CellWorld.MASK_WALL:
				continue
			var drawn := fill[cell] >= LiquidLayer.DRAW_FROM_Q
			var is_liquid := drawn and dom[cell] == liquid
			if fill[cell] > ONE + ONE / 4:
				crowded += 1
			worst = maxi(worst, fill[cell])
			if is_liquid:
				seen_liquid = true
			elif seen_liquid:
				holes.append(cell)
	print("  holes under drawn liquid: %d; cells over 1.25 of a cell: %d; the fullest cell %.3f" % [holes.size(), crowded, float(worst) / float(ONE)])
	for k in range(mini(holes.size(), 8)):
		_describe(holes[k], rb, fill, dom)
	for wy: int in [world.height - 4, world.height - 3, world.height - 2]:
		_watch(world.width / 2, wy, fill)
	if with_map:
		_map(rb, fill, dom, liquid)


func _describe(cell: int, rb: BridgeReadback, fill: PackedInt32Array, dom: PackedInt32Array) -> void:
	var parts := PackedStringArray()
	for k in range(LiquidConstants.MERGE_SLOTS):
		var at := cell * LiquidConstants.MERGE_SLOTS + k
		if rb.slot_substance[at] != 0:
			parts.append("%s kind %d x%d %.3f" % [props.names[rb.slot_substance[at]], rb.slot_kind[at], rb.slot_count[at],
				float(rb.slot_amount[at]) / float(ONE)])
	var held := PackedStringArray()
	for s in range(world.count[cell]):
		var i := cell * CellWorld.SLOTS + s
		held.append("%s owner %d %.3f" % [props.names[world.substance[i]], world.owner[i], float(world.amount[i]) / float(ONE)])
	print("    hole (%d, %d): layer fill %.3f dominant %s | solver [%s] | world [%s]" % [world.cell_x(cell), world.cell_y(cell),
		float(fill[cell]) / float(ONE), props.names[dom[cell]] if dom[cell] > 0 else "-", ", ".join(parts), ", ".join(held)])


func _map(_rb: BridgeReadback, fill: PackedInt32Array, dom: PackedInt32Array, liquid: int) -> void:
	## '#' wall; ' ' nothing; '.' under a sixteenth (not drawn); the liquid:
	## 'M' from three quarters, 'm' under, '%' over 1.25 cells; 'o' a cell
	## whose dominant is a gas; '?' another substance.
	var first := world.height
	var last := 0
	for cell in range(world.cell_count):
		if fill[cell] > 0:
			first = mini(first, world.cell_y(cell))
			last = maxi(last, world.cell_y(cell))
	for y in range(maxi(0, first - 1), mini(world.height, last + 2)):
		var row := ""
		for x in range(world.width):
			var cell := world.idx(x, y)
			if world.mask[cell] == CellWorld.MASK_WALL:
				row += "#"
			elif fill[cell] == 0:
				row += " "
			elif fill[cell] < LiquidLayer.DRAW_FROM_Q:
				row += "."
			elif dom[cell] == liquid:
				row += "%" if fill[cell] > ONE + ONE / 4 else ("M" if fill[cell] >= ONE * 3 / 4 else "m")
			elif props.phase[dom[cell]] == SubstanceDef.Phase.GAS:
				row += "o"
			else:
				row += "?"
		print("  %2d %s" % [y, row])


func _watch(x: int, y: int, fill: PackedInt32Array) -> void:
	## The particles of one cell: count, amount, largest speed, and the first few.
	var st := solver.state
	var cell := world.idx(x, y)
	var n := 0
	var total := 0
	var top := 0
	var some := PackedStringArray()
	for i in range(st.live):
		var o := i * LiquidConstants.PARTICLE_WORDS
		var px := st.particles[o + LiquidConstants.W_POS_X]
		var py := st.particles[o + LiquidConstants.W_POS_Y]
		if px / POS != x or py / POS != y:
			continue
		n += 1
		total += st.particles[o + LiquidConstants.W_AMOUNT]
		var vx := st.particles[o + LiquidConstants.W_VEL_X]
		var vy := st.particles[o + LiquidConstants.W_VEL_Y]
		top = maxi(top, maxi(absi(vx), absi(vy)))
		if some.size() < 6:
			some.append("at (%.2f, %.2f) v (%d, %d) %.3f" % [float(px % POS) / float(POS), float(py % POS) / float(POS), vx, vy,
				float(st.particles[o + LiquidConstants.W_AMOUNT]) / float(ONE)])
	print("    watch (%d, %d) %s: layer fill %.3f; particles %d holding %.3f cells, top speed %d; %s" % [x, y,
		"WALL" if world.mask[cell] == CellWorld.MASK_WALL else "open", float(fill[cell]) / float(ONE), n, float(total) / float(ONE), top, "; ".join(some)])
