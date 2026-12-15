#!/bin/zsh
# args: label set scene     label: <face>_<mass>  face: m | c1 | v0   mass: r (law in force) | a | b | u ; or "asbuilt"
D=/private/tmp/claude-501/s/920716249564/scratchpad/diagc
C=/Users/zholobov/src/gd-alchemy-proto/.superpowers/sdd/2026-11-23-liquid-settling/diagnosis/controller
label=$1; set=$2; scene=$3
env_v=256890; env_d=""; env_m=""
if [ $label = asbuilt ]; then env_v=""; else
  face=${label%%_*}; mass=${label##*_}
  case $face in m) env_v=25689;; c1) env_d=1;; v0) ;; esac
  case $mass in r) ;; *) env_m=$mass;; esac
fi
out=$C/scene_$(echo $scene | tr ':' '_')_$label.log
cd $D/tree2 && DIAG_VARIANT=$env_v DIAG_V0D=$env_d DIAG_MASS=$env_m nice -n 5 timeout 5400 godot --path . --headless --script tests/perf/liquids/settling/settling_probe.gd -- --set=$set --scene=$scene < /dev/null > $out 2>&1
echo "== $scene $label: status $? errors $(grep -c 'SCRIPT ERROR' $out) | $(grep '^SCENE' $out | sed 's/ | over.*| unsorted/ | unsorted/; s/ | live.*| moving/ | moving/; s/ gas.*//' | cut -c1-200)"
