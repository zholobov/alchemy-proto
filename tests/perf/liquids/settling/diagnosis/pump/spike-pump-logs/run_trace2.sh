#!/bin/bash
# usage: run_trace2.sh <copy> <ticks> <hdr_from> <hdr_to> : the 33 oil box, refusals traced throughout.
cd /private/tmp/claude-501/s/920716249564/scratchpad/pump
c=$1
timeout 1800 godot --headless --path $c --script res://spike/pump.gd -- --w=33 --liquid=Oil --eighths=3 --ticks=$2 --trace_from=1 --trace_to=$2 --hdr_from=$3 --hdr_to=$4 --window=0 --every=25 < /dev/null > logs/trace2_${c}.log 2>&1
echo "exit $?" >> logs/trace2_${c}.log
echo "trace2 $c: $(tail -1 logs/trace2_${c}.log) script_errors $(grep -c 'SCRIPT ERROR' logs/trace2_${c}.log)"
