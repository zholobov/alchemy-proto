#!/bin/zsh
# round 8a (controller, 2026-12-14): the as-built references the amendment's scene table still lacks, one at a time
R=/private/tmp/claude-501/s/920716249564/scratchpad/diagc/run2.sh
export TREE=tree3
l=asbuilt
$R mix $l 3 5 half Water Oil; $R mix $l 3 5 half Acid Water
$R film $l 1 3; $R film $l 0 3; $R film $l 0 1; $R film $l 0 4
MIX_BASE=0 MIX_CAPS=0 $R mix $l 3 5 half
MIX_BEAD_Q=262144 $R mix $l 0 0 one Mercury Oil
$R mix $l 7 0 one
echo "ROUND8A DONE"
