#!/bin/bash
# The record of what was run on 2026-12-22 (the settling plan's Task 15): one existing scene of each
# form on the commit before the task (f241285) and on the tree, four probe processes at once a side;
# the logs of that run are logs/risks/check/before/ and after/. To run it again: from anywhere, with
# godot on the PATH and git,
#   SETTLING_RISKS_OUT=<dir> SETTLING_PROBE_LOCK=<file> tests/perf/liquids/settling/logs/risks/check_forms.sh
# SETTLING_RISKS_OUT  holds the base's copy (mirror/) and the new logs (check/before, check/after);
#                     default ${TMPDIR:-/tmp}/settling_risks. The copy is made when missing, as it was
#                     made on 2026-12-22: `git archive f241285` unpacked, the working tree's
#                     project.godot copied in (the owner's engine line), then imported.
# SETTLING_PROBE_LOCK a lock file: when it exists nothing is run (unset: no lock is checked).
set -u
T="$(cd "$(dirname "$0")/../../../../../.." && pwd)"
OUT_ROOT="${SETTLING_RISKS_OUT:-${TMPDIR:-/tmp}/settling_risks}"
M="$OUT_ROOT/mirror"
OUT="$OUT_ROOT/check"
if [ -n "${SETTLING_PROBE_LOCK:-}" ] && [ -e "$SETTLING_PROBE_LOCK" ]; then echo "the probe lock stands: not run"; exit 3; fi
if [ ! -d "$M" ]; then
	mkdir -p "$M"
	git -C "$T" archive f241285 | tar -x -C "$M"
	cp "$T/project.godot" "$M/project.godot"
	timeout 900 godot --headless --import --path "$M" > "$OUT_ROOT/mirror_import.log" 2>&1
fi
mkdir -p "$OUT/before" "$OUT/after"
run() {
	local root="$1" dir="$2" name="$3"; shift 3
	timeout 900 godot --path "$root" --headless --script tests/perf/liquids/settling/settling_probe.gd -- "$@" < /dev/null > "$dir/$name.log" 2>&1
	echo "$(date '+%H:%M:%S') $dir/$name status $?"
}
for side in before after; do
	root=$M; [ "$side" = after ] && root=$T
	run "$root" "$OUT/$side" eruption --set=eruption &
	run "$root" "$OUT/$side" trap --set=trap &
	run "$root" "$OUT/$side" sliver__sliver_8_50 --set=sliver --scene=sliver:8:50 &
	run "$root" "$OUT/$side" flips__fill_7_16 --set=flips --scene=fill:7/16 &
	wait
done
