#!/bin/bash
# Controller's run of width:vessel under FX with part 2's cure 1, on the
# independent copy chk8 (079f573 + spike-2.diff): FX with `lone` alone, and
# FX with `lone,ride` (C1g). Headless, each Godot run under a time limit;
# two Godot processes at once.
S=/private/tmp/claude-501/s/920716249564/scratchpad
T=/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling_spikes
export WT=$S/chk8 OUT=$S/ctl8v JOBS=1 RUN96_JOBS=1 CAP=16200 SPK_PAST=60
mkdir -p "$OUT"
"$T/spike-7/tools/compare_arm.sh" FXlone flat,change,both,paceup,paydue,loudx,lone width@width:vessel > "$OUT/queue_FXlone_vessel.out" 2>&1 &
"$T/spike-7/tools/compare_arm.sh" C1g flat,change,both,paceup,paydue,loudx,lone,ride width@width:vessel > "$OUT/queue_C1g_vessel.out" 2>&1 &
wait
echo "vessel runs ended $(date '+%H:%M:%S')" >> "$OUT/queue_vessel.out"
