#!/bin/zsh
# usage: run_scn.sh <tag> [ENV=VAL ...]   the acceptance scenarios 4 (bubble, 64 ticks) and 5 (sand, 80 ticks) as probes
WT=/private/tmp/claude-501/-Users-zholobov-src-gd-alchemy-proto/e6fe5d56-2f23-429b-9707-b2c5bddbdd7b/scratchpad/spike1
W=/Users/zholobov/src/gd-alchemy-proto/.superpowers/sdd/2026-11-02-liquids-integer-solver
tag=$1; shift
out=$W/spike-3/logs/scn; mkdir -p $out
(cd $WT && env "$@" timeout 900 godot --path . --headless --script tests/probes/spike_scn.gd -- bubble ${BUBBLE_TICKS:-64} < /dev/null > $out/${tag}_bubble.log 2>&1) &
(cd $WT && env "$@" timeout 900 godot --path . --headless --script tests/probes/spike_scn.gd -- wash ${WASH_TICKS:-80} < /dev/null > $out/${tag}_wash.log 2>&1) &
wait
grep -h "^BUBBLE\|^WASH\|ERROR" $out/${tag}_bubble.log $out/${tag}_wash.log | cut -c1-1200
