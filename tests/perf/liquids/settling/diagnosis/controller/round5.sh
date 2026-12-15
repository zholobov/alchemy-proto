#!/bin/zsh
# round 5 (controller, 2026-12-14): the scenes not yet run against candidate 3q, one at a time
R=/private/tmp/claude-501/s/920716249564/scratchpad/diagc/run2.sh
for l in asbuilt v0_q; do
  $R mix $l 7 8 one
  $R mix $l 6 8 one
  MIX_CAPS=0 $R mix $l 7 8 one
  MIX_LOWER_KIND=sediment $R mix $l 3 5 half Sand Water
  MIX_LOWER_KIND=sediment MIX_BEAD_Q=262144 MIX_BASE=0 $R mix $l 0 0 one Sand Water
  MIX_LOWER_KIND=sediment MIX_BEAD_Q=262144 MIX_BASE=0 $R mix $l 0 0 one "Iron Filings" Water
  MIX_LOWER_KIND=sediment $R mix $l 3 5 half "Iron Filings" Water
  MIX_LOWER_KIND=sediment MIX_BEAD_Q=262144 $R mix $l 0 0 one "Iron Filings" Water
done
$R mix v0_q 0 8 half Mercury Oil
$R mix v0_q 0 8 half Acid Water
$R mix v0_z 7 8 one
MIX_CAPS=0 $R mix v0_z 7 8 one
echo "ROUND5 DONE"
