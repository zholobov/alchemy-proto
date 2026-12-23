#!/bin/bash
# The two split mutants on the real probe, a boundary a tick, one process
# at a time (beside the rehearsal's seven: eight at most).
SP=/private/tmp/claude-501/s/920716249564/scratchpad
cd "$SP" || exit 3
export SETTLING_JOBS=1
export SETTLING_TIMEOUT=1500
echo "started $(date '+%Y-%m-%d %H:%M:%S')"
for m in a b; do
	SETTLING_DIR="$SP/w3logs" timeout 3200 "$SP/w3$m/tests/perf/liquids/settling/run_arm.sh" "mutant_$m" --boundary=on \
		width@width:16:Oil width@width:33:Oil < /dev/null
done
echo "ended $(date '+%Y-%m-%d %H:%M:%S')"
