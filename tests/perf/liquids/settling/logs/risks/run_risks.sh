#!/bin/bash
# Task 15's risk runs: four arms under logs/risks/, at most eight probe processes at once in all
# (flips 1, odd 3, pockets 1, deep 2, deep check 1). Each arm is run_arm.sh with its own switches.
set -u
cd /Users/zholobov/src/gd-alchemy-proto
A=tests/perf/liquids/settling/run_arm.sh
LOCK=/private/tmp/claude-501/-Users-zholobov-src-gd-alchemy-proto/e6fe5d56-2f23-429b-9707-b2c5bddbdd7b/scratchpad/PROBE_OF_RECORD.lock
if [ -e "$LOCK" ]; then echo "the probe lock stands: not run"; exit 3; fi
echo "began $(date '+%Y-%m-%d %H:%M:%S')"
SETTLING_JOBS=1 SETTLING_TIMEOUT=1800 "$A" risks/flips --trace=flips flips > /private/tmp/claude-501/s/920716249564/scratchpad/t15/arm_flips 2>&1 &
SETTLING_JOBS=3 SETTLING_TIMEOUT=1800 "$A" risks/odd --trace=fills odd@odd:pocket odd@odd:sealed odd@odd:pile > /private/tmp/claude-501/s/920716249564/scratchpad/t15/arm_odd 2>&1 &
SETTLING_JOBS=1 SETTLING_TIMEOUT=3600 "$A" risks/pockets pockets > /private/tmp/claude-501/s/920716249564/scratchpad/t15/arm_pockets 2>&1 &
SETTLING_JOBS=2 SETTLING_TIMEOUT=10800 "$A" risks/deep --ticks=400 --trace=push deep@deep:Water deep@deep:Mercury > /private/tmp/claude-501/s/920716249564/scratchpad/t15/arm_deep 2>&1 &
SETTLING_JOBS=1 SETTLING_TIMEOUT=3600 "$A" risks/deep_check --ticks=60 --trace=push deep@deep:Mercury > /private/tmp/claude-501/s/920716249564/scratchpad/t15/arm_check 2>&1 &
wait
echo "ended $(date '+%Y-%m-%d %H:%M:%S')"
