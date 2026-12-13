extends SceneTree
## Windowed probe of a graphics device that fails a wait (liquids plan, the
## safety item's part 2; rulings R124, R131 and R140): what the device
## hands back for a buffer when a dispatch outlasts the driver's wait, and
## what the GPU liquid solver makes of it. Run by hand, on Metal and on
## Vulkan; not a unit test and in no runner: it stalls the device for
## seconds, for every process on the machine. It quits 0 whatever it
## finds: what it prints is a record (tests/perf/liquids/REPORT.md, the
## section "A device that fails a wait"), not a verdict.
## Usage (a window opens; about three quarters of a minute):
##   godot --path . --script tests/perf/liquids/device_stall/stall_probe.gd
##   godot --path . --rendering-driver vulkan --script tests/perf/liquids/device_stall/stall_probe.gd
## With `-- --only=raw`, `-- --only=tick` or `-- --only=waiting` one of
## the parts 1, 2 and 4 runs; with `-- --refused` part 3 runs behind the
## first two (below: it breaks the device's own rule on purpose).
## Headless there is no device and the probe prints one SKIP line.
##
## The stall (_record_spin). A stage of the probe's own (SPIN_STAGE), one
## invocation that walks a count of steps of an integer chain it cannot
## fold and counts itself done, compiled on the solver's own device and
## recorded in front of the solver's dispatches, a compute list a pass,
## all of them in the one submit the solver then makes. A pass is about
## PASS_MS long (_calibrate) and the stall is as many passes as its length
## asks, so that no single dispatch is long: the driver's wait is for the
## submit, whatever it holds, and a stall made of short passes leaves the
## machine's other work its turns. It does not lean on the solver's merge
## (Task 21b's first sighting was a merge's search over 4096 particles of
## one cell, about a second a dispatch): any work that outlasts the wait
## does.
##
## The scene. The golden scene (LiquidTestHelpers.golden_setup: the 16x12
## cauldron under the spigot) run to the hash point of tick START_TICKS
## on the twin and loaded onto a device (LiquidTestHelpers.loaded), then
## one tick on both with no stall, whose hashes must be equal.
##
## Part 1, raw (_raw). The twin runs the tick's twelve substeps. On the
## device a free word of the readback buffer's header is marked, in a
## submit of its own that is waited for (READBACK_MARK_WORD: the substeps
## do not write that buffer, so a read of it behind the stall could not
## otherwise be told from the read made of it before; and the stalled
## submit itself still does not write it). Then the spin of RAW_STALL_MS
## is recorded and the solver's call of twelve substeps behind it, one
## submit and no wait, and, timed from that submit and with every line
## the engine logs:
##   - the wait (LiquidGpuFrame.settle, the device's sync);
##   - a read of each of the readback buffer, the scalars, the driver's
##     words and the particle buffer, taken from the device itself
##     (RenderingDevice.buffer_get_data on the frame's buffers, behind the
##     frame, so that the bytes are the device's whatever the frame would
##     make of them): the size, and whether the bytes are all zeros, the
##     words the buffer held before the stalled submit (what a read made
##     before it brought), the words it holds after it, or a part of each;
##   - the scalars read through the frame (LiquidGpuFrame.read: the
##     frame's own plain read, with the word chosen for it), still while
##     the device is out: whether the frame believes it, and what it
##     says of it when it does not (failed_read);
##   - a buffer_update of a word of the probe's own buffer;
##   - reads of the probe's own words until they are the stall's last
##     (the device is back), then a submit and a wait of nothing, the four
##     reads twice more, whether the update took, and the device's state
##     against the twin's (LiquidParity.compare).
## Part 2, a tick (_tick). The twin runs the next tick's boundary
## (CellTick.run_tick); a copy of its solver that made the readback and
## nothing else is kept beside it. On the device the spin of
## TICK_STALL_MS is recorded and CellTick.run_tick called: its readback's
## dispatches go into the one submit behind the spin, and its read meets
## the failed wait. Printed: how long the tick held the main thread, the
## reads it made, what the engine and the solver logged, the tick's
## messages, the world's water before and after against the twin's, and
## the solver's word on itself (LiquidSolver.lost). Then, the device
## back: the readback buffer as the device holds it, its header and
## whether it unpacks to the twin's readback (whether a readback built
## behind a failed wait is still there to be read late), whether the
## frame believes a read of it made now (LiquidGpuFrame.read_bytes: the
## word of the build is awaited until a read brings it; when the tick
## ran and took its readback no build is awaited, and a dispatch of the
## frame's own stamps a word in the header for the read, the one word by
## which the bytes then differ from the device's), and the device's state against
## the twin's, after the readback alone and after the whole tick. Until
## ruling R140 the solver believed what it read: this part's first
## record (REPORT.md) is a world whose water went from 2_621_440 quanta
## to 0 with no line of the solver's logged.
##
## Part 3, a read the driver refuses (_refused; only with `-- --refused`:
## it breaks the device's own rule, that nothing is asked of it between a
## submit and its wait, which no door of LiquidGpuFrame allows; a driver
## may answer it worse than the two this was run on). The first run of
## this probe on Vulkan made such a read by its own fault, and it came
## back at its full size as the words of the read before it: a failed
## read that is not zeros. The part makes it on purpose: a read of the
## readback buffer's first words, a submit with no wait, then a word
## written to the probe's own buffer and that buffer read, as the frame
## read until ruling R154 (the word written first, then the read through
## it; the frame's word is now stamped by a dispatch, and the part keeps
## the write: what it records is the driver's answer to a read it
## refuses); printed, what the read brought beside the words of the read
## before and the buffer's own, what the engine logged, and what the
## frame's check says of it (LiquidGpuFrame.seal_fault with the word
## written).
##
## Part 4, a write that waits (_waiting; ruling R154 of 2026-11-15; the
## source review of the safety item's part 2, its Important 1). The engine
## keeps the bytes of a write on a staging block until the device copies
## them, and takes a wait that gave up for a frame that ended: the next
## write staged then lies on the block's first bytes again. Three stalls,
## each on a device of its own:
##   a. the device alone (_waiting_raw): the stall's passes on a buffer A
##      and, behind them in the same submit, a write of A's word 3; the
##      wait; then a word written to a buffer B that nothing uses, and B
##      read; the device back: what A's word 3 holds, the word written
##      for it or the word written for B after the wait gave up;
##   b. the one write allowed behind what is out, and the reads made
##      meanwhile (_waiting_upload): on an 8x8 pool a stall that binds
##      the scalars' buffer, so that the solver's work waits behind it,
##      submitted by itself; then a state with three particles goes up
##      (LiquidGpuSolver.upload_state: its writes are staged behind the
##      wait that gave up, which an upload may); then the solver's plain
##      read of the driver's words, twice, while the device is out; the
##      device back: the particle buffer's first words against the words
##      uploaded, and the device's state against the state uploaded;
##   c. a write behind a wait that gave up (_waiting_apply): the same
##      stall submitted by itself, then an apply whose spigot event is
##      on, and the same two reads: whether the apply staged anything
##      (the proofs the frame asked, the dispatches recorded), the
##      solver's word on itself, the event's seven words as the device
##      holds them against the words the apply would write, and the
##      device's state against the twin's after the same apply and
##      before it.
## Until ruling R154 a plain read wrote the word chosen for it to the
## buffer before it read (a staged write), and an apply staged its
## writes whatever the wait before them had said: this part's first
## record (REPORT.md), taken on the frame as it then was, is a word of a
## read standing where the upload's first word, and the event's first
## word, were written. Since the ruling a read's word is stamped by a
## dispatch and stages nothing, so b's upload arrives as written
## whatever is read meanwhile; and a write behind a wait of half a
## second or more asks a proof first, so c's apply, refused it, stages
## nothing and loses the solver. A write staged in the stall's own
## submit does not wait on Metal (the part's first two runs: an apply
## recorded behind a stall that bound the scalars, read only and then
## as a writer, in one submit, had its event taken at once): what waits
## is a submit behind a submit. On a driver whose waits do not give up
## (Vulkan here) the stall is waited out in full: the upload and the
## apply both go up behind it, each as written.

const L := preload("res://tests/unit/liquid_test_helpers.gd")
const H := preload("res://tests/unit/cell_test_helpers.gd")

## The probe's stage: turns[0] steps of a chain, the word it ends on in
## turns[1], one more pass counted in turns[2]; turns[3] is never written
## by it (the buffer_update's word).
const SPIN_STAGE := """#[compute]
#version 450

layout(local_size_x = 1, local_size_y = 1, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict buffer Turns { int turns[]; };

void main() {
    uint n = uint(turns[0]);
    uint x = uint(turns[1]);
    for (uint i = 0u; i < n; i++) {
        x = x * 1664525u + 1013904223u;
        x ^= x >> 15;
    }
    turns[1] = int(x);
    turns[2] = turns[2] + 1;
}
"""
const SPIN_WORDS := 4
const T_STEPS := 0
const T_DONE := 2
const T_MARK := 3
## The same spin with a second buffer bound read only and read once, so
## that the binding is kept: the solver's scalars in part 4, by which a
## submit of the solver's is held behind the stall's.
const SPIN_OVER := """#[compute]
#version 450

layout(local_size_x = 1, local_size_y = 1, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict buffer Turns { int turns[]; };
layout(set = 0, binding = 1, std430) restrict readonly buffer Other { int other[]; };

void main() {
    uint n = uint(turns[0]);
    uint x = uint(turns[1]) + uint(other[1] & 1);
    for (uint i = 0u; i < n; i++) {
        x = x * 1664525u + 1013904223u;
        x ^= x >> 15;
    }
    turns[1] = int(x);
    turns[2] = turns[2] + 1;
}
"""
## The word the buffer_update writes.
const MARK := 20261112
## The free word of the readback buffer's header that part 1 marks in
## front of its stall (no stage writes the header's words 10 to 15), and
## the word it writes there; the part lays the word back at 0 when it ends.
const READBACK_MARK_WORD := 15
const READBACK_MARK := 1_234_567
## The length of one pass of the spin, the bounds a calibrated pass must
## lie in, and the steps the calibration starts from and may reach.
const PASS_MS := 80.0
const PASS_MIN_MS := 40.0
const PASS_MAX_MS := 160.0
const FIRST_STEPS := 1 << 22
const MOST_STEPS := 1 << 30
## The most the steps of a pass grow or shrink by between two calibration
## passes, so that no pass of the calibration is itself a stall.
const STEP_FACTOR := 16.0
const CALIBRATION_ROUNDS := 8
## The stall of part 1: the wait and five reads (the four taken from the
## device and the frame's own), a second each on a driver whose wait gives
## up after one, and a margin. The stall of part 2: the wait, the
## readback's read, the driver's words and the scalars, and a margin: long
## enough that a solver which believes what it reads takes a live count of
## 0 from the scalars. The stalls of part 4: the wait and a read for a;
## the upload's wait and two reads for b; the wait, the proofs an apply
## may ask for and two reads for c; and a margin each.
const RAW_STALL_MS := 6800.0
const TICK_STALL_MS := 4600.0
const WAITING_RAW_STALL_MS := 3500.0
const WAITING_UPLOAD_STALL_MS := 4500.0
const WAITING_BEHIND_STALL_MS := 6500.0
## Part 4a's two words: the one written behind the stall and the one
## written after the wait gave up.
const WAITING_MARK := 286331153
const WAITING_LATER := 7001
## Part 4b's particles: three of water in one open cell of the 8x8 pool.
const WAITING_CELL := 10
const WAITING_PARTICLES := 3
## Part 4c's spigot event, on, at a place and a rate of its own: the
## seven words an apply writes to the device's scalars, from the scalars'
## word LiquidGpuFrame.SCALARS.size() on.
const WAITING_X_Q := 100_000
const WAITING_Y_Q := 100_000
const WAITING_VEL_Y_Q := 1000
const WAITING_RATE_Q := 4096
## The ticks the scene is run before the device takes it over.
const START_TICKS := 5
## The reads of the probe's own words while it waits for the device, at
## most; a read waits as long as the driver does.
const POLLS := 40
const FRAME_MEMBER := "_frame"
const DEVICE_MEMBER := "_rd"
const BUFFERS_MEMBER := "_buf"
## The word part 3 writes before its read: the probe's own, any word the
## buffer does not hold (the frame's own words are the spread row's,
## LiquidGpuFrame.nonce_after).
const REFUSED_WORD := 7777
## The bytes part 3 reads of the readback buffer first.
const REFUSED_FIRST_BYTES := 64

var _started := false
var _counter := ErrorCounter.new()
var _rd: RenderingDevice = null
var _buf: Dictionary = {}
var _spin: Dictionary = {}
var _steps := FIRST_STEPS
var _pass_ms := 0.0
## The passes the spin has been asked for since it was made.
var _asked := 0
## The submit the times of a part are counted from.
var _t0 := 0


func _process(_delta: float) -> bool:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh (CLAUDE.md, Key Commands): under a debugger (-d) a script error with no terminal aborts the engine.")
		quit(2)
		return true
	if _started:
		return false
	_started = true
	_run()
	return false


func _run() -> void:
	## The probe's course; quits when done.
	print("=== liquids safety probe: a device that fails a wait ===")
	_print_env()
	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.substr(7)
			print("ONLY the part `%s`" % only)
	if not LiquidParity.device_or_skip().is_empty():
		print("SKIP: no local RenderingDevice (a headless run, or a machine without one); run windowed: godot --path . --script tests/perf/liquids/device_stall/stall_probe.gd")
		quit(0)
		return
	OS.add_logger(_counter)
	var t := L.golden_setup()
	L.run_to_hash_point(t, START_TICKS)
	var gpu := LiquidGpuSolver.new()
	var g := L.loaded(t, "", null, gpu)
	if not gpu.available():
		print("the solver has no device after setup: nothing is probed")
		OS.remove_logger(_counter)
		quit(0)
		return
	var frame: LiquidGpuFrame = gpu.get(FRAME_MEMBER)
	_rd = frame.get(DEVICE_MEMBER)
	_buf = frame.get(BUFFERS_MEMBER)
	print("local RenderingDevice: device '%s' | vendor '%s'" % [_rd.get_device_name(), _rd.get_device_vendor_name()])
	t.run_substeps()
	t.run_tick()
	g.run_substeps()
	g.run_tick()
	var twin_hash := t.state_hash()
	var device_hash := g.state_hash()
	print("the scene: the golden scene at the hash point of tick %d, loaded onto the device; one tick more on both with no stall: the twin's hash %d, the device's %d (%s); %d particles; %d line(s) logged" % [
		START_TICKS, twin_hash, device_hash, "equal" if twin_hash == device_hash else "DIFFERENT", gpu.live_count(), _counter.count()])
	if not _make_spin():
		print("the spin could not be made or does not spin: nothing is probed")
	else:
		if only == "" or only == "raw":
			_raw(t, g, gpu, frame)
		if only == "" or only == "tick":
			_tick(t, g, gpu)
		if OS.get_cmdline_user_args().has("--refused"):
			_refused(frame)
		if only == "" or only == "waiting":
			_waiting()
	if not _spin.is_empty():
		LiquidParity.free_text_stage(_rd, _spin)
	gpu.cleanup()
	OS.remove_logger(_counter)
	print("=== done (load %s) ===" % TestLiquidParityTick.load_average())
	quit(0)


func _print_env() -> void:
	## The machine, the engine and the driver, for the record.
	var version := Engine.get_version_info()
	print("Godot %s | debug build %s | %s %s | %s | rendering method '%s' driver '%s' | load %s" % [version["string"], str(OS.is_debug_build()),
		OS.get_name(), OS.get_version(), OS.get_processor_name(), RenderingServer.get_current_rendering_method(),
		RenderingServer.get_current_rendering_driver_name(), TestLiquidParityTick.load_average()])
	print("command line args: %s" % " ".join(OS.get_cmdline_args()))


func _make_spin() -> bool:
	## Compiles the spin on the solver's device and calibrates a pass
	## (_calibrate). False when the stage cannot be made or a pass cannot be
	## brought between PASS_MIN_MS and PASS_MAX_MS.
	var sizes: Array[int] = [SPIN_WORDS]
	_spin = LiquidParity.text_stage(_rd, "stall_spin", SPIN_STAGE, sizes)
	if _spin.is_empty():
		return false
	return _calibrate()


func _set_steps(steps: int) -> void:
	## The steps a pass of the spin walks, written to the spin's own buffer.
	var buffers: Array[RID] = _spin["buffers"]
	_rd.buffer_update(buffers[0], T_STEPS * 4, 4, PackedInt32Array([steps]).to_byte_array())


func _record_spin(passes: int) -> void:
	## Records `passes` passes of the spin, a compute list each, behind
	## whatever is recorded and before whatever is recorded next; the
	## caller's submit, or the solver's, sends them.
	for _n in range(passes):
		var list := _rd.compute_list_begin()
		_rd.compute_list_bind_compute_pipeline(list, _spin["pipeline"])
		_rd.compute_list_bind_uniform_set(list, _spin["uniform_set"], 0)
		_rd.compute_list_dispatch(list, 1, 1, 1)
		_rd.compute_list_end()
	_asked += passes


func _spin_words() -> PackedInt32Array:
	## The spin's own words as the device hands them.
	var buffers: Array[RID] = _spin["buffers"]
	return _rd.buffer_get_data(buffers[0], 0, SPIN_WORDS * 4).to_int32_array()


func _calibrate() -> bool:
	## Brings one pass of the spin to about PASS_MS: a pass alone,
	## submitted and waited for, timed, and the steps scaled by what it
	## took, until two passes in a row lie between the bounds.
	var good := 0
	for attempt in range(CALIBRATION_ROUNDS):
		_set_steps(_steps)
		_record_spin(1)
		var began := Time.get_ticks_usec()
		_rd.submit()
		_rd.sync()
		_pass_ms = float(Time.get_ticks_usec() - began) / 1000.0
		print("calibration %d: a pass of %d steps took %.1f ms" % [attempt, _steps, _pass_ms])
		if _pass_ms >= PASS_MIN_MS and _pass_ms <= PASS_MAX_MS:
			good += 1
			if good == 2:
				var words := _spin_words()
				print("the spin: a pass of %d steps, %.1f ms; its words read %s after %d pass(es)" % [_steps, _pass_ms, str(words), _asked])
				return words.size() == SPIN_WORDS and words[T_DONE] == _asked
			continue
		good = 0
		_steps = clampi(int(float(_steps) * clampf(PASS_MS / maxf(_pass_ms, 0.05), 1.0 / STEP_FACTOR, STEP_FACTOR)), 1 << 12, MOST_STEPS)
	return false


func _ms() -> float:
	## Milliseconds since the part's submit.
	return float(Time.get_ticks_usec() - _t0) / 1000.0


func _said(from: int) -> String:
	## What the engine and the solver logged from the line `from` on: the
	## count and the lines that differ, each once.
	var lines := _counter.logged(from)
	if lines.is_empty():
		return "nothing logged"
	var seen := PackedStringArray()
	for line in lines:
		if not seen.has(line):
			seen.append(line)
	return "%d line(s) logged: %s" % [lines.size(), " | ".join(seen).left(900)]


static func _zeros(bytes: PackedByteArray) -> bool:
	## Whether every byte is 0.
	return bytes.count(0) == bytes.size()


static func _kind(bytes: PackedByteArray, before: PackedByteArray, after: PackedByteArray) -> String:
	## What a read holds, against the words its buffer held before the
	## stalled submit and the words it holds after it: its size, and all
	## zeros, the one, the other, or the count of words of each.
	var said := "%d bytes" % bytes.size()
	if bytes.is_empty():
		return said
	if _zeros(bytes):
		return said + ", ALL ZEROS" + (" (as the buffer itself holds)" if _zeros(after) else "")
	if bytes == after and bytes == before:
		return said + ", the buffer's words (the stalled submit does not write this buffer)"
	if bytes == after:
		return said + ", the words after the stalled submit"
	if bytes == before:
		return said + ", STALE: the words before the stalled submit, what the read made before it brought"
	var zero := 0
	var as_before := 0
	var as_after := 0
	var other := 0
	for at in range(0, bytes.size() - 3, 4):
		var word := bytes.decode_s32(at)
		var was := before.decode_s32(at) if at + 4 <= before.size() else 0
		var now := after.decode_s32(at) if at + 4 <= after.size() else 0
		if word == now:
			as_after += 1
		elif word == was:
			as_before += 1
		elif word == 0:
			zero += 1
		else:
			other += 1
	return said + ", A PART OF EACH: %d word(s) as after the stalled submit, %d as before it and not as after, %d zero and neither, %d other" % [
		as_after, as_before, zero, other]


func _device_reads(sizes: Dictionary) -> Dictionary:
	## One read of each buffer of `sizes` (name -> bytes) from the device
	## itself, each timed and printed with what was logged; returns the
	## bytes by name.
	var got := {}
	for buffer_name: String in sizes:
		var from := _counter.count()
		var began := _ms()
		var size: int = sizes[buffer_name]
		var bytes := _rd.buffer_get_data(_buf[buffer_name], 0, size)
		got[buffer_name] = bytes
		print("  %8.0f ms  read of `%s`, %d bytes asked: returned after %.0f ms with %d bytes, %s; %s" % [began, buffer_name, size, _ms() - began,
			bytes.size(), "all zeros" if _zeros(bytes) else "words", _said(from)])
	return got


func _await_device() -> bool:
	## Reads the spin's own words until they are the stall's last (its
	## steps and every pass asked for done): the device is back. Each read
	## is printed. False when POLLS reads did not see it.
	for poll in range(POLLS):
		var from := _counter.count()
		var began := _ms()
		var words := _spin_words()
		var back := words.size() == SPIN_WORDS and words[T_STEPS] == _steps and words[T_DONE] == _asked
		print("  %8.0f ms  read %d of the spin's own words: returned after %.0f ms with %s (%d pass(es) asked)%s; %s" % [began, poll, _ms() - began,
			str(words), _asked, ": THE DEVICE IS BACK" if back else "", _said(from)])
		if back:
			return true
	return false


func _raw(t: CellTick, g: CellTick, gpu: LiquidGpuSolver, frame: LiquidGpuFrame) -> void:
	## Part 1 (the header).
	var twin := t.solver as LiquidTwinSolver
	var cells := frame.grid_cells()
	var sizes := {
		LiquidGpuFrame.READBACK: LiquidReadbackLayout.read_words(cells) * 4,
		LiquidGpuFrame.SCALARS_BUFFER: LiquidGpuFrame.SCALAR_WORDS * 4,
		LiquidGpuFrame.DRIVER: LiquidSubstepDriver.WORDS * 4,
		LiquidGpuFrame.PARTICLES: frame.particle_slots() * LiquidConstants.PARTICLE_WORDS * 4,
	}
	var passes := ceili(RAW_STALL_MS / _pass_ms)
	print("--- 1: a wait that fails and every read after it, taken from the device itself: a stall of %d passes, about %.0f ms, in front of a call of twelve substeps ---" % [
		passes, float(passes) * _pass_ms])
	frame.settle()
	_t0 = Time.get_ticks_usec()
	print("  with no stall:")
	var before := _device_reads(sizes)
	t.run_substeps()
	var from := _counter.count()
	frame.write(LiquidGpuFrame.READBACK, PackedInt32Array([READBACK_MARK]), READBACK_MARK_WORD)
	frame.submit()
	frame.settle()
	_record_spin(passes)
	g.run_substeps()
	_t0 = Time.get_ticks_usec()
	print("  the readback buffer's word %d is marked %d in a submit of its own, waited for; then the stall and the call are submitted (%s):" % [
		READBACK_MARK_WORD, READBACK_MARK, _said(from)])
	from = _counter.count()
	frame.settle()
	print("  %8.0f ms  the wait for the submit (LiquidGpuFrame.settle, the device's sync) returned; %s" % [_ms(), _said(from)])
	var during := _device_reads(sizes)
	from = _counter.count()
	var began := _ms()
	var through := frame.read(LiquidGpuFrame.SCALARS_BUFFER, LiquidGpuFrame.SCALAR_WORDS)
	print("  %8.0f ms  the scalars read through the frame (LiquidGpuFrame.read, its own plain read): returned after %.0f ms with %d word(s): %s; failed_read() `%s`; %s" % [
		began, _ms() - began, through.size(), "BELIEVED" if through.size() == LiquidGpuFrame.SCALAR_WORDS else "refused", frame.failed_read(), _said(from)])
	from = _counter.count()
	began = _ms()
	var buffers: Array[RID] = _spin["buffers"]
	var err := _rd.buffer_update(buffers[0], T_MARK * 4, 4, PackedInt32Array([MARK]).to_byte_array())
	print("  %8.0f ms  buffer_update of one word of the probe's own buffer: returned %s after %.0f ms; %s" % [began, error_string(err), _ms() - began, _said(from)])
	var back := _await_device()
	if not back:
		print("  the device did not come back within %d reads: the part ends here" % POLLS)
		return
	from = _counter.count()
	began = _ms()
	_rd.submit()
	_rd.sync()
	print("  %8.0f ms  a submit of nothing and its wait, the device back: returned after %.1f ms; %s" % [began, _ms() - began, _said(from)])
	print("  the device back, the same reads:")
	var after := _device_reads(sizes)
	print("  and again:")
	var again := _device_reads(sizes)
	var mark := _spin_words()
	print("  the buffer_update made while the device was out: the word reads %d, %s" % [mark[T_MARK], "it took" if mark[T_MARK] == MARK else "IT DID NOT TAKE"])
	for buffer_name: String in sizes:
		var held_before: PackedByteArray = before[buffer_name]
		var held_after: PackedByteArray = after[buffer_name]
		var held_again: PackedByteArray = again[buffer_name]
		var held_during: PackedByteArray = during[buffer_name]
		print("  `%s`: the read behind the failed wait: %s; the device back: %s; the two reads then are %s" % [buffer_name,
			_kind(held_during, held_before, held_after), _kind(held_after, held_before, held_after),
			"equal" if held_after == held_again else "DIFFERENT"])
	if through.size() == LiquidGpuFrame.SCALAR_WORDS:
		var scalars_after: PackedByteArray = after[LiquidGpuFrame.SCALARS_BUFFER]
		var scalars_before: PackedByteArray = before[LiquidGpuFrame.SCALARS_BUFFER]
		print("  the scalars the frame believed behind the failed wait: %s" % _kind(through.to_byte_array(), scalars_before, scalars_after))
	var marked: PackedByteArray = after[LiquidGpuFrame.READBACK]
	print("  the readback buffer's mark, the device back: its word %d reads %d (%s)" % [READBACK_MARK_WORD, marked.decode_s32(READBACK_MARK_WORD * 4),
		"the mark took" if marked.decode_s32(READBACK_MARK_WORD * 4) == READBACK_MARK else "THE MARK DID NOT TAKE"])
	frame.write(LiquidGpuFrame.READBACK, PackedInt32Array([0]), READBACK_MARK_WORD)
	from = _counter.count()
	var difference := LiquidParity.compare(twin.state, gpu.download_state())
	print("  the device's state against the twin's after the same twelve substeps: %s; %s" % [difference, _said(from)])


func _water(world: CellWorld) -> int:
	## The world's water, in quanta.
	return H.total_amount(world, H.WATER)


func _tick(t: CellTick, g: CellTick, gpu: LiquidGpuSolver) -> void:
	## Part 2 (the header).
	var twin := t.solver as LiquidTwinSolver
	var frame: LiquidGpuFrame = gpu.get(FRAME_MEMBER)
	var cells := frame.grid_cells()
	var passes := ceili(TICK_STALL_MS / _pass_ms)
	print("--- 2: a tick whose readback meets the failed wait: a stall of %d passes, about %.0f ms, in front of the tick's boundary ---" % [
		passes, float(passes) * _pass_ms])
	if t.tick_index != g.tick_index:
		print("  the two ticks stand at %d and %d: the part is not run" % [t.tick_index, g.tick_index])
		return
	if LiquidParity.compare(twin.state, gpu.download_state()) != "equal":
		print("  the device's state is not the twin's before the part: it is not run")
		return
	var alone := LiquidParity.twin_copy(twin)
	alone.set(LiquidParity.TWIN_SPAWNS_TAKEN, twin.get(LiquidParity.TWIN_SPAWNS_TAKEN))
	var wanted := alone.readback()
	var water_before := _water(g.world)
	var world_before := g.world.state_hash()
	var index_before := g.tick_index
	t.run_tick()
	var from := _counter.count()
	var reads := gpu.device_reads()
	_record_spin(passes)
	_t0 = Time.get_ticks_usec()
	g.run_tick()
	var took := _ms()
	print("  CellTick.run_tick on the device returned after %.0f ms; it made %d read(s) of the device; %s" % [took, gpu.device_reads() - reads, _said(from)])
	print("  the tick's messages: %s" % str(g.messages))
	print("  tick_index %d before, %d after (the twin's %d); the world's hash %s by the call" % [index_before, g.tick_index, t.tick_index,
		"UNCHANGED" if g.world.state_hash() == world_before else "changed"])
	print("  the world's water: %d quanta before the tick, %d after it; the twin's after its tick: %d" % [water_before, _water(g.world), _water(t.world)])
	print("  the solver's word on itself (LiquidSolver.lost): `%s`" % gpu.lost())
	frame.settle()
	var back := _await_device()
	if not back:
		print("  the device did not come back within %d reads: the part ends here" % POLLS)
		return
	from = _counter.count()
	var bytes := _rd.buffer_get_data(_buf[LiquidGpuFrame.READBACK], 0, LiquidReadbackLayout.read_words(cells) * 4)
	var header := bytes.slice(0, LiquidReadbackLayout.RB_HEADER_WORDS * 4).to_int32_array()
	print("  the device back, the readback buffer as it holds it: %d bytes, its header %s" % [bytes.size(), str(header)])
	if bytes.size() == LiquidReadbackLayout.read_words(cells) * 4 and LiquidReadbackLayout.is_whole(bytes):
		var held := LiquidReadbackLayout.unpack(bytes, frame.grid_width(), frame.grid_height(), frame.particle_slots())
		print("  unpacked, against the readback the twin built at this boundary: %s" % LiquidParity.compare_readbacks(wanted, held))
	else:
		print("  it is not whole: not unpacked")
	var again := frame.read_bytes(LiquidGpuFrame.READBACK, LiquidReadbackLayout.read_words(cells))
	var held := "NOT the device's own"
	if again == bytes:
		held = "equal to the device's own"
	elif again.size() == bytes.size():
		var but_seal := again.duplicate()
		but_seal.encode_s32(LiquidReadbackLayout.RB_NONCE * 4, bytes.decode_s32(LiquidReadbackLayout.RB_NONCE * 4))
		if but_seal == bytes:
			held = "the device's own but for the seal's word, which the frame's own dispatch stamped for this read (no build is awaited: the tick took its readback)"
	print("  the same buffer read through the frame (LiquidGpuFrame.read_bytes): %d bytes believed, %s; %s" % [again.size(), held, _said(from)])
	var state := gpu.download_state()
	print("  the device's state against the twin's after the readback alone (nothing written back, no apply): %s" % LiquidParity.compare(alone.state, state))
	print("  the device's state against the twin's after its whole tick: %s; %s" % [LiquidParity.compare(twin.state, state), _said(from)])
	print("  the device holds %d particles, the twin %d" % [-1 if state == null else state.live, twin.state.live])


func _refused(frame: LiquidGpuFrame) -> void:
	## Part 3 (the header): on request alone.
	print("--- 3: a read the driver refuses: made between a submit and its wait, against the device's own rule ---")
	frame.settle()
	var buffers: Array[RID] = _spin["buffers"]
	var own := _spin_words()
	var first := _rd.buffer_get_data(_buf[LiquidGpuFrame.READBACK], 0, REFUSED_FIRST_BYTES)
	print("  the read before: the readback buffer's first %d bytes, %s; the probe's own buffer holds %s" % [first.size(),
		str(first.slice(0, SPIN_WORDS * 4).to_int32_array()), str(own)])
	var from := _counter.count()
	_rd.submit()
	var err := _rd.buffer_update(buffers[0], T_MARK * 4, 4, PackedInt32Array([REFUSED_WORD]).to_byte_array())
	var bytes := _rd.buffer_get_data(buffers[0], 0, SPIN_WORDS * 4)
	_rd.sync()
	var words := bytes.to_int32_array()
	var kind := "something else"
	if words == own:
		kind = "the buffer's words with no word written (the write did not take)"
	elif words.slice(0, T_MARK) == own.slice(0, T_MARK) and words.size() == SPIN_WORDS and words[T_MARK] == REFUSED_WORD:
		kind = "the buffer's words with the word written: the device's answer"
	elif bytes == first.slice(0, SPIN_WORDS * 4):
		kind = "THE WORDS OF THE READ BEFORE"
	elif _zeros(bytes):
		kind = "ALL ZEROS"
	print("  a word written (buffer_update returned %s) and the buffer read, with a submit out and no wait: %d bytes, %s: %s; %s" % [error_string(err),
		bytes.size(), str(words), kind, _said(from)])
	var fault := LiquidGpuFrame.seal_fault(bytes, SPIN_WORDS, T_MARK, REFUSED_WORD)
	print("  the frame's check of that read (seal_fault, the word %d chosen): %s" % [REFUSED_WORD, "believed" if fault == "" else "REFUSED: " + fault])
	from = _counter.count()
	print("  the wait taken, the buffer read again: %s; %s" % [str(_spin_words()), _said(from)])


func _buffer_of(rd: RenderingDevice, words: int) -> RID:
	## A storage buffer of `words` int32 words on rd, all zero.
	var zeros := PackedByteArray()
	zeros.resize(words * 4)
	zeros.fill(0)
	return rd.storage_buffer_create(zeros.size(), zeros)


func _stage_over(rd: RenderingDevice, stage_name: String, text: String, buffers: Array[RID]) -> Dictionary:
	## A stage compiled from its text on rd with the buffers given bound
	## at the bindings of set 0 in their order: {"shader", "pipeline",
	## "uniform_set"}; {} when the text does not compile.
	var shader := LiquidShaders.compile_stage(rd, stage_name, text)
	if not shader.is_valid():
		return {}
	var uniforms: Array[RDUniform] = []
	for binding in range(buffers.size()):
		var uniform := RDUniform.new()
		uniform.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
		uniform.binding = binding
		uniform.add_id(buffers[binding])
		uniforms.append(uniform)
	return {"shader": shader, "pipeline": rd.compute_pipeline_create(shader), "uniform_set": rd.uniform_set_create(uniforms, shader, 0)}


func _free_stage(rd: RenderingDevice, stage: Dictionary) -> void:
	## Frees what _stage_over made.
	rd.free_rid(stage["uniform_set"])
	rd.free_rid(stage["pipeline"])
	rd.free_rid(stage["shader"])


func _record_passes(rd: RenderingDevice, stage: Dictionary, passes: int) -> void:
	## Records `passes` dispatches of one group of the stage on rd, a
	## compute list each; the next submit sends them.
	for _n in range(passes):
		var list := rd.compute_list_begin()
		rd.compute_list_bind_compute_pipeline(list, stage["pipeline"])
		rd.compute_list_bind_uniform_set(list, stage["uniform_set"], 0)
		rd.compute_list_dispatch(list, 1, 1, 1)
		rd.compute_list_end()


func _words_of(rd: RenderingDevice, buffer: RID, words: int) -> PackedInt32Array:
	## The buffer's first `words` words as rd hands them.
	return rd.buffer_get_data(buffer, 0, words * 4).to_int32_array()


func _put(rd: RenderingDevice, buffer: RID, at: int, values: PackedInt32Array) -> Error:
	## Writes the words to the buffer from its word `at` on (a
	## buffer_update: the engine stages the bytes).
	return rd.buffer_update(buffer, at * 4, values.size() * 4, values.to_byte_array())


func _calibrate_on(rd: RenderingDevice, stage: Dictionary, own: RID) -> Array:
	## Brings one pass of the stage, whose steps are the first word of its
	## own buffer `own`, to about PASS_MS on rd, as _calibrate does: [the
	## steps, the milliseconds of a pass, the passes run]; the steps are 0
	## when no two passes in a row lay between the bounds.
	var steps := FIRST_STEPS
	var good := 0
	var ran := 0
	var pass_ms := 0.0
	for attempt in range(CALIBRATION_ROUNDS):
		_put(rd, own, T_STEPS, PackedInt32Array([steps]))
		_record_passes(rd, stage, 1)
		var began := Time.get_ticks_usec()
		rd.submit()
		rd.sync()
		ran += 1
		pass_ms = float(Time.get_ticks_usec() - began) / 1000.0
		print("  calibration %d: a pass of %d steps took %.1f ms" % [attempt, steps, pass_ms])
		if pass_ms >= PASS_MIN_MS and pass_ms <= PASS_MAX_MS:
			good += 1
			if good == 2:
				return [steps, pass_ms, ran]
			continue
		good = 0
		steps = clampi(int(float(steps) * clampf(PASS_MS / maxf(pass_ms, 0.05), 1.0 / STEP_FACTOR, STEP_FACTOR)), 1 << 12, MOST_STEPS)
	return [0, pass_ms, ran]


func _await_back(rd: RenderingDevice, own: RID, asked: int) -> bool:
	## Reads the stall's own words (taken from the device itself: nothing
	## is written for the read) until the passes asked for are done: the
	## device is back. Each read is printed. False when POLLS reads did not
	## see it.
	for poll in range(POLLS):
		var from := _counter.count()
		var began := _ms()
		var words := _words_of(rd, own, SPIN_WORDS)
		var back := words.size() == SPIN_WORDS and words[T_DONE] == asked
		print("  %8.0f ms  read %d of the stall's own words: returned after %.0f ms with %s (%d pass(es) asked)%s; %s" % [began, poll, _ms() - began,
			str(words), asked, ": THE DEVICE IS BACK" if back else "", _said(from)])
		if back:
			return true
	return false


func _waiting() -> void:
	## Part 4 (the header).
	_waiting_raw()
	_waiting_upload()
	_waiting_apply()


func _waiting_raw() -> void:
	## Part 4a (the header): a device of the probe's own.
	print("--- 4a: a write that waits behind a stall, and a write staged after the wait for it; a device of the probe's own ---")
	var rd := RenderingServer.create_local_rendering_device()
	if rd == null:
		print("  no device: the part is not run")
		return
	var a := _buffer_of(rd, SPIN_WORDS)
	var b := _buffer_of(rd, SPIN_WORDS)
	var bound: Array[RID] = [a]
	var spin := _stage_over(rd, "stall_spin_raw", SPIN_STAGE, bound)
	if spin.is_empty():
		print("  the stall's stage did not compile: the part is not run")
		rd.free()
		return
	var calibrated := _calibrate_on(rd, spin, a)
	var steps: int = calibrated[0]
	var pass_ms: float = calibrated[1]
	var ran: int = calibrated[2]
	if steps == 0:
		print("  the stall could not be calibrated: the part is not run")
	else:
		var passes := ceili(WAITING_RAW_STALL_MS / pass_ms)
		print("  before: A %s, B %s; the stall is %d passes of %.1f ms, about %.0f ms" % [str(_words_of(rd, a, SPIN_WORDS)), str(_words_of(rd, b, SPIN_WORDS)),
			passes, pass_ms, float(passes) * pass_ms])
		_record_passes(rd, spin, passes)
		var staged := _put(rd, a, T_MARK, PackedInt32Array([WAITING_MARK]))
		var from := _counter.count()
		_t0 = Time.get_ticks_usec()
		rd.submit()
		rd.sync()
		print("  %8.0f ms  one submit: the stall's passes on A and, behind them, A's word %d written %d (buffer_update %s); the wait for it returned; %s" % [
			_ms(), T_MARK, WAITING_MARK, error_string(staged), _said(from)])
		from = _counter.count()
		var began := _ms()
		var later := _put(rd, b, T_MARK, PackedInt32Array([WAITING_LATER]))
		var read := _words_of(rd, b, SPIN_WORDS)
		print("  %8.0f ms  B's word %d written %d (buffer_update %s) and B read: returned after %.0f ms with %s; %s" % [began, T_MARK, WAITING_LATER,
			error_string(later), _ms() - began, str(read), _said(from)])
		if not _await_back(rd, a, ran + passes):
			print("  the device did not come back within %d reads" % POLLS)
		var held_a := _words_of(rd, a, SPIN_WORDS)
		var held_b := _words_of(rd, b, SPIN_WORDS)
		var verdict := "something else"
		if held_a.size() == SPIN_WORDS and held_a[T_MARK] == WAITING_MARK:
			verdict = "the write arrived as written"
		elif held_a.size() == SPIN_WORDS and held_a[T_MARK] == WAITING_LATER:
			verdict = "NOT what was written: THE WORD WRITTEN FOR B AFTER THE WAIT (the bytes staged for A were replaced before the device took them)"
		print("  the device back: A %s, B %s" % [str(held_a), str(held_b)])
		print("  A's word %d, written %d behind the stall: reads %d: %s" % [T_MARK, WAITING_MARK, held_a[T_MARK] if held_a.size() == SPIN_WORDS else 0, verdict])
	_free_stage(rd, spin)
	rd.free_rid(a)
	rd.free_rid(b)
	rd.free()


func _event_on() -> Dictionary:
	## Part 4c's spigot event (WAITING_X_Q and its fellows).
	return {"on": true, "x_q": WAITING_X_Q, "y_q": WAITING_Y_Q, "vel_x_q": 0, "vel_y_q": WAITING_VEL_Y_Q, "substance": H.WATER, "rate_q": WAITING_RATE_Q}


func _stalled_pool(stall_ms: float) -> Dictionary:
	## An 8x8 pool for parts 4b and 4c: a solver stood where a fresh twin
	## stands, a stall's stage that binds its scalars compiled on its
	## device and calibrated, the stall's passes recorded and not yet
	## submitted. {"gpu", "twin", "frame", "rd", "own", "spin", "asked",
	## "scalars", "particles"}; {} when the part cannot run (it says why).
	var t := L.cauldron(8, 8)
	var twin := t.solver as LiquidTwinSolver
	var gpu := LiquidGpuSolver.new()
	gpu.setup(8, 8, t.props, t.run_seed)
	if not gpu.available():
		print("  the solver has no device after setup: the part is not run")
		return {}
	LiquidParity.stand_at(gpu, twin)
	gpu.settle()
	var frame: LiquidGpuFrame = gpu.get(FRAME_MEMBER)
	var rd: RenderingDevice = frame.get(DEVICE_MEMBER)
	var buffers: Dictionary = frame.get(BUFFERS_MEMBER)
	var scalars: RID = buffers[LiquidGpuFrame.SCALARS_BUFFER]
	var own := _buffer_of(rd, SPIN_WORDS)
	var bound: Array[RID] = [own, scalars]
	var spin := _stage_over(rd, "stall_spin_over", SPIN_OVER, bound)
	if spin.is_empty():
		print("  the stall's stage did not compile: the part is not run")
		rd.free_rid(own)
		gpu.cleanup()
		return {}
	var calibrated := _calibrate_on(rd, spin, own)
	var steps: int = calibrated[0]
	var pass_ms: float = calibrated[1]
	var ran: int = calibrated[2]
	if steps == 0:
		print("  the stall could not be calibrated: the part is not run")
		_free_stage(rd, spin)
		rd.free_rid(own)
		gpu.cleanup()
		return {}
	var passes := ceili(stall_ms / pass_ms)
	print("  the stall is %d passes of %.1f ms, about %.0f ms" % [passes, pass_ms, float(passes) * pass_ms])
	_record_passes(rd, spin, passes)
	return {"gpu": gpu, "twin": twin, "frame": frame, "rd": rd, "own": own, "spin": spin, "asked": ran + passes, "scalars": scalars,
		"particles": buffers[LiquidGpuFrame.PARTICLES]}


func _reads_while_out(gpu: LiquidGpuSolver) -> void:
	## The solver's plain read of the driver's words, twice, each printed.
	for n in range(2):
		var from := _counter.count()
		var began := _ms()
		var words := gpu.driver_words()
		print("  %8.0f ms  driver_words() %d (the solver's plain read, its word stamped by a dispatch) returned after %.0f ms with %s; lost `%s`; %s" % [began, n,
			_ms() - began, str(words), gpu.lost(), _said(from)])


func _end_stalled_pool(pool: Dictionary) -> void:
	## Frees what _stalled_pool made.
	var rd: RenderingDevice = pool["rd"]
	var gpu: LiquidGpuSolver = pool["gpu"]
	_free_stage(rd, pool["spin"])
	rd.free_rid(pool["own"])
	gpu.cleanup()


func _waiting_upload() -> void:
	## Part 4b (the header).
	print("--- 4b: the one write allowed behind what is out: the stall submitted, then a state uploaded, then the solver's plain read twice; an 8x8 pool ---")
	var pool := _stalled_pool(WAITING_UPLOAD_STALL_MS)
	if pool.is_empty():
		return
	var gpu: LiquidGpuSolver = pool["gpu"]
	var frame: LiquidGpuFrame = pool["frame"]
	var rd: RenderingDevice = pool["rd"]
	var up := LiquidApplyStates.blank(8, 8)
	for _n in range(WAITING_PARTICLES):
		LiquidApplyStates.put(up, WAITING_CELL, H.WATER, LiquidConstants.KIND_LIQUID, 1000, 10)
	var first := up.particles.slice(0, SPIN_WORDS)
	print("  the state to upload holds %d particles; its particle buffer's first words: %s" % [up.live, str(first)])
	var from := _counter.count()
	_t0 = Time.get_ticks_usec()
	frame.submit()
	var began := _ms()
	gpu.upload_state(up)
	print("  %8.0f ms  upload_state returned after %.0f ms; the frame asked %d proof(s); lost `%s`; %s" % [began, _ms() - began, frame.proofs(), gpu.lost(), _said(from)])
	_reads_while_out(gpu)
	frame.settle()
	if not _await_back(rd, pool["own"], pool["asked"]):
		print("  the device did not come back within %d reads" % POLLS)
	var held := _words_of(rd, pool["particles"], SPIN_WORDS)
	print("  the device back: its particle buffer's first words %s: %s" % [str(held),
		"as uploaded: the waiting write arrived as written" if held == first else "NOT what was uploaded: a word nobody handed the device for that place"])
	from = _counter.count()
	var s := gpu.download_state()
	if s == null:
		print("  download_state() handed out no state; %s" % _said(from))
	else:
		print("  the device's state against the state uploaded: %s; %s" % [LiquidParity.compare(up, s), _said(from)])
	_end_stalled_pool(pool)


func _waiting_apply() -> void:
	## Part 4c (the header).
	print("--- 4c: a write behind a wait that gave up: the stall submitted, then an apply, then the solver's plain read twice; an 8x8 pool ---")
	var pool := _stalled_pool(WAITING_BEHIND_STALL_MS)
	if pool.is_empty():
		return
	var gpu: LiquidGpuSolver = pool["gpu"]
	var twin: LiquidTwinSolver = pool["twin"]
	var frame: LiquidGpuFrame = pool["frame"]
	var rd: RenderingDevice = pool["rd"]
	var none: Array[Dictionary] = []
	var event := _event_on()
	var written := LiquidApplyLayout.event_words(event)
	var at := LiquidGpuFrame.SCALARS.size()
	var before := LiquidParity.copy_of(twin.state)
	twin.apply(LiquidEdits.new(), none, event, 7)
	print("  the event's seven words an apply writes from the scalars' word %d on: %s" % [at, str(written)])
	var from := _counter.count()
	var recorded := gpu.dispatches_recorded()
	_t0 = Time.get_ticks_usec()
	frame.submit()
	var began := _ms()
	gpu.apply(LiquidEdits.new(), none, event, 7)
	print("  %8.0f ms  apply(no edit, no spawn request, the event on, tick 7) returned after %.0f ms; it recorded %d dispatch(es), the frame asked %d proof(s); lost `%s`; %s" % [
		began, _ms() - began, gpu.dispatches_recorded() - recorded, frame.proofs(), gpu.lost(), _said(from)])
	_reads_while_out(gpu)
	frame.settle()
	if not _await_back(rd, pool["own"], pool["asked"]):
		print("  the device did not come back within %d reads" % POLLS)
	var held := _words_of(rd, pool["scalars"], LiquidGpuFrame.SCALAR_WORDS)
	var event_held := held.slice(at, at + written.size())
	var verdict := "NEITHER what the apply wrote nor what stood before it: a word nobody handed the device for that place"
	if event_held == written:
		verdict = "as the apply wrote them: the write arrived as written"
	elif event_held == LiquidGpuFrame.scalar_words(before).slice(at, at + written.size()):
		verdict = "as they stood before the apply: nothing of the apply was staged"
	print("  the device back: its scalars %s" % str(held))
	print("  the event's seven words on the device: %s: %s" % [str(event_held), verdict])
	from = _counter.count()
	var s := gpu.download_state()
	if s == null:
		print("  download_state() handed out no state; %s" % _said(from))
	else:
		print("  the device's state against the twin's after the same apply: %s; against the twin's before it: %s; %s" % [LiquidParity.compare(twin.state, s),
			LiquidParity.compare(before, s), _said(from)])
	_end_stalled_pool(pool)
