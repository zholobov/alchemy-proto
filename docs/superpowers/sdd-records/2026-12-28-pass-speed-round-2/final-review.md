# Final whole-branch review: `feature/pass-speed`, `4b7826c..43da042` (round 2, forms F1 to F9)

Read-only review. No file, index, branch or worktree was changed; Godot was not run; no process was signalled; the owner's hook refused no command. Repository: `/Users/zholobov/src/gd-alchemy-proto`.

### Strengths

- **The references are the round's start, exactly.** A script compared every function of the eight `tests/unit/reference_*.gd` files of the round with `git show 4b7826c:src/cells/<file>`, comments stripped: every overridden function is equal. The only differences are the three intended re-pointings (`ReferenceGasPass.run` makes the reference field, advection and pooling and calls `super`; `_feeding_slot` is `_was_feeding_slot`; `ReferenceBridgeWalks._displace` calls `ReferenceGasDisplacement.run`).
- **The harness is complete.** Every `src/cells` function the round changed in substance is overridden by a reference. All thirteen helpers that left `src` live in a reference. What is changed and not overridden is trivial (count resets, a size call, an assert's text).
- **The direct writes are sound.** In all eight files I found no mark, compaction, count or energy write that is missing or newly conditional against the function the text replaced: `_set_carry`'s clearing in place marks as it does; `_remove_surplus` and `_distribute` touch and mark on the same tests; `_deliver_fast` counts `overflow_count` on a refusal; both direct entries of the build mark by `_changed`'s test; the heat walk writes scratch alone.
- **Scratch kept between calls is sound.** Heat's `_cond_stamp` is keyed by `_substep_id`, incremented before each walk; the fine tables are formed at each reading walk's head; the displacement's arrays are local to a call; gas helpers are made anew for a world. No new count is read by any code under `src` or `tools`.
- **`worlds_differ` leans on `state_hash`**, so an array later folded into the hash is compared without a change to the harness.
- **The unit runner lists everything.** 1150 `_test_*` definitions, 1150 calls in `run_tests`, none unlisted, none twice, no result name in two files.
- **The gates are honest.** `e4-hashes-head.txt` equals `spike-1/hashes/h_base.txt` (16 lines); every M1 round is under both gates; the record marks each statement as measured, read off the code, or not measured, and says outright that neither of section 9's end conditions holds.
- **The liquid-owner guard followed the form.** `LIQUID_WRITE_PATTERNS` learned the build's alias `own_a`; my own scan of `src` for an owner write of `OWNER_LIQUID` through any name finds only the two lines it pins.
- **Conventions kept.** No `@warning_ignore`, no `float(` in `src/cells`, nothing under `data/`, `src/liquids`, `src/shaders`, `assets` in the range, no new script entry point, one class per new file.

### Issues

#### Critical (Must Fix)

None.

#### Important (Should Fix)

**I1. The design and the coverage say F1's displacement runs inside the walk `blob_tested` counts. It does not.** (ledger 347)
- Where: `/Users/zholobov/src/gd-alchemy-proto/docs/superpowers/specs/2026-12-28-pass-speed-design.md:297` and `:308`; `/Users/zholobov/src/gd-alchemy-proto/tests/COVERAGE.md:1212`.
- What: `GasDisplacement.run` is called behind `_displace`'s walk (`src/cells/liquid_bridge.gd`, about `:1888`) and from the paint (`src/cells/cell_tick.gd:733-737`). `blob_tested` says nothing of whether it ran.
- Why it matters: this is the one form with the thinnest holding (no count; the third tick holds it on the bridge's road only, since `_displace_blob_gas` calls the product in a reference tick too). The sentence gives it a holder it does not have, in the document that lists what holds each form.
- Fix: in all three places say what is true: no count; `displacement_run_is_the_reference_run` holds it for `keep_pore_gas` false and true; the third tick holds it on the bridge's road alone.
- Run that shows it: none needed (text). The covering fact is already a test: `displacement_run_is_the_reference_run`.

**I2. The blob's bench does not name its hand-laid states, so section 15's sentence is untrue of it.** (ledger 268, with 250)
- Where: `/Users/zholobov/src/gd-alchemy-proto/tests/unit/bridge_blob_walks.gd:34` (C_WALL), `:43-47` (C_DISSOLVED, the only one that says "outside the design"), `:59-66` (C_ZERO), `:67-69` (C_LAST_ZERO); `bridge_blob_is_the_reference_blob`'s comment in `tests/unit/test_bridge_walks.gd`.
- What: C_ZERO and C_LAST_ZERO are states no tick reaches (a slot of amount 0 "at the first build alone") and are not called so; C_WALL does not say how a wall holding air is reached; no mutation row (8-824, 8-857, 8-858, 8-859, 8-867, 8-869) is named. The other benches do this (`bridge_walks.gd:35`, `bridge_build_walks.gd:412`, `displacement_walks.gd:75`).
- Why it matters: design section 15 says each such scene "lays that state by hand and says so where it lays it, with the mutation rows it holds". A later writer whose change fails the differential only on C_ZERO cannot tell from the bench that the state is outside the design.
- Fix: comment-only, in the bench's header and the test's comment. Close 250 in the same pass (`REFUSED` comments: R_GENERAL's dissolved portion is outside the design).
- Run: the unit suite after the wave (comments only; no result changes).

**I3. Law copies older than round 2 stand outside the pinned marker list, and the guard's comment reads as if the list were complete.** (new; the dispatch's item 3)
- Where: `/Users/zholobov/src/gd-alchemy-proto/src/cells/gas_field.gd:285-390` (`refresh_list`, round 1's W5: `mass_of`, `thermal_mass_of`, `thermal_mass`, `e_ambient`, `tau_of`, `_kind_from`, `_density_from`, `_perm_from`, `room` in place); `/Users/zholobov/src/gd-alchemy-proto/src/cells/liquid_bridge.gd:1788-1810` (`_drop_liquid`'s whole drop: `liquid_energy_share`, `energy_share`, `compact`). Both name their functions in prose in a doc comment and carry no `# In place:` line. The guard's comment, `/Users/zholobov/src/gd-alchemy-proto/tests/unit/test_static_guards.gd:2041`: "the list below is where the copies are found".
- Why it matters: a writer who changes `CellWorld.thermal_mass_of` and greps `# In place: CellWorld.thermal_mass_of` finds heat's places and not `refresh_list`. The harm is bounded: each older copy has a holder that fails (`gas_field_refresh_list_is_refresh_cell`; the rest suite and `rest_direct_paths_write_the_worlds_own_words`), so the cost is a failing test, not a silent divergence. `CLAUDE.md`'s item is literally true (it speaks of the forms).
- Fix for this wave: one sentence in the guard's comment naming the two older places and their holders ("copies older than the round name their functions in their doc comments and are not in this list: ..."). Markers on the older copies with a longer pinned list are the better end state, but that is a `src` edit of its own; carry it to the owner.
- Run: `--suite=test_static_guards` (a comment; nothing changes).

#### Minor (Nice to Have)

- **M1. The build's entry condition repeats pre-tests without a marker.** `/Users/zholobov/src/gd-alchemy-proto/src/cells/liquid_bridge.gd:801`: `not (escaped_at < esc_n and esc[escaped_at] == cell) and (no_overflow or not _overflow_of.has(cell))` repeats the "nothing for this cell" tests of `_enter_escaped` and `_enter_overflow`. PS2-R21 would give each a marker. The round's reference (`_enter_alone`) has the same pre-tests, so the round's differential cannot see a change of those helpers' tests; the older `ReferenceLiquidBridge` would. Leave, or name it in I3's sentence.
- **M2. The markers' scanner and carriage returns** (ledger 350). `test_static_guards.gd:1999` strips a line's head only. See the triage.
- **M3. `bridge_build_paths_count` reads `build`'s source** (ledger 309). `tests/unit/test_bridge_walks.gd:799-801` pins `asserted == [2, 7]` by two patterns. An added assert in `build`, or a rename of `r_kind`, `at` or `k`, fails it for a reason other than its rule; its comment should say so.
- **M4. The older rest reference leans on the product's displacement.** `tests/unit/reference_liquid_bridge.gd:220` calls `GasDisplacement.run`, so the rest suite's differential shares F1's displacement with the product. Its holder is `displacement_run_is_the_reference_run` alone. Noted; no change asked.
- **M5. What the forms cost the code** (the dispatch's item 5; the design's, not the implementation's). A law change inside a walk now means three edits (the product walk, the reference's walk when the law itself changes, and the test-side observers and pinned counts). Fifteen public counts exist for tests alone. The differentials are strict on states no tick reaches; that follows V1's "any world and any inputs" and should stay (my answer to ledger 239), provided every such state is named where it is laid (I2). When dissolution gets a law, three branches of the build that are dead today become live with no change of text, which is the reason to keep them.
- **M6. F9's saving has no figure at head in a scene with powder.** The record says so (`tests/perf/passes/REPORT.md:298`); the nearest is the pour's tick less its gas line, 17.867 to 13.783 ms.

### The triage

**Fix before the merge** (I would hold the merge for these two; both are text):

| Ledger | What | Why |
|---|---|---|
| 347 | design `:297`, `:308`; `COVERAGE.md:1212` | a document the owner decides from gives F1's displacement a holder it lacks (I1) |
| 268, 250 | `bridge_blob_walks.gd` header, the test's comment, the `REFUSED` comments | misleads a later writer of a test; makes section 15 untrue (I2) |

**Fix in this wave if cheap** (true and small):

| Ledger | Edit | Note |
|---|---|---|
| 350, 348 | `test_static_guards.gd`: `strip_edges()` on both edges; correct "the same words at each place" (the four scans differ by direction; the entry stands once) | with I3's sentence, one edit of one test; add a fixture line ending in `\r` first and see it fail |
| 309 | comment of `bridge_build_paths_count` names the cost | M3 |
| 306 | `bridge_build_walks.gd` (about `:997`): the true reason `_fill` and `_fill_cell` are left out (the build's head resets them) | a false reason in a comparison's comment |
| 249, 270, 349 | three test comments: rows 239 and 242 worded exactly; the Break names 8-824 and 8-936; the third condition (no overflow entry) | comment-only |
| 308 | the test comment's missing step (the aired cell is not closed) | the `src` half already reads right at head (`liquid_bridge.gd:1779-1784` names the first entry) |
| 273, 312 | `liquid_bridge.gd:60-66` (the merge walk runs only for a cell that holds gas and is no sky cell); `build`'s doc comment says the two joins and the second entry's compaction act on no state a tick reaches today | one comment-only `src` commit; show it code-equal by a comment-stripped diff |
| 325, 326, 327, 330 | `REPORT.md` section (7): cite the controller's quiet rest run (0.9649, no round above 1.10) once its logs are archived; say which figures are computed by hand and which tick is the base of the shares; "loads of 7.6 to 9.2"; keep or drop "the nine lines together" with its caveat as it stands | one edit of one document; all figures were found correct |
| 351, 371 | `COVERAGE.md:1227` status word; row L1's "since Task 12" for the no-Array branch | two phrases |
| 168 | `gas_diffusion_one_way_pair`: add `gp.diffusion_calls == 1` (`tests/unit/test_gas_pass.gd:2438`) | if the run reads another figure, report it; do not adjust the derivation |

**The controller's archive commit:** 236, 328 (with the stale `logs/task-<n>` paths of the notes' section 3).

**Leave:**

| Ledger | Reason |
|---|---|
| 111, 218, 219, 220, 221, 248, 251, 266, 267, 269, 274, 303, 304, 305, 311, 352 | reports and logs of the working folder, archived as they stand |
| 105, 131, 161, 196 | file size: 2000 to 3200 lines is this code base's norm before the round (`test_liquid_bridge_rest.gd` 3238) |
| 88, 104, 106, 113, 140, 141, 159, 169, 195 | cosmetic or noted only |
| 78 | a dropped carry cannot pass silently: in a scene where the setting matters the third tick differs from the product and the soak fails |
| 79 | a probe's third copy of a loop; not a test's holder |
| 87 | the mutation logs show sequence 3 reached the witnesses |
| 130, 160 | closed in substance: `_observed_pass` (`test_gas_advection.gd:1975-1977`) and `observed_pass` (`gas_pass_walks.gd:587-589`) make the three references; the third text is M5's cost |
| 158 | P12's premise is held by every writer's compaction; an assert in an observer is a change of its own |
| 197 | process; no process was signalled |
| 237 | the comment says the tick-20 event is not reached |
| 239 | the strictness is wanted (V1); I2 names the states |
| 272 | the older `displacement_target_predicate` holds the rows |
| 275, 310 | costs read off the text; the record carries all four (`REPORT.md` (7.5)) and the build's net is measured |
| 307 | the marker points a writer of `_holds_liquid` at the place; rewording it changes the pinned list for nothing |
| 329 | the file is the script as run; editing it would make it not that |
| 358 | nothing false is said of the twelve |
| 359 | earlier work, outside the round; I read row 7.1 and found nothing wrong in it |
| 370 | `unit_runner_checked_result` holds the `msg` |
| 372 | the owner's to ask for; I checked the second road today and no test is unlisted |

**Section 4 candidates:**

| Candidate | Verdict |
|---|---|
| The scanner's line ends | build in this wave (above); the near-miss check for a mistyped marker: carry to the owner |
| A flood term in `soak_twin_pour` | leave: F6 is asserted in nine scenes, and section 15 promises a count "in a soak scene where it is above 0" |
| `diffusion_calls == 1` | build in this wave |
| The settings in `soak_reference_tick_is_the_references` | leave (78) |
| A probe that paints powder through `apply_inputs` | carry to the owner, with the fact that the paint's displacement has no figure |
| `--suite=` naming no file | already built: `tests/unit/run_unit_tests.gd:42` prints `ERROR: no suite named %s`, and it stood at `4b7826c` |

### Runs asked of the controller

Each through `tests/godot_safe.sh`; a run the wrapper calls INVALID or STOPPED is not green.

1. **After the wave, the whole unit suite**: `tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd`. Confirms: `Total: 1150  Passed: 1150  Failed: 0`, no `WARNING`, the wrapper's clean last line. Refutes: any other total (the wave adds no test), or `guard_in_place_copies_listed` failing (a marker line moved or changed by the comment commit).
2. **For the comment-only `src` commit**: a comment-stripped comparison of each changed `src` file before and after (byte-equal), in place of a run. If it is not byte-equal, the two E4 runs are owed and must give the 16 lines of `tests/perf/passes/spike-1/hashes/h_base.txt`.
3. **For 350, failing first**: add a fixture marker line ending in `\r` to the scanner's own proof, run `-- --suite=test_static_guards` and see `guard_in_place_copies_listed` fail; then strip both edges and see it pass.
4. **For 168**: `-- --suite=test_gas_pass` with the new term. Confirms: `gas_diffusion_one_way_pair` passes. Refutes the comment's derivation: the test fails with `diffusion_calls` other than 1.
5. **Optional**: the mutation of ledger 221 (`stack[top + 1] = origin` at the seed's push in `GasField.rebuild_bodies`), `-- --suite=test_gas_field`; expected: `gas_field_rebuild_is_the_reference_rebuild` fails.

I have no doubt of my own that needs a run: nothing I read suggests a result differs.

### Declined to judge

- The painted sand block that does not come to rest: the owner's answer 4, outside the branch.
- Whether round 2 goes into the playtest build, and whether there is a third round: the owner's.
- Ideas that change a result (a wider gas band, a heat threshold, identity on reachable states only): outside the design.
- The unit suite's time at loads of 20 to 25: not measured at head, and no gate.
- The GPU liquid solver, its stages and the twin: no file of theirs is in the range.
- Behaviour on Windows beyond the scanner's line ends: no run exists.
- The wording of the `CLAUDE.md` item: the owner's text.
- `project.godot`'s one changed line: the owner's, in no commit.

### Recommendations

- **The `CLAUDE.md` item.** I read it against the tree and the ruling's seven differences (a) to (g) stand as the ledger lists them. None sends a writer to a wrong action. For the owner, when asked: (f) and (g) are the two that matter (F1's displacement has no count and the third tick does not hold it on the paint's road), and I3 adds that "every place" is true of the forms and says nothing of the two older copies.
- **Carry to the owner** as candidates, none built: markers on the older copies (I3, M1); the near-miss check for a mistyped marker; a probe that paints powder; the unit runner's two silent roads (372).
- **After the wave**, check that the two "before the merge" edits landed in all five places (three for I1, two files for I2), since no second wave follows.

### Assessment

**Ready to merge?** With fixes

**Reasoning:** The code is sound: every changed walk is held by a reference that is the round's start byte for byte in code, the direct writes keep every mark, count and energy write, and the gates passed with equal hashes. What is left is text: two places where a document or a bench says something untrue of what holds F1 (I1, I2) and a guard's comment that overstates its list (I3), all closed by one wave of comment and document edits.

### What I read

- **Whole:** the dispatch; the review notes (all five sections); the design's head and sections 1, 2, 5.4, 9 and 15; the plan's lines 1 to 110; `final-src-4b7826c..43da042.diff` (all 3374 lines, the eight `src/cells` files); `tests/unit/run_unit_tests.gd` and its diff; `tests/perf/passes/gates/round-2/summary.md`.
- **Sampled:** head sources of `src/cells` (the functions the forms repeat and their callers); `pass_speed_helpers.gd` (`set_references`, `fast_counts`, `run_pair`); `test_pass_speed_soak.gd` (outline, the guard test); `test_static_guards.gd` (the markers' guard, the liquid-owner guard); `test_bridge_walks.gd:700-835`; `test_heat_pass.gd:2131-2220`; `test_gas_pass.gd:2405-2444`; `test_gas_displacement.gd:308-400`; `bridge_blob_walks.gd:30-70`; the timed doubles; `REPORT.md` section (7) in parts; `COVERAGE.md` rows 7.1, D7 and F1; `progress.md` lines 70, 71, 296, 346, 353; the eight reference files by script (function by function), not by eye.
- **Not opened:** the 2.1 MB `review-4b7826c..43da042.diff`; any `.output` transcript; anything under `/Users/zholobov/src/gd-alchemy-proto-manual`; the task reports and mutation logs (beyond a directory listing); the plan's task texts one by one; most of `COVERAGE.md` Part E's rows; the test files' bodies outside the ranges above; `m1.sh.txt` and `summarize.py.txt`.
