#!/bin/bash
# Spike 7 part 4: start workers of part 4's queue (tools/p4_worker.sh), detached.
# usage: p4_start.sh <seconds until the workers' deadline> <worker name> [<worker name> ...]
set -u
S7=/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling_spikes/spike-7
cd "$S7" || exit 1
chmod +x tools/p4_worker.sh
deadline=$(( $(date +%s) + $1 )); shift
for w in "$@"; do
	nohup tools/p4_worker.sh logs/P4_lists/queue.txt "$w" "$deadline" > /dev/null 2>&1 < /dev/null &
	echo "worker $w: pid $!"
done
