#!/bin/bash
# Spike 8, Step 9: mutant 1 again (its first run's log was overwritten: run_one.sh
# was edited on disk while that run's shell was reading it), then the shader
# restored and Step 7's settle check once more, green.
W=/private/tmp/claude-501/s/920716249564/scratchpad/a3dev
T=/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling_spikes/spike-8/tools
GOOD=/private/tmp/claude-501/s/920716249564/scratchpad/a3dev_work/final
SH=$W/src/shaders/liquids
STATES="states poured fill scene=pour2@140 scene=pour2@150 bare=rise:Oil@40@round4@3"
cd "$W" || exit 1
python3 -B $T/cures.py $T/spike6_texts $W 4 --mutant 1
diff $GOOD/liq_flat_plan.glsl $SH/liq_flat_plan.glsl
$T/run_one.sh m1_vulkan 1500 --path . --rendering-driver vulkan -d --script $T/flat_parity.gd -- arm=lz $STATES
python3 -B $T/cures.py $T/spike6_texts $W 4
cmp $GOOD/liq_flat_plan.glsl $SH/liq_flat_plan.glsl && cmp $GOOD/liq_flat_apply.glsl $SH/liq_flat_apply.glsl && cmp $GOOD/liq_merge_split.glsl $SH/liq_merge_split.glsl && echo "m1 restored: the three shaders equal the good copies"
$T/run_one.sh m0_green2_lz_vulkan 1500 --path . --rendering-driver vulkan -d --script $T/flat_parity.gd -- arm=lz $STATES
