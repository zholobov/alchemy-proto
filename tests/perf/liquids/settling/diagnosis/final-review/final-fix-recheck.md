# The settling plan's final review, fix round: the scoped re-check (2026-12-27)

Round checked: `221455b` on `bd4393d` (one commit). Reading check only: no Godot, no test, nothing edited but this file.

## Verdict

All eight items are addressed (8 of 8; item 2 is the `.gd` half alone, as ruling R459 set). No executed line changed. No Critical or Important finding. Four Minors, none of them a wrong statement.

## Mechanical checks

- For each of the six `.gd` files in the diff (`src/cells/liquid_bridge.gd`, `src/liquids/liquid_math.gd`, `tests/integration/liquids/liquid_apply_states.gd`, `tests/integration/liquids/liquid_settle_states.gd`, `tests/unit/test_liquid_settle_pair.gd`, `tests/unit/test_liquid_settle_sink.gd`): `diff <(git show bd4393d:$f | grep -v '^[[:space:]]*#') <(git show 221455b:$f | grep -v '^[[:space:]]*#')` printed nothing (6 of 6 empty).
- `git diff --stat bd4393d 221455b -- src/shaders` printed nothing.
- `git show --stat 221455b`: eight files, 24 insertions and 13 deletions: the settling design, amendment 1's design, `liquid_bridge.gd`, `liquid_math.gd`, the two fixtures, the two unit tests. `project.godot` is not in it (`git diff bd4393d 221455b -- project.godot` is empty; it is still `M` in the work tree, the owner's line). Parent is `bd4393d`. The message ends with the two attribution lines (`Co-Authored-By: Claude Sonnet 5.5 ...` and `Claude-Session: ...`).
- The added lines of the diff, grepped for "accept", "four liquids", "sliver": nothing. The round says nothing of the owner's decisions. (The "owner accepted on 2026-12-27" in `liquid_bridge.gd` is old text, outside the diff, and is about the two-liquid pour's over-full cell, which the owner did accept.)
- Nothing changed that was not asked for: the diff holds exactly the eight items' hunks and nothing else.

## The items

1. **Addressed.** `liquid_bridge.gd:174` now reads "All are under PORTION_MAX_Q; the two messages are how a run past it is seen." `CellWorld.PORTION_MAX_Q := 32 * FixedMath.FRAC_ONE` (`src/cells/cell_world.gd:104`) is 2^25 = 33_554_432 quanta (`cell_world.gd:453` says "2^25 quanta"). The three figures above it (1_580_945, 1_696_102, 3_315_788) are all under it. The 1_310_976 of C33 is the other bound, no longer the one named. True.
2. **Addressed (the `.gd` half).** `liquid_math.gd:222-226`: the S7 sentence is gone. Readers named, checked against `grep -rn less64 src tests`: `liquid_settle.glslinc:170` (`guard_open`, N5's guard), `:189` and `:194` (`held_to`, called at `liq_settle_plan.glsl:287`, the optimum's clamp), `:244` (`xshare_amount`, called at `liq_settle_plan.glsl:582`, the cap of the exchange's t at t_max); `liq_settle_plan.glsl:150` includes the `.glslinc`. No twin caller under `src/liquids` (only the definition and the assert's message). The test is `tests/unit/test_liquid_math.gd` (`_test_less64_sub64`); section (m) of the exactness probe exists (`tests/perf/exact_arith/gpu_liquid_math.gd:113`, with `LiquidMath.less64` as its reference at `:750`). No invented reader, no S7 as the routine's use. `src/shaders` is unchanged (the include's sentence stays, R459). Minor 1 below on the wording.
3. **Addressed.** The settling design's line 427 now says: in no hash, save, upload or download of the state and in no compare of the state's rows; the stage parity (clause 12) reads the order words by its own reader `settle_orders_of` and compares them with the twin's plan's, at `:1614` and `:1649`; the words stay no part of the state. Checked in `test_liquid_parity_stages.gd`: `settle_orders_of` is at `:1366` (reads the frame's `SETTLE_ORDERS` buffer); `:1614` is `orders_difference(planned[phase], settle_orders_of(gpu, s.live))` and `:1649` the same for the stale-slots run (`stale_plan`). Both line numbers hit. The correction is marked "(corrected 2026-12-27, the final review: ...)", the form of the document's other corrections. True.
4. **Addressed.** `liquid_settle_states.gd:19-22`: "A comment at a state (pass counts, a closed guard, a move that crosses) gives what the first law did on it, kept as the reason the state was laid; the flat law's course on it, which is not that course, is what the parity compares." Read against `:455-480` (guard_closed_by_an_out_particle's comment: "every pass is closed", "A move of an eighth ... relieves at every pass", "the pass cap of 32", "the first in a's order crosses": pass counts, a closed guard, a move that crosses, all of the first law) and `:884-885` (the ring edge: "its guard is closed, so it relieves by whole moves until the pass cap"). True of all three. Names unchanged.
5. **Addressed.** `liquid_apply_states.gd:172-176`: "Three cases alone are laid here: the ceiling's (laid_ceiling) and the last two (laid_lone_over, ...)". The file's only `static func laid_*` are `laid_lone_over` (`:550`) and `laid_ceiling` (`:588`); `sized_cases()` uses them at `:531` (ceiling), `:545` and `:546` (lone_over with STEAM and MERCURY): three cases, and `sized_cases()`'s own comment (`:507-510`) agrees. The reason for `laid_ceiling` (two scans in the device's mend, each with its own edge at the size) is kept. True.
6. **Addressed.** `test_liquid_settle_pair.gd:376-378`: "Break: leave an out particle's amount out of the fill, or drop either clause of takes_part." The clause is gone, the sentence reads whole. The test's own comment names two clauses of `takes_part` (flight, gas alone), so "either clause" holds.
7. **Addressed.** `test_liquid_settle_sink.gd:201-205`: the `>=` clause is gone and a half-line says "Pacing at >= is no break: at a medium of SHARE_PACE_Q the paced gain is g * K / K = g, exactly." Checked in code: `LiqSettleShare.paces` is `maxi(1, viscosity_q) > SHARE_PACE_Q` (`settle_share.gd:25`; K = 157_286, `liquid_constants.gd:258`); `LiqSettleSink.gain` floors `g * K / v` when paced, which at v = K is g exactly (an integer product divided by itself), then `max(1, g)`. True, and the test's own row (`water rising in mercury ... not paced: 10_112`) is the same figure.
8. **Addressed, every fact true.** The paragraph sits at the end of section 7 of `2026-12-14-liquid-settling-amendment-1-design.md` (diff: after the "hash and the save" bullet, before "## 8. Acceptance"); lines 271 and 272 are not rewritten (the diff touches only the added paragraph). Facts, each compared:
   - S19 to S22, S24 and S25 are the laws, S23 withdrawn: the document's table (line 59: "this document: S19 to S22, S24, S25") and line 3 of `4aee27a`'s body (S19, S20, S21, S22, S24, S25 "all in the twin") agree.
   - `4aee27a` "feat(liquids): stage 14b settles the pool under amendment 1's laws: the correction and the push on liquids are gone, measured and re-pinned": the paragraph's quotation (with an ellipsis) is faithful; Task 14 per its body.
   - `71c518d` (stage 7, 13b for gas alone, the fit test, stage 13 without the FLIP term) is Task 16; `4becf8c` (cell sums, density, slab bank, pressing cell's pressure) is Task 16b; `3b54d38` (pressure: pressing cell, lower cell's weight, flag over the whole solve) is Task 16c; the plan document `2026-12-22-liquid-settling-phase-c-tasks.md` lines 102-104 give the same split. The paragraph's parenthesis for each matches its subject.
   - "the replay figures are pinned": `4aee27a`'s subject ("re-pinned").
   - "the windowed runner holds every device stage to the twin on both drivers": the settling design's 9.1 paragraph of 2026-12-27 says "11 of 11 on both drivers" (Task 20, `4928deb`).
   - Pointer to the settling design's 9.1 paragraph of 2026-12-27: it exists (line 429).
   - "Amendment 3 replaced the settle law's pass loop (the settle stage), not S19 to S25": amendment 3's design, line 21 and line 96, replaces S7, S8, S10, S15, S17 and the valuing of S18, none of S19 to S25.
   - The two quoted bullets ("The plan's GPU phase has not begun", "Task 14 has not pinned any yet") are verbatim from lines 271 and 272.
   - Nothing about four liquids or the sliver set, nothing said of the owner.

Facts compared with their source: about 30 (figures, constants, line numbers, function names, four commit subjects, task numbers, the law list, two quoted bullets); none differ.

## Findings

No Critical. No Important.

- **Minor 1.** `liquid_math.gd:222`: "At the head no twin routine calls this" names a moment of this review, not a fact of the code; it will go stale the first time a twin routine calls `less64`. A wording like "No twin routine calls this" or "None of the twin's routines calls this" would hold as a comment that stays. (True today.)
- **Minor 2.** Two places still say what item 2 removed, outside the list: the header of `liquid_math.gd:27-29` ("less64, sub64 and mul64_32 are the settle stage's two-word compare, difference and product by a word (liquid settling plan, Task 18)") and the header of `tests/perf/exact_arith/gpu_liquid_math.gd:48` ("(m) less64 (the settle stage's compare ...)"). Both are true of the flat law's plan stage in the GLSL, so they are not false; they name the first law's Task 18. The include's sentence (`liquid_math.glslinc:196-198`, S7) is the known one (R459, patch kept in `final-fix-logs/glslinc-item2.patch`).
- **Minor 3.** Ragged wraps left by the edits: `liquid_settle_states.gd:22` is now one line of about 100 columns ("... What each met under the first law (MUST_MEET, NEVER_MET, a"), and `liquid_apply_states.gd:176-177` has a short orphan line ("its own edge at the size. A" then "test of several walks ..."). Text only.
- **Minor 4.** Item 8's paragraph opens "As built, noted 2026-12-27 by the settling plan's final review", where the document's other dated paragraphs open "Amended 2026-12-27 (...)". The brief asked for the form of the others; the date and source are there, so the purpose is met.

## What I could not check

- That the review's reason for item 6 holds (no test can catch "read a particle's flight after it crossed" under the flat law): I read the comment and the unchanged test body, which names no such break; I ran nothing.
- The mechanical `grep -v '^[[:space:]]*#'` drops whole-line comments only; a trailing comment on a code line would have shown in the diff, and none did.
- The windowed gate on the round is the controller's.
