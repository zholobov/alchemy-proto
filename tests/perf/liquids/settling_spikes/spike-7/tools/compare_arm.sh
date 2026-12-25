#!/bin/bash
# Spike 7: one arm of the comparison, one command.
#
# usage: compare_arm.sh <arm name> <LIQ_SPIKE value, or - for the tree's law> [job ...]
#
# A job is one of:
#   a probe set or one scene of it (family, pours@pour:Water, pours2@pour2:wm, ...),
#     run by the probe's own queue (run_arm.sh) with SPK_COURSE=1 and SPK_PAST
#     (default 100: every scene runs 100 ticks past its held rest), one log a job;
#   a scene of the spike's runner spk_run96.gd (g:poured, w:three, b:dam:Water, ...),
#     headless on the twin, one log a scene, named run96__<scene>.log.
# The logs go to $OUT/<arm name>/ (OUT defaults to this spike's logs/ folder).
# With SPK_SHIFT=1 in the environment every world scene's inputs come a tick
# later (the yardstick arm of the brief's D); give that arm its own name.
# Environment: JOBS (probe processes at once, default 4), RUN96_JOBS (default 2),
# CAP (seconds a job may run, default 5400), SPK_PAST.
# Every Godot run is headless, under timeout, with < /dev/null, without -d.
# Then: tools/verdict.py <logs/arm A> <logs/arm B> [--yard <logs/yardstick arm>]
set -u
WT=${WT:-/private/tmp/claude-501/s/920716249564/scratchpad/spike5}
OUT=${OUT:-/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling_spikes/spike-7/logs}
if [ $# -lt 2 ]; then
	sed -n 2,22p "$0"
	exit 2
fi
arm="$1"; spike="$2"; shift 2
mkdir -p "$OUT/$arm"
probe_jobs=()
run96_jobs=()
for j in "$@"; do
	case "$j" in
		g:*|w:*|b:*) run96_jobs+=("$j") ;;
		*) probe_jobs+=("$j") ;;
	esac
done
export SPK_COURSE=1
export SPK_PAST="${SPK_PAST:-100}"
if [ "$spike" = "-" ]; then
	unset LIQ_SPIKE
else
	export LIQ_SPIKE="$spike"
fi
echo "$(date '+%Y-%m-%d %H:%M:%S') arm $arm LIQ_SPIKE='${LIQ_SPIKE:-}' SPK_SHIFT='${SPK_SHIFT:-}' SPK_PAST=$SPK_PAST jobs: $*" >> "$OUT/$arm/arm.txt"
if [ ${#probe_jobs[@]} -gt 0 ]; then
	SETTLING_DIR="$OUT" SETTLING_JOBS="${JOBS:-4}" SETTLING_TIMEOUT="${CAP:-5400}" \
		"$WT/tests/perf/liquids/settling/run_arm.sh" "$arm" "${probe_jobs[@]}" &
fi
run96_one() {
	local scene="$1"
	local name="run96__$(printf '%s' "$scene" | tr ':/' '__')"
	local log="$OUT/$ARM/$name.log"
	if [ -f "$log" ] && grep -q '^CRSR' "$log"; then
		echo "kept     $name"
		return 0
	fi
	cd "$WT" || return 1
	timeout "${CAP:-5400}" godot --path . --headless --script tests/perf/liquids/settling/spk_run96.gd -- twin "$scene" < /dev/null > "$log.part" 2>&1
	local status=$?
	if [ "$status" -eq 0 ] && grep -q '^CRSR' "$log.part"; then
		mv "$log.part" "$log"
		echo "done     $name"
	else
		mv "$log.part" "$OUT/$ARM/$name.cut.txt"
		echo "CUT      $name status $status"
	fi
	echo "$(date '+%Y-%m-%d %H:%M:%S') $name status $status" >> "$OUT/$ARM/queue.txt"
}
export -f run96_one
export ARM="$arm" WT OUT CAP
if [ ${#run96_jobs[@]} -gt 0 ]; then
	printf '%s\n' "${run96_jobs[@]}" | xargs -P "${RUN96_JOBS:-2}" -I{} bash -c 'run96_one "$1"' _ {} &
fi
wait
echo "$(date '+%Y-%m-%d %H:%M:%S') arm $arm: all jobs ended" >> "$OUT/$arm/arm.txt"
