#!/bin/bash
# Diagnosis seat's queue 2: one Godot at a time, each under timeout, stdin closed, nice 5. Waits (bounded) for queue 1.
W=/Users/zholobov/src/gd-alchemy-proto/.superpowers/sdd/2026-11-23-liquid-settling/diagnosis/two-liquid
S=/private/tmp/claude-501/s/920716249564/scratchpad/diag2/tree
R=/Users/zholobov/src/gd-alchemy-proto
SW=$S/.superpowers/sdd/2026-11-23-liquid-settling/diagnosis/two-liquid
log() { echo "$(date +%H:%M:%S) $*" >> $W/logs/queue2.txt; }
for i in $(seq 1 420); do grep -q 'queue1 done' $W/logs/queue1.txt 2>/dev/null && break; sleep 10; done
grep -q 'queue1 done' $W/logs/queue1.txt || { log "gave up waiting for queue1"; exit 1; }
log "start"
cp $W/trace.gd $W/hand.gd $SW/
cd $S
for f in stage_merge_split stage_gradient stage_jacobi; do cp src/liquids/twin/$f.gd $W/logs/sw_$f.orig.gd; done
python3 $W/scratch_switches.py $S >> $W/logs/queue2.txt 2>&1
for f in stage_merge_split stage_gradient stage_jacobi; do diff -u $W/logs/sw_$f.orig.gd src/liquids/twin/$f.gd; done > $W/logs/scratch_switches.diff
WATERS=576716,576716,576716,576716,576716,576716,471859,471859,471859,471859,471859,471859
# s <log name> <timeout> <env assignments...> -- <script> <args...>   (runs on the scratch copy)
s() { local name=$1 to=$2; shift 2; local envs=(); while [ "$1" != "--" ]; do envs+=("$1"); shift; done; shift; local script=$1; shift
  env "${envs[@]}" nice -n 5 timeout $to godot --path $S --headless --script $SW/$script -- "$@" < /dev/null > $W/logs/$name.log 2>&1; log "$name exit $?"; }
r() { local name=$1 to=$2; shift 2; local script=$1; shift
  nice -n 5 timeout $to godot --path $R --headless --script $W/$script -- "$@" < /dev/null > $W/logs/$name.log 2>&1; log "$name exit $?"; }
# control: the patched copy with no switch set must give the repository's a1 (hash -448086488805750379)
s sw_control_a1 600 DIAG_NONE=1 -- trace.gd --scene=a1 --ticks=90 --byrow=on --rows=8:9
# A. the face law (P1)
s p1_face_x7 300 DIAG_FACE=1 -- hand.gd --bead= --pocket= --waters=$WATERS --ticks=8 --p=on
s p1_face_lay4m 900 DIAG_FACE=1 -- trace.gd --scene=lay:4:m --ticks=300 --byrow=on --rows=8:9
s p1_face_a1 600 DIAG_FACE=1 -- trace.gd --scene=a1 --ticks=120 --byrow=on --rows=8:9
s p1_face_wl8w 900 DIAG_FACE=1 -- trace.gd --scene=wl:8:w --ticks=300
# a passing one-liquid scene, quick: water laid over a water floor, level 3/8
r base_wl6w 600 trace.gd --scene=wl:6:w --ticks=120
s p1_face_wl6w 600 DIAG_FACE=1 -- trace.gd --scene=wl:6:w --ticks=120
s p3_lone_wl6w 600 DIAG_LONE_SPLIT=16384 -- trace.gd --scene=wl:6:w --ticks=120
# B. the size rule's halves on a1
s sw_nomend_a1 600 DIAG_NO_MEND=1 -- trace.gd --scene=a1 --ticks=120 --byrow=on --rows=8:9
s sw_nodivide_a1 600 DIAG_NO_DIVIDE=1 -- trace.gd --scene=a1 --ticks=120 --byrow=on --rows=8:9
# C. the lone split (P3)
s p3_lone_a1 600 DIAG_LONE_SPLIT=16384 -- trace.gd --scene=a1 --ticks=200 --byrow=on --rows=8:9
s p3_lone_x1 300 DIAG_LONE_SPLIT=16384 -- hand.gd --water=786432 --bead=40000 --pocket=40000 --ticks=120
s p3_lone32_a1 600 DIAG_LONE_SPLIT=32768 -- trace.gd --scene=a1 --ticks=200 --byrow=on --rows=8:9
# G. the pour2:wm tail, the surface's profile in the two arms
r pour2_wm_m1_tail 2400 trace.gd --scene=pour2:wm --warm=204 --ticks=3 --byrow=on --rows=60:70 --dump=205
r pour2_wm_m3_tail 2400 trace.gd --scene=pour2:wm --size=off --warm=176 --ticks=3 --byrow=on --rows=60:70 --dump=177
# E. the game scenes under the face law
s p1_face_game_poured 1500 DIAG_FACE=1 -- trace.gd --scene=game:poured --ticks=150 --byrow=on --rows=67:69
s p1_face_game_laid_scaled 1500 DIAG_FACE=1 -- trace.gd --scene=game:laid_scaled --ticks=130 --byrow=on --rows=67:69
# F. the size rule's halves on game:laid_scaled
s sw_nomend_game_laid_scaled 1500 DIAG_NO_MEND=1 -- trace.gd --scene=game:laid_scaled --ticks=130 --byrow=on --rows=67:69
s sw_nodivide_game_laid_scaled 1500 DIAG_NO_DIVIDE=1 -- trace.gd --scene=game:laid_scaled --ticks=130 --byrow=on --rows=67:69
# D. a passing one-liquid pour: the repository's law, then each trial
r base_pour_water 1500 trace.gd --scene=pour:Water --ticks=220
s p1_face_pour_water 1500 DIAG_FACE=1 -- trace.gd --scene=pour:Water --ticks=220
s p3_lone_pour_water 1500 DIAG_LONE_SPLIT=16384 -- trace.gd --scene=pour:Water --ticks=220
log "queue2 done"
