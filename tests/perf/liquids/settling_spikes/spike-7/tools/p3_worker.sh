#!/bin/bash
# Spike 7 part 3: one worker of a queue of jobs. A worker runs ONE job at a time, and every
# job line runs ONE Godot process at a time (a compare_arm.sh call with a single job and
# JOBS=1 RUN96_JOBS=1, a p3_fixtures.sh call, ...), so W workers hold at most W Godot
# processes. The queue is a text file; a worker takes its first line (under a directory
# lock, so that tools/p3_add.sh can append while workers run), runs it, and takes the next.
# With the queue empty it waits; it ends when <queue>.stop exists or at its deadline
# (it then prints "gave up"): the bound of its wait loop.
# usage: p3_worker.sh <queue file> <worker name> <deadline, epoch seconds>
# The worker's lines go to logs/pool_P3_<worker name>.out. Every job carries its own timeout.
set -u
S7=/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling_spikes/spike-7
q="$1"; name="$2"; deadline="$3"
cd "$S7" || exit 1
export S7
export FX=flat,change,both,paceup,paydue,loudx
export F9=flat,change,both,paceup,paydue
out="logs/pool_P3_$name.out"
lock="$q.lock"
echo "$(date +%H:%M:%S) worker $name: started (pid $$), deadline $(date -r "$deadline" +%H:%M:%S)" >> "$out"
while :; do
	if [ -e "$q.stop" ]; then
		echo "$(date +%H:%M:%S) worker $name: stop file, ended" >> "$out"
		exit 0
	fi
	if [ "$(date +%s)" -ge "$deadline" ]; then
		echo "$(date +%H:%M:%S) worker $name: gave up (deadline)" >> "$out"
		exit 0
	fi
	line=""
	if mkdir "$lock" 2>/dev/null; then
		line=$(grep -v '^#' "$q" 2>/dev/null | grep -v '^$' | head -1)
		if [ -n "$line" ]; then
			grep -v -x -F "$line" "$q" > "$q.tmp"
			mv "$q.tmp" "$q"
			echo "$(date +%H:%M:%S) $name: $line" >> "$q.taken"
		fi
		rmdir "$lock"
	fi
	if [ -z "$line" ]; then
		sleep 3
		continue
	fi
	echo "$(date +%H:%M:%S) start: $line" >> "$out"
	bash -c "$line" > /dev/null 2>&1 < /dev/null
	echo "$(date +%H:%M:%S) end ($?): $line" >> "$out"
done
