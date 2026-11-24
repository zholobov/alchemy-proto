#!/bin/zsh
# usage: explore.sh <tag> "<scenes>" name1:"ENV..." name2:"ENV..." ...   short-list runs in parallel, waits, prints a digest
WT=/private/tmp/claude-501/-Users-zholobov-src-gd-alchemy-proto/e6fe5d56-2f23-429b-9707-b2c5bddbdd7b/scratchpad/spike1
W=/Users/zholobov/src/gd-alchemy-proto/.superpowers/sdd/2026-11-02-liquids-integer-solver
tag=$1; shift
scenes=(${=1}); shift
out=$W/spike-1/logs/explore/$tag; mkdir -p $out
for spec in "$@"; do
  name=${spec%%:*}; envs=(${=spec#*:})
  (cd $WT && env $envs timeout 1500 godot --path . --headless --script tests/probes/c3.gd -- "0" $scenes < /dev/null > $out/$name.log 2>&1) &
done
wait
for spec in "$@"; do
  name=${spec%%:*}
  echo "== $name: ${spec#*:}"
  python3 $W/spike-1/tools/digest.py $out/$name.log
done
