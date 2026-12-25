#!/bin/bash
# Spike 7 part 4: parse checks of the worktree's files, as a job of the queue (so that it is
# counted among the workers' Godot processes). One Godot process at a time, under timeout.
# usage: p4_check.sh <file> [<file> ...]   (paths in the worktree); output: logs/P4_lists/check.out
WT=/private/tmp/claude-501/s/920716249564/scratchpad/spike5
O=/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling_spikes/spike-7/logs/P4_lists/check.out
cd "$WT" || exit 1
for f in "$@"; do
	echo "$(date +%H:%M:%S) check $f" >> "$O"
	timeout 120 godot --headless --path . --check-only --script "$f" < /dev/null >> "$O" 2>&1
	echo "$(date +%H:%M:%S) exit $? $f" >> "$O"
done
