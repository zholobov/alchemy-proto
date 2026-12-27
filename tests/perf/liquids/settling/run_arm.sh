#!/bin/bash
# The settling probe's queue (settling plan Task 14, ruling R201c): runs
# one arm of the measuring as a queue of jobs, a few at a time, and keeps
# each job's log under tests/perf/liquids/settling/logs/<arm>/, so that a
# run of record can be made again and a broken-off one taken up.
#
# Usage:
#   tests/perf/liquids/settling/run_arm.sh <arm> [--key=value ...] [job ...]
# <arm> names the log directory (m1, record, ...). Every --key=value is
# handed to the probe as it stands (a probe mode such as --boundary=on);
# the run rule's two, --past=<n> and --shift=<n> (decision 7 of amendment
# 3's plan), go to the 96 by 72 runner as well, and no other does.
# A job is a set
# (`family`) or one scene of a set, written set@scene
# (`pours2@pour2:wm`), or a scene of the 96 by 72 runner beside this file
# (settling_run96.gd: a job that begins g:, w: or b:, such as g:fill,
# w:bowl:96:72 or b:column), its log run96__<scene>.log with every : and /
# of the scene read _, whole when it holds the runner's CRSR line and the
# runner ended with status 0 (as spike 7's compare_arm.sh named and kept
# them). A runner job may end in @<ticks> (w:bowl:32:72@146, the deep bowl
# as the reference ran it: Task F5's review, I1): the runner is handed
# --ticks=<ticks> and the log keeps the scene's own name, without the
# @<ticks>. The scenes b:sink, b:rise, b:fall, b:sinkrow and b:riserow
# take their own @<row> first (b:rise:Oil@17), so for them a tick count is
# a second @ (b:rise:Oil@17@300); with no job named the whole list below is run: a
# set a process, and pours2, sink and width a scene a process (on the
# laws before the settle stage a pours2 scene took half an hour); the
# list holds the width boxes at half a cell and the set rows (amendment 1
# of the design, C16 and C20). The set pockets (R152's fixtures, the
# settling plan's Task 15) is not in the list and is run by name
# (run_arm.sh <arm> pockets): the design makes its rerun a record and not a
# gate (7.4, section 12 item 9, amendment 1's risk 25), and while B4 is
# open the assert it counts, the viscosity's, would print a failed H2 in a
# whole run's gates by construction, though it is not one of 7.3's. A job
# whose log is already whole (it holds the probe's closing line, "=== set
# ... scenes in ... s ===") is left as it is, so the same command run
# again fills only what is missing. A job that ends with another status,
# or runs past its cap, leaves <name>.cut.txt and no log: the gates read
# .log files alone, so a partial set can never pass one (ruling R199).
#
# Environment:
#   SETTLING_JOBS     the most probe processes at once (default 4: the
#                     machine is shared)
#   SETTLING_TIMEOUT  seconds a job may run (default 7200)
#   SETTLING_DIR      the directory the arm's own is made under (default
#                     tests/perf/liquids/settling/logs; a smoke run's or
#                     a trace's goes elsewhere, out of the record)
#   GODOT             the engine's binary (default godot)
# No run carries -d (a run of record has no debugger). Every Godot
# process waits while the timing lock of the liquids ledger's
# probe-lock.md stands (ruling R146), when SETTLING_LOCK names its file.
#
# When the queue is empty, read the arm's gates back from its rows:
#   godot --path . --headless --script tests/perf/liquids/settling/settling_probe.gd \
#     -- --gates=tests/perf/liquids/settling/logs/<arm> < /dev/null
set -u
if [ $# -lt 1 ]; then
	echo "usage: $0 <arm> [--key=value ...] [job ...]" >&2
	exit 2
fi
arm="$1"
shift
root="$(cd "$(dirname "$0")/../../../.." && pwd)"
out="${SETTLING_DIR:-$root/tests/perf/liquids/settling/logs}/$arm"
mkdir -p "$out"

switches=""
run96_switches=""
jobs=()
for arg in "$@"; do
	case "$arg" in
		--past=*|--shift=*) switches="$switches $arg"; run96_switches="$run96_switches $arg" ;;
		--*) switches="$switches $arg" ;;
		*) jobs+=("$arg") ;;
	esac
done
if [ ${#jobs[@]} -eq 0 ]; then
	jobs=(
		pours2@pour2:wm pours2@pour2:mw
		pours family game
		sink@sink:1 sink@sink:mercury_in_water sink@sink:mercury_in_oil sink@sink:mercury_in_acid
		sink@sink:sand_in_water sink@sink:grain_in_water sink@sink:water_in_mercury sink@sink:oil_in_water
		sink@sink:cell_of_mercury_in_water
		width@width:vessel
		width@width:90:Water width@width:90:Oil width@width:90:Acid width@width:90:Mercury
		width@width:64:Water width@width:64:Oil width@width:64:Acid width@width:64:Mercury
		width@width:33:Water width@width:33:Oil width@width:33:Acid width@width:33:Mercury
		width@width:16:Water width@width:16:Oil width@width:16:Acid width@width:16:Mercury
		width@width:half:90 width@width:half:64 width@width:half:33 width@width:half:16
		deep odd flips order outside heap slack motion eruption trap sliver rows
	)
fi

run_job() {
	local job="$1"
	case "$job" in
		g:*|w:*|b:*)
			run96_job "$job"
			return $?
			;;
	esac
	local set_name="${job%%@*}"
	local scene=""
	if [ "$job" != "$set_name" ]; then
		scene="${job#*@}"
	fi
	local name="$set_name"
	if [ -n "$scene" ]; then
		name="${set_name}__$(printf '%s' "$scene" | tr ':/' '__')"
	fi
	local log="$SETTLING_OUT/$name.log"
	if [ -f "$log" ] && grep -q '^=== set .* scenes in .* s ===$' "$log"; then
		echo "kept     $name"
		return 0
	fi
	if [ -n "${SETTLING_LOCK:-}" ]; then
		local waited=0
		while [ -e "$SETTLING_LOCK" ] && [ "$waited" -lt 900 ]; do
			sleep 5
			waited=$((waited + 5))
		done
	fi
	local args="--set=$set_name"
	if [ -n "$scene" ]; then
		args="$args --scene=$scene"
	fi
	local began=$SECONDS
	# shellcheck disable=SC2086
	timeout "${SETTLING_TIMEOUT:-7200}" "${GODOT:-godot}" --path "$SETTLING_ROOT" --headless \
		--script tests/perf/liquids/settling/settling_probe.gd -- $args $SETTLING_SWITCHES < /dev/null > "$log.part" 2>&1
	local status=$?
	local took=$((SECONDS - began))
	if [ "$status" -eq 0 ] && grep -q '^=== set .* scenes in .* s ===$' "$log.part"; then
		mv "$log.part" "$log"
		rm -f "$SETTLING_OUT/$name.cut.txt"
		echo "done     $name in $took s"
	else
		mv "$log.part" "$SETTLING_OUT/$name.cut.txt"
		echo "CUT      $name status $status after $took s (its output is $name.cut.txt, no log)"
	fi
	echo "$(date '+%Y-%m-%d %H:%M:%S') $name status $status seconds $took switches [$SETTLING_SWITCHES ]" >> "$SETTLING_OUT/queue.txt"
}
run96_job() {
	# A scene of the 96 by 72 runner (the header): one log, whole when it
	# holds the CRSR line and the runner ended with status 0; a trailing
	# @<ticks> beyond the scene's own @ is the runner's --ticks.
	local scene="$1"
	local ticks=""
	local own=0
	case "$scene" in
		b:sink:*|b:rise:*|b:fall:*|b:sinkrow:*|b:riserow:*) own=1 ;;
	esac
	local ats
	ats=$(printf '%s' "$scene" | tr -cd '@' | wc -c | tr -d ' ')
	if [ "$ats" -gt "$own" ]; then
		ticks="${scene##*@}"
		scene="${scene%@*}"
	fi
	local tick_switch=""
	if [ -n "$ticks" ]; then
		tick_switch="--ticks=$ticks"
	fi
	local name="run96__$(printf '%s' "$scene" | tr ':/' '__')"
	local log="$SETTLING_OUT/$name.log"
	if [ -f "$log" ] && grep -q '^CRSR ' "$log"; then
		echo "kept     $name"
		return 0
	fi
	if [ -n "${SETTLING_LOCK:-}" ]; then
		local waited=0
		while [ -e "$SETTLING_LOCK" ] && [ "$waited" -lt 900 ]; do
			sleep 5
			waited=$((waited + 5))
		done
	fi
	local began=$SECONDS
	# shellcheck disable=SC2086
	timeout "${SETTLING_TIMEOUT:-7200}" "${GODOT:-godot}" --path "$SETTLING_ROOT" --headless \
		--script tests/perf/liquids/settling/settling_run96.gd -- "--scene=$scene" $tick_switch $SETTLING_RUN96_SWITCHES < /dev/null > "$log.part" 2>&1
	local status=$?
	local took=$((SECONDS - began))
	if [ "$status" -eq 0 ] && grep -q '^CRSR ' "$log.part"; then
		mv "$log.part" "$log"
		rm -f "$SETTLING_OUT/$name.cut.txt"
		echo "done     $name in $took s"
	else
		mv "$log.part" "$SETTLING_OUT/$name.cut.txt"
		echo "CUT      $name status $status after $took s (its output is $name.cut.txt, no log)"
	fi
	echo "$(date '+%Y-%m-%d %H:%M:%S') $name status $status seconds $took switches [$tick_switch$SETTLING_RUN96_SWITCHES ]" >> "$SETTLING_OUT/queue.txt"
}
export -f run_job
export -f run96_job
export SETTLING_OUT="$out"
export SETTLING_ROOT="$root"
export SETTLING_SWITCHES="$switches"
export SETTLING_RUN96_SWITCHES="$run96_switches"

echo "arm $arm: ${#jobs[@]} jobs, ${SETTLING_JOBS:-4} at once, switches [$switches ]"
printf '%s\n' "${jobs[@]}" | xargs -P "${SETTLING_JOBS:-4}" -I{} bash -c 'run_job "$1"' _ {}
missing=0
for file in "$out"/*.cut.txt; do
	if [ -e "$file" ]; then
		missing=$((missing + 1))
	fi
done
echo "arm $arm: queue empty, $missing job(s) cut"
