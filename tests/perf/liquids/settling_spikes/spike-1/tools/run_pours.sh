#!/bin/zsh
# usage: run_pours.sh <tag> [ENV=VAL ...]   the two playtest pours (Mercury, Water; 60 on, 200 ticks) in parallel, waits
WT=/private/tmp/claude-501/-Users-zholobov-src-gd-alchemy-proto/e6fe5d56-2f23-429b-9707-b2c5bddbdd7b/scratchpad/spike1
W=/Users/zholobov/src/gd-alchemy-proto/.superpowers/sdd/2026-11-02-liquids-integer-solver
tag=$1; shift
out=$W/spike-1/logs/$tag; mkdir -p $out
for liq in Mercury Water; do
  (cd $WT && env "$@" timeout 3400 godot --path . --headless --script tests/probes/spike_pour.gd -- $liq 60 200 20 0 < /dev/null > $out/pour_$liq.log 2>&1) &
done
wait
grep -h '^REST' $out/pour_*.log
