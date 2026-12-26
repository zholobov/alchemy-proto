#!/bin/bash
# Spike 8, the review round: run_timed.sh with the quiet wait bounded at 10 minutes (20 polls of 30 s), as the controller asked; otherwise the same.
# Spike 6: one timing run, Task 20b's chain (task-20b/scratch/run_timings.sh.txt):
# a lock of record younger than 20 minutes is waited for (at most 40 polls of
# 30 s, "gave up" printed at the bound); a bounded wait for a quiet machine
# (wait_quiet.sh: the 1-minute load under 5, 30 s polls, at most 40, "gave up"
# at the bound, and the run goes on); the lock written, the run through the
# worktree's tests/godot_safe.sh with a time limit inside and one a minute
# longer outside, stdin from /dev/null; the lock removed; the log's driver
# line and last line printed.
#   run_timed.sh <log name> <seconds> <godot arguments...>
W=/private/tmp/claude-501/s/920716249564/scratchpad/a3dev
L=/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling_spikes/spike-8/logs
TOOLS=/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling_spikes/spike-8/tools
LOCK=/private/tmp/claude-501/-Users-zholobov-src-gd-alchemy-proto/e6fe5d56-2f23-429b-9707-b2c5bddbdd7b/scratchpad/PROBE_OF_RECORD.lock
name=$1; lim=$2; shift 2
cd "$W" || exit 1
for n in $(seq 1 40); do
  if [ -e "$LOCK" ] && [ -n "$(find "$LOCK" -mmin -20 2>/dev/null)" ]; then
    echo "lock of record present and young at poll $n: $(cat "$LOCK") $(date '+%H:%M:%S')"
    sleep 30
  else
    break
  fi
  if [ "$n" = 40 ]; then echo "gave up waiting for the lock $(date '+%H:%M:%S')"; fi
done
if [ -e "$LOCK" ]; then echo "lock present (stale) before $name: $(ls -l "$LOCK")"; fi
"$TOOLS/wait_quiet.sh" 5 20
echo "spike6 $name $(date)" > "$LOCK"
echo "$name start $(date '+%H:%M:%S') $(uptime)"
GODOT_SAFE_TIMEOUT=$lim timeout $((lim + 60)) tests/godot_safe.sh "$@" < /dev/null > "$L/$name.log" 2>&1
status=$?
echo "$name exit $status end $(date '+%H:%M:%S') $(uptime)"
rm -f "$LOCK"
grep -m1 -E "^(Vulkan|Metal) [0-9]" "$L/$name.log"
tail -1 "$L/$name.log"
