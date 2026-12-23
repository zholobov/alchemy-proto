#!/bin/bash
# usage: run_one.sh <variant>:<w>:<Liquid>:<ticks>:<boundary> ; one run under timeout, no -d, reads /dev/null.
cd /private/tmp/claude-501/s/920716249564/scratchpad/pump
IFS=: read v w liq ticks bnd <<< "$1"
name="${v}_w${w}_${liq}_b${bnd}"
lim=3000; [ "$w" -ge 64 ] && lim=6600
timeout $lim godot --headless --path $v --script res://spike/pump.gd -- --w=$w --liquid=$liq --eighths=3 --ticks=$ticks --boundary=$bnd < /dev/null > logs/$name.log 2>&1
echo "exit $?" >> logs/$name.log
echo "$name: $(tail -1 logs/$name.log) script_errors $(grep -c 'SCRIPT ERROR' logs/$name.log) | $(grep '^END' logs/$name.log | cut -c1-60)"
