#!/bin/bash
# Spike 8: spike 6's tool, copied unchanged.
# Wait until the 1-minute load is under $1, polling every 30 s, at most $2 polls.
for n in $(seq 1 $2); do
  l=$(sysctl -n vm.loadavg | awk '{print $2}')
  if awk -v l="$l" -v t="$1" 'BEGIN{exit !(l < t)}'; then echo "quiet at poll $n: load $l $(date)"; exit 0; fi
  sleep 30
done
echo "gave up after $2 polls: load $(sysctl -n vm.loadavg) $(date)"
exit 1
