#!/bin/zsh
# usage: run_reverse.sh <tag> [ENV=VAL ...]   the order-free check: two scenes, 60 ticks each, the pairs of every
# phase walked forward and in the opposite order; the state hashes must be equal
WT=/private/tmp/claude-501/-Users-zholobov-src-gd-alchemy-proto/e6fe5d56-2f23-429b-9707-b2c5bddbdd7b/scratchpad/spike1
W=/Users/zholobov/src/gd-alchemy-proto/.superpowers/sdd/2026-11-02-liquids-integer-solver
tag=$1; shift
out=$W/spike-4/logs/reverse; mkdir -p $out
(cd $WT && env "$@" timeout 1500 godot --path . --headless --script tests/probes/c3.gd -- "0" a1=60 gen:2:6:13:2=60 < /dev/null > $out/${tag}_forward.log 2>&1) &
(cd $WT && env "$@" SPIKE_REVERSE=1 timeout 1500 godot --path . --headless --script tests/probes/c3.gd -- "0" a1=60 gen:2:6:13:2=60 < /dev/null > $out/${tag}_reversed.log 2>&1) &
wait
grep -h "HASH" $out/${tag}_forward.log | cut -c1-60; grep -h "HASH" $out/${tag}_reversed.log | cut -c1-60
if [ "$(grep -h HASH $out/${tag}_forward.log | cut -d'(' -f1)" = "$(grep -h HASH $out/${tag}_reversed.log | cut -d'(' -f1)" ]; then echo "REVERSE $tag: equal"; else echo "REVERSE $tag: DIFFER"; fi
