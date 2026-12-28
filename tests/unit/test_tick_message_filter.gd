class_name TestTickMessageFilter
extends RefCounted
## Unit tests for the sandbox's filter of the tick's messages (plan Task
## 23): a line that repeats but for its figures is logged once and then at
## most once every REPEAT_MS = 5000 ms; "tick N did not run: ..." is
## logged once, followed once by the stopped line, and so is "tick N lost
## its solver in its apply: ..." (the liquids plan's final review). The
## times are given.

const H := preload("res://tests/unit/cell_test_helpers.gd")


static func run_tests() -> Array:
	return [
		_test_message_filter_repeats(),
		_test_message_filter_stopped(),
		_test_message_filter_stopped_by_a_loss_in_the_apply(),
	]


static func _test_message_filter_repeats() -> Dictionary:
	## shape_of puts "#" for each run of digits: "tick 12: 3 portion
	## overflows" -> "tick #: # portion overflows". At 0 ms "tick 3: 2
	## portion overflows" is logged; at 100 "tick 4: 5 portion overflows"
	## (its shape) is not; at 200 a line of another shape is; at 4_999 the
	## first shape is not (4_999 ms since it was logged); at 5_000 it is
	## (5_000 >= REPEAT_MS), and at 9_999 not again (4_999 since). Two
	## lines in one call are judged in turn: the second of one shape is
	## dropped. Break: key the lines by their text, or restart the window
	## at a dropped line.
	var f := TickMessageFilter.new()
	var shape := TickMessageFilter.shape_of("tick 12: 3 portion overflows")
	var got := [
		f.lines_of(PackedStringArray(["tick 3: 2 portion overflows"]), 0),
		f.lines_of(PackedStringArray(["tick 4: 5 portion overflows"]), 100),
		f.lines_of(PackedStringArray(["tick 5: 1 spawn requests and no solver to take them"]), 200),
		f.lines_of(PackedStringArray(["tick 9: 2 portion overflows"]), 4_999),
		f.lines_of(PackedStringArray(["tick 60: 7 portion overflows", "tick 60: 8 portion overflows"]), 5_000),
		f.lines_of(PackedStringArray(["tick 99: 1 portion overflows"]), 9_999),
	]
	var want := [
		PackedStringArray(["tick 3: 2 portion overflows"]), PackedStringArray(),
		PackedStringArray(["tick 5: 1 spawn requests and no solver to take them"]), PackedStringArray(),
		PackedStringArray(["tick 60: 7 portion overflows"]), PackedStringArray(),
	]
	var ok := shape == "tick #: # portion overflows" and got == want and not f.stopped
	var msg := "expected shape \"tick #: # portion overflows\", lines %s, not stopped; got \"%s\", %s, stopped %s" % [
		str(want), shape, str(got), str(f.stopped)]
	return H.result("message_filter_repeats", ok, msg)


static func _test_message_filter_stopped() -> Dictionary:
	## The first "tick 7 did not run: the solver is lost: ..." is logged
	## with STOPPED_LINE behind it, "liquids stopped: press R to reset",
	## and stopped turns true; the same line at the next tick, and at
	## 60_000 ms (past any window), is not logged again; a line of another
	## shape is still judged by the window (logged at 61_000). Break:
	## window the line instead of saying it once.
	var f := TickMessageFilter.new()
	var line := "tick 7 did not run: the solver is lost: a read failed"
	var got := [
		f.lines_of(PackedStringArray([line]), 1_000),
		f.lines_of(PackedStringArray([line]), 1_100),
		f.lines_of(PackedStringArray([line]), 60_000),
		f.lines_of(PackedStringArray(["tick 7: 1 portion overflows"]), 61_000),
	]
	var want := [
		PackedStringArray([line, "liquids stopped: press R to reset"]), PackedStringArray(), PackedStringArray(),
		PackedStringArray(["tick 7: 1 portion overflows"]),
	]
	var ok := got == want and f.stopped and TickMessageFilter.STOPPED_LINE == "liquids stopped: press R to reset"
	var msg := "expected %s and stopped; got %s, stopped %s" % [str(want), str(got), str(f.stopped)]
	return H.result("message_filter_stopped", ok, msg)


static func _test_message_filter_stopped_by_a_loss_in_the_apply() -> Dictionary:
	## The line of a tick that ran and lost its solver in its apply
	## (CellTick.LOST_IN_APPLY; the liquids plan's final review) stops the
	## filter as a "did not run" line does, and once: at 1_000 ms "tick 7
	## lost its solver in its apply: the solver is lost: in apply, a proof
	## was refused" is logged with STOPPED_LINE behind it and stopped turns
	## true; the next tick's "tick 8 did not run: the solver is lost: in
	## apply, a proof was refused" at 1_100 adds nothing (no second stop
	## line); the loss's line again at 60_000 (past any window) adds
	## nothing; a line of another shape is still judged by the window
	## (logged at 61_000). And the stop rests on the tick's own words: the
	## line formed from CellTick.LOST_IN_APPLY is the line above. And a
	## line that only resembles the loss's is any line: "tick 7: lost its
	## solver" (it begins "tick " and holds part of the words, not
	## LOST_IN_APPLY whole) and "solver lost its solver in its apply: x" (it
	## holds LOST_IN_APPLY whole and does not begin "tick "), fed to a fresh
	## filter at 0 and 100 ms, are each logged alone, with no stop line, and
	## stopped stays false. Break: leave the second pattern out (the loss's
	## line is windowed as any line, logged without the stop line, and
	## stopped stays false until the "did not run" line, which then logs a
	## stop line of its own), or loosen it to part of its words ("lost its
	## solver": the first resembling line stops the filter).
	var f := TickMessageFilter.new()
	var why := "the solver is lost: in apply, a proof was refused"
	var line := "tick 7 lost its solver in its apply: " + why
	var next := "tick 8 did not run: " + why
	var formed := "tick %d%s%s" % [7, CellTick.LOST_IN_APPLY, why]
	var got := [
		f.lines_of(PackedStringArray([line]), 1_000),
		f.lines_of(PackedStringArray([next]), 1_100),
		f.lines_of(PackedStringArray([line]), 60_000),
		f.lines_of(PackedStringArray(["tick 9: 1 portion overflows"]), 61_000),
	]
	var stopped_after_first := TickMessageFilter.new()
	stopped_after_first.lines_of(PackedStringArray([line]), 0)
	var want := [
		PackedStringArray([line, "liquids stopped: press R to reset"]), PackedStringArray(), PackedStringArray(),
		PackedStringArray(["tick 9: 1 portion overflows"]),
	]
	var resembling := TickMessageFilter.new()
	var part := "tick 7: lost its solver"
	var untagged := "solver lost its solver in its apply: x"
	var resembled := [resembling.lines_of(PackedStringArray([part]), 0), resembling.lines_of(PackedStringArray([untagged]), 100)]
	var resembled_want := [PackedStringArray([part]), PackedStringArray([untagged])]
	var ok := (got == want and f.stopped and stopped_after_first.stopped and formed == line and resembled == resembled_want
		and not resembling.stopped)
	var msg := "expected %s, stopped after the first line alone, the tick's form \"%s\", and the two resembling lines %s with the filter not stopped; got %s, stopped %s and %s, the form \"%s\", the resembling lines %s (stopped %s)" % [
		str(want), line, str(resembled_want), str(got), str(f.stopped), str(stopped_after_first.stopped), formed, str(resembled),
		str(resembling.stopped)]
	return H.result("message_filter_stopped_by_a_loss_in_the_apply", ok, msg)
