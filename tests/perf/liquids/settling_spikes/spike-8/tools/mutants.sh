#!/bin/bash
# Spike 8, Step 9: five mutants, one a cure, each a one-line break of that cure
# in the shader, each followed by Step 7's check on Vulkan (run_one.sh: the
# worktree's tests/godot_safe.sh, -d): 1 the round bound at 3, 2 the seat's
# quotient not taken, 3 the test of the giving cell's walk dropped, 4 the
# gather's count ignored (cures.py --mutant), 5 S33's "alone" test always true
# (liq_merge_split). Each shader is restored after its run and compared (cmp)
# with the good copy; then Step 7's check runs once more, green.
W=/private/tmp/claude-501/s/920716249564/scratchpad/a3dev
T=/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling_spikes/spike-8/tools
GOOD=/private/tmp/claude-501/s/920716249564/scratchpad/a3dev_work/final
SH=$W/src/shaders/liquids
STATES="states poured fill scene=pour2@140 scene=pour2@150 bare=rise:Oil@40@round4@3"
cd "$W" || exit 1
for m in 1 2 3 4; do
  python3 -B $T/cures.py $T/spike6_texts $W 4 --mutant $m
  diff $GOOD/liq_flat_plan.glsl $SH/liq_flat_plan.glsl; diff $GOOD/liq_flat_apply.glsl $SH/liq_flat_apply.glsl
  $T/run_one.sh m${m}_vulkan 1500 --path . --rendering-driver vulkan -d --script $T/flat_parity.gd -- arm=lz $STATES
  python3 -B $T/cures.py $T/spike6_texts $W 4
  cmp $GOOD/liq_flat_plan.glsl $SH/liq_flat_plan.glsl && cmp $GOOD/liq_flat_apply.glsl $SH/liq_flat_apply.glsl && echo "m$m restored: equal to the good copy"
done
sed -i '' 's/        if (j != i \&\& particles\[j \* PARTICLE_WORDS + W_AMOUNT\] > 0 \&\& same_key(i, j)) {/        if (false \&\& j != i \&\& particles[j * PARTICLE_WORDS + W_AMOUNT] > 0 \&\& same_key(i, j)) {/' $SH/liq_merge_split.glsl
diff $GOOD/liq_merge_split.glsl $SH/liq_merge_split.glsl
$T/run_one.sh m5_vulkan 1500 --path . --rendering-driver vulkan -d --script $T/lone_parity.gd -- arm=lz hand cases
cp $GOOD/liq_merge_split.glsl $SH/liq_merge_split.glsl
cmp $GOOD/liq_merge_split.glsl $SH/liq_merge_split.glsl && echo "m5 restored: equal to the good copy"
$T/run_one.sh m0_green_lz_vulkan 1500 --path . --rendering-driver vulkan -d --script $T/flat_parity.gd -- arm=lz $STATES
$T/run_one.sh m0_green_lone_vulkan 1500 --path . --rendering-driver vulkan -d --script $T/lone_parity.gd -- arm=lz hand cases
