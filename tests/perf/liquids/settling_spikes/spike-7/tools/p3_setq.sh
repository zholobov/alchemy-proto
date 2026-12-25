#!/bin/bash
# Spike 7 part 3: replace the lines still waiting in a queue of tools/p3_worker.sh by the
# lines of another file (under the queue's directory lock). The jobs already taken go on.
# usage: p3_setq.sh <queue file> <file with the new lines, in order>
set -u
q="$1"; new="$2"
lock="$q.lock"
tries=0
until mkdir "$lock" 2>/dev/null; do
	tries=$((tries + 1))
	if [ "$tries" -ge 100 ]; then echo "gave up: the queue's lock is held"; exit 1; fi
	sleep 0.2
done
grep -v '^$' "$new" > "$q.tmp"
mv "$q.tmp" "$q"
rmdir "$lock"
echo "queue now $(grep -c -v '^#' "$q") line(s)"
