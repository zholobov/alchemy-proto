#!/bin/bash
# Spike 7 part 2: a pool of jobs, N at a time. Each line of the list file is one command
# that runs ONE Godot process at a time (a compare_arm.sh call with a single job and
# JOBS=1 RUN96_JOBS=1, a p2_fixtures.sh call, ...), so the pool holds N Godot processes.
# Lines starting with # are skipped. Every command carries its own time limit.
# usage: p2_pool.sh <list file> <N> <name>     (the pool's lines go to logs/pool_<name>.out)
set -u
S7=/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling_spikes/spike-7
list="$1"; n="$2"; name="$3"
cd "$S7" || exit 1
export S7
export FX=flat,change,both,paceup,paydue,loudx
export FC=flat,change,both,paceup,paydue,loudx,lone,ride,loudway
out="logs/pool_$name.out"
one() {
	echo "$(date +%H:%M:%S) start: $1" >> "$out"
	bash -c "$1" > /dev/null 2>&1 < /dev/null
	echo "$(date +%H:%M:%S) end ($?): $1" >> "$out"
}
while IFS= read -r line; do
	case "$line" in '#'*|'') continue ;; esac
	while [ "$(jobs -r | wc -l)" -ge "$n" ]; do
		sleep 2
	done
	one "$line" &
done < "$list"
wait
echo "$(date +%H:%M:%S) pool $name: list ended" >> "$out"
