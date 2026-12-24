#!/bin/bash
# Spike 5: every gate of the probe over one arm's logs.
# usage: gates.sh <worktree> <arm logs dir> <out file>
# The probe's --gates mode reads the ROW lines of the .log files of a
# directory under res://. The arm's logs (a complete .log.part of an
# orphaned job among them, renamed) are copied into the untracked
# directory spk_gates/<arm> of the worktree, never under the record's
# logs/, and the gates run from there. One Godot process, headless,
# under timeout, no -d.
set -u
W="$1"; A="$2"; O="$3"
N="$(basename "$A")"
D="$W/spk_gates/$N"
rm -rf "$D"; mkdir -p "$D"
touch "$W/spk_gates/.gdignore"
for f in "$A"/*.log; do cp "$f" "$D/"; done
for f in "$A"/*.log.part; do
	[ -e "$f" ] || continue
	if grep -q '^GATE' "$f"; then cp "$f" "$D/$(basename "$f" .part)"; fi
done
cd "$W" || exit 1
timeout 300 godot --path . --headless --script tests/perf/liquids/settling/settling_probe.gd -- --gates="spk_gates/$N" < /dev/null > "$O" 2>&1
echo "gates of $N: exit $?, $(grep -c '^GATE' "$O") gate lines, $(grep -c '^GATE.*: PASS' "$O") PASS"
