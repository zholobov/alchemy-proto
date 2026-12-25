#!/bin/bash
# Spike 7 part 2: the fixtures (spike 5's 45 and this part's r:*, l:*, s:*) under one arm,
# by tools/spk_fixtures2.gd (the state's line and the drawn measure's a fixture).
# usage: p2_fixtures.sh <name> <LIQ_SPIKE value, or - for the tree's law> [boundary]
#   boundary: the tick boundary (the size rule) after every tick, as a world scene has it;
#   the output is then logs/fixtures2/<name>_boundary.txt, else logs/fixtures2/<name>.txt.
# One Godot process, headless, under timeout, < /dev/null, no -d.
set -u
WT=/private/tmp/claude-501/s/920716249564/scratchpad/spike5
S7=/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling_spikes/spike-7
name="$1"; spike="$2"; mode="${3:-}"
mkdir -p "$S7/logs/fixtures2"
out="$S7/logs/fixtures2/$name.txt"
if [ "$mode" = "boundary" ]; then
	export SPK_BOUNDARY=1
	out="$S7/logs/fixtures2/${name}_boundary.txt"
fi
if [ "$spike" = "-" ]; then
	unset LIQ_SPIKE
else
	export LIQ_SPIKE="$spike"
fi
cd "$WT" || exit 1
timeout 1500 godot --path . --headless --script "$S7/tools/spk_fixtures2.gd" < /dev/null > "$out.part" 2>&1
status=$?
mv "$out.part" "$out"
echo "$(date '+%H:%M:%S') fixtures $name ${mode:-plain}: exit $status, $(grep -c '^FIXT' "$out") FIXT lines, $(grep -c '^DRAWN' "$out") DRAWN lines"
