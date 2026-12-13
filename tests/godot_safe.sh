#!/bin/bash
# Runs Godot so that a script error cannot abort the engine.
#
# Why. Under -d (the local debugger, needed for the GDScript analyzer's
# warnings to print) a script error enters the debugger's console. With
# stdin at end of file the debugger takes its quit path, which reads the
# main loop with no null check (core/debugger/local_debugger.cpp,
# LocalDebugger::debug, Godot 4.6). The main loop is null while the
# --script file loads and while its _init runs, where the runners here
# do their work, so the engine aborts and the system logs a crash.
#
# What this does. Godot's stdin is an endless stream of the debugger's
# "c" (continue), so the quit path is never taken: after a script error
# the run goes on as it does without a debugger. A run that met a
# script error is therefore NOT a green run whatever its totals say:
# the last line says so and the exit status is 99. A run that passes
# GODOT_SAFE_MAX_ERRORS script errors (default 100) or
# GODOT_SAFE_TIMEOUT seconds (default 3600) is stopped by SIGKILL,
# which logs no crash; exit status 98.
#
# The entry points under tests/ and tools/ refuse to run under a debugger
# unless GODOT_SAFE=1, which this script sets, so a bare `godot -d
# --script ...` stops with a line of advice before it can meet a script
# error (tests/unit/test_entry_guard.gd holds both halves). At an
# interactive terminal, where the debugger's console is wanted, set
# GODOT_SAFE=1 by hand.
#
# Usage: tests/godot_safe.sh <godot arguments>
#   tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd
set -u
export GODOT_SAFE=1
limit="${GODOT_SAFE_TIMEOUT:-3600}"
cap="${GODOT_SAFE_MAX_ERRORS:-100}"
bin="${GODOT:-godot}"
pattern='^Debugger Break, Reason:|SCRIPT ERROR:'
log="$(mktemp "${TMPDIR:-/tmp}/godot_safe.XXXXXX")"

yes c 2>/dev/null | "$bin" "$@" > "$log" 2>&1 &
pid=$!
tail -n +1 -f "$log" 2>/dev/null &
tail_pid=$!

stopped=""
start=$SECONDS
while kill -0 "$pid" 2>/dev/null; do
	sleep 0.2
	if [ $((SECONDS - start)) -ge "$limit" ]; then
		stopped="it ran past ${limit} s"
	elif [ "$(grep -c -E "$pattern" "$log")" -gt "$cap" ]; then
		stopped="it met more than ${cap} script errors"
	fi
	if [ -n "$stopped" ]; then
		kill -KILL "$pid" 2>/dev/null
		break
	fi
done
wait "$pid" 2>/dev/null
status=$?
sleep 0.3
kill "$tail_pid" 2>/dev/null
wait "$tail_pid" 2>/dev/null
errors="$(grep -c -E "$pattern" "$log")"
rm -f "$log"

if [ -n "$stopped" ]; then
	echo "godot_safe: RUN STOPPED: ${stopped}; ${errors} script error line(s). Not a green run."
	exit 98
fi
if [ "$errors" -gt 0 ]; then
	echo "godot_safe: RUN INVALID: ${errors} script error line(s) (Godot's exit status ${status}). Not a green run."
	exit 99
fi
echo "godot_safe: no script error (Godot's exit status ${status})."
exit "$status"
