#!/bin/bash
# The width scenes of diagnosis 1c on two scratch trees: g0 (the working tree as it is) and g1 (the remedy).
# One lane a tree, one Godot process a lane, every run under the wrapper with a time limit.
S=/private/tmp/claude-501/s/920716249564/scratchpad
W=/Users/zholobov/src/gd-alchemy-proto/tests/godot_safe.sh
J=/Users/zholobov/src/gd-alchemy-proto/.superpowers/sdd/2026-11-23-liquid-settling/task-A7-diag1-logs/jdump600.json
lane() {
  tree=$1
  while read -r spec; do
    [ -z "$spec" ] && continue
    GODOT_SAFE_TIMEOUT=550 timeout 600 $W --path $S/$tree --headless -d --script res://diag/w1.gd -- $spec 2>&1 | grep -E "^SCENE|godot_safe:|SCRIPT ERROR|REFUSED"
  done < $S/w1_scenes.txt
}
lane g0 > $S/w1_g0.log 2>&1 &
lane g1 > $S/w1_g1.log 2>&1 &
wait
echo done
