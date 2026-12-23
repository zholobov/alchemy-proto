#!/bin/bash
# Mutant (a), only the division above SIZE_MAX_Q, on the 90 box of oil:
# one process beside the rehearsal's seven.
SP=/private/tmp/claude-501/s/920716249564/scratchpad
cd "$SP" || exit 3
echo "started $(date '+%Y-%m-%d %H:%M:%S')"
SETTLING_DIR="$SP/w3logs" SETTLING_JOBS=1 SETTLING_TIMEOUT=5000 timeout 5200 "$SP/w3a/tests/perf/liquids/settling/run_arm.sh" mutant_a --boundary=on width@width:90:Oil < /dev/null
echo "ended $(date '+%Y-%m-%d %H:%M:%S')"
