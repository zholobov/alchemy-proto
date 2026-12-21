#!/bin/bash
S=/private/tmp/claude-501/s/920716249564/scratchpad/a7diag2
imp() { timeout 600 godot --headless --import --path $S/$1 < /dev/null > $S/import_$1.log 2>&1; echo "$1 import exit $?"; }
imp wt & a=$!
imp t_84ef44e & b=$!
wait $a $b
imp t_65e9fc6 & a=$!
imp t_43c6e87 & b=$!
wait $a $b
imp t_f2d2e90 & a=$!
imp t_1ef7c17 & b=$!
wait $a $b
echo done
