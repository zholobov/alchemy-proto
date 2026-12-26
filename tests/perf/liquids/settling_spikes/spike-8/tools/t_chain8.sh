#!/bin/bash
# Spike 8, Step 10 (K11): the timing runs one at a time, each through
# run_timed.sh (the lock of record, a quiet wait bounded at 40 polls of 30 s =
# 20 minutes, the run, the lock removed): T1 on poured at tick 57 (the tree's
# course; the tree's law against LZ, alternating, three takes), Vulkan then
# Metal; T2 (a call of twelve substeps) on poured, wash and fill, the tree's law
# against LZ, Vulkan then Metal (no driver flag: Metal is the default).
T=/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling_spikes/spike-8/tools
echo "crash reports before the chain: $(find ~/Library/Logs/DiagnosticReports -type f | wc -l | tr -d ' ') files, Godot $(find ~/Library/Logs/DiagnosticReports -type f -iname '*godot*' | wc -l | tr -d ' ')"
$T/run_timed.sh t1_poured57_vulkan 900 --path . --rendering-driver vulkan -d --script $T/t1_settle.gd -- poured 57 3
$T/run_timed.sh t1_poured57_metal 900 --path . -d --script $T/t1_settle.gd -- poured 57 3
$T/run_timed.sh t2_vulkan 1500 --path . --rendering-driver vulkan -d --script $T/t2_submissions.gd -- poured:tree,lz wash:tree,lz fill:tree,lz
$T/run_timed.sh t2_metal 1500 --path . -d --script $T/t2_submissions.gd -- poured:tree,lz wash:tree,lz fill:tree,lz
echo "crash reports after the chain: $(find ~/Library/Logs/DiagnosticReports -type f | wc -l | tr -d ' ') files, Godot $(find ~/Library/Logs/DiagnosticReports -type f -iname '*godot*' | wc -l | tr -d ' ')"
