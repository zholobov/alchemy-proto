#!/bin/zsh
# usage: run_pours.sh <tag> [ENV=VAL ...]   the two playtest pours (Mercury, Water; 60 on, 260 ticks) in parallel, waits;
# the mercury pour writes its frames (the pool's map every tick from the stop until asleep or 60 ticks) to logs/frames_<tag>.txt
WT=/private/tmp/claude-501/-Users-zholobov-src-gd-alchemy-proto/e6fe5d56-2f23-429b-9707-b2c5bddbdd7b/scratchpad/spike1
W=/Users/zholobov/src/gd-alchemy-proto/.superpowers/sdd/2026-11-02-liquids-integer-solver
tag=$1; shift
out=$W/spike-3/logs/$tag; mkdir -p $out
(cd $WT && env "$@" FRAMES=$W/spike-3/logs/frames_$tag.txt timeout 3400 godot --path . --headless --script tests/probes/spike_pour.gd -- Mercury 60 ${POUR_TICKS:-260} 20 0 < /dev/null > $out/pour_Mercury.log 2>&1) &
(cd $WT && env "$@" timeout 3400 godot --path . --headless --script tests/probes/spike_pour.gd -- Water 60 ${POUR_TICKS:-260} 20 0 < /dev/null > $out/pour_Water.log 2>&1) &
wait
grep -h '^REST\|^FLAT\|^FIXED' $out/pour_*.log
