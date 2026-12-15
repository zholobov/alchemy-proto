#!/bin/zsh
# args: kind label rest...   label: asbuilt | <face>_<mass>, face m | c1 | v0, mass r (the law in force) | a | b | u | t | z
#   kind mix: a b pattern [lower upper]   (env MIX_BASE, MIX_CAPS)
#   kind film: l r [lower film]
#   kind sink: scene ticks
#   kind scene: set scene
#   kind cells: scene ticks row up [every]
D=/private/tmp/claude-501/s/920716249564/scratchpad/diagc
C=/Users/zholobov/src/gd-alchemy-proto/.superpowers/sdd/2026-11-23-liquid-settling/diagnosis/controller
kind=$1; label=$2; shift 2
env_v=256890; env_d=""; env_m=""
if [ $label = asbuilt ]; then env_v=""; else
  face=${label%%_*}; mass=${label##*_}
  case $face in m) env_v=25689;; c1) env_d=1;; v0) ;; esac
  case $mass in r) ;; *) env_m=$mass;; esac
fi
cd $D/${TREE:-tree2}
run() { DIAG_VARIANT=$env_v DIAG_V0D=$env_d DIAG_MASS=$env_m nice -n 5 timeout 5400 godot --path . --headless --script "$@" < /dev/null; }
case $kind in
  mix)
    tag="mix_$1_$2_$3"; [ -n "$MIX_BASE" ] && tag="${tag}_base${MIX_BASE}"; [ -n "$MIX_CAPS" ] && tag="${tag}_caps${MIX_CAPS}"; [ -n "$MIX_BEAD_Q" ] && tag="${tag}_bead${MIX_BEAD_Q}"; [ -n "$MIX_LID" ] && tag="${tag}_lid"; [ -n "$MIX_LOWER_KIND" ] && tag="${tag}_${MIX_LOWER_KIND}"; [ -n "$4" ] && tag="${tag}_$4_$5"
    out=$C/${tag}_$label.log
    run diag/mix_trace.gd -- $1 $2 $3 150 $4 $5 > $out 2>&1
    echo "== $tag $label: status $? errors $(grep -c 'SCRIPT ERROR' $out) | $(grep '^END' $out | sed 's/END first tick of the last sleep/sleep/; s/ticks not wholly skipped/awake/; s/largest u face/u/; s/lower liquid above the interface row/above/; s/lower liquid a column, spread/spread/; s/ | interface row.*leads: / | /' | cut -c1-220)";;
  film)
    tag="film_$1_$2"; [ -n "$3" ] && tag="${tag}_$3_$4"
    out=$C/${tag}_$label.log
    run diag/film_trace.gd -- $1 $2 120 0 $3 $4 > $out 2>&1
    echo "== $tag $label: status $? errors $(grep -c 'SCRIPT ERROR' $out) | $(grep '^END' $out)";;
  sink)
    tag="sink_trace_${1#sink:}"
    out=$C/${tag}_$label.log
    run diag/sink_trace.gd -- $1 $2 > $out 2>&1
    echo "== $tag $label: status $? errors $(grep -c 'SCRIPT ERROR' $out) | $(grep '^tick' $out | sed -n '7p;13p;30p' | cut -c1-70 | tr '\n' ';')";;
  scene)
    out=$C/scene_$(echo $2 | tr ':' '_')_$label.log
    run tests/perf/liquids/settling/settling_probe.gd -- --set=$1 --scene=$2 > $out 2>&1
    echo "== $2 $label: status $? errors $(grep -c 'SCRIPT ERROR' $out) | $(grep '^SCENE' $out | sed 's/ | over.*| unsorted/ | unsorted/; s/ | live.*| moving/ | moving/; s/ gas.*//' | cut -c1-200)";;
  cells)
    out=$C/cells_$(echo $1 | tr ':' '_')_$label.log
    run diag/cell_dump.gd -- "$@" > $out 2>&1
    echo "== cells $1 $label: status $? errors $(grep -c 'SCRIPT ERROR' $out)";;
esac
