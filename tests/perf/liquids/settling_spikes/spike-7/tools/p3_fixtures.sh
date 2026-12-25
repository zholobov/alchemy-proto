#!/bin/bash
# Spike 7 part 3: the fixtures under one arm by tools/spk_fixtures2.gd (part 2's tool, unchanged), as
# tools/p2_fixtures.sh runs them, into logs/fixtures3/.
# usage: p3_fixtures.sh <name> <LIQ_SPIKE value, or - for the tree's law> [boundary|plain] [fixture ...]
#   boundary: the tick boundary (the size rule) after every tick, as the game runs; the output is then
#   logs/fixtures3/<name>_boundary.txt, else logs/fixtures3/<name>.txt. With fixture names only those run.
# One Godot process, headless, under timeout, < /dev/null, no -d.
set -u
WT=/private/tmp/claude-501/s/920716249564/scratchpad/spike5
S7=/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling_spikes/spike-7
name="$1"; spike="$2"; mode="${3:-plain}"
shift 3 2>/dev/null || shift $#
mkdir -p "$S7/logs/fixtures3"
out="$S7/logs/fixtures3/$name.txt"
if [ "$mode" = "boundary" ]; then
	export SPK_BOUNDARY=1
	out="$S7/logs/fixtures3/${name}_boundary.txt"
fi
if [ "$spike" = "-" ]; then
	unset LIQ_SPIKE
else
	export LIQ_SPIKE="$spike"
fi
cd "$WT" || exit 1
timeout 1500 godot --path . --headless --script "$S7/tools/spk_fixtures2.gd" -- "$@" < /dev/null > "$out.part" 2>&1
status=$?
mv "$out.part" "$out"
echo "$(date '+%H:%M:%S') fixtures $name $mode: exit $status, $(grep -c '^FIXT' "$out") FIXT lines, $(grep -c '^DRAWN' "$out") DRAWN lines, script errors $(grep -c 'SCRIPT ERROR' "$out")"
