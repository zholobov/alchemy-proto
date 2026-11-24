#!/bin/zsh
# usage: status.sh   one line per run of phase 2: done or where it stands
W=/Users/zholobov/src/gd-alchemy-proto/.superpowers/sdd/2026-11-02-liquids-integer-solver; L=$W/spike-4/logs
for arm in B A BX AX; do
  echo "$arm family: $(cat $L/$arm/family_*.log $L/$arm/extra.log 2>/dev/null | grep -c '  HASH') of 66 scenes"
  for f in $L/pour2/$arm/*.log(N); do r=$(grep '^POUR2' $f | cut -c1-260); echo "$arm $(basename $f .log): ${r:-$(grep '^FIRST' $f | cut -c1-90) $(grep '^T ' $f | tail -1 | cut -c1-120)}"; done
  for f in $L/$arm/pour_*.log(N); do r=$(grep '^REST' $f | cut -c1-90); echo "$arm $(basename $f .log): ${r:-$(grep '^T ' $f | tail -1 | cut -c1-60)}"; done
done
cat $L/scn/*.out 2>/dev/null | cut -c1-40 | sort | uniq -c
grep -h "^HEAP" $L/visc/*.log 2>/dev/null | cut -c1-110
cat $L/reverse_A.out $L/reverse_AX.out 2>/dev/null | grep REVERSE
uptime | sed 's/.*load/load/'
