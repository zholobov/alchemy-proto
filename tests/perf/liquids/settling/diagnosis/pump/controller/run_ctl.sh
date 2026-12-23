#!/bin/bash
# usage: run_ctl.sh <copy>:<w>:<Liquid>:<eighths>:<ticks>:<boundary>[:trace]
# One run of the spike's runner under a time limit, no -d, reading
# /dev/null. With "trace" the copy's passive prints are on for the whole
# run and the cycle window is off. The log goes to ../logs_ctl/.
cd /private/tmp/claude-501/s/920716249564/scratchpad/pump || exit 3
IFS=: read v w liq e ticks bnd tr <<< "$1"
name="c_${v}_w${w}_${liq}_e${e}_b${bnd}"
extra=""
if [ "$tr" = "trace" ]; then
  name="${name}_trace"
  extra="--trace_from=0 --trace_to=$ticks --hdr_from=-1 --hdr_to=-1 --window=0 --every=25"
fi
lim=3000; [ "$w" -ge 64 ] && lim=6600
mkdir -p logs_ctl
start=$(date +%s)
timeout $lim godot --headless --path "$v" --script res://spike/pump.gd -- --w=$w --liquid=$liq --eighths=$e --ticks=$ticks --boundary=$bnd $extra < /dev/null > "logs_ctl/$name.log" 2>&1
st=$?
echo "exit $st seconds $(( $(date +%s) - start ))" >> "logs_ctl/$name.log"
echo "$name: exit $st script_errors $(grep -c 'SCRIPT ERROR' "logs_ctl/$name.log") | $(grep '^END' "logs_ctl/$name.log" | cut -c1-70)"
