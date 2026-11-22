class_name TickMessageFilter
extends RefCounted
## What of the cell tick's messages the sandbox's game log shows (plan
## Task 23a). A line that repeats tick after tick, the same text but for
## its figures (its shape: every run of digits read as "#"), is logged
## once and then at most once every REPEAT_MS, the window counted from
## the time it was last logged. The line of a tick that did not run
## ("tick N did not run: ...", CellTick.run_tick) is logged once, followed
## once by STOPPED_LINE, and stopped turns true: such a tick changes
## nothing and is asked again every tick, so the sandbox stops driving the
## solver and waits for R, which makes a new filter. The time is the
## caller's (the sandbox reads the clock at its display boundary).

const REPEAT_MS := 5000
const STOPPED_LINE := "liquids stopped: press R to reset"
const DID_NOT_RUN := " did not run: "

## True once a tick did not run.
var stopped := false
## A shape's time when it was last logged, in the caller's ms.
var _last_ms: Dictionary = {}


func lines_of(messages: PackedStringArray, now_ms: int) -> PackedStringArray:
	## The lines of messages to log at now_ms, in their order, judged in
	## turn as the header says.
	var out := PackedStringArray()
	for line in messages:
		if line.begins_with("tick ") and line.contains(DID_NOT_RUN):
			if not stopped:
				stopped = true
				out.append(line)
				out.append(STOPPED_LINE)
			continue
		var shape := shape_of(line)
		if _last_ms.has(shape) and now_ms - int(_last_ms[shape]) < REPEAT_MS:
			continue
		_last_ms[shape] = now_ms
		out.append(line)
	return out


static func shape_of(line: String) -> String:
	## The line with every run of decimal digits replaced by one "#".
	var out := ""
	var in_digits := false
	for i in range(line.length()):
		var ch := line[i]
		if ch >= "0" and ch <= "9":
			if not in_digits:
				out += "#"
			in_digits = true
		else:
			out += ch
			in_digits = false
	return out
