#!/bin/bash
# Spike 7: the probe's gates over one arm's spike-7 logs (as spike-5/tools/gates.sh does it:
# the .log files copied into the worktree's untracked spk_gates/s7_<arm>, never under the
# record's logs/; one Godot process, headless, under timeout, no -d).
# usage: gates7.sh <arm logs dir> <out file>
set -u
WT=${WT:-/private/tmp/claude-501/s/920716249564/scratchpad/spike5}
A="$1"; O="$2"
# The probe's gate reader reads each log whole into one string: a log of 2 GB or more makes the
# engine abort (2026-12-25 02:46, a 2.9 GB rows.log of stray trace prints; the crash report is
# Godot-2026-12-25-024611.ips). So no gates run starts over a log larger than GATES_MAX_MB
# (default 200; a whole family log of this spike is under 4 MB).
MAX_MB=${GATES_MAX_MB:-200}
for f in "$A"/*.log; do
	[ -f "$f" ] || continue
	mb=$(( $(stat -f %z "$f") / 1048576 ))
	if [ "$mb" -gt "$MAX_MB" ]; then
		echo "gates7.sh: refused: $f is $mb MB (limit $MAX_MB MB); no Godot run was started" | tee "$O"
		exit 3
	fi
done
N="s7_$(basename "$A")"
D="$WT/spk_gates/$N"
rm -rf "$D"; mkdir -p "$D"
touch "$WT/spk_gates/.gdignore"
for f in "$A"/*.log; do
	case "$(basename "$f")" in run96__*) continue ;; esac
	cp "$f" "$D/"
done
cd "$WT" || exit 1
timeout 300 godot --path . --headless --script tests/perf/liquids/settling/settling_probe.gd -- --gates="spk_gates/$N" < /dev/null > "$O" 2>&1
echo "gates of $N: exit $?, $(grep -c '^GATE' "$O") gate lines, $(grep -c '^GATE.*: PASS' "$O") PASS"
