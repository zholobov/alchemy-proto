#!/bin/bash
# Spike 7 part 4: fixtures of tools/spk_fixtures2.gd (part 2's tool, unchanged) under one arm with
# the tick boundary, into a file of part 4 (tools/p3_fixtures.sh writes into logs/fixtures3/, a
# folder of part 3). The environment passes through (SPK_TICKS, SPK_DBG_FROM, SPK_DBG_CELL,
# SPK_PARTS, SPK_CELLS_AT for a trace).
# usage: p4_fixture.sh <out file under logs/> <LIQ_SPIKE value, or - for the tree's law> [fixture ...]
# One Godot process, headless, under timeout, < /dev/null, no -d.
set -u
WT=/private/tmp/claude-501/s/920716249564/scratchpad/spike5
S7=/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling_spikes/spike-7
out="$S7/logs/$1"; spike="$2"; shift 2
mkdir -p "$(dirname "$out")"
export SPK_BOUNDARY=1
if [ "$spike" = "-" ]; then
	unset LIQ_SPIKE
else
	export LIQ_SPIKE="$spike"
fi
cd "$WT" || exit 1
timeout 1500 godot --path . --headless --script "$S7/tools/spk_fixtures2.gd" -- "$@" < /dev/null > "$out.part" 2>&1
status=$?
mv "$out.part" "$out"
echo "$(date '+%H:%M:%S') fixtures $1: exit $status, $(grep -c '^FIXT' "$out") FIXT lines, script errors $(grep -c 'SCRIPT ERROR' "$out"), $(stat -f %z "$out") bytes"
