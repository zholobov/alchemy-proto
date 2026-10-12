extends Node2D
## THROWAWAY bubble spike. Question: do gas-density particles inside the
## existing PIC/FLIP solver rise believably — one cell, 3x3 and 5x5 clusters,
## scattered fizz, under a flat plate and a tilted plate — and does a density
## floor in the pressure projection keep the water stable?
##
## Interactive: 1-6 pick a scenario, C cycles the density floor, R restarts,
## SPACE pauses. Automated: `-- auto out=<dir>` runs every scenario × floor,
## prints one line per half second plus a summary table, saves PNG frames to
## <dir>, then quits.

const GW := 96
const GH := 72
const PX := 8
const CX := 48
const SURFACE_Y := 34  # first water row at rest
const FRAME_DT := 1.0 / 60.0
const SETTLE_FRAMES := 120
const RUN_FRAMES := 300
const LOG_EVERY := 30
const SHOT_FRAMES: Array[int] = [0, 30, 60, 120, 180, 300]
const FLOORS: Array[float] = [0.0012, 0.074, 0.3]
const SCENARIOS: Array[String] = ["single", "blob3", "blob5", "fizz", "plate_flat", "plate_tilt"]
const STRIDE := ParticleFluidSolver.PARTICLE_STRIDE
const AUTO_STEPS_PER_FRAME := 10
const SHOT_SCALE := 6
const PLATE_X0 := 36
const PLATE_X1 := 60

var _boundary := PackedByteArray()
var _obstacle := PackedInt32Array()
var _solver: BubbleSolver
var _floor_idx := 0
var _scenario_idx := 0
var _water_id := 1
var _gas_id := 2
var _rng := RandomNumberGenerator.new()
var _frame := 0  # negative while the pool settles, 0 at gas injection
var _paused := false
var _auto := false
var _finished := false
var _out_dir := "user://bubble"
var _auto_queue: Array[Vector2i] = []  # (scenario_idx, floor_idx)
var _summary: Array[String] = []
var _plate_bottom := -1  # lowest obstacle row, for the trapped metric
var _plate_kind := ""
var _only := ""
var _floor_only := -1
var _gas_y0 := 0.0
var _gas_x0 := 0.0
var _first_surface_t := -1.0
var _max_splash := 0
var _run_vmax := 0.0
var _run_nan := 0
var _last_line := ""

var _texture: ImageTexture
var _sprite: Sprite2D
var _label: Label
var _pixels := PackedByteArray()


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.05, 0.05, 0.1))
	for arg in OS.get_cmdline_user_args():
		if arg == "auto":
			_auto = true
		elif arg.begins_with("out="):
			_out_dir = arg.substr(4)
		elif arg.begins_with("only="):
			_only = arg.substr(5)
		elif arg.begins_with("floor="):
			_floor_only = int(arg.substr(6))
	_rng.seed = 42
	_build_boundary()
	var w := SubstanceRegistry.get_id("Water")
	if w > 0:
		_water_id = w
	var g := SubstanceRegistry.get_id("Steam")
	if g > 0:
		_gas_id = g
	else:
		push_error("bubble_probe: no Steam substance")

	_pixels.resize(GW * GH * 4)
	_texture = ImageTexture.create_from_image(Image.create(GW, GH, false, Image.FORMAT_RGBA8))
	_sprite = Sprite2D.new()
	_sprite.texture = _texture
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.scale = Vector2(PX, PX)
	_sprite.centered = false
	_sprite.position = Vector2(40, 100)
	add_child(_sprite)

	_label = Label.new()
	_label.position = Vector2(10, 10)
	_label.add_theme_font_size_override("font_size", 13)
	add_child(_label)

	if _auto:
		DirAccess.make_dir_recursive_absolute(_out_dir)
		for fi in range(FLOORS.size()):
			if _floor_only >= 0 and fi != _floor_only:
				continue
			for si in range(SCENARIOS.size()):
				if _only != "" and not SCENARIOS[si].contains(_only):
					continue
				_auto_queue.append(Vector2i(si, fi))
		_next_auto_run()
	else:
		_start(0, 0)


func _build_boundary() -> void:
	# Same oval cauldron as the game, scaled to 96x72.
	_boundary.resize(GW * GH)
	var cy_g := int(float(GH) * 0.55)
	var rx_g := CX - 2
	var ry_g := int(float(GH) * 0.45)
	for y in range(GH):
		for x in range(GW):
			if x < 2 or x >= GW - 2:
				continue
			if y < cy_g:
				_boundary[y * GW + x] = 1
			else:
				var dx := float(x - CX) / float(rx_g)
				var dy := float(y - cy_g) / float(ry_g)
				if dx * dx + dy * dy <= 1.0:
					_boundary[y * GW + x] = 1


func _make_solver(floor_value: float) -> void:
	if _solver:
		_solver.cleanup()
	_solver = BubbleSolver.new()
	_solver.density_floor = floor_value
	_solver.setup(GW, GH, _boundary)
	_solver.upload_substance_properties()


func _start(scenario_idx: int, floor_idx: int) -> void:
	_scenario_idx = scenario_idx
	_floor_idx = floor_idx
	if _solver == null or not is_equal_approx(_solver.density_floor, FLOORS[floor_idx]):
		_make_solver(FLOORS[floor_idx])
	else:
		_solver.clear()
	_build_obstacle(SCENARIOS[scenario_idx])
	_solver.upload_obstacle_mask(_obstacle)
	_fill_pool()
	_frame = -SETTLE_FRAMES
	_first_surface_t = -1.0
	_max_splash = 0
	_run_vmax = 0.0
	_run_nan = 0
	_last_line = ""


func _build_obstacle(scenario: String) -> void:
	_obstacle = PackedInt32Array()
	_obstacle.resize(GW * GH)
	_plate_bottom = -1
	_plate_kind = scenario if scenario.begins_with("plate") else ""
	if scenario == "plate_flat":
		for x in range(PLATE_X0, PLATE_X1 + 1):
			var bottom := _plate_bottom_at(x)
			for y in range(bottom - 1, bottom + 1):
				_obstacle[y * GW + x] = 1
		_plate_bottom = 51
	elif scenario == "plate_tilt":
		# Rises one row every two columns toward the right.
		for x in range(PLATE_X0, PLATE_X1 + 1):
			var bottom := _plate_bottom_at(x)
			for y in range(bottom - 1, bottom + 1):
				_obstacle[y * GW + x] = 1
		_plate_bottom = 57


func _plate_bottom_at(x: int) -> int:
	## Lowest obstacle row at column x, or -1 outside the plate.
	if _plate_kind == "" or x < PLATE_X0 or x > PLATE_X1:
		return -1
	if _plate_kind == "plate_flat":
		return 51
	return 57 - ((x - PLATE_X0) >> 1)


func _jittered(cells: Array[Vector2i], per_cell: int) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for c in cells:
		for i in range(per_cell):
			out.append(Vector2(c.x + _rng.randf() * 0.8 + 0.1, c.y + _rng.randf() * 0.8 + 0.1))
	return out


func _fill_pool() -> void:
	var cells: Array[Vector2i] = []
	for y in range(SURFACE_Y, GH):
		for x in range(GW):
			var i := y * GW + x
			if _boundary[i] == 1 and _obstacle[i] == 0:
				cells.append(Vector2i(x, y))
	_solver.spawn_particles_batch(_jittered(cells, 8), _water_id)


func _block(x0: int, x1: int, y0: int, y1: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			cells.append(Vector2i(x, y))
	return cells


func _inject() -> void:
	var scenario := SCENARIOS[_scenario_idx]
	var cells: Array[Vector2i] = []
	var per_cell := 8
	match scenario:
		"single":
			cells = _block(48, 48, 64, 64)
		"blob3":
			cells = _block(47, 49, 62, 64)
		"blob5":
			cells = _block(46, 50, 60, 64)
		"fizz":
			per_cell = 1
			for x in range(28, 68, 2):
				cells.append(Vector2i(x, 66))
		"plate_flat":
			cells = _block(47, 49, 56, 58)
		"plate_tilt":
			cells = _block(44, 46, 62, 64)
	var positions := _jittered(cells, per_cell)
	_solver.spawn_particles_batch(positions, _gas_id)
	var sx := 0.0
	var sy := 0.0
	for p in positions:
		sx += p.x
		sy += p.y
	_gas_x0 = sx / float(positions.size())
	_gas_y0 = sy / float(positions.size())


func _step_once() -> void:
	if _frame == 0:
		_inject()
		_measure(0)
	_solver.step(FRAME_DT)
	_frame += 1
	if _frame > 0 and _frame % LOG_EVERY == 0:
		_measure(_frame)
	if _auto and _frame >= RUN_FRAMES:
		_finish_run()


func _measure(f: int) -> void:
	var bytes := _solver.read_particles()
	var n := floori(float(bytes.size()) / float(STRIDE))
	var gn := 0
	var gsx := 0.0
	var gsy := 0.0
	var gsxx := 0.0
	var gsyy := 0.0
	var gmin_y := 1e9
	var gabove := 0
	var gtrapped := 0
	var gunder_x := 0.0
	var wmin_y := 1e9
	var wsplash := 0
	var vmax := 0.0
	var nan_count := 0
	for pi in range(n):
		var off := pi * STRIDE
		if bytes.decode_s32(off + 20) == 0:
			continue
		var px := bytes.decode_float(off)
		var py := bytes.decode_float(off + 4)
		var vx := bytes.decode_float(off + 8)
		var vy := bytes.decode_float(off + 12)
		if is_nan(px) or is_nan(py) or is_nan(vx) or is_nan(vy):
			nan_count += 1
			continue
		var speed := sqrt(vx * vx + vy * vy)
		if speed > vmax:
			vmax = speed
		if bytes.decode_s32(off + 16) == _gas_id:
			gn += 1
			gsx += px
			gsy += py
			gsxx += px * px
			gsyy += py * py
			if py < gmin_y:
				gmin_y = py
			if py < SURFACE_Y - 1:
				gabove += 1
			var pb := _plate_bottom_at(int(px))
			if pb >= 0 and py >= pb + 1.0:
				gtrapped += 1
				gunder_x += px
		else:
			if py < wmin_y:
				wmin_y = py
			if py < SURFACE_Y - 2:
				wsplash += 1
	var t := float(f) / 60.0
	var line := ""
	if gn > 0:
		var mx := gsx / float(gn)
		var my := gsy / float(gn)
		var sdx := sqrt(maxf(gsxx / float(gn) - mx * mx, 0.0))
		var sdy := sqrt(maxf(gsyy / float(gn) - my * my, 0.0))
		if _first_surface_t < 0.0 and gmin_y < SURFACE_Y:
			_first_surface_t = t
		var trapped_txt := ""
		if _plate_bottom >= 0:
			var ux := gunder_x / float(gtrapped) if gtrapped > 0 else 0.0
			trapped_txt = " under=%3d%% under_x=%4.1f" % [floori(100.0 * gtrapped / gn), ux]
		line = "%-10s floor=%.4f t=%3.1fs gas y=%5.1f (%+5.1f) x=%5.1f (%+5.1f) sd=%4.1f,%4.1f top=%5.1f above=%3d%%%s | water top=%4.1f splash=%3d vmax=%5.1f nan=%d" % [
			SCENARIOS[_scenario_idx], FLOORS[_floor_idx], t, my, _gas_y0 - my, mx, mx - _gas_x0,
			sdx, sdy, gmin_y, floori(100.0 * gabove / gn), trapped_txt, wmin_y, wsplash, vmax, nan_count]
	else:
		line = "%-10s floor=%.4f t=%3.1fs no gas particles alive" % [SCENARIOS[_scenario_idx], FLOORS[_floor_idx], t]
	_last_line = line
	print(line)
	_max_splash = maxi(_max_splash, wsplash)
	_run_vmax = maxf(_run_vmax, vmax)
	_run_nan += nan_count
	if _auto and f in SHOT_FRAMES:
		_save_shot(f)


func _finish_run() -> void:
	var surf := "never" if _first_surface_t < 0.0 else "%.1fs" % _first_surface_t
	_summary.append("%-10s floor=%.4f  first at surface: %-6s  max splash particles: %3d  vmax: %5.1f  nan: %d  | %s" % [
		SCENARIOS[_scenario_idx], FLOORS[_floor_idx], surf, _max_splash, _run_vmax, _run_nan, _last_line.substr(26)])
	_next_auto_run()


func _next_auto_run() -> void:
	if _auto_queue.is_empty():
		_finished = true
		print("\n=== SUMMARY ===")
		for s in _summary:
			print(s)
		get_tree().quit()
		return
	var run: Vector2i = _auto_queue.pop_front()
	_start(run.x, run.y)


func _process(_delta: float) -> void:
	if _finished or _solver == null:
		return
	if _auto:
		for i in range(AUTO_STEPS_PER_FRAME):
			if _finished:
				return
			_step_once()
	elif not _paused:
		_step_once()
	_render()
	_label.text = "%s  floor=%.4f  t=%.2fs  %s\n%s" % [
		SCENARIOS[_scenario_idx], FLOORS[_floor_idx], float(_frame) / 60.0,
		"[PAUSED]" if _paused else "", _last_line]


func _fill_pixels() -> void:
	var density := _solver.get_density_readback()
	for y in range(GH):
		for x in range(GW):
			var i := y * GW + x
			var off := i * 4
			var d: float = density[i] if i < density.size() else 0.0
			var r := 15
			var g := 15
			var b := 20
			if _obstacle[i] == 1:
				r = 140
				g = 140
				b = 140
			elif d > 0.001:
				var a := sqrt(clampf(d, 0.0, 1.0))
				r = int(50 * a + 15 * (1.0 - a))
				g = int(120 * a + 15 * (1.0 - a))
				b = int(220 * a + 20 * (1.0 - a))
			elif _boundary[i] == 0:
				r = 40
				g = 35
				b = 30
			_pixels[off] = r
			_pixels[off + 1] = g
			_pixels[off + 2] = b
			_pixels[off + 3] = 255
	# Gas particles on top, one yellow cell per occupied cell.
	var bytes := _solver.read_particles()
	var n := floori(float(bytes.size()) / float(STRIDE))
	for pi in range(n):
		var off := pi * STRIDE
		if bytes.decode_s32(off + 20) == 0 or bytes.decode_s32(off + 16) != _gas_id:
			continue
		var cx := clampi(int(bytes.decode_float(off)), 0, GW - 1)
		var cy := clampi(int(bytes.decode_float(off + 4)), 0, GH - 1)
		var o := (cy * GW + cx) * 4
		_pixels[o] = 255
		_pixels[o + 1] = 220
		_pixels[o + 2] = 40


func _render() -> void:
	_fill_pixels()
	_texture.update(Image.create_from_data(GW, GH, false, Image.FORMAT_RGBA8, _pixels))


func _save_shot(f: int) -> void:
	_fill_pixels()
	var img := Image.create_from_data(GW, GH, false, Image.FORMAT_RGBA8, _pixels)
	img.resize(GW * SHOT_SCALE, GH * SHOT_SCALE, Image.INTERPOLATE_NEAREST)
	img.save_png("%s/%s_f%.4f_%03d.png" % [_out_dir, SCENARIOS[_scenario_idx], FLOORS[_floor_idx], f])


func _input(event: InputEvent) -> void:
	if _auto or not (event is InputEventKey and event.pressed):
		return
	var key := event as InputEventKey
	match key.keycode:
		KEY_SPACE:
			_paused = not _paused
		KEY_R:
			_start(_scenario_idx, _floor_idx)
		KEY_C:
			_start(_scenario_idx, (_floor_idx + 1) % FLOORS.size())
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6:
			_start(key.keycode - KEY_1, _floor_idx)


func _exit_tree() -> void:
	if _solver:
		_solver.cleanup()
