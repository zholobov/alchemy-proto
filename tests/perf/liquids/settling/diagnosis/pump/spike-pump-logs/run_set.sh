#!/bin/bash
# usage: run_set.sh <variant> <spec>... ; spec = w:Liquid:ticks[:boundary]
# Runs every spec at once (the caller keeps the count at six or under),
# each under timeout, reading /dev/null, no -d; waits on its own children.
cd /private/tmp/claude-501/s/920716249564/scratchpad/pump
v=$1; shift
mkdir -p logs
pids=()
names=()
for spec in "$@"; do
  IFS=: read w liq ticks bnd <<< "$spec"
  bnd=${bnd:-0}
  name="${v}_w${w}_${liq}_b${bnd}"
  lim=3000; [ "$w" -ge 64 ] && lim=6600
  ( timeout $lim godot --headless --path $v --script res://spike/pump.gd -- --w=$w --liquid=$liq --eighths=3 --ticks=$ticks --boundary=$bnd < /dev/null > logs/$name.log 2>&1; echo "exit $?" >> logs/$name.log ) &
  pids+=($!)
  names+=($name)
done
wait
for name in "${names[@]}"; do echo "$name: $(tail -1 logs/$name.log) script_errors $(grep -c 'SCRIPT ERROR' logs/$name.log)"; done
echo "set $v done"
