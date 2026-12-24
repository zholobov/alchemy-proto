#!/bin/bash
# Spike 6: the worktree's whole change against 079f573 as one diff, as spike 5's
# spike-2.diff was made (tracked files by git diff, the new source files by
# git diff --no-index against /dev/null; the .uid files and spike 5's spk_gates/
# folder of outputs left out). Nothing is staged.
W=/private/tmp/claude-501/s/920716249564/scratchpad/spike5
OUT=/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling_spikes/spike-6/spike.diff
cd "$W" || exit 1
git diff 079f573 > "$OUT"
for f in src/liquids/liq_spike.gd src/liquids/twin/settle_flat.gd tests/perf/liquids/settling/spk_seen.gd tests/perf/liquids/settling/spk_fixed.gd \
    src/shaders/liquids/liq_flat_plan.glsl src/shaders/liquids/liq_flat_apply.glsl; do
  git diff --no-index /dev/null "$f" >> "$OUT"
done
git diff --cached --quiet && echo "nothing staged"
grep '^diff --git' "$OUT"
