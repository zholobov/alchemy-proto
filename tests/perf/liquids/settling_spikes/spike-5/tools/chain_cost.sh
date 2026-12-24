#!/bin/bash
# Spike 5: the cost counts for one arm, one Godot process at a time, then
# a few scenes with the dead band off, then the game set under the laws
# in the tree with the spike's measures.
# usage: chain_cost.sh <worktree> <log dir> <tools dir> <arm switches>
cd "$1" || exit 1
out="$2"; tools="$3"; arm="$4"
env -u LIQ_SPIKE SPK_ARM="$arm" timeout 1500 godot --path . --headless --script "$tools/spk_cost_scene.gd" -- poured 57 < /dev/null > "$out/smoke/cost_poured_57_F9.txt" 2>&1
LIQ_SPIKE="$arm" timeout 400 godot --path . --headless --script "$tools/spk_crowd.gd" -- 64 256 512 1200 < /dev/null > "$out/smoke/crowd_laid_F9.txt" 2>&1
LIQ_SPIKE="$arm" timeout 400 godot --path . --headless --script "$tools/spk_crowd.gd" -- scaled 64 128 256 < /dev/null > "$out/smoke/crowd_scaled_F9.txt" 2>&1
env -u LIQ_SPIKE SPK_ARM="$arm" timeout 1500 godot --path . --headless --script "$tools/spk_cost_scene.gd" -- fill 52 < /dev/null > "$out/smoke/cost_fill_52_F9.txt" 2>&1
# A scene that rests later under the flat law than under the tree's, tick by tick.
SPK_TRACE=1 LIQ_SPIKE="$arm" timeout 300 godot --path . --headless --script "$tools/spk_dump.gd" -- gen:2:11:13:4 110 < /dev/null > "$out/smoke/trace_gen211134_F9.txt" 2>&1
env -u LIQ_SPIKE SPK_TRACE=1 timeout 300 godot --path . --headless --script "$tools/spk_dump.gd" -- gen:2:11:13:4 110 < /dev/null > "$out/smoke/trace_gen211134_R0.txt" 2>&1
# The order check with a shuffled thread order (the probe's order set runs
# each scene twice, the second run under the flag the flat stage reads as
# "shuffled" when the switch shuf is on).
LIQ_SPIKE="$arm,shuf" SETTLING_DIR="$out" SETTLING_JOBS=1 SETTLING_TIMEOUT=1200 timeout 1300 tests/perf/liquids/settling/run_arm.sh F9shuf order < /dev/null > "$out/F9shuf.queue.out" 2>&1
# The dead band off (the pit's 537 q over a cell in pour:Water): a few scenes.
LIQ_SPIKE="$arm,nodead" SETTLING_DIR="$out" SETTLING_JOBS=1 SETTLING_TIMEOUT=3000 timeout 3000 tests/perf/liquids/settling/run_arm.sh F10 pours@pour:Water family@a1 family@a8 family@a3:5 family@fill:11/16 family@gen:2:11:13:4 family@gen:1:3:8:4 pours@pour:Mercury < /dev/null > "$out/F10.queue.out" 2>&1
env -u LIQ_SPIKE SETTLING_DIR="$out" SETTLING_JOBS=1 SETTLING_TIMEOUT=5400 timeout 6000 tests/perf/liquids/settling/run_arm.sh R0 game < /dev/null > "$out/R0game.queue.out" 2>&1
echo "chain done"
