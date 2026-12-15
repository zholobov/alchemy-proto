#!/bin/zsh
# round 7 (controller, 2026-12-14): the scenes of the set C20 names, under the law in the amendment's rounding (tree3, mass p), and the references still missing
R=/private/tmp/claude-501/s/920716249564/scratchpad/diagc/run2.sh
export TREE=tree3
MIX_BEAD_Q=262144 MIX_BASE=0 $R mix asbuilt 0 0 one
MIX_BEAD_Q=262144 MIX_BASE=0 $R mix c1_r 0 0 one
MIX_BEAD_Q=262144 MIX_BASE=0 $R mix m_r 0 0 one
for l in v0_p; do
  $R mix $l 3 5 half; $R mix $l 3 5 alt; $R mix $l 1 7 half; $R mix $l 0 8 half
  MIX_BASE=0 $R mix $l 3 5 half; MIX_CAPS=0 $R mix $l 3 5 half; MIX_BASE=0 MIX_CAPS=0 $R mix $l 3 5 half
  $R mix $l 1 3 half; $R mix $l 5 7 half; $R mix $l 4 4 half; $R mix $l 4 5 alt
  $R mix $l 3 5 half Mercury Oil; $R mix $l 0 8 half Mercury Oil
  MIX_LOWER_KIND=sediment $R mix $l 3 5 half "Iron Filings" Water
  MIX_LOWER_KIND=sediment $R mix $l 3 5 half Sand Water
  $R film $l 1 3; $R film $l 0 3; $R film $l 0 1; $R film $l 0 4; $R film $l 0 4 Mercury Oil
  MIX_BEAD_Q=262144 MIX_BASE=0 $R mix $l 0 0 one; MIX_BEAD_Q=262144 $R mix $l 0 0 one; MIX_BEAD_Q=262144 $R mix $l 0 0 one Mercury Oil
  MIX_BASE=0 $R mix $l 1 0 one; $R mix $l 5 0 one; $R mix $l 7 0 one
  $R mix $l 0 8 half Acid Water; $R mix $l 0 8 half Water Oil
  $R sink $l sink:mercury_in_oil 30
done
$R mix m_r 3 5 half
echo "ROUND7 DONE"
