#!/bin/bash
# The controller's gate on the main tree after Task A8 and the mends of its review (snapshot S20 54659eb): import, the unit suite, the integration runner, one process at a time. The spike on the pump runs probe processes beside it, so the wall time is not a quiet machine's.
R=/Users/zholobov/src/gd-alchemy-proto
LOG=$R/.superpowers/sdd/2026-11-23-liquid-settling/task-A8-logs/controller
cd $R || exit 9
timeout 400 godot --headless --import --path . < /dev/null > $LOG/gate_import.log 2>&1; echo "import $?"
grep -c -i -E "SCRIPT ERROR|Parse Error|WARNING:|ERROR:" $LOG/gate_import.log
start=$(date +%s)
GODOT_SAFE_TIMEOUT=900 tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd > $LOG/gate_unit.log 2>&1
echo "unit wall $(( $(date +%s) - start )) s"
tail -1 $LOG/gate_unit.log
grep -E "^Total" $LOG/gate_unit.log
grep -c -E "WARNING|SCRIPT ERROR" $LOG/gate_unit.log
grep -E "^\s*\[FAIL\]" $LOG/gate_unit.log | sed -E 's/^ *\[FAIL\] ([a-z0-9_]+).*/\1/'
GODOT_SAFE_TIMEOUT=600 tests/godot_safe.sh --path . --headless -d --script tests/integration/run_integration_tests.gd > $LOG/gate_integration.log 2>&1
tail -1 $LOG/gate_integration.log
grep -E "^Total" $LOG/gate_integration.log
