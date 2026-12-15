#!/bin/zsh
# round 8b (controller, 2026-12-14): the scenes of the amendment's table not yet run under the law in its written rounding (tree3, mass p)
R=/private/tmp/claude-501/s/920716249564/scratchpad/diagc/run2.sh
export TREE=tree3
l=v0_p
$R mix $l 3 5 half Water Oil; $R mix $l 3 5 half Acid Water
$R film $l 0 4 Water Oil; $R film $l 0 4 Acid Water
$R mix $l 7 8 one; $R mix $l 6 8 one; MIX_CAPS=0 $R mix $l 7 8 one
MIX_LID=1 MIX_CAPS=0 $R mix $l 7 8 one; MIX_LID=1 MIX_CAPS=0 $R mix $l 6 8 one
MIX_LOWER_KIND=sediment MIX_BEAD_Q=262144 MIX_BASE=0 $R mix $l 0 0 one Sand Water
MIX_LOWER_KIND=sediment MIX_BEAD_Q=262144 MIX_BASE=0 $R mix $l 0 0 one "Iron Filings" Water
echo "ROUND8B DONE"
