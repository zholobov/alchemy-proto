#!/bin/zsh
# args: kind variant rest...   kind film: l r [lower film] ; kind sink: scene ticks
D=/private/tmp/claude-501/s/920716249564/scratchpad/diagc
C=/Users/zholobov/src/gd-alchemy-proto/.superpowers/sdd/2026-11-23-liquid-settling/diagnosis/controller
kind=$1; v=$2; shift 2
tree=tree; env_v=256890; env_d=""; env_m=""
case $v in
  asbuilt) env_v="";;
  c1) env_d=1;;
  v0) ;;
  c2a) tree=tree2; env_m=a;;
  c2b) tree=tree2; env_m=b;;
  m_a) tree=tree2; env_v=25689; env_m=a;;
  c1_a) tree=tree2; env_d=1; env_m=a;;
esac
cd $D/$tree
if [ $kind = film ]; then
  tag="film_$1_$2"; [ -n "$3" ] && tag="${tag}_$3_$4"
  out=$C/${tag}_$v.log
  DIAG_VARIANT=$env_v DIAG_V0D=$env_d DIAG_MASS=$env_m nice -n 5 timeout 900 godot --path . --headless --script diag/film_trace.gd -- $1 $2 120 0 $3 $4 < /dev/null > $out 2>&1
  echo "== $tag $v: status $? errors $(grep -c 'SCRIPT ERROR' $out) | $(grep '^END' $out)"
else
  tag="sink_trace_${1#sink:}"
  out=$C/${tag}_$v.log
  DIAG_VARIANT=$env_v DIAG_V0D=$env_d DIAG_MASS=$env_m nice -n 5 timeout 900 godot --path . --headless --script diag/sink_trace.gd -- $1 $2 < /dev/null > $out 2>&1
  echo "== $tag $v: status $? errors $(grep -c 'SCRIPT ERROR' $out) | $(grep '^tick' $out | sed -n '7p;30p' | cut -c1-110 | tr '\n' ';')"
fi
