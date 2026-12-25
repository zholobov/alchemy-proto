#!/bin/bash
# Controller's sample re-runs of spike 7 part 1, on the independent copy chk7
# (a worktree at 079f573 with spike-7/spike.diff applied). Headless, every
# Godot run under a time limit; at most 7 Godot processes at once.
S=/private/tmp/claude-501/s/920716249564/scratchpad
T=/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling_spikes
export WT=$S/chk7 OUT=$S/ctl7 JOBS=2 RUN96_JOBS=1 CAP=2400
mkdir -p "$OUT/fixtures"
"$T/spike-7/tools/compare_arm.sh" R0 - family@fill:9/16 pours2@pour2:mw b:rise:Oil b:dam:Oil > "$OUT/queue_R0.out" 2>&1 &
"$T/spike-7/tools/compare_arm.sh" FX flat,change,both,paceup,paydue,loudx family@fill:9/16 pours2@pour2:mw b:rise:Oil b:dam:Oil > "$OUT/queue_FX.out" 2>&1 &
(
	cd "$WT" || exit 1
	LIQ_SPIKE=flat,change,both,paceup,paydue,loudx timeout 1500 godot --path . --headless --script "$T/spike-5/tools/spk_fixtures.gd" < /dev/null > "$OUT/fixtures/FX.txt" 2>&1
	echo "fixtures FX exit $?" >> "$OUT/queue_fix.out"
) &
wait
echo "all ended $(date '+%H:%M:%S')" >> "$OUT/queue_fix.out"
