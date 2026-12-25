#!/bin/bash
# Spike 7 part 4: append the job lines of a list file to part 4's queue (tools/p3_add.sh, under
# the queue's lock), with the arm names written out: $LV and $LW in the list are replaced by the
# switches (the workers' environment holds only $FX and $LU).
# usage: p4_addfile.sh <list file> [--front]
set -u
S7=/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling_spikes/spike-7
cd "$S7" || exit 1
LV='flat,change,both,paceup,paydue,loudx,liqfall,lone,loudway'
LW="${P4_LW:-$LV}"
front="${2:-}"
n=0
while IFS= read -r line; do
	[ -z "$line" ] && continue
	line="${line//\$LV/$LV}"
	line="${line//\$LW/$LW}"
	if [ "$front" = "--front" ]; then
		tools/p3_add.sh logs/P4_lists/queue.txt --front "$line" > /dev/null
	else
		tools/p3_add.sh logs/P4_lists/queue.txt "$line" > /dev/null
	fi
	n=$((n + 1))
done < "$1"
echo "added $n line(s); queue now $(grep -v '^#' logs/P4_lists/queue.txt | grep -c -v '^$') line(s)"
