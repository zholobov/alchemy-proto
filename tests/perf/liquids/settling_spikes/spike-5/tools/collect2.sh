#!/bin/bash
# Spike 5, part 2: gathers the records of part 2 beside part 1's, which
# stay as they are. usage: collect2.sh <worktree> <part 2's scratch logs> <spike-5 folder>
# Writes spike-2.diff (the worktree's whole change against 079f573: the
# tracked files' diff, then each new file as a diff against nothing;
# nothing is staged; spike.diff is not touched) and copies each
# directory of the scratch logs into logs/P2_<name> (new names only: a
# directory that exists already under logs/ is refused, not replaced,
# unless it is one of part 2's own, P2_*), and the queues' outputs into
# logs/P2_queues.
wt="$1"; src="$2"; dst="$3"
cd "$wt" || exit 1
{
	git diff 079f573 -- .
	for f in src/liquids/liq_spike.gd src/liquids/twin/settle_flat.gd tests/perf/liquids/settling/spk_seen.gd tests/perf/liquids/settling/spk_fixed.gd; do
		git diff --no-index -- /dev/null "$f"
	done
} > "$dst/spike-2.diff"
mkdir -p "$dst/logs"
for d in "$src"/*/; do
	name="P2_$(basename "$d")"
	rm -rf "$dst/logs/$name"
	cp -R "$d" "$dst/logs/$name"
done
mkdir -p "$dst/logs/P2_queues"
for f in "$src"/*.out "$src"/*.md "$src"/*.txt; do
	[ -e "$f" ] || continue
	cp "$f" "$dst/logs/P2_queues/$(basename "$f")"
done
echo "spike-2.diff: $(wc -l < "$dst/spike-2.diff") lines; part 2's logs: $(du -sh "$dst"/logs/P2_* | cut -f1 | tr '\n' ' ')"
