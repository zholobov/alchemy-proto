#!/bin/bash
# usage: run_trace3.sh <copy> <w> <ticks> <trace_from> <hdr_from> <hdr_to> : a box traced (refusals or would-refusals) from trace_from to the end.
cd /private/tmp/claude-501/s/920716249564/scratchpad/pump
c=$1
timeout 3000 godot --headless --path $c --script res://spike/pump.gd -- --w=$2 --liquid=Oil --eighths=3 --ticks=$3 --trace_from=$4 --trace_to=$3 --hdr_from=$5 --hdr_to=$6 --window=0 --every=25 < /dev/null > logs/trace3_${c}_w$2.log 2>&1
echo "exit $?" >> logs/trace3_${c}_w$2.log
echo "trace3 $c w$2: $(tail -1 logs/trace3_${c}_w$2.log) script_errors $(grep -c 'SCRIPT ERROR' logs/trace3_${c}_w$2.log)"
