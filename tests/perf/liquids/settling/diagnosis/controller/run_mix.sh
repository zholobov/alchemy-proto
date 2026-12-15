#!/bin/zsh
# args: a b pattern variant [lower upper]   (variant: asbuilt | c1 | v0 | c2a | c2b | m_a | c1_a | asbuilt2; env MIX_BASE, MIX_CAPS)
D=/private/tmp/claude-501/s/920716249564/scratchpad/diagc
C=/Users/zholobov/src/gd-alchemy-proto/.superpowers/sdd/2026-11-23-liquid-settling/diagnosis/controller
a=$1; b=$2; pat=$3; v=$4; lower=${5:-Mercury}; upper=${6:-Water}
tree=tree; env_v=256890; env_d=""; env_m=""
case $v in
  asbuilt) env_v="";;
  c1) env_d=1;;
  v0) ;;
  c2a) tree=tree2; env_m=a;;
  c2b) tree=tree2; env_m=b;;
  m_a) tree=tree2; env_v=25689; env_m=a;;
  c1_a) tree=tree2; env_d=1; env_m=a;;
  asbuilt2) tree=tree2; env_v="";;
esac
tag="mix_${a}_${b}_${pat}"
[ -n "$MIX_BASE" ] && tag="${tag}_base${MIX_BASE}"
[ -n "$MIX_CAPS" ] && tag="${tag}_caps${MIX_CAPS}"
[ "$lower" != Mercury ] && tag="${tag}_${lower}_${upper}"
out=$C/${tag}_$v.log
cd $D/$tree && DIAG_VARIANT=$env_v DIAG_V0D=$env_d DIAG_MASS=$env_m nice -n 5 timeout 1200 godot --path . --headless --script diag/mix_trace.gd -- $a $b $pat 150 $lower $upper < /dev/null > $out 2>&1
echo "== $tag $v: status $? errors $(grep -c 'SCRIPT ERROR' $out) | $(grep '^END' $out | cut -c1-400)"
