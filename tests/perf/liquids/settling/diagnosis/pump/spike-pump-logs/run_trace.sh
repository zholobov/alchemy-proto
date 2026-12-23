#!/bin/bash
# usage: run_trace.sh <copy> <ticks> <from> <to> : the 33 oil box, traced.
cd /private/tmp/claude-501/s/920716249564/scratchpad/pump
c=$1
timeout 1200 godot --headless --path $c --script res://spike/pump.gd -- --w=33 --liquid=Oil --eighths=3 --ticks=$2 --trace_from=$3 --trace_to=$4 --window=0 --every=50 < /dev/null > logs/trace_${c}_$3.log 2>&1
echo "exit $?" >> logs/trace_${c}_$3.log
echo "trace $c: $(tail -1 logs/trace_${c}_$3.log) script_errors $(grep -c 'SCRIPT ERROR' logs/trace_${c}_$3.log)"
