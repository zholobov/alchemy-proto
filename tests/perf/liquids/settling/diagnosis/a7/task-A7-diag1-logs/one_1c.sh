#!/bin/bash
# One hand-laid scene (d1c.gd) on one tree; args: tree tag scene-args...
S=/private/tmp/claude-501/s/920716249564/scratchpad/a7diag1
W=/Users/zholobov/src/gd-alchemy-proto/tests/godot_safe.sh
tree=$1; tag=$2; shift; shift
GODOT_SAFE_TIMEOUT=300 timeout 320 $W --path $S/$tree --headless -d --script res://diag/d1c.gd -- "$@" > $S/d1c_tree_${tree}_${tag}.log 2>&1
echo "$tree $tag: $(grep -h '^SCENE' $S/d1c_tree_${tree}_${tag}.log | cut -c1-420) | $(tail -1 $S/d1c_tree_${tree}_${tag}.log)"
