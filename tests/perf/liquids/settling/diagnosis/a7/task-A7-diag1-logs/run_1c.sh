#!/bin/bash
# Item 1c: runs hand-laid scenes on the instrumented working tree in two
# sequential lanes (at most two Godot processes). Each arg is one scene's
# argument list in quotes; odd args go to lane a, even to lane b.
S=/private/tmp/claude-501/s/920716249564/scratchpad/a7diag1
W=/Users/zholobov/src/gd-alchemy-proto/tests/godot_safe.sh
tag=$1; shift
lane() {
  for spec in "$@"; do
    GODOT_SAFE_TIMEOUT=550 timeout 600 $W --path $S/wti --headless -d --script res://diag/d1c.gd -- $spec 2>&1 | grep -E "^SCENE|godot_safe:|SCRIPT ERROR"
  done
}
A=(); B=(); i=0
for spec in "$@"; do if [ $((i % 2)) -eq 0 ]; then A+=("$spec"); else B+=("$spec"); fi; i=$((i+1)); done
lane "${A[@]}" > $S/d1c_${tag}_a.log &
lane "${B[@]}" > $S/d1c_${tag}_b.log &
wait
cat $S/d1c_${tag}_a.log $S/d1c_${tag}_b.log
