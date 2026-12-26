#!/bin/bash
# Spike 8: spike 6's tool, copied; only the worktree, logs and tools paths changed.
# Spike 6: one Godot run from the worktree through its tests/godot_safe.sh,
# with a time limit inside (GODOT_SAFE_TIMEOUT) and one a minute longer
# outside, stdin from /dev/null, the log in the spike's logs folder; then the
# log's driver line and its last line. Not a timing run (no lock, no wait).
#   run_one.sh <log name> <seconds> <godot arguments...>
W=/private/tmp/claude-501/s/920716249564/scratchpad/a3dev
L=/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling_spikes/spike-8/logs
name=$1; lim=$2; shift 2
cd "$W" || exit 1
echo "$name start $(date '+%H:%M:%S') load $(sysctl -n vm.loadavg)"
GODOT_SAFE_TIMEOUT=$lim timeout $((lim + 60)) tests/godot_safe.sh "$@" < /dev/null > "$L/$name.log" 2>&1
status=$?
echo "$name exit $status end $(date '+%H:%M:%S') load $(sysctl -n vm.loadavg)"
grep -m1 -E "^(Vulkan|Metal) [0-9]" "$L/$name.log"
tail -1 "$L/$name.log"
