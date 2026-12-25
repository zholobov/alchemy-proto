#!/bin/bash
# Spike 7 part 3: a3:5 alone under one arm, plain and with its inputs a tick later, one after
# the other (ONE Godot process at a time), with the stage's counts a tick.
# usage: p3_a35.sh <arm name> <LIQ_SPIKE value>     (logs/<arm name>/ and logs/<arm name>s/)
set -u
S7=/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling_spikes/spike-7
cd "$S7" || exit 1
arm="$1"; spike="$2"
SPK_COUNT=1 JOBS=1 RUN96_JOBS=1 CAP=600 timeout 700 tools/compare_arm.sh "$arm" "$spike" family@a3:5 > /dev/null 2>&1 < /dev/null
SPK_SHIFT=1 SPK_COUNT=1 JOBS=1 RUN96_JOBS=1 CAP=600 timeout 700 tools/compare_arm.sh "${arm}s" "$spike" family@a3:5 > /dev/null 2>&1 < /dev/null
for d in "$arm" "${arm}s"; do
	f="logs/$d/family__a3_5.log"
	if [ -f "$f" ]; then
		echo "$d: $(grep '^ROW' "$f" | grep -o '"sorted_from": [0-9-]*\|"rest": [0-9-]*\|"books": [0-9-]*' | tr '\n' ' ') script errors $(grep -c 'SCRIPT ERROR' "$f")"
	else
		echo "$d: no log ($(ls logs/$d 2>/dev/null | tr '\n' ' '))"
	fi
done
