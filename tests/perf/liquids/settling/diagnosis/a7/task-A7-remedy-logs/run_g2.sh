#!/bin/bash
# The whole-solve form of the remedy (g2): the unit suite, then the width scenes, one Godot process at a time.
S=/private/tmp/claude-501/s/920716249564/scratchpad
W=/Users/zholobov/src/gd-alchemy-proto/tests/godot_safe.sh
cd $S/g2 || exit 9
GODOT_SAFE_TIMEOUT=900 timeout 1000 $W --path . --headless -d --script tests/unit/run_unit_tests.gd > $S/g2/unit_g2.log 2>&1
echo "unit exit $?"
tail -1 $S/g2/unit_g2.log
grep -E "^Total" $S/g2/unit_g2.log
while read -r spec; do
  [ -z "$spec" ] && continue
  GODOT_SAFE_TIMEOUT=550 timeout 600 $W --path $S/g2 --headless -d --script res://diag/w1.gd -- $spec 2>&1 | grep -E "^SCENE|godot_safe:|SCRIPT ERROR|REFUSED"
done < $S/w1_scenes.txt > $S/w1_g2.log 2>&1
echo done
