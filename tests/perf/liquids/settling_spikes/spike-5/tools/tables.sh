#!/bin/bash
# Spike 5: the report's tables, from the logs. usage: tables.sh <logs dir> <record logs dir> [all]
# (all: every arm in the table by set)
# (<logs dir> holds R0, F0, F1, ... as collect.sh lays them.)
L="$1"; REC="$2"; here="$(cd "$(dirname "$0")" && pwd)"
D="python3 $here/digest.py"
cols='| scene | arm | stop | at rest | sorted from | over | holes | short | spread q | unsorted q | live | fixed point | books | still at | flicker (last 50 ticks) | fill motion q | moving, nonzero at the end | first asleep | ticks run | steps most (one thread) | steps most (a substep) |'
sep='| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |'
echo "### The priority scenes: the two pours and the two-liquid pours"
echo
echo "$cols"; echo "$sep"
for s in pours pours2; do
	$D rec="$REC" R0="$L/R0" F1="$L/F1" F4="$L/F4" F9="$L/F9" --set=$s --scenes | grep -E '^\| pour'
done
echo
echo "### A dozen family scenes (one liquid, two liquids, ledges and a well)"
echo
echo "$cols"; echo "$sep"
$D rec="$REC" R0="$L/R0" F1="$L/F1" F9="$L/F9" --set=family --scenes | grep -E '^\| (fill:11/16|fill:16/16|a1|a3:1|a3:5|a5|a6|a8|gen:1:3:8:4|gen:1:6:8:2|gen:1:11:11:4|gen:2:3:11:4|gen:2:11:13:4) '
echo
echo "### By set"
echo
first=1
for s in family outside heap motion rows pours pours2 game order flips slack sliver trap eruption odd sink width; do
	# the width boxes' record is the one made after the probe's boxes took
	# the tick's boundary (record_width, beside the record)
	R="$REC"; if [ "$s" = width ] && [ -d "$REC/../record_width" ]; then R="$REC/../record_width"; fi
	if [ "$3" = all ]; then
		out="$($D rec="$R" R0="$L/R0" F0="$L/F0" F1="$L/F1" F3="$L/F3" F2="$L/F2" F4="$L/F4" F5="$L/F5" F6="$L/F6" F8="$L/F8" F9="$L/F9" F10="$L/F10" --set=$s)"
	else
		out="$($D rec="$R" R0="$L/R0" F1="$L/F1" F4="$L/F4" F9="$L/F9" --set=$s)"
	fi
	if [ "$first" = 1 ]; then
		echo "$out" | grep -E '^\| arm' | sed 's/^| arm/| set | arm/'
		echo "$out" | grep -E '^\| ---' | head -1 | sed 's/^| ---/| --- | ---/'
		first=0
	fi
	echo "$out" | grep -E '^\| (rec|R0|F[0-9]+) ' | sed "s/^| /| $s | /"
done
