#!/bin/bash
# Spike 5: gathers the records. usage: collect.sh <worktree> <scratch logs> <spike-5 folder>
# Writes spike.diff (the worktree against 079f573: the tracked files' diff,
# then each new file as a diff against nothing; nothing is staged) and
# copies the scratch logs into logs/ (the directories F1 and F1b of the
# scratch are arms F0 and F1).
wt="$1"; src="$2"; dst="$3"
cd "$wt" || exit 1
{
	git diff 079f573 -- .
	for f in src/liquids/liq_spike.gd src/liquids/twin/settle_flat.gd tests/perf/liquids/settling/spk_seen.gd; do
		git diff --no-index -- /dev/null "$f"
	done
} > "$dst/spike.diff"
mkdir -p "$dst/logs"
for d in "$src"/*/; do
	name="$(basename "$d")"
	case "$name" in
		F1) to=F0 ;;
		F1b) to=F1 ;;
		*) to="$name" ;;
	esac
	rm -rf "$dst/logs/$to"
	cp -R "$d" "$dst/logs/$to"
done
mkdir -p "$dst/logs/queues"
for f in "$src"/*.out; do
	name="$(basename "$f")"
	case "$name" in
		F1.queue.out) name=F0.queue.out ;;
		F1b.queue.out) name=F1.queue.out ;;
	esac
	cp "$f" "$dst/logs/queues/$name"
done
echo "spike.diff: $(wc -l < "$dst/spike.diff") lines; logs: $(du -sh "$dst/logs" | cut -f1)"
