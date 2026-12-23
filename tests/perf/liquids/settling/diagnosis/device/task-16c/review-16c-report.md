Spec compliance: ✅
Task quality: Approved

# Review of Task 16c (base e1f168c, head 3b54d38)

The reviewer read the brief, the context, both global-constraint files, the implementer's report and the diff file once. It also read whole `src/shaders/liquids/liq_jacobi.glsl`, `liq_gradient.glsl`, `src/liquids/twin/stage_jacobi.gd` and `stage_gradient.gd`. Outside the diff it made one focused check per named risk: `LiquidGpuFrame.blocks_of` and `buffer_rows`, `LiquidParity.compare`, `compare_stages`, `LiqClear` clearing the flag, `SCRATCH` of the parity scenes, the part check of `tests/unit/test_liquid_shaders.gd`, and the twin's two flag tests in `tests/unit/test_liquid_pressure.gd`. No Godot run. The working tree, the index and HEAD were not touched. Scratch files are under /private/tmp/claude-501/s/920716249564/scratchpad/t16c-review.

## Findings

### Critical

None.

### Important

None.

### Minor

**M1. `_air_side_word`'s last sentence is looser than the rule it describes.** `tests/integration/liquids/liquid_edge_states.gd:398-400` (the docstring of `_air_side_word`) says: "In a substep stage 8 has written 0 into the p word of every cell that is not FLUID before stage 9 reads one, which is why no state of a substep shows the rule." The rule as stated just above is "an AIR side stands at its p_air whatever its p word holds". Since S22, a substep state with a pressing AIR cell does tell a stage that reads the p word (0) from one that reads `p_air` (above 0). That is how clause 1 caught `stage liq_gradient` at the base. What no substep state holds is an AIR cell whose p word is not 0, and that is the part this case lays. Fix: say "which is why no state of a substep holds an AIR p word other than 0, the half of the rule this case shows (a pressing cell shows the other half, p_air against that 0)".

**M2. `plan_jacobi_rows`' docstring and its verdict disagree on the constant.** `tests/unit/test_liquid_dispatch_plan.gd`, `_test_jacobi_rows`. The docstring keeps "so the two parities are both read whatever the constant is", but `ok` now pins `LiquidConstants.JACOBI_ITERATIONS == 40` (it was `> 0`). The pin is defensible, because the docstring derives "40 rows" and "42 rows" by hand. The two sentences should still agree. Fix: drop "whatever the constant is", or say that the pin holds the hand derivation of 40 and 41.

**M3. Concern (b): "a FLUID cell with a pressing AIR cell under it" is met once, by drawn particles.** `tests/integration/liquids/test_liquid_parity_stages.gd`, `MUST_SEE` and `seen_later`. One instance meets it, `edge_16` FLUID (15, 12) over the pressing (15, 13) with `p_air` 624 (`pressing_sides_task16c.log`). My ruling: a cell laid by hand is not owed now (Minor), and it can ride with a later task's fixtures. My reasons:
- If a later change to the draws or to stage 2's quiet test moves the instance, `seen_later` stops counting it. "not met" then names it and `check()` fails loudly, so nothing is lost silently.
- Neither the twin nor the device takes the AIR side by direction. `terms` and `gather` both take `p_air[n]` with `inv_c` for every non-wall, non-FLUID side, whatever `ny` is, so one instance exercises the branch as fully as many would.
- The instance is not inside the stopping band: 624 * inv_c over at most four weights moves the cell's `p_new` by about 156 quanta or more, far past `P_SETTLE_Q`.
- Tasks 18 to 20 re-lay and extend the parity's states anyway.

Fix (later): lay one FLUID cell over a borne pressing AIR cell in a hand state, for example in `edge_16`.

**M4. The record's reading of the two remaining stage-parity lines claims more than clause 1 shows.** `tests/perf/liquids/settling/logs/device/task16c.md:48` says "clause 1 shows every one of the nineteen stages the device has equal to the twin's alone on every state, so the substeps differ by the stage between them and nothing else". The report repeats it. See risk 13 below. Clause 1 uploads once and runs each stage through `run_stage` in sequence, comparing after each. So it does show the nineteen stages in sequence, which is stronger than "alone". It does not exercise the whole substep's path: one recorded list, the driver's words and the turn, the load, and the slots past `live`. Also, `LiquidParity.compare` returns only the first difference in `buffer_rows`' order, and `changed` comes after `cell_start` and `particles`. A flag difference in those two whole-substep forms would therefore sit unseen behind their first difference, and so would one from the substep path. What the evidence does show:
- every array before `cell_start` (`p`, `p_next`, `p_air`, `u`, `v` among them) is equal at both points;
- the named arrays are ones the settle stage writes;
- the keys and the five driver lines are byte-equal to Task 16b's.

So the conclusion is the likely one, but it is an inference, not something shown. Fix: word it as an inference ("the first difference of each names an array the settle stage writes, and every array compared before it is equal"), or leave it for Task 20, which closes these lines.

**M5. The report's list of which scenes meet the new names is incomplete.** The report says "lighter below: `crowded` and `gas_pocket`", but `seen_task16c_tally.log:94` shows `bubble_rising` meets it too, along with both density names of stage 8. This is in the report only; the record defers to the log. No change needed in the tree.

## Named risks

**1. `gather` against `LiqJacobi.terms`.** Read side by side (`stage_jacobi.gd:155-175`, `liq_jacobi.glsl:133-158`); every kind of side matches:

| side | weight on both | pressure on both |
|---|---|---|
| off the grid, or a wall | skipped through `side_type` before `n` is formed | none |
| AIR (any side that is not FLUID and not a wall) | `inv_c` | `p_air[n]` |
| FLUID above (`ny < y`) | `inv_c` | `p[n]` of the buffer read |
| FLUID in the row (`ny == y`) | the mean, `(inv_c + inv_rho[n]) / 2` on the twin and `int((uint + uint) >> 1)` on the device | `p[n]` of the buffer read |
| FLUID below (`ny > y`) | `inv_rho[n]` | `p[n]` of the buffer read |

- The mean of two non-negative words is equal on both: the sum is under 2^32, so the unsigned add does not wrap, and the shift is the floor of a non-negative value.
- The device reads `p_air[n]` unconditionally before it knows the side is FLUID. That is a harmless in-range read-only load (walls and off-grid sides return first).
- `mul64(w, p_n)` is a signed 32 by 32 product into two words. A pressing term is under 2^29 * 2^18 = 2^47 (N13). The four terms plus `div * -2^16` stay inside the 2^62 chain, as before.
- `wsum` is a word: four weights are at most 2_130_836_484 (N14, unchanged, since one cell's inv_rho replaces a mean of the same bound).
- The header's N13 and N14 paragraph states this correctly.

**2. `loss` against `LiqGradient._loss`.** Line by line (`stage_gradient.gd:101-113`, `liq_gradient.glsl:84-109`), the two are equal:
- A side that is not FLUID reads `p_air` on both.
- The weight starts at `inv_rho[here]`.
- When both sides are FLUID, the mean is taken only for `ty == hy` (a u face). A v face keeps `inv_rho[here]`, and "here" is the lower cell, `(x, y)` against `there` `(x, y - 1)`.
- When "there" alone is FLUID, the weight is `inv_rho[there]`.
- The loss is `(p_here * w) + (p_there * -w)` in two words, divided by orientation by 2^16 (the twin's `div_oriented_i64((p_here - p_there) * w, SCALE)`). This is the same value for any two words: `-w` is safe because `w` is at most 532_709_121.
- Sign and rounding are unchanged from the base.

**3. The flag, for every count.** Both rules were worked through in full.

Notation: `p0` is the field the solve starts with; `o_k` is the value sweep k stores in a cell; `D` is the device's buffer `p`; `N` is the device's buffer `p_next`. The twin sets the flag in cell c where `(k >= 1 and o_k != dst[c]) or (k == n-1 and n odd and o_k != src[c])`, over every cell, with `o_k = 0` for a cell that is not FLUID. The device's sweep stores `kept_value` in every cell of the grid (`x < width`, `y < height`), 0 where the cell is not FLUID. Part 2's comparison stands outside the FLUID branch, so it compares in every cell, as the twin does. The copy compares in every cell.

- **n = 0:** the twin runs nothing; `jacobi_rows(0)` is `[]`. Equal.
- **n = 1:**
  - Twin: k = 0, with `against_over` false and `against_cur` true, flags where `o_0 != p0`.
  - Device: the rows are [part 0 declared, part 1 declared]. Part 0 reads D (p0), writes N = o_0 and compares nothing. The copy reads N (o_0) and D (p0, unwritten), flags where they differ, and stores D = o_0.
  - Same cells. Equal.
- **n = 2:**
  - Twin: k = 0 compares nothing. k = 1 has src = p_next (o_0) and dst = p (p0), and flags where `o_1 != p0`. `against_cur` is false.
  - Device: part 0 declared, then part 2 exchanged. On that set the shader's `p` is N (o_0) and its `p_next` is D (p0), so `over = p0`; it flags where `o_1 != p0` and stores D = o_1.
  - Equal. Afterwards D = o_1 and N = o_0, the twin's p and p_next.
- **n = 3:**
  - Twin: k = 1 flags where `o_1 != p0`. k = 2 has src = p (o_1) and dst = p_next (o_0); it flags where `o_2 != o_0` (against_over) or `o_2 != o_1` (against_cur). Then the copy, which sets nothing.
  - Device: part 0 declared; part 2 exchanged (`o_1` against p0); part 2 declared, where `over = N[c] = o_0`, flagging where `o_2 != o_0` and storing N = o_2; then the copy, which compares N (o_2) with D (o_1, written by sweep 1 and untouched since) and stores D = o_2.
  - Same cells. Equal.
- **General even n >= 2:** sweep k >= 1 runs on the set of k's parity, and its own-cell read of the buffer it writes is `o_{k-2}`, or p0 for k = 1. That is exactly the twin's `dst[c]`. There is no copy, and the twin's `against_cur` is false. Equal.
- **General odd n >= 3:** the same for every sweep, and the last sweep (k = n-1, even, declared) adds part 2's `o_{n-1} != o_{n-3}`. The copy then compares N (o_{n-1}) with D (o_{n-2}, written by sweep n-2 on the exchanged set), which is the twin's `o_k != src[c]` at its last sweep. Equal.

So the device takes the flag in exactly the cells the twin does, at every count and on both sets, FLUID or not. The word is an OR (`atomicOr` of 1 over a word that `LiqClear` and `liq_clear` set to 0 at stage 1), so equal cell sets give equal words.

**4. Order-free and the re-read rule (R165).**
- Part 2's `over = p_next[c]` (L191) is the invocation's own cell of the buffer it writes. No neighbour's cell of it is read: `gather` reads only the bound `p`, and on either set that is the other buffer.
- The comparison (L192) and the atomic (L193) stand before the store (L196). Neither `over` nor the truth value is used after it.
- `copy_back` reads `last` (L205) and `before` (L206), compares and takes the atomic (L207-208), then stores `p[c] = last` (L210). `last` is formed from `p_next`, which the copy does not store. `before` is not used after the store to its word.
- The atomic's word (`changed`) is read by no invocation.
- Clear.

**5. `LiquidDispatchPlan.jacobi_rows`.** The code (`liquid_dispatch_plan.gd:378-381`) gives the brief's rows. By hand:
- -1 and 0: `[]`
- 1: `[p0 D, p1 D]`
- 2: `[p0 D, p2 X]`
- 3: `[p0 D, p2 X, p2 D, p1 D]`
- 40: `p0 D`, then p2 alternating X, D, ..., ending on X, 40 rows
- 41: 41 sweeps ending on D, plus the copy, 42 rows

The count of rows is unchanged: 40 for the count in force, so 65 and 66 dispatches a substep (`plan_substep_rows` passes in `unit_task16c.log`). The test compares -1 to 3 exactly, and every row of 40 and 41 by index plus the size and the last row. Each wrong form fails it:
- a part 0 where part 2 is wanted (the red log shows exactly this at 2, 3 and 40);
- sweep 0 as part 2;
- the wrong set;
- a missing copy (the size, and the last row);
- an extra copy after an even count (the size).

`dispatches_of("liq_jacobi")` is held equal to `jacobi_rows(40)`. See M2 for the pin of 40.

**6. The GDScript side.**
- `liquid_gpu_solver.gd` changed in `run_jacobi`'s docstring alone. The comment-stripped text is equal base against head.
- `run_jacobi` records each row with `blocks`, and `LiquidGpuFrame.record` indexes `blocks[part]` (`liquid_gpu_frame.gd:983`, `:1004`). `blocks_of` makes `PARTS` = 4 blocks, so part 2 has its block.
- `tests/unit/test_liquid_shaders.gd` takes the parts from `jacobi_rows(1)` and `dispatches_of`, and checks only "more than one part ⇔ reads `k.part`". That still holds, and needs no edit.
- The frame's comment at `liquid_gpu_frame.gd:144-156` stays true.
- Nothing else names a part of `liq_jacobi`.

**7. Clause 8's typed states.**
- `compare_flag_states` runs each state once at 1, 2, 3 and 40 sweeps from the laid state, and compares through `LiquidParity.compare`. `buffer_rows` holds `["changed", 2]` (`liquid_gpu_frame.gd:493`), so `changed` is among the arrays compared.
- Differences go into `failures`. The premise gaps (the twin's flag 1, 0, 1, 0 and 0, 0, 0, 0, and the fields) go into `flag_gaps`. `check()`'s `ok` requires `flag_checks == 8` and `flag_gaps.is_empty()`, and a solver with no device shortens `flag_checks`. Both are part of the verdict.
- The red Vulkan log holds "the solve at 2 sweeps, once = 1" and "the solve at 40 sweeps, once = 1", so the alternating pair fails under the old rule.
- The scratch column under a part 0 that compares against the scratch: sweep 0 would store 3274 over 1007 at cell 7, and 0 over `1000 + c` in every cell that is not FLUID. The flag would be set where the twin's is 0, at every count, so it would fail. That is reasoned, not run (see the warnings below). Under the old rule it equals the twin's, as the record says.
- The states are word for word the twin tests' `_pair(100, 40)` and `_column_at_rest()` with `p_next = 1000 + c` (`test_liquid_pressure.gd:117-150`, `:399-515`). The parity runs at more counts (1, 2, 3, 40) than the scratch test's (2, 40).
- Concern (c), the separate function in place of rows of `COUNT_STATES`, is sound. The brief's counts (1, 2, 3, 40) are not `JACOBI_COUNTS`, and states with no particles cannot pass stages 1 to 7.

**8. The eight `MUST_SEE` names.**
- Each counts what it says, on the state after stages 1 to 7, with `p_air` as stage 3c wrote it:
  - pressing above, beside and under use `ny <` `==` `>` `y` on an AIR side with `p_air > 0`;
  - "does not press" is `p_air == 0`;
  - "over" and "under another density" use `ny > y` and `ny < y` on a FLUID side of another inv_rho;
  - "denser below" and "lighter below" are a v face with `inv_rho[here] <` and `>` `inv_rho[there]`.
- They cover the brief's list.
- `seen_task16c_red.log:89`: "not met" is exactly the eight. `seen_task16c_tally.log:132`: "not met" is `[]`, with no `seen 0` line.
- Concern (b): see M3.

**9. The stage 9 tally's restatement.** It matches `_loss` line by line:
- the weight is `inv_rho[here]`;
- the mean only when both are FLUID and `is_u` (equivalent to `ty == hy`);
- `inv_rho[there]` when "there" alone is FLUID;
- both sides at `p_air` when they are not FLUID;
- `(p_here - p_there) * weight`.

It counts the right cells.

**10. Task 16b's ride-alongs (R297).** Done:
- `_gas_lead` takes the lowest id among the tied entries and counts the tie only when that entry is a gas's (`cell_sub_condensed == 0`).
- Both docstrings say so. `edge_16` (10, 3) still meets it (`seen_task16c_tally.log:125`).
- The over-long line of `air_pressure_two_roads_equal` is re-wrapped to the paragraph's width.

**11. `STAGES_REREAD.md`.**
- Every line number of both tables was checked against the committed text, and all are right:
  - `liq_jacobi`: `gather` L133, `t` L134, `w`/`p_n` L139-147 with uses L149 and L152; `sweep` L165, `cur` L167, `inv_c` L170, `p_new` L185, `gap` L186; `over` L191, used at L192, atomic L193, store L196; `compared` from L225, used at L190; `copy_back` L203 (`last` L205, `before` L206, compare L207, atomic L208, store L210); `main` L213 (tests L222 and L225).
  - `liq_gradient`: `loss` L84 with L87-90, weight L91/L94/L97, uses L92-108; `main` L112, stores L125 and L129.
- Every function is listed.
- The verdicts are right: `over` and `before` are held by order; `last` is clear; `w` and `p_n` are carried (assigned on several paths).
- Counts, mechanically: 106 function definitions in the 28 stages and 54 in the includes, 160 in all; 40 atomic calls, 39 in the stages and 1 in `liquid_grid.glslinc:327`. These match the dated bullet.
- "What the table holds" is updated to 40/39 and names the two new atomics truthfully.
- The bullet says the reading was made once, by function; this review is the second reading.

**12. The windowed claims.**
- The `by step:` tally of `liquid_parity_stages` is `substep = 1; 37 of 60 kept, two substeps = 1` on both drivers, and nothing else.
- The red log's tally holds `stage liq_jacobi = 9`, `stage liq_gradient = 9`, the solve at 1, 2, 3, 39 and 41 sweeps twice (3 each), and the two "once" keys.
- "not met" is `[]` in all three logs, and so is "premises not held".
- PASS on both drivers: `rb_obstacle_mask_blocks_liquid`, `liquid_gpu_smoke`, `liquid_table_refused`.
- The two drivers' result lines are identical once masked. Masking took the 11 `[PASS]`/`[FAIL]` lines of each log, replaced every `<digits> us` with `N us` and every `(load a b c)` or `load a b c` triple with `L`, then ran `diff` (empty; equal md5).
- Arrays named in the failing tests' printed difference lines, on both drivers: `cell_start` (22), `live` (13), `particles` (12), `slot_count` (2). None names `p`, `p_next`, `u`, `v`, `changed` or `vel_x` (no `vel_x` at all).
- Each failing test's first difference: tick, readback and lost_read `cell_start[41]`; gpu_driver `particles[48]`; apply `live` of `merge_cascade`; boundary `slot_count[608]`.
- The five driver lines are byte-equal to Task 16b's Vulkan log.
- Every wrapper's last line is `no script error`.

**13. "Clause 1 shows all nineteen stages equal alone, so the substep differs by stage 14b only".** `compare_stages` (`test_liquid_parity_stages.gd:1020-1040`) uploads once, runs each stage through `run_stage`, compares after each, and re-uploads only after a difference. With 0 differences, it shows the nineteen stages in sequence equal to the twin's words. It does not show:
- the whole-substep submission (one list, the driver's words and turn);
- the load of `gravity_after_a_load`;
- the slots past `live` that the stale pool leaves.

Since `compare` stops at the first difference in `buffer_rows`' order, a difference in `changed` (which follows `cell_start` and `particles`) could hide behind those two lines. The arrays before them (`p`, `p_next`, `p_air`, `u`, `v`) are equal there. The reading is the likely one, but it is not shown (M4).

**14. Comments only.** The comment-stripped text is byte-equal base against head for `tests/unit/test_liquid_pressure.gd`, `tests/integration/liquids/liquid_edge_states.gd` and `src/liquids/liquid_gpu_solver.gd`. No added or removed line outside comments.

A search of every changed file for stale words finds none stating "an AIR side stands at p = 0", or the mean on every face, as in force:
- the hits in `test_liquid_pressure.gd` are Break clauses, Task 14's "As built" sentences (concern (d), left by the suite's convention: they record the failing-first state), or states whose `p_air` is 0 and say so;
- the brief's cited lines had already been rewritten by Task 14.

See M1 for `_air_side_word`.

**15. Untouched files.**
- No file under `src/liquids/twin/` changed, and no `.glslinc` changed.
- Both shaders' include-hash lines are context lines, unchanged (`419d95e2…`, `ed4ae319…`).
- `test_liquid_scenarios_gpu.gd` is not in the stat.

**16. Other constraints.**
- No `@warning_ignore` was added; the only hits are inside the committed unit logs (the guard's PASS line).
- GDScript and GLSL only; no `.tres` changed.
- `project.godot` is still ` M` and not in the commit.

## Part 1 (spec compliance): the brief and the context, item by item

- **Interfaces:**
  - `gather` takes S22 and S24, with `p_air` at binding 8 (9 bindings), and the header's B1 paragraph gains N13 and N14.
  - `loss` takes S22 and S24, with `p_air` at binding 7 (8 bindings).
  - The flag is taken by parts 0, 2 and 1 with no push word, and `if (kept_value != cur)` is gone.
  - `jacobi_rows` is as given; `run_jacobi` changed in its docstring only.
  - The order-free paragraph is restated.
  - Clause 8 gains the two states, with `changed` compared.
  - The eight `MUST_SEE` names are added.
  - The stale words are handled.

  All met.
- **Steps:**
  - Step 1: tests first.
  - Step 2: headless red exactly `plan_jacobi_rows`; windowed red Vulkan with the expected keys and "not met" `[]`.
  - Step 3: implementation.
  - Step 4: both gates green (1036/1036; integration 11 run, 1 passed, 10 skipped, 0 failed), then Vulkan, then Metal.
  - Step 5: one commit with the brief's message, the logs and `task16c.md`.

  All met.
- **Context:**
  - The red of the tally list was shown on the twin headless, as the context allows, with the names met by states already laid and the meeting states named.
  - R297's two ride-alongs are done.
  - `STAGES_REREAD.md` rows and bullet are in the record's form.
  - No include edited.
  - B4 and Risk 41 are untouched.
  - Run rules are stated as followed (unverifiable in part, see the warnings below).
- **What the windowed runner shows after 16c:** as the brief expects, on both drivers.

Nothing missing. Nothing extra beyond the records. One deviation in form: concern (c), the separate function, which is justified.

## Part 2 (code quality)

- The GLSL is a faithful transcription of both twin functions and of the flag's rule. Integer types and signedness are right, the bounds are as cited, the re-read rule holds, and the dispatch is order-free.
- The tests are integer equalities with hand derivations in their comments:
  - `plan_jacobi_rows` fails on each wrong row;
  - clause 8's typed states fail on a per-sweep flag (shown red) and on a compared first sweep (reasoned);
  - clause 1 and clause 8's `COUNT_STATES` (whose flag word is 0 after stage 1) fail on a part 2 or a copy that compares nothing;
  - the stage parity's `stage liq_jacobi` and `stage liq_gradient` keys failed at the base on the old S22 and S24 forms.
- Structure: `test_liquid_parity_stages.gd` grew from 1207 to 1345 lines. It is large, but the new function fits clause 8's place there. Not a finding.

## Warnings (not verifiable from the diff and the logs)

- ⚠️ That the scratch column fails a device whose part 0 compares the scratch is reasoned only: no run shows it, because the old device equalled the twin on that state.
- ⚠️ That the windowed runs ran as the logs say (one window at a time, the probe lock absent, no new DiagnosticReports) rests on the record and the report. The logs' contents are consistent with it.
- ⚠️ "By nothing else" for the six other failing tests rests on at most eight printed differences each and on their first arrays, as in Task 16b's record. The full lists (177 and 391 entries) were not tallied by step.
- ⚠️ Whether the two whole-substep lines of the stage parity hide a difference behind their first one (`changed` or something from the substep path) cannot be told until Task 20 (M4).

## Runs and processes

- Commands that ran Godot: none.
- Processes stopped: none.
