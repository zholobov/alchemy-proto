**Status: DONE_WITH_CONCERNS.** I measured every variant the brief listed plus two combinations of my own (G = A+C, H = A+C+E). None of them is clean.

Report: /private/tmp/claude-501/s/920716249564/scratchpad/sand-variants/report.md. Logs, scripts and one diff per variant are under /private/tmp/claude-501/s/920716249564/scratchpad/sand-variants/ in `logs/`, `scripts/` and `diffs/`.

**The answer (the report's first six lines):**
1. **What sets the pace:** the pile link's rate. A link closes a quarter of the pressure gap between two pores each tick, so pressure spreads through sand at 1/8 cell² a tick. The time grows with the depth squared, times the log of how much the paint over-fills the pores. The band only decides where the decay ends; pooling and the sky never hold it back. This holds against the record's two depths: a column model of the exact integer law gives 1 391 and 7 020 ticks against the measured 1 254 and 6 478, a growth of 5.05 times against 5.17. It also reproduces stroke at 30 rows: 10 321 against 9 213.
2. **Soonest:** E alone halves every slow case (stroke 1 553 to 781 ticks, 30 rows 9 213 to 4 322, events 1 502 to 776, steam 716 to 391). G gives stroke 754, 30 rows 4 392, events 151. H is the soonest: stroke 371, 30 rows 2 016, events 141.
3. **Not clean:** even under G and H, a stroked block ends its painting 28 to 33 percent over the pore share. The cause is a route not on the brief's list: in each paint tick the pile links push the displaced air back into the sand before pooling levels it. A pore must end within about 3 percent of its share to sleep within a few dozen ticks.
4. **What else moves:**
   - **Unit failures:** A 0, C 1, G 1, B 3, D 3, E 15, H 16, F 31; the start passes 1 150 of 1 150.
   - **Probes:** no variant changes a gas probe line. Only F changes hashes, 4 of 16 (the bridge probe's `moving` and `layered_moving` scenes).
   - **What a player could see:** only E (gas flows through sand twice as fast) and F (twice the resting slope; pooling's band and the lift threshold widen). Steam leaves a pile in 4 ticks under every variant.
5. **Worse:**
   - A alone makes the pour sleep later (41 to 71 ticks); G mends that.
   - E sits on the 2D stability edge: a checkerboard of equal pores would neither grow nor shrink. No E run showed this, and every one slept.
   - F leaves larger resting gradients.
   - Air is conserved in all 44 runs.
6. **The decision is the owner's.**

**One line per variant** (ticks awake in stroke / events / pour; air; unit tests failing; verdict):
- **Start:** 1 553 / 1 502 / 41; conserved; 0 failing.
- **A** (no powder cell is an exit): 885 / 1 502 / 71; conserved; 0. Helps the stroke only, and slows the pour. Nothing in the suite pins the exit rule.
- **B** (shares by capacity): 1 551 / 1 502 / 39; conserved; 3. No effect: a blob cell whose only exits are sand still gives everything to sand.
- **C** (ambient pore share, R23 reversed): 1 557 / 151 / 40; conserved; 1. Fixes the events case only. R23 is held only by the reference differential.
- **D** (B+C): 1 560 / 151 / 40; conserved; 3. The same as C.
- **E** (`PORE_SHIFT` 1): 781 / 776 / 40; conserved; 15. Halves every slow case; changes gas design 4.3's rate and its quarter clamp.
- **F** (band doubled): 1 390 / 1 298 / 39; conserved; 31. Weak (10 to 14 percent), and it also moves pooling and advection.
- **G** (A+C, mine): 754 / 151 / 40; conserved; 1. The best paint-only change.
- **H** (A+C+E, mine): 371 / 141 / 39; conserved; 16. The soonest.

**Concerns:**
- **The route behind point 3 is unmeasured as a remedy.** It is the order within a paint tick (links before pooling). Levelling the displaced air before the links read it looks like the next candidate, but I did not build or measure it.
- **Untested risk under A (and so G and H), read from the code:** sand painted into a hole inside a pile has no free exit, so it keeps all its air, up to 20 times the pore share.
- **E against the design text:** E contradicts 4.3's "pile-to-pile pairs keep the quarter clamp, so the scheme stays stable in full cells".
- **Spike 3's "874 fluxes a tick":** this is the mean over ticks 0 to 299 only (that is all its bench measured). Over the whole awake period the mean is 630. I did not recount the 448 pile cells or the 1 891 link calls.
- **Not run:** stroke at 30 rows for B, C, D and F; the steam scene "beside" the heap (only "under"); the GPU/liquid configuration; `bare` on the merged code (the record's ticks are used).
- **Timings:** loads were 1.1 to 2.8, so the milliseconds are good to about ±5 percent; the ticks and counts do not depend on load.
- **The report file was first drafted with small scripts.** The final file was rewritten whole with the file tool.
- **Rules kept:** the repository is untouched (`git status` still shows only the existing `project.godot` change). Every Godot process was started one at a time with a time limit; I signalled none and none of mine is still running. The `-d` runs all went through each tree's `tests/godot_safe.sh`, and every one ended "no script error".
- **Disk:** about 3.4 GB of tree copies (`start/`, `var-A` to `var-H`) remain in the scratch folder.
