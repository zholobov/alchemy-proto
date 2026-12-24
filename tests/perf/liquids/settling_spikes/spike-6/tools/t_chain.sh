#!/bin/bash
# Spike 6: the timing runs after the T1 Vulkan pair, one at a time, each through
# run_timed.sh (lock of record, bounded wait for a quiet machine, the run, the
# lock removed). Vulkan first, then Metal (no driver flag: Metal is the default;
# each log's driver line is printed by run_timed.sh).
T=/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling_spikes/spike-6/tools
echo "crash reports before the chain: $(find ~/Library/Logs/DiagnosticReports -type f | wc -l | tr -d ' ') files, Godot $(find ~/Library/Logs/DiagnosticReports -type f -iname '*godot*' | wc -l | tr -d ' ')"
$T/run_timed.sh t2_vulkan 1500 --path . --rendering-driver vulkan -d --script $T/t2_submissions.gd -- poured:tree,flat,flatx wash:tree,flat fill:tree,flat
$T/run_timed.sh t3_vulkan 1200 --path . --rendering-driver vulkan -d --script $T/t3_crowd.gd -- 64 128 256 512 1200 tree:64,128,256
$T/run_timed.sh t1_poured57_metal 900 --path . -d --script $T/t1_settle.gd -- poured 57 3
$T/run_timed.sh t1_fill52_metal 900 --path . -d --script $T/t1_settle.gd -- fill 52 3
$T/run_timed.sh t2_metal 1500 --path . -d --script $T/t2_submissions.gd -- poured:tree,flat,flatx wash:tree,flat fill:tree,flat
$T/run_timed.sh t3_metal 1200 --path . -d --script $T/t3_crowd.gd -- 64 128 256 512 1200 tree:64,128,256
echo "crash reports after the chain: $(find ~/Library/Logs/DiagnosticReports -type f | wc -l | tr -d ' ') files, Godot $(find ~/Library/Logs/DiagnosticReports -type f -iname '*godot*' | wc -l | tr -d ' ')"
