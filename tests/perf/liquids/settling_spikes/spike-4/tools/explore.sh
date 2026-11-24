#!/bin/zsh
# usage: explore.sh <tag> "<scenes>" name1:"ENV..." name2:"ENV..." ...   short-list runs in parallel (the scenes of
# each variant in one process, and with POUR=<liquid> the playtest pour of that liquid in another), waits, prints a digest
WT=/private/tmp/claude-501/-Users-zholobov-src-gd-alchemy-proto/e6fe5d56-2f23-429b-9707-b2c5bddbdd7b/scratchpad/spike1
W=/Users/zholobov/src/gd-alchemy-proto/.superpowers/sdd/2026-11-02-liquids-integer-solver
tag=$1; shift
scenes=(${=1}); shift
out=$W/spike-4/logs/explore/$tag; mkdir -p $out
for spec in "$@"; do
  name=${spec%%:*}; envs=(${=spec#*:})
  (cd $WT && env $envs timeout 1500 godot --path . --headless --script tests/probes/c3.gd -- "0" $scenes < /dev/null > $out/$name.log 2>&1) &
  if [ -n "$POUR" ]; then
    (cd $WT && env $envs timeout 1500 godot --path . --headless --script tests/probes/spike_pour.gd -- $POUR 60 ${POUR_TICKS:-160} 20 0 < /dev/null > $out/${name}_pour_$POUR.log 2>&1) &
  fi
done
wait
for spec in "$@"; do
  name=${spec%%:*}
  echo "== $name: ${spec#*:}"
  python3 $W/spike-4/tools/digest.py $out/$name.log | cut -c1-330
  if [ -n "$POUR" ]; then grep -h "^REST\|^SIZE\|^FIXED" $out/${name}_pour_$POUR.log | cut -c1-260; grep -h "^T " $out/${name}_pour_$POUR.log | tail -1 | cut -c1-230; fi
done
