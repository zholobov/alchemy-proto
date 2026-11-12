class_name TimedGpuSolver
extends LiquidGpuSolver
## The GPU solver with a clock around the calls a frame and a tick make of
## it (liquids design 2026-11-02, G6 and T7; plan Task 22a): the
## instrument of tests/perf/liquids/gpu_probe.gd, not a test and not a
## solver of its own. Every call is the base class's, unchanged (super);
## around it this class reads the microsecond clock and keeps the spans by
## name (spans), for the probe to take (take). Display code: the probe
## divides the integers for printing.
##
## Where each clock starts and stops:
##   run_substeps  "substeps_wait": from the call's entry to the return
##                 of the wait for whatever the device was still given
##                 (settle). The base class takes that wait at its first
##                 dispatch (the frame's gate: the device takes nothing
##                 between a submit and its wait); taking it first, apart,
##                 changes nothing the device does and lets the clock see
##                 it. In a frame it is the wait for the frame before.
##                 "substeps_call": the base call itself, from the wait's
##                 return to the call's return: the opening check and the
##                 substeps' dispatches recorded, and the submit, with no
##                 wait in it. "substeps_dispatches": the dispatches the
##                 call recorded. "substeps_device", only while wait_after
##                 is set: from the call's return to the return of the
##                 wait for what it submitted, the device's time for the
##                 call's substeps.
##   readback      "readback_wait": the wait for whatever was still out,
##                 as above. "readback_call": the base call, which records
##                 its eight dispatches, submits them, waits for them and
##                 reads the buffer once, then unpacks; "readback_reads"
##                 the reads it made (1 built, 0 held, more by the slow
##                 road).
##   apply         "apply_call": the base call (the checks, the packing,
##                 the writes, the dispatches recorded, the submit; no
##                 wait). "apply_dispatches" and "apply_edits": what it
##                 recorded and the edits it was handed. "apply_device",
##                 while wait_after is set: the wait for what it
##                 submitted. "live_read", while exact_count is set: the
##                 time of live_count() right after it, which reads the
##                 device's count where the apply left a cover, so that
##                 the tick's substeps are sized by the count.
##   set_obstacles "mask_call": the base call.

## Whether the wait for what a call submitted is taken, and timed, right
## after the call: the device's time for a frame's substeps and for an
## apply. Off, a call returns as the game's does, with its work out.
var wait_after := false
## Whether the device's live count is read after every apply, so that the
## tick's substeps are sized by the count and not by the apply's cover
## (the cover's cost, by comparison).
var exact_count := false
## The spans kept since the last take, by name: microseconds, or a count
## for the names that end in _dispatches, _reads and _edits.
var spans: Dictionary[String, PackedInt64Array] = {}


func note(span: String, value: int) -> void:
	## Keeps one value under the span's name.
	var held: PackedInt64Array = spans.get(span, PackedInt64Array())
	held.append(value)
	spans[span] = held


func take() -> Dictionary[String, PackedInt64Array]:
	## The spans kept so far, which are then forgotten.
	var taken := spans
	spans = {}
	return taken


func run_substeps(first: int, count: int) -> void:
	var entered := Time.get_ticks_usec()
	settle()
	var waited := Time.get_ticks_usec()
	var recorded := dispatches_recorded()
	super(first, count)
	var called := Time.get_ticks_usec()
	note("substeps_wait", waited - entered)
	note("substeps_call", called - waited)
	note("substeps_dispatches", dispatches_recorded() - recorded)
	if wait_after:
		settle()
		note("substeps_device", Time.get_ticks_usec() - called)


func readback() -> BridgeReadback:
	var entered := Time.get_ticks_usec()
	settle()
	var waited := Time.get_ticks_usec()
	var reads := device_reads()
	var r := super()
	note("readback_wait", waited - entered)
	note("readback_call", Time.get_ticks_usec() - waited)
	note("readback_reads", device_reads() - reads)
	return r


func apply(edits: LiquidEdits, spawns: Array[Dictionary], spigot: Dictionary, tick_index: int) -> void:
	var entered := Time.get_ticks_usec()
	var recorded := dispatches_recorded()
	var handed := edits.size()
	super(edits, spawns, spigot, tick_index)
	var called := Time.get_ticks_usec()
	note("apply_call", called - entered)
	note("apply_dispatches", dispatches_recorded() - recorded)
	note("apply_edits", handed)
	if wait_after:
		settle()
		note("apply_device", Time.get_ticks_usec() - called)
	if exact_count:
		var before := Time.get_ticks_usec()
		live_count()
		note("live_read", Time.get_ticks_usec() - before)


func set_obstacles(mask: PackedInt32Array) -> void:
	var entered := Time.get_ticks_usec()
	super(mask)
	note("mask_call", Time.get_ticks_usec() - entered)
