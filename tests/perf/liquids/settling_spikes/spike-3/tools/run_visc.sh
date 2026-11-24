#!/bin/zsh
# usage: run_visc.sh <tag> [ENV=VAL ...]   the viscosity scene (tests/probes/spike_heap.gd: one built heap on a full
# pool, 16 by 12) in Water, Oil and Mercury, 400 ticks at the most; prints ticks to flat and to asleep
WT=/private/tmp/claude-501/-Users-zholobov-src-gd-alchemy-proto/e6fe5d56-2f23-429b-9707-b2c5bddbdd7b/scratchpad/spike1
W=/Users/zholobov/src/gd-alchemy-proto/.superpowers/sdd/2026-11-02-liquids-integer-solver
tag=$1; shift
out=$W/spike-3/logs/visc; mkdir -p $out
for liq in Mercury Water Acid Oil; do
  (cd $WT && env "$@" timeout 2400 godot --path . --headless --script tests/probes/spike_heap.gd -- $liq ${VISC_TICKS:-400} < /dev/null > $out/${tag}_$liq.log 2>&1) &
done
wait
grep -h '^HEAP' $out/${tag}_*.log | cut -c1-200
