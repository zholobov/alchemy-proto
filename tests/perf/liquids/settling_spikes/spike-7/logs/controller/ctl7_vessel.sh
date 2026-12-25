#!/bin/bash
# Controller's run of width:vessel under R0 and FX on the independent copy
# chk7 (part 1's two runs were cut by their job cap). Headless, each Godot
# run under a time limit; two Godot processes at once.
S=/private/tmp/claude-501/s/920716249564/scratchpad
T=/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling_spikes
export WT=$S/chk7 OUT=$S/ctl7 JOBS=1 RUN96_JOBS=1 CAP=16200 SPK_PAST=60
"$T/spike-7/tools/compare_arm.sh" R0 - width@width:vessel > "$OUT/queue_R0_vessel.out" 2>&1 &
"$T/spike-7/tools/compare_arm.sh" FX flat,change,both,paceup,paydue,loudx width@width:vessel > "$OUT/queue_FX_vessel.out" 2>&1 &
wait
echo "vessel runs ended $(date '+%H:%M:%S')" >> "$OUT/queue_vessel.out"
