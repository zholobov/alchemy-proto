#!/bin/bash
# usage: queue.sh <queue file> ; runs each line (a run_one.sh spec) with at
# most $(cat maxjobs) of its own children at once (read before each
# launch); waits on its own children; a wait has a bound and says "gave up".
cd /private/tmp/claude-501/s/920716249564/scratchpad/pump
while read -r spec; do
  [ -z "$spec" ] && continue
  n=0
  while [ "$(jobs -r | wc -l)" -ge "$(cat maxjobs)" ]; do
    sleep 5; n=$((n + 1))
    if [ $n -ge 2400 ]; then echo "gave up waiting for a slot before $spec"; break; fi
  done
  ./run_one.sh "$spec" &
  echo "started $spec at $(date +%H:%M:%S)"
done < "$1"
wait
echo "queue $1 done at $(date +%H:%M:%S)"
