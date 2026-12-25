#!/bin/bash
# Spike 7 part 3: append job lines to a queue that tools/p3_worker.sh workers read (under
# the queue's directory lock, so that no line is lost to a worker's rewrite).
# usage: p3_add.sh <queue file> [--front] <line> [<line> ...]
# A line already in the queue is not added twice (a worker takes a line by its text).
set -u
q="$1"; shift
front=0
if [ "${1:-}" = "--front" ]; then front=1; shift; fi
lock="$q.lock"
tries=0
until mkdir "$lock" 2>/dev/null; do
	tries=$((tries + 1))
	if [ "$tries" -ge 100 ]; then echo "gave up: the queue's lock is held"; exit 1; fi
	sleep 0.2
done
touch "$q"
for line in "$@"; do
	if grep -q -x -F "$line" "$q"; then
		echo "already queued: $line"
		continue
	fi
	if [ "$front" -eq 1 ]; then
		{ printf '%s\n' "$line"; cat "$q"; } > "$q.tmp"
		mv "$q.tmp" "$q"
	else
		printf '%s\n' "$line" >> "$q"
	fi
done
rmdir "$lock"
echo "queue now $(grep -v '^#' "$q" | grep -c -v '^$') line(s)"
