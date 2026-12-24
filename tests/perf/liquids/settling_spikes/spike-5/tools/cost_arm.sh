#!/bin/bash
# Spike 5, part 2: the cost counts for one arm again, as part 1's
# chain_cost.sh took them for F9 (poured at tick 57 and fill at tick 52
# on the cost probe's states, the crowd laid and scaled), then the order
# set under the arm with the seeded shuffle of every pass's threads.
# One Godot process at a time, each headless and under timeout.
# usage: cost_arm.sh <worktree> <log dir> <tools dir> <arm switches> <name>
cd "$1" || exit 1
out="$2"; tools="$3"; arm="$4"; name="$5"
mkdir -p "$out/cost"
env -u LIQ_SPIKE SPK_ARM="$arm" timeout 1500 godot --path . --headless --script "$tools/spk_cost_scene.gd" -- poured 57 < /dev/null > "$out/cost/cost_poured_57_$name.txt" 2>&1
env -u LIQ_SPIKE SPK_ARM="$arm" timeout 1500 godot --path . --headless --script "$tools/spk_cost_scene.gd" -- fill 52 < /dev/null > "$out/cost/cost_fill_52_$name.txt" 2>&1
LIQ_SPIKE="$arm" timeout 400 godot --path . --headless --script "$tools/spk_crowd.gd" -- 64 256 512 1200 < /dev/null > "$out/cost/crowd_laid_$name.txt" 2>&1
LIQ_SPIKE="$arm" timeout 400 godot --path . --headless --script "$tools/spk_crowd.gd" -- scaled 64 128 256 < /dev/null > "$out/cost/crowd_scaled_$name.txt" 2>&1
LIQ_SPIKE="$arm,shuf" SETTLING_DIR="$out" SETTLING_JOBS=1 SETTLING_TIMEOUT=1200 timeout 1300 tests/perf/liquids/settling/run_arm.sh "${name}shuf" order < /dev/null > "$out/${name}shuf.queue.out" 2>&1
echo "cost chain of $name done"
