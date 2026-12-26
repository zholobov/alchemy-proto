#!/bin/bash
# Spike 8, Step 8: the device's side of the whole scenes under LZ, one run at a
# time through run_one.sh (the worktree's tests/godot_safe.sh, -d), Vulkan then
# Metal (no driver flag: Metal is the default), each scene to the reference CRSR
# line's ticks_run.
T=/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling_spikes/spike-8/tools
for drv in vulkan metal; do
  flag=""
  [ "$drv" = vulkan ] && flag="--rendering-driver vulkan"
  for job in poured:260 fill:180 wash:160 laid:170 pour2:410; do
    scene=${job%%:*}; ticks=${job##*:}
    $T/run_one.sh h_dev_${scene}_lz_${drv} 1200 --path . $flag -d --script $T/scene_hashes.gd -- device lz $scene $ticks
  done
done
