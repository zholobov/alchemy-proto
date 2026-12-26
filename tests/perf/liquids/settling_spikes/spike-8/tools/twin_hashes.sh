#!/bin/bash
# Spike 8, Step 8: the twin's side of the whole scenes, headless without -d (no
# debugger: the run is under timeout with stdin from /dev/null), the five scenes
# at once, each to the reference CRSR line's ticks_run (spike-7/logs/controller/
# part4/ctl10/LZ/run96__<scene>.log). Each log's script errors are counted after.
W=/private/tmp/claude-501/s/920716249564/scratchpad/a3dev
L=/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling_spikes/spike-8/logs
T=/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling_spikes/spike-8/tools
cd "$W" || exit 1
for job in poured:260 fill:180 wash:160 laid:170 pour2:410; do
  scene=${job%%:*}; ticks=${job##*:}
  ( echo "h_twin_${scene}_lz start $(date '+%H:%M:%S') load $(sysctl -n vm.loadavg)"
    timeout 5400 godot --path . --headless --script $T/scene_hashes.gd -- twin lz $scene $ticks < /dev/null > $L/h_twin_${scene}_lz.log 2>&1
    echo "h_twin_${scene}_lz exit $? end $(date '+%H:%M:%S') script errors $(grep -c 'SCRIPT ERROR' $L/h_twin_${scene}_lz.log)"; tail -1 $L/h_twin_${scene}_lz.log ) &
done
wait
