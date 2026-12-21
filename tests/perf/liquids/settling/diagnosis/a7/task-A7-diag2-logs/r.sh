#!/bin/bash
# r.sh <tree> <log> <script> <args...>: one Godot run on a scratch tree through the wrapper, under a limit.
S=/private/tmp/claude-501/s/920716249564/scratchpad/a7diag2
R=/Users/zholobov/src/gd-alchemy-proto
T=$1; shift; LOGN=$1; shift; SC=$1; shift
mkdir -p $S/logs
GODOT_SAFE_TIMEOUT=${LIMIT:-900} $R/tests/godot_safe.sh --path $S/$T --headless -d --script res://diag/$SC -- "$@" > $S/logs/$LOGN.log 2>&1
echo "$T $LOGN exit $?: $(tail -1 $S/logs/$LOGN.log)"
