#!/bin/bash
# Spike 7 part 3: drop the waiting lines of a queue of tools/p3_worker.sh that hold a fixed
# string (under the queue's directory lock). The jobs already taken go on.
# usage: p3_drop.sh <queue file> <fixed string>
set -u
q="$1"; pat="$2"
lock="$q.lock"
tries=0
until mkdir "$lock" 2>/dev/null; do
	tries=$((tries + 1))
	if [ "$tries" -ge 100 ]; then echo "gave up: the queue's lock is held"; exit 1; fi
	sleep 0.2
done
n=$(grep -c -F -- "$pat" "$q")
grep -v -F -- "$pat" "$q" > "$q.tmp"
mv "$q.tmp" "$q"
rmdir "$lock"
echo "dropped $n line(s), $(grep -c . "$q") left"
