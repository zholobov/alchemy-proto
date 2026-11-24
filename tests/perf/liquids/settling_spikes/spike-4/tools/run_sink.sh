#!/bin/zsh
# usage: run_sink.sh <arm> [ENV=VAL ...]   phase 1's scenes (tests/probes/spike_sink.gd) under one arm, in parallel; waits
WT=/private/tmp/claude-501/-Users-zholobov-src-gd-alchemy-proto/e6fe5d56-2f23-429b-9707-b2c5bddbdd7b/scratchpad/spike1
W=/Users/zholobov/src/gd-alchemy-proto/.superpowers/sdd/2026-11-02-liquids-integer-solver
arm=$1; shift
out=$W/spike-4/logs/sink/$arm; mkdir -p $out
typeset -A scenes
scenes=(1_pin pin 1_rested s1 2_mercury_in_water deep:Water:Mercury:liquid:top 3_mercury_in_oil deep:Oil:Mercury:liquid:top 3_mercury_in_acid deep:Acid:Mercury:liquid:top
  4_sand_eighth_in_water deep:Water:Sand:sediment:top 4_sand_grain_in_water deep:Water:Sand:sediment:top:grain:16573
  5_water_in_mercury deep:Mercury:Water:liquid:floor 5_oil_in_water deep:Water:Oil:liquid:floor 6_cell_of_mercury_in_water deep:Water:Mercury:liquid:top:cell)
for name scene in ${(kv)scenes}; do
  (cd $WT && env "$@" timeout 3000 godot --path . --headless --script tests/probes/spike_sink.gd -- $scene ${SINK_TICKS:-200} < /dev/null > $out/$name.log 2>&1) &
done
wait
grep -h "^RESULT" $out/*.log | cut -c1-420
