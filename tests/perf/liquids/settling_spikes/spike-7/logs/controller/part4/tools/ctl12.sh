#!/bin/bash
# Controller's runs after spike 7 part 4's hand-back, on an independent copy
# (scratchpad/chk10 = 079f573 + spike-4.diff, imported):
#   - sample re-runs of part 4's rows;
#   - the whole ring under LZ (the candidate LV with rounds4 and seatshare), two samples;
#   - the full-width vessel: a second sample of the tree and of LZ.
# Six workers, one Godot process a worker at a time; every run headless, under timeout,
# with < /dev/null, without -d. The queue is ctl12/queue.txt (a line a job).
# usage: ctl10.sh <seconds until the workers' deadline>
set -u
S=/private/tmp/claude-501/s/920716249564/scratchpad
export S
export S7=/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling_spikes/spike-7
export WT=$S/chk11
export OUT=$S/ctl12
export JOBS=1 RUN96_JOBS=1
export C=$S7/tools/compare_arm.sh
export FX=flat,change,both,paceup,paydue,loudx
export LV=$FX,liqfall,lone,loudway
export LW=$LV,rounds4
export LX=$LV,seatshare
export LZ=$LV,rounds4,seatshare
mkdir -p "$OUT"
WORKERS=${2:-"y1 y2 y3"}
deadline=$(( $(date +%s) + $1 ))
for w in $WORKERS; do
	"$S/ctl10_worker.sh" "$OUT/queue.txt" "$w" "$deadline" &
done
wait
echo "$(date '+%H:%M:%S') ctl12 ended; queue lines left: $(grep -v '^#' "$OUT/queue.txt" | grep -c -v '^$')"
