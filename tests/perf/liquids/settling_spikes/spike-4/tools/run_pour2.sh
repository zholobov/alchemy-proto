#!/bin/zsh
# usage: run_pour2.sh <arm> [ENV=VAL ...]   the two two-liquid pours at the sandbox's size, in parallel; waits.
#   wm: mercury poured 60 ticks, rested, water poured 60 ticks on it (design 9's scenario 2 as poured)
#   mw: water poured 100 ticks, rested, mercury poured 40 ticks into it; frames in logs/frames_mw_<arm>.txt
WT=/private/tmp/claude-501/-Users-zholobov-src-gd-alchemy-proto/e6fe5d56-2f23-429b-9707-b2c5bddbdd7b/scratchpad/spike1
W=/Users/zholobov/src/gd-alchemy-proto/.superpowers/sdd/2026-11-02-liquids-integer-solver
arm=$1; shift
out=$W/spike-4/logs/pour2/$arm; mkdir -p $out
(cd $WT && env "$@" FRAMES=$W/spike-4/logs/frames_wm_$arm.txt timeout 5400 godot --path . --headless --script tests/probes/spike_pour2.gd -- Mercury 60 Water 60 ${AFTER:-200} < /dev/null > $out/water_on_mercury.log 2>&1) &
(cd $WT && env "$@" FRAMES=$W/spike-4/logs/frames_mw_$arm.txt timeout 5400 godot --path . --headless --script tests/probes/spike_pour2.gd -- Water 100 Mercury 40 ${AFTER:-200} < /dev/null > $out/mercury_into_water.log 2>&1) &
wait
grep -h "^POUR2\|^FIRST" $out/*.log | cut -c1-600
