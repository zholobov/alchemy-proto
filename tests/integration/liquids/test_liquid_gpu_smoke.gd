class_name TestLiquidGpuSmoke
extends RefCounted
## Integration test, windowed (liquids design 2026-11-02, sections 8 and 9,
## T8; plan Task 17): the GPU solver's frame over a real RenderingDevice.
## Headless there is no device and the test is skipped with a counted
## SKIP line (LiquidParity.device_or_skip), never a silent pass. No stage
## runs: the frame is the buffers, and what is held is that a state goes
## up and comes back word for word, and that the hash, the save and the
## load the solver reads through its buffers are the twin's.
##
## 1. The round trip. The twin's state of the golden scene
##    (LiquidTestHelpers.golden_scene, whatever its figures are: none is
##    pinned here) is uploaded and downloaded: LiquidParity.compare reads
##    "equal", the solver's live count is the state's, and the scene holds
##    particles (the vacuity guard).
## 2. The hash. state_hash() of the GPU solver equals the twin's (P7).
## 3. Every buffer told apart. A scene leaves some buffers at zero (a
##    scene without a bubble has empty escaped sums), and zeros come back
##    from a buffer that was never written, so a pattern state
##    (LiquidParity.pattern_state: every word a hash of its array and its
##    index, 37 particles and a list of 41 on a 5x3 grid) is uploaded and
##    compared, then a second, smaller one (2 particles, a list of 1,
##    another seed) over it: the particle buffer and the lists shrink to
##    what the second state holds.
## 4. Save and load (P6). A fresh GPU solver loads the twin's save and a
##    fresh twin loads it too: their states compare equal, the GPU's save
##    equals the twin's key for key, and its hash is the twin's; a save
##    whose tick is five later comes back with that tick.
## 5. The obstacle mask. set_obstacles with the mask's first and last
##    cells flipped changes the obstacle buffer to that mask and nothing
##    else.
## 6. cleanup() frees every buffer and the device: the solver is not
##    available after it, and from the first setup to the last cleanup
##    the engine logged nothing (an ErrorCounter keeps no line): no error,
##    no warning, and no RID leaked when the devices were freed.
## Break: skip an array in the upload or the download, read the particle
## buffer by the capacity, leave the scalars on the CPU side, hash the
## download with another fold, let load keep the old pressure, or leave a
## buffer unfreed.

const L := preload("res://tests/unit/liquid_test_helpers.gd")
const TEST_NAME := "liquid_gpu_smoke"


static func run_test(_tree: SceneTree) -> Dictionary:
	var skip := LiquidParity.device_or_skip()
	if not skip.is_empty():
		skip["name"] = TEST_NAME
		return skip
	var t := L.golden_scene()
	var twin := t.solver as LiquidTwinSolver
	var s := twin.state

	var counter := ErrorCounter.new()
	OS.add_logger(counter)

	# 1 and 2: the golden twin state up and back, and its hash.
	var gpu := LiquidGpuSolver.new()
	gpu.setup(s.width, s.height, t.props, t.run_seed)
	var made := gpu.available()
	gpu.upload_state(s)
	var round_trip := LiquidParity.compare(s, gpu.download_state())
	var live := gpu.live_count()
	var counted := live == s.live and s.live > 0
	var hashed := gpu.state_hash() == twin.state_hash()

	# 3: two pattern states through one solver.
	var shaped := LiquidGpuSolver.new()
	shaped.setup(5, 3, t.props, 9)
	var large := LiquidParity.pattern_state(5, 3, t.props.size(), 37, 41, 3)
	shaped.upload_state(large)
	var pattern := LiquidParity.compare(large, shaped.download_state())
	var small := LiquidParity.pattern_state(5, 3, t.props.size(), 2, 1, 4)
	shaped.upload_state(small)
	var shrunk := LiquidParity.compare(small, shaped.download_state())
	var apart := LiquidParity.compare(large, small) != "equal"

	# 4: the twin's save into a fresh GPU solver and a fresh twin.
	var data := twin.save()
	var loaded := LiquidGpuSolver.new()
	loaded.setup(s.width, s.height, t.props, t.run_seed)
	loaded.load(data)
	var twin_loaded := LiquidTwinSolver.new()
	twin_loaded.setup(s.width, s.height, t.props, t.run_seed)
	twin_loaded.load(data)
	var load_state := LiquidParity.compare(twin_loaded.state, loaded.download_state())
	var save_keys := _save_difference(data, loaded.save())
	var load_hash := loaded.state_hash() == twin.state_hash() and loaded.live_count() == s.live
	var later := data.duplicate(true)
	var tick: int = data["tick"]
	later["tick"] = tick + 5
	loaded.load(later)
	var ticked := _save_difference(later, loaded.save())

	# 5: the mask alone changes.
	var mask := s.obstacle.duplicate()
	mask[0] = 1 - mask[0]
	mask[mask.size() - 1] = 1 - mask[mask.size() - 1]
	gpu.set_obstacles(mask)
	s.obstacle = mask
	var masked := LiquidParity.compare(s, gpu.download_state())

	# 6: nothing is left on the device.
	gpu.cleanup()
	shaped.cleanup()
	loaded.cleanup()
	var released := not gpu.available() and gpu.download_state() == null
	OS.remove_logger(counter)

	var ok := (made and round_trip == "equal" and counted and hashed and pattern == "equal" and shrunk == "equal" and apart
		and load_state == "equal" and save_keys == "" and load_hash and ticked == "" and masked == "equal" and released
		and counter.lines.is_empty())
	var msg := "expected a device, the golden twin state back equal with its live count above 0, equal hashes, the two pattern states back equal and unlike each other, the loaded state equal to a twin's that loaded the same save, the save equal key for key (and again five ticks later), the hash and live of the loaded solver the twin's, the mask alone changed, the solver released and nothing logged; got device %s, round trip `%s`, live %d against %d, hashes equal %s, patterns `%s` and `%s` (apart %s), load `%s`, save `%s`, loaded hash and live %s, later save `%s`, mask `%s`, released %s, logged %s" % [
		str(made), round_trip, live, s.live, str(hashed), pattern, shrunk, str(apart), load_state, save_keys,
		str(load_hash), ticked, masked, str(released), str(counter.lines)]
	return {"name": TEST_NAME, "pass": ok, "msg": msg}


static func _save_difference(expected: Dictionary, got: Dictionary) -> String:
	## "" when the two saves hold the same keys with equal values, else the
	## first key (in expected's order, then got's) that is missing or
	## differs.
	for key: String in expected:
		if not got.has(key):
			return "%s is missing" % key
		if got[key] != expected[key]:
			return "%s differs" % key
	for key: String in got:
		if not expected.has(key):
			return "%s is not in the twin's save" % key
	return ""
