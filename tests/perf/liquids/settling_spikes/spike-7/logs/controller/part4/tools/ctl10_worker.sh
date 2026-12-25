#!/bin/bash
# Controller's queue worker (spike 7, after part 4's hand-back). A worker runs ONE job line at
# a time and every job line runs ONE Godot process at a time, so W workers hold at most W
# Godot processes. It takes the queue's first line under a directory lock, runs it, takes the
# next; it ends when the queue is empty or at its deadline (it then prints "gave up").
# usage: ctl10_worker.sh <queue file> <worker name> <deadline, epoch seconds>
set -u
q="$1"; name="$2"; deadline="$3"
out="$(dirname "$q")/pool_$name.out"
lock="$q.lock"
echo "$(date +%H:%M:%S) worker $name: started (pid $$), deadline $(date -r "$deadline" +%H:%M:%S)" >> "$out"
while :; do
	if [ "$(date +%s)" -ge "$deadline" ]; then
		echo "$(date +%H:%M:%S) worker $name: gave up (deadline)" >> "$out"
		exit 0
	fi
	if ! mkdir "$lock" 2>/dev/null; then
		sleep 1
		continue
	fi
	line=$(grep -v '^#' "$q" 2>/dev/null | grep -v '^$' | head -1)
	if [ -n "$line" ]; then
		grep -v -x -F "$line" "$q" > "$q.tmp"
		mv "$q.tmp" "$q"
		echo "$(date +%H:%M:%S) $name: $line" >> "$q.taken"
	fi
	rmdir "$lock"
	if [ -z "$line" ]; then
		echo "$(date +%H:%M:%S) worker $name: queue empty, ended" >> "$out"
		exit 0
	fi
	echo "$(date +%H:%M:%S) start: $line" >> "$out"
	bash -c "$line" > /dev/null 2>&1 < /dev/null
	echo "$(date +%H:%M:%S) end ($?): $line" >> "$out"
done
