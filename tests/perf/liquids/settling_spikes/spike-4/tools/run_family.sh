#!/bin/zsh
# usage: [NPROC=n] run_family.sh <tag> [ENV=VAL ...]   runs the 58 scenes in NPROC (6) parallel godot processes plus
# the eight README scenes outside the family (extra.log), waits for them
WT=/private/tmp/claude-501/-Users-zholobov-src-gd-alchemy-proto/e6fe5d56-2f23-429b-9707-b2c5bddbdd7b/scratchpad/spike1
W=/Users/zholobov/src/gd-alchemy-proto/.superpowers/sdd/2026-11-02-liquids-integer-solver
tag=$1; shift
out=$W/spike-4/logs/$tag; mkdir -p $out
scenes=()
for k in 6 7 8 9 10 11 12 13 14 15 16; do scenes+=("fill:$k/16=250"); done
scenes+=(a1=300 a3:0=300 a3:1=300 a3:2=300 a3:3=300 a3:4=300 a3:5=300 a5=300 a7=300 a8=300 a6=400)
for d in 1 2; do for c in 3 6 11; do for n in 8 11 13; do for r in 2 4; do scenes+=("gen:$d:$c:$n:$r=300"); done; done; done; done
N=${NPROC:-6}
for j in $(seq 0 $((N-1))); do
  group=()
  i=0
  for s in $scenes; do
    if [ $((i % N)) -eq $j ]; then group+=($s); fi
    i=$((i+1))
  done
  (cd $WT && env "$@" timeout 3000 godot --path . --headless --script tests/probes/c3.gd -- "0" $group < /dev/null > $out/family_$j.log 2>&1) &
done
(cd $WT && env "$@" timeout 3000 godot --path . --headless --script tests/probes/c3.gd -- "0" lay:2:m=300 lay:4:m=300 lay:6:m=300 t3:1=300 a1w=300 thin:2:m=300 thin:4:m=300 thin:6:m=300 < /dev/null > $out/extra.log 2>&1) &
wait
python3 $W/spike-4/tools/digest.py "$out/family_*.log" > $out/family_digest.txt
python3 $W/spike-4/tools/digest.py "$out/extra.log" > $out/extra_digest.txt
tail -1 $out/family_digest.txt; tail -1 $out/extra_digest.txt
