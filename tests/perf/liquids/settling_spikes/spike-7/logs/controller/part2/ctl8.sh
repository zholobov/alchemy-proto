#!/bin/bash
# Controller's sample re-runs of spike 7 part 2's rows, on an independent copy
# (scratchpad/chk8 = 079f573 + spike-2.diff, imported). Four lanes, one Godot
# process a lane at a time; every run headless, under timeout, no -d.
set -u
S=/private/tmp/claude-501/s/920716249564/scratchpad
S7=/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling_spikes/spike-7
export WT=$S/chk8
export OUT=$S/ctl8
export JOBS=1 RUN96_JOBS=1 CAP=1800 SPK_PAST=100
mkdir -p "$OUT"
F9=flat,change,both,paceup,paydue
FX=$F9,loudx
C1G=$FX,lone,ride
FC=$FX,lone,ride,loudway
arm() { # arm <name> <spike> <shift or -> <job>
	if [ "$3" = "1" ]; then
		SPK_SHIFT=1 "$S7/tools/compare_arm.sh" "$1" "$2" "$4" > "$OUT/queue_$1.out" 2>&1
	else
		env -u SPK_SHIFT "$S7/tools/compare_arm.sh" "$1" "$2" "$4" > "$OUT/queue_$1.out" 2>&1
	fi
	echo "$(date '+%H:%M:%S') $1 exit $?"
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
	arm a35_R0 - - family@a3:5
	arm a35_R0s - 1 family@a3:5
	arm a35_F9 $F9 - family@a3:5
	arm a35_F9s $F9 1 family@a3:5
) &
(
	arm a35_FX $FX - family@a3:5
	arm a35_FXs $FX 1 family@a3:5
	arm a35_FC $FC - family@a3:5
	arm a35_FCs $FC 1 family@a3:5
) &
(
	arm f9_R0 - - family@fill:9/16
	arm f9_FX $FX - family@fill:9/16
	arm f9_C1g $C1G - family@fill:9/16
	arm pk_FX $FX - pockets@pockets:rest:6:2:3
	arm pk_C1ride $FX,ride - pockets@pockets:rest:6:2:3
	arm pk_C1lone $FX,lone - pockets@pockets:rest:6:2:3
) &
(
	fixt FX $FX
	fixt FC $FC
	fixt R0 -
) &
wait
echo "$(date '+%H:%M:%S') ctl8 ended"
