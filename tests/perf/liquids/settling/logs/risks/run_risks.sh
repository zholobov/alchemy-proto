#!/bin/bash
# The record of what was run on 2026-12-22 (the settling plan's Task 15, REPORT.md's section "The
# risk probes (2026-12-22)"): five run_arm.sh queues at once, eight probe processes at most (flips 1,
# odd 3, pockets 1, deep 2, deep check 1). To run it again: from anywhere, with godot on the PATH,
#   SETTLING_RISKS_OUT=<dir> SETTLING_PROBE_LOCK=<file> tests/perf/liquids/settling/logs/risks/run_risks.sh
# SETTLING_RISKS_OUT  where each queue's own output goes (default ${TMPDIR:-/tmp}/settling_risks);
# SETTLING_RISKS_LOGS where the arms' logs go, as run_arm.sh's SETTLING_DIR (default the repo's
#                     tests/perf/liquids/settling/logs, so the arms are logs/risks/<arm> as recorded;
#                     run_arm.sh leaves a log that is already whole as it is, so point it elsewhere
#                     to run the probes again);
# SETTLING_PROBE_LOCK a lock file: when it exists nothing is run (unset: no lock is checked).
set -u
root="$(cd "$(dirname "$0")/../../../../../.." && pwd)"
cd "$root"
A=tests/perf/liquids/settling/run_arm.sh
OUT="${SETTLING_RISKS_OUT:-${TMPDIR:-/tmp}/settling_risks}"
export SETTLING_DIR="${SETTLING_RISKS_LOGS:-$root/tests/perf/liquids/settling/logs}"
if [ -n "${SETTLING_PROBE_LOCK:-}" ] && [ -e "$SETTLING_PROBE_LOCK" ]; then echo "the probe lock stands: not run"; exit 3; fi
mkdir -p "$OUT"
echo "began $(date '+%Y-%m-%d %H:%M:%S')"
SETTLING_JOBS=1 SETTLING_TIMEOUT=1800 "$A" risks/flips --trace=flips flips > "$OUT/arm_flips" 2>&1 &
SETTLING_JOBS=3 SETTLING_TIMEOUT=1800 "$A" risks/odd --trace=fills odd@odd:pocket odd@odd:sealed odd@odd:pile > "$OUT/arm_odd" 2>&1 &
SETTLING_JOBS=1 SETTLING_TIMEOUT=3600 "$A" risks/pockets pockets > "$OUT/arm_pockets" 2>&1 &
SETTLING_JOBS=2 SETTLING_TIMEOUT=10800 "$A" risks/deep --ticks=400 --trace=push deep@deep:Water deep@deep:Mercury > "$OUT/arm_deep" 2>&1 &
SETTLING_JOBS=1 SETTLING_TIMEOUT=3600 "$A" risks/deep_check --ticks=60 --trace=push deep@deep:Mercury > "$OUT/arm_check" 2>&1 &
wait
echo "ended $(date '+%Y-%m-%d %H:%M:%S')"
