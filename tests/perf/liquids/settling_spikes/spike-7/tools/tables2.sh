#!/bin/bash
# Spike 7 part 2: every table of report-2.md, made again from the logs alone (no Godot).
# usage: tables2.sh   (writes logs/tables2/*.md, *.json, *.txt)
S=/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling_spikes
D=$S/spike-7
T=logs/tables2
mkdir -p "$D/$T"
cd "$D" || exit 1
v() { # v <A> <B> [extra args]: one verdict table
	local a="$1" b="$2"; shift 2
	[ -d "logs/$a" ] && [ -d "logs/$b" ] && python3 tools/verdict.py "logs/$a" "logs/$b" "$@" > "$T/verdict_${a}_${b}.md" 2> "$T/verdict_${a}_${b}.err"
}
v R0 FC --yard logs/R0s --json "$T/verdict_R0_FC.json"
v FX FC --json "$T/verdict_FX_FC.json"
v R0 R0s
v FX FXs
for a in C1a C1g C2 C3 FXover FXover1; do v FX $a; v R0 $a; done
v R0b FXb; v R0b FCb; v FXb FCb
{
	for p in "R0 R0s" "R0 FX" "FX FXs" "FX C1a" "FX C1g" "FX C2" "FX C3" "FX FC" "R0 FC"; do
		set -- $p
		[ -d "logs/$1" ] && [ -d "logs/$2" ] && { echo "## $1 and $2, the scenes both ran"; python3 tools/stranded.py "logs/$1" "logs/$2"; echo; }
	done
} > "$T/stranded.txt"
python3 tools/escenes.py logs/R0 logs/FX logs/FC > "$T/escenes.md" 2> "$T/escenes.err"
python3 tools/fixtures2.py R0=logs/fixtures2/R0.txt FX=logs/fixtures2/FX.txt C1g=logs/fixtures2/C1g.txt C2=logs/fixtures2/C2.txt C3=logs/fixtures2/C3.txt FC=logs/fixtures2/FC.txt > "$T/fixtures.md" 2> "$T/fixtures.err"
python3 tools/fixtures2.py R0=logs/fixtures2/R0_boundary.txt FX=logs/fixtures2/FX_boundary.txt C1g=logs/fixtures2/C1g_boundary.txt FC=logs/fixtures2/FC_boundary.txt > "$T/fixtures_boundary.md" 2> "$T/fixtures_boundary.err"
{
	echo "## FXchk (FX with every new switch off, the law files as they stand) against part 1's FX"; python3 tools/hashcheck.py logs/FXchk logs/FX
	echo "## R0chk (the tree's law, the files as they stand) against part 1's R0"; [ -d logs/R0chk ] && python3 tools/hashcheck.py logs/R0chk logs/R0
} > "$T/hashcheck.txt" 2>&1
python3 tools/order_ticks.py logs/R0 logs/FC > "$T/order_ticks_R0_FC.md" 2>&1
[ -f "$T/verdict_R0_FC.json" ] && python3 tools/by_set.py "$T/verdict_R0_FC.json" > "$T/by_set_R0_FC.md" 2>&1
python3 tools/books.py logs/C1a logs/C1g logs/C1gb logs/C2 logs/C3 logs/FC logs/FCb logs/FXb logs/R0b logs/FCshuf logs/FXs logs/FXover logs/FXover1 logs/FXchk logs/FXchk2 logs/R0chk logs/BG logs/F9a logs/F9s logs/C1gs logs/C2s logs/C3s logs/FCs logs/fixtures2/*.txt > "$T/books.txt" 2>&1
{
	echo "a3:5 alone: the ROW line's sorted_from and rest (ticks from the start; the pour stops at 13), by arm"
	for d in R0 R0s F9a F9s FX FXs C3 C3s C1g C1gs C2 C2s FC FCs; do
		f=$(grep -l '"scene": "a3:5"' logs/$d/family*.log 2>/dev/null | head -1)
		[ -n "$f" ] && echo "$d: $(grep '^ROW' "$f" | grep '"scene": "a3:5"' | head -1 | grep -o '"sorted_from": [0-9-]*\|"rest": [0-9-]*' | tr '\n' ' ')"
	done
	echo "ticks with a denser liquid drawn over a lighter one in a3:5 (order_ticks.py), pairs of arms"
	for pair in "R0 FX" "R0s FXs" "F9a F9s" "C3 C3s" "C1g C1gs" "C2 C2s" "FC FCs"; do
		a=${pair% *}; b=${pair#* }
		echo "$a, $b: $(python3 tools/order_ticks.py logs/$a logs/$b 2>/dev/null | grep '| a3:5 ')"
	done
} > "$T/a3_5.txt"
{
	echo "The order set: the solver's hash (the ROW's twin_hash; the world's own hash goes on changing with the tick while the solver sleeps) of each scene with the threads reversed (the arm's own order.log) against the same arm with the threads in a seeded shuffle, by hashcheck.py; and against the family's run of the same scene (threads forward) where the names match."
	for pair in "FXshuf FX" "FCshuf FC" "FCcost/FCshuf FC" "C1gcost/C1gshuf C1g" "C3cost/C3shuf C3"; do
		a=${pair% *}; b=${pair#* }
		[ -f "logs/$a/order.log" ] && { echo "## logs/$a against logs/$b"; python3 tools/hashcheck.py "logs/$a" "logs/$b"; }
	done
	for d in FX C1g FC; do
		echo "## $d: order:<scene> (reversed) and the family's <scene> (forward), twin_hash"
		for sc in a1 gen:2:6:13:2 a3:5 fill:11/16; do
			echo "$sc: reversed $(grep '^ROW' logs/$d/order.log | grep "\"scene\": \"order:$sc\"" | head -1 | grep -o '"twin_hash": -*[0-9]*') forward $(grep '^ROW' logs/$d/family.log | grep "\"scene\": \"$sc\"" | head -1 | grep -o '"twin_hash": -*[0-9]*')"
		done
	done
} > "$T/order_hashes.txt"
{
	for n in FC C1g C3; do
		for f in logs/${n}cost/cost/cost_poured_57_$n.txt logs/${n}cost/cost/cost_fill_52_$n.txt logs/${n}cost/cost/crowd_laid_$n.txt logs/${n}cost/cost/crowd_scaled_$n.txt; do
			[ -f "$f" ] && { echo "## $f"; grep '^COST\|^CROWD' "$f"; }
		done
	done
} > "$T/cost.txt"
{
	echo "Part 2: every launch of compare_arm.sh (the arm.txt line it wrote), then every pool's lines. Each line of an arm.txt is one call; a call runs one Godot process a job, headless, under timeout, with < /dev/null, without -d."
	for d in C1a C1g C1gb C1gs C2 C2s C3 C3s FC/started_as_F13 F9a F9s FC FCb FCs FCshuf FXb FXchk FXchk2 FXover FXover1 FXs R0b R0chk BG; do
		[ -f "logs/$d/arm.txt" ] && { echo "## logs/$d/arm.txt"; cat "logs/$d/arm.txt"; }
	done
	for f in logs/pool_*.out; do echo "## $f"; cat "$f"; done
	echo "## the fixture tool's whole runs (logs/queue_P2_fix_FX.out and the pools above hold the rest)"; cat logs/queue_P2_fix_FX.out 2>/dev/null
} > "$T/godot_runs.txt"
{
	echo "The family's 58 scenes: what is left off the pool at the end, drawn and not drawn (tools/leftover.py)"
	python3 tools/leftover.py 'fill:,a1$,a3:,a5$,a6$,a7$,a8$,gen:' logs/R0 logs/R0s logs/FX logs/FXs logs/C1a logs/C1g logs/C2 logs/C3 logs/FC
} > "$T/leftover.txt" 2>&1
find "$T" -name "*.err" -empty -delete
ls "$T"
