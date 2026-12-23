#!/bin/bash
# One existing scene of each form, on the base mirror (f241285) and on the tree, four probe processes at once.
set -u
M=/private/tmp/claude-501/s/920716249564/scratchpad/t15/mirror
T=/Users/zholobov/src/gd-alchemy-proto
OUT=$T/tests/perf/liquids/settling/logs/risks/check
mkdir -p "$OUT/before" "$OUT/after"
run() {
	local root="$1" dir="$2" name="$3"; shift 3
	timeout 900 godot --path "$root" --headless --script tests/perf/liquids/settling/settling_probe.gd -- "$@" < /dev/null > "$dir/$name.log" 2>&1
	echo "$(date '+%H:%M:%S') $dir/$name status $?"
}
for side in before after; do
	root=$M; [ "$side" = after ] && root=$T
	run "$root" "$OUT/$side" eruption --set=eruption &
	run "$root" "$OUT/$side" trap --set=trap &
	run "$root" "$OUT/$side" sliver__sliver_8_50 --set=sliver --scene=sliver:8:50 &
	run "$root" "$OUT/$side" flips__fill_7_16 --set=flips --scene=fill:7/16 &
	wait
done
