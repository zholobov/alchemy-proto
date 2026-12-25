#!/bin/bash
# Controller's sample re-runs of spike 7 part 3's rows, on an independent copy
# (scratchpad/chk9 = 079f573 + spike-3.diff, imported). Four lanes, one Godot
# process a lane at a time; every run headless, under timeout, no -d.
set -u
S=/private/tmp/claude-501/s/920716249564/scratchpad
S7=/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling_spikes/spike-7
export WT=$S/chk9
export OUT=$S/ctl9
export JOBS=1 RUN96_JOBS=1 CAP=1800 SPK_PAST=100
mkdir -p "$OUT"
F9=flat,change,both,paceup,paydue
FX=$F9,loudx
LT=$FX,loudfall
LU=$FX,loudfall,lone,loudway
arm() { # arm <name> <spike> <shift or -> <boundary 1 or -> <job>
	(
		if [ "$3" = "-" ]; then unset SPK_SHIFT; else export SPK_SHIFT="$3"; fi
		if [ "$4" = "1" ]; then export SPK_BOUNDARY=1; else unset SPK_BOUNDARY; fi
		"$S7/tools/compare_arm.sh" "$1" "$2" "$5" > "$OUT/queue_$1.out" 2>&1
		echo "$(date '+%H:%M:%S') $1 exit $?"
	)
}
fixt() { # fixt <name> <spike or ->
	local out="$OUT/fixt_$1_boundary.txt"
	(
		cd "$WT" || exit 1
		export SPK_BOUNDARY=1
		if [ "$2" = "-" ]; then unset LIQ_SPIKE; else export LIQ_SPIKE="$2"; fi
		timeout 1500 godot --path . --headless --script "$S7/tools/spk_fixtures2.gd" < /dev/null > "$out" 2>&1
		echo "$(date '+%H:%M:%S') fixtures $1 boundary exit $?"
	)
}
(
	arm a35_LU $LU - - family@a3:5
	arm a35_LUs3 $LU 3 - family@a3:5
	arm a35_LTs2 $LT 2 - family@a3:5
	arm a35_FXs3 $FX 3 - family@a3:5
) &
(
	fixt LU $LU
	arm f9_R0 - - - family@fill:9/16
	arm f9_FX $FX - - family@fill:9/16
	arm f9_FXlone $FX,lone - - family@fill:9/16
	arm f9_LU $LU - - family@fill:9/16
) &
(
	arm pk_LT $LT - - pockets
	arm pk_FX $FX - - pockets@pockets:rest:6:2:0
) &
(
	arm pw_LU $LU - - pours@pour:Water
	arm rise_LU $LU - 1 b:rise:Oil
) &
wait
echo "$(date '+%H:%M:%S') ctl9 ended"
