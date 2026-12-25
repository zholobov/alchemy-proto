#!/bin/bash
# Spike 7 part 3: every table of report-3.md from the logs, into logs/tables3/.
# usage: tables3.sh [gates]     (with "gates": also the probe's gates over the arms' logs, one Godot
#                                process at a time, headless, under timeout; without: no Godot run)
# A table whose logs are not there yet is written with what there is; the judging tool marks a scene
# judged on fewer samples.
# The arms: LS = FX with loudsink (the change as first built); LT = FX with loudfall; LTL = LT with lone;
# LU = LT with lone and loudway; LUU = LU with uplight; LUUR = LUU with ride.
set -u
S7=/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling_spikes/spike-7
cd "$S7" || exit 1
export PYTHONDONTWRITEBYTECODE=1
T=logs/tables3
mkdir -p "$T"
R0="R0=logs/R0,logs/R0s+logs/R0cs"
FX="FX=logs/FX,logs/FXs+logs/FXcs"
LT="LT=logs/LT,logs/LTs"
LU="LU=logs/LU,logs/LUs"
LUU="LUU=logs/LUU,logs/LUUs"
LTL="LTL=logs/LTL,logs/LTLs"
LS="LS=logs/LS,logs/LSs"

# 1. the two-sample judging: each change against the candidate without it, and against R0
j() { # <out> <ref> <cand>
	local out="$1"; shift
	local c="${2#*=}"; c="${c%%,*}"; c="${c%%+*}"
	[ -d "$c" ] || return 0
	python3 tools/judge2.py "$@" > "$T/$out" 2>&1
	echo "$out: $(grep -m1 'later or worse on any measure' "$T/$out")"
}
j judge_FX_R0.md "$R0" "$FX"
j judge_LS_FX.md "$FX" "$LS"
j judge_LS_R0.md "$R0" "$LS"
j judge_LT_FX.md "$FX" "$LT"
j judge_LT_R0.md "$R0" "$LT"
j judge_LTL_LT.md "$LT" "$LTL"
j judge_LU_LT.md "$LT" "$LU"
j judge_LU_FX.md "$FX" "$LU"
j judge_LU_R0.md "$R0" "$LU"
j judge_LUU_LU.md "$LU" "$LUU"
j judge_LUU_LT.md "$LT" "$LUU"
j judge_LUU_FX.md "$FX" "$LUU"
j judge_LUU_R0.md "$R0" "$LUU"

# 2. the bare scenes with the tick boundary (one sample an arm)
R0B="R0b=logs/R0b+logs/R0bb"; FXB="FXb=logs/FXb+logs/FXbb"
j judge_bare_FX_R0.md "$R0B" "$FXB"
j judge_bare_LT_FX.md "$FXB" "LTb=logs/LTb"
j judge_bare_LT_R0.md "$R0B" "LTb=logs/LTb"
j judge_bare_LTL_LT.md "LTb=logs/LTb" "LTLb=logs/LTLb"
j judge_bare_LTL_R0.md "$R0B" "LTLb=logs/LTLb"
j judge_bare_LU_LT.md "LTb=logs/LTb" "LUb=logs/LUb"
j judge_bare_LU_R0.md "$R0B" "LUb=logs/LUb"
j judge_bare_LUU_LU.md "LUb=logs/LUb" "LUUb=logs/LUUb"
j judge_bare_LUU_LT.md "LTb=logs/LTb" "LUUb=logs/LUUb"
j judge_bare_LUU_FX.md "$FXB" "LUUb=logs/LUUb"
j judge_bare_LUU_R0.md "$R0B" "LUUb=logs/LUUb"
j judge_bare_LUUR_LUU.md "LUUb=logs/LUUb" "LUURb=logs/LUURb"
j judge_bare_LUUR_R0.md "$R0B" "LUURb=logs/LUURb"

# 3. the fixtures with the tick boundary
F2=logs/fixtures2; F3=logs/fixtures3
fx() { # <out> <ref name=file> <cand name=file>
	[ -f "${2#*=}" ] && [ -f "${3#*=}" ] && python3 tools/judge2.py --fixtures "$2" "$3" > "$T/$1" 2>&1 && echo "$1: $(sed -n 5,7p "$T/$1" | tr '\n' ' ' | cut -c1-200)"
}
fx judge_fixtures_FX_R0.md "R0=$F2/R0_boundary.txt" "FX=$F2/FX_boundary.txt"
fx judge_fixtures_LT_FX.md "FX=$F2/FX_boundary.txt" "LT=$F3/LT_boundary.txt"
fx judge_fixtures_LTL_LT.md "LT=$F3/LT_boundary.txt" "LTL=$F3/LTL_boundary.txt"
fx judge_fixtures_LU_LTL.md "LTL=$F3/LTL_boundary.txt" "LU=$F3/LU_boundary.txt"
fx judge_fixtures_LU_LT.md "LT=$F3/LT_boundary.txt" "LU=$F3/LU_boundary.txt"
fx judge_fixtures_LU_R0.md "R0=$F2/R0_boundary.txt" "LU=$F3/LU_boundary.txt"
fx judge_fixtures_LUU_LU.md "LU=$F3/LU_boundary.txt" "LUU=$F3/LUU_boundary.txt"
fx judge_fixtures_LUU_LT.md "LT=$F3/LT_boundary.txt" "LUU=$F3/LUU_boundary.txt"
fx judge_fixtures_LUU_FX.md "FX=$F2/FX_boundary.txt" "LUU=$F3/LUU_boundary.txt"
fx judge_fixtures_LUU_R0.md "R0=$F2/R0_boundary.txt" "LUU=$F3/LUU_boundary.txt"
fx judge_fixtures_LUUR_LUU.md "LUU=$F3/LUU_boundary.txt" "LUUR=$F3/LUUR_boundary.txt"
fx judge_fixtures_LUUR_R0.md "R0=$F2/R0_boundary.txt" "LUUR=$F3/LUUR_boundary.txt"
args=("R0=$F2/R0_boundary.txt" "FX=$F2/FX_boundary.txt")
for a in LS LT LTL LU LUU LUUR; do [ -f "$F3/${a}_boundary.txt" ] && args+=("$a=$F3/${a}_boundary.txt"); done
python3 tools/fixtures2.py "${args[@]}" > "$T/fixtures_boundary.md" 2>&1

# 4. 1b: the scenes of two liquids
TWO="--only=a,gen,fill,pit,c,pour2,w:"
R02="R0=logs/R0c+logs/R0,logs/R0cs+logs/R0s"; FX2="FX=logs/FXc+logs/FX,logs/FXcs+logs/FXs"
python3 tools/p3_twoliquid.py "$TWO" "$R02" "F9=logs/F9c+logs/F9,logs/F9cs" "$FX2" > "$T/twoliquid_R0_F9_FX.md" 2>&1
[ -d logs/LT ] && python3 tools/p3_twoliquid.py "$TWO" "$R02" "$FX2" "LT=logs/LT,logs/LTs" > "$T/twoliquid_R0_FX_LT.md" 2>&1
[ -d logs/LUU ] && python3 tools/p3_twoliquid.py "$TWO" "$R02" "$FX2" "LUU=logs/LUU,logs/LUUs" > "$T/twoliquid_R0_FX_LUU.md" 2>&1
tail -1 "$T/twoliquid_R0_F9_FX.md"

# 5. a3:5 alone: every sample of every arm (sorted from / at rest, in ticks of the run; unsorted q at the end)
python3 tools/p3_a35_table.py > "$T/a3_5_samples.md" 2>&1

# 6. the books, the script errors, the hashes
P3DIRS="FXc FXcs F9c F9cs R0c R0cs R0p R0bb FXbb FXz R0z LS LSs LSb LWR LWRb LT LTs LTs2 LTs3 LTs4 LTb LTL LTLs LTLb LU LUs LUs2 LUs3 LUs4 LUb LUU LUUs LUUs1 LUUs2 LUUs3 LUUs4 LUUb LUUR LUURb LTU LTUs1 LTUs2 LTUs3 LTUs4 FXUs3 LR LRs LF LFs LFU LFUs"
dirs=()
for d in $P3DIRS; do [ -d "logs/$d" ] && dirs+=("logs/$d"); done
for f in $F3/*_boundary.txt; do dirs+=("$f"); done
python3 tools/books.py "${dirs[@]}" > "$T/books.txt" 2>&1
{
	echo "# files holding SCRIPT ERROR in the logs of part 3, with the count of such lines (a folder not listed holds none)"
	for d in $P3DIRS LTcost LUUcost LScost LWcost fixtures3; do
		[ -d "logs/$d" ] || continue
		grep -r -c 'SCRIPT ERROR' "logs/$d" 2>/dev/null | grep -v ':0$'
	done
	echo "# the pockets set: the fixtures that stopped, by arm"
	for d in R0p FX FC LWR LT LTL LU LUU LUUR; do
		f="logs/$d/pockets.log"; [ -f "$f" ] || continue
		echo "$d: rows $(grep -c '^ROW' "$f"), script errors $(grep -c 'SCRIPT ERROR' "$f"), fixtures: $(awk '/^CRS /{s=$2} /SCRIPT ERROR/{print s}' "$f" | sort -u | tr '\n' ' ')"
	done
} > "$T/script_errors.txt" 2>&1
hc() { [ -d "logs/$1" ] && { echo "## logs/$1 against logs/$2"; python3 tools/hashcheck.py "logs/$1" "logs/$2" | grep -v '^EQUAL'; }; }
{
	echo "# before the first change of part 3 (every switch of parts 2 and 3 off); the lines other than EQUAL"
	hc FXc FX; hc FXcs FXs; hc R0c R0; hc R0cs R0s
	echo "# after the last change (every switch of parts 2 and 3 off)"
	hc FXz FX; hc R0z R0
	echo "# one-liquid scenes: LT (FX with loudfall) against FX: the scenes that end on FX's hash"
	[ -d logs/LT ] && python3 tools/hashcheck.py logs/LT logs/FX | grep '^EQUAL' | awk '{printf "%s ", $2} END {print ""}'
	echo "# the order set: the arm's seeded shuffle (the cost chain's) against the arm's own order.log (threads reversed)"
	for p in "LTcost/LTshuf LT" "LUUcost/LUUshuf LUU" "LScost/LSshuf LS"; do
		a="${p% *}"; b="${p#* }"
		[ -f "logs/$a/order.log" ] && [ -f "logs/$b/order.log" ] && { echo "## logs/$a against logs/$b"; python3 tools/hashcheck.py "logs/$a" "logs/$b"; }
	done
} > "$T/hashcheck.txt" 2>&1
echo "hashcheck: lines with DIFFER: $(grep -c 'DIFFER' "$T/hashcheck.txt")"

# 7. the cost counts
{
	for a in LUU LT LS LW; do
		d="logs/${a}cost/cost"; [ -d "$d" ] || continue
		echo "## $a"
		grep -h '^COST' "$d"/cost_poured_57_*.txt "$d"/cost_fill_52_*.txt 2>/dev/null | grep 'the four phases\|most steps a particle\| p[0-3]: '
		grep -h . "$d"/crowd_laid_*.txt "$d"/crowd_scaled_*.txt 2>/dev/null | grep -v '^Godot\|^Loaded\|^$' | head -24
	done
} > "$T/cost.txt" 2>&1

# 8. the particles moving after the stop (the controller's added item, a)
python3 tools/p3_moving.py pour:Water,pour:Mercury,g:fill,g:poured,fill:16/16,b:dam:Water,b:column R0=logs/R0 R0s=logs/R0s FX=logs/FX "FXs=logs/FXcs+logs/FXs" LT=logs/LT LUU=logs/LUU "R0b=logs/R0bb" "FXb=logs/FXbb" "LUUb=logs/LUUb" > "$T/moving.md" 2>&1

# 9. the gates (a Godot run each)
if [ "${1:-}" = "gates" ]; then
	for a in LT LTs LU LUs LUU LUUs; do
		[ -f "logs/$a/family.log" ] && tools/gates7.sh "logs/$a" "$T/gates_$a.txt"
	done
fi
echo "tables3 done"
