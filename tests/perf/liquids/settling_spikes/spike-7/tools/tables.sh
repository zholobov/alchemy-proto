#!/bin/bash
# Spike 7: every table of the report, made again from the logs alone (no Godot).
# usage: tables.sh   (writes logs/tables/*.md and *.json)
S=/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling_spikes
D=$S/spike-7
mkdir -p "$D/logs/tables"
cd "$D" || exit 1
python3 tools/verdict.py logs/R0 logs/FX --yard logs/R0s --json logs/tables/verdict_R0_FX.json > logs/tables/verdict_R0_FX.md
[ -d logs/F12 ] && python3 tools/verdict.py logs/FX logs/F12 > logs/tables/verdict_FX_F12.md
[ -d logs/F12 ] && python3 tools/verdict.py logs/R0 logs/F12 > logs/tables/verdict_R0_F12.md
python3 tools/escenes.py logs/R0 logs/FX logs/F9 logs/F12 > logs/tables/escenes.md
python3 tools/fixtures.py R0=../spike-5/logs/P2_fixtures/R0.txt F9=../spike-5/logs/P2_fixtures/F9.txt FX=logs/fixtures/FX.txt F12=logs/fixtures/F12.txt > logs/tables/fixtures.md
{
	echo "## R0 against spike 5's R0"; python3 tools/hashcheck.py logs/R0 ../spike-5/logs/R0
	echo "## FX against spike 5's F9 + loudx (P2_Q3L) and F9"; python3 tools/hashcheck.py logs/FX ../spike-5/logs/P2_Q3L ../spike-5/logs/F9
	echo "## F12 against spike 5's F12"; [ -d logs/F12 ] && python3 tools/hashcheck.py logs/F12 ../spike-5/logs/P2_F12
} > logs/tables/hashcheck.txt

python3 tools/order_ticks.py logs/R0 logs/FX > logs/tables/order_ticks_R0_FX.md
python3 tools/by_set.py logs/tables/verdict_R0_FX.json > logs/tables/by_set_R0_FX.md
ls -la logs/tables
