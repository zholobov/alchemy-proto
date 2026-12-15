#!/bin/bash
# Diagnosis seat's queue 1: one Godot at a time, each under timeout, stdin closed, nice 5.
W=/Users/zholobov/src/gd-alchemy-proto/.superpowers/sdd/2026-11-23-liquid-settling/diagnosis/two-liquid
S=/private/tmp/claude-501/s/920716249564/scratchpad/diag2/tree
R=/Users/zholobov/src/gd-alchemy-proto
SW=$S/.superpowers/sdd/2026-11-23-liquid-settling/diagnosis/two-liquid
log() { echo "$(date +%H:%M:%S) $*" >> $W/logs/queue1.txt; }
# bounded wait for the game:poured trace's closing line
for i in $(seq 1 180); do grep -q '^exit ' $W/logs/game_poured_m1_rows.log 2>/dev/null && break; sleep 10; done
grep -q '^exit ' $W/logs/game_poured_m1_rows.log || { log "gave up waiting for game_poured"; exit 1; }
log "start"
cd $R
nice -n 5 timeout 300 godot --path . --headless --script $W/hand.gd -- --bead= --pocket= --waters=576716,576716,576716,576716,576716,576716,471859,471859,471859,471859,471859,471859 --ticks=8 --p=on < /dev/null > $W/logs/x7_pump_sign_m1.log 2>&1; log "x7 m1 exit $?"
nice -n 5 timeout 300 godot --path . --headless --script $W/hand.gd -- --bead= --pocket= --waters=576716,576716,576716,576716,576716,576716,471859,471859,471859,471859,471859,471859 --ticks=8 --p=on --r24=off < /dev/null > $W/logs/x7_pump_sign_m2.log 2>&1; log "x7 m2 exit $?"
# E3 on the scratch copy
mkdir -p $SW/logs
cp $W/trace.gd $W/hand.gd $SW/
cd $S
nice -n 5 timeout 900 godot --headless --import --path . < /dev/null > $W/logs/e3_import.log 2>&1; log "scratch import exit $?"
cp src/liquids/liquid_constants.gd $W/logs/e3_liquid_constants.orig.gd
sed -i '' 's/^const FLUID_FILL_Q := 524_288/const FLUID_FILL_Q := 393_216/' src/liquids/liquid_constants.gd
diff -u $W/logs/e3_liquid_constants.orig.gd src/liquids/liquid_constants.gd > $W/logs/e3a_fluid_3_8.diff
for sc in lay:4:m wl:6:m; do
  f=$W/logs/e3a_fluid_3_8_$(echo $sc | tr ':' '_').log
  nice -n 5 timeout 900 godot --path . --headless --script $SW/trace.gd -- --scene=$sc --ticks=300 < /dev/null > $f 2>&1; log "e3a $sc exit $?"
done
sed -i '' 's/^const FLUID_FILL_Q := 393_216/const FLUID_FILL_Q := 655_360/' src/liquids/liquid_constants.gd
diff -u $W/logs/e3_liquid_constants.orig.gd src/liquids/liquid_constants.gd > $W/logs/e3b_fluid_5_8.diff
for sc in lay:4:m a1; do
  f=$W/logs/e3b_fluid_5_8_$(echo $sc | tr ':' '_').log
  nice -n 5 timeout 900 godot --path . --headless --script $SW/trace.gd -- --scene=$sc --ticks=300 --byrow=on --rows=8:9 < /dev/null > $f 2>&1; log "e3b $sc exit $?"
done
nice -n 5 timeout 1500 godot --path . --headless --script $SW/trace.gd -- --scene=game:poured --ticks=150 --byrow=on --rows=67:69 < /dev/null > $W/logs/e3b_fluid_5_8_game_poured.log 2>&1; log "e3b game:poured exit $?"
cp $W/logs/e3_liquid_constants.orig.gd src/liquids/liquid_constants.gd
log "scratch constants restored"
cd $R
nice -n 5 timeout 2400 godot --path . --headless --script $W/trace.gd -- --scene=pour2:mw --warm=225 --ticks=4 --sub=on --byrow=on --rows=65:69 --dump=225,226,227 < /dev/null > $W/logs/pour2_mw_m1_t227.log 2>&1; log "pour2:mw exit $?"
log "queue1 done"
