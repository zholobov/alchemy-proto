#!/bin/bash
# usage: run_unit.sh <copy> : import, then the unit suite under -d through the main checkout's wrapper.
cd /private/tmp/claude-501/s/920716249564/scratchpad/pump
c=$1
timeout 900 godot --headless --import --path $c < /dev/null > logs/unit_import_$c.log 2>&1
echo "import exit $? script_errors $(grep -c 'SCRIPT ERROR' logs/unit_import_$c.log)" > logs/unit_$c.meta
t0=$(date +%s)
/Users/zholobov/src/gd-alchemy-proto/tests/godot_safe.sh --path $c --headless -d --script tests/unit/run_unit_tests.gd > logs/unit_$c.log 2>&1
st=$?
t1=$(date +%s)
echo "suite exit $st wall $((t1 - t0)) s" >> logs/unit_$c.meta
echo "unit $c: $(cat logs/unit_$c.meta | tr '\n' ' ') | $(grep -E '^Total:' logs/unit_$c.log) | $(tail -1 logs/unit_$c.log)"
