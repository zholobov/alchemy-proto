#!/bin/zsh
# usage: run_all.sh <tag> [ENV=VAL ...]   pours, family and extras of one variant, in parallel; waits
T=/Users/zholobov/src/gd-alchemy-proto/.superpowers/sdd/2026-11-02-liquids-integer-solver/spike-4/tools
$T/run_pours.sh "$@" &
$T/run_family.sh "$@" &
wait
