#!/bin/bash
cd /private/tmp/claude-501/s/920716249564/scratchpad/pump
for v in v0 v1 v2a v2b; do
  timeout 600 godot --headless --import --path $v < /dev/null > import_$v.log 2>&1 &
done
wait
for v in v0 v1 v2a v2b; do echo "$v: $(grep -c 'SCRIPT ERROR' import_$v.log) script errors"; done
