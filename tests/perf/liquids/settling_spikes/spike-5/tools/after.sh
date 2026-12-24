#!/bin/bash
# Spike 5: waits, with a bound, until a file holds a line, then runs a
# command. usage: after.sh <file> <text> <bound seconds> <command...>
# Prints "gave up" and runs nothing when the bound is reached.
file="$1"; text="$2"; bound="$3"; shift 3
waited=0
while ! grep -q "$text" "$file" 2>/dev/null; do
	if [ "$waited" -ge "$bound" ]; then
		echo "gave up after $waited s waiting for '$text' in $file"
		exit 1
	fi
	sleep 5
	waited=$((waited + 5))
done
exec "$@"
