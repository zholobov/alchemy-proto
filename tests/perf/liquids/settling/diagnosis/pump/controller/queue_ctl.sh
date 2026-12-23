#!/bin/bash
# usage: queue_ctl.sh <queue file> <max at once>
# Runs each line (a run_ctl.sh spec) with at most <max at once> of its own
# children running; waits on its own children only. A wait for a slot has
# a bound and says "gave up".
cd /private/tmp/claude-501/s/920716249564/scratchpad/pump/ctl || exit 3
max=$2
while read -r spec; do
  [ -z "$spec" ] && continue
  n=0
  while [ "$(jobs -r | wc -l)" -ge "$max" ]; do
    sleep 5; n=$((n + 1))
    if [ $n -ge 1600 ]; then echo "gave up waiting for a slot before $spec"; break; fi
  done
  ./run_ctl.sh "$spec" &
  echo "started $spec at $(date +%H:%M:%S)"
done < "$1"
wait
echo "queue $1 done at $(date +%H:%M:%S)"
