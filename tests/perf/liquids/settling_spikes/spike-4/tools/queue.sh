#!/bin/zsh
# the second wave: waits for the first families, then S3 and S4 families, the heap, the slack probe, the reversed walk
W=/Users/zholobov/src/gd-alchemy-proto/.superpowers/sdd/2026-11-02-liquids-integer-solver
WT=/private/tmp/claude-501/-Users-zholobov-src-gd-alchemy-proto/e6fe5d56-2f23-429b-9707-b2c5bddbdd7b/scratchpad/spike1
T=$W/spike-4/tools
source $T/variants.sh
until [ -f $W/spike-4/logs/C/family_digest.txt ] && [ -f $W/spike-4/logs/S1/family_digest.txt ]; do sleep 10; done
$T/run_visc.sh W $WIN > $W/spike-4/logs/visc_W.out 2>&1 &
$T/run_reverse.sh W $WIN > $W/spike-4/logs/reverse_W.out 2>&1 &
mkdir -p $W/spike-4/logs/deep
(cd $WT && env $WIN timeout 2400 godot --path . --headless --script tests/probes/spike_deep.gd -- 40 8 60 < /dev/null > $W/spike-4/logs/deep/W_40rows.log 2>&1) &
NPROC=4 $T/run_family.sh S4 $S4 > $W/spike-4/logs/run_S4.out 2>&1 &
until [ -f $W/spike-4/logs/S2/family_digest.txt ]; do sleep 10; done
NPROC=4 $T/run_family.sh S3 $S3 > $W/spike-4/logs/run_S3.out 2>&1 &
wait
echo done > $W/spike-4/logs/queue.done
