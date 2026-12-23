#!/bin/bash
# The rehearsal of approach 1 on the scratch copy w2 (the committed tree
# with the probe's boundary block opened to the width boxes and the 90
# boxes' cap at 1600): the twenty boxes with a boundary a tick.
SP=/private/tmp/claude-501/s/920716249564/scratchpad
cd "$SP" || exit 3
export SETTLING_DIR="$SP/w2logs"
export SETTLING_JOBS=7
export SETTLING_TIMEOUT=5400
echo "started $(date '+%Y-%m-%d %H:%M:%S')"
timeout 6000 "$SP/w2/tests/perf/liquids/settling/run_arm.sh" boundary --boundary=on \
	width@width:90:Oil width@width:90:Acid width@width:90:Water width@width:half:90 \
	width@width:64:Oil width@width:64:Acid width@width:64:Water width@width:half:64 \
	width@width:90:Mercury width@width:64:Mercury \
	width@width:33:Oil width@width:33:Acid width@width:33:Water width@width:half:33 width@width:33:Mercury \
	width@width:16:Oil width@width:16:Acid width@width:16:Water width@width:half:16 width@width:16:Mercury \
	< /dev/null
echo "queue status $? ended $(date '+%Y-%m-%d %H:%M:%S')"
