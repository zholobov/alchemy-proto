### Spec Compliance

- ✅ Spec compliant. All five requirements of "What the test must be" are met, and every step that leaves evidence has its log.
  - **Item 1, the scene.** `tests/unit/test_liquid_bridge_rest.gd:1408-1416` (constants) and `:1438-1472` (`_beside_sky`). Ring world 10x8, top row sky, rows 1-3 of columns 0 and 9 made sky, sky laid by hand at (3,6) and (6,6). I checked each named cell's four neighbours. Each of the eight touches sky on its own side alone: left (8,2)/(8,3) by `cell+1`; right (1,2)/(1,3) by `cell-1`; below (3,1)/(6,1) by `cell-width`; above (3,5)/(6,5) by `cell+width`. The scene has the vessel's two cases plus the hand-laid "above" case.
  - **Item 2, what arrives.** `:1419-1435` (`_beside_sky_readback`): water ONE in the emptied cells, ONE/2 in the aired ones, ONE/4 in all 16 sky cells. `_blank` gives no escaped entry and no overflow entry. ONE = 2^20 ≤ `CellWorld.PORTION_MAX_Q` (32·2^20, `src/cells/cell_world.gd:104`). The first entry's test `positive and held == 0 and fill <= PORTION_MAX_Q` and the second's `held + used <= SLOTS` are at `src/cells/liquid_bridge.gd:837,879`.
  - **Item 3, three ways.** `:1558` `run_alike(_beside_sky, script)`. `:1570` checks `_alike(result) and result["counts"] == [BESIDE_TICKS, 0, 0]`. That is the crowd test's comparison (`:820`), which goes through `_differ`: every world array, messages, ledger, edits, hashes. The crowd's pinned `denied` row is not copied, and `_alike` already compares the denied row against the built run's.
  - **Item 4, the scene shown to be met.** `:1545-1554`: the FAST note records `[entered_alone, entered_open, sky_out[WATER]]`, pinned at `[4, 4, 4194304]` behind each tick. `run_alike` runs the modes in order within each step (`:226-240`), so the note on the fast run always comes before the built and was notes, and `seen.size() - 1` is the right tick index.
  - **Item 5, the message.** `:1571-1573`. It names the parted cells by side and entry for each run that parted. The mutation logs show it: e.g. `mutation-left.log`: "was behind tick 0: left first (8, 2), left second (8, 3), 9 other cell(s)".
  - **Step 3.** `step3-rest-suite.log`: `Total: 43  Passed: 43  Failed: 0`, no script error (exit 0).
  - **Step 4.** All four `mutation-<side>.log` carry the new test's own `[FAIL]` line. Each logs the test file's sha256 `1eab10…`, which is also the current checkout file's hash (checked). Each says "no script error (exit status 1)" and "tree restored: equal to the checkout". The specs `mutation-left.json` and `mutation-below.json` are JSON-equal to the hygiene plan's `14-condition-take.json` and `17-condition-take-below-sky.json`; `control-left` and `control-below` are JSON-equal to 14c and 17c (checked with python).
  - **Step 5.** All four `control-<side>.log` show the new test failing only on its own counts: `[[3, 3, 5767168] x3]`, "parted: none", "0 step(s) differing". Totals: control-left, -right, -above 43/41/2 (the second failure is `rest_direct_paths_write_the_worlds_own_words`); control-below 43/42/1. All have no script error.
  - **Step 6.** `whole-suite.log`: `Total: 1154  Passed: 1154  Failed: 0`, 0 `[FAIL]` lines (anchored grep), 0 WARNING, 0 SCRIPT ERROR, no script error (exit 0). The diff stat lists no `src/` file and no `project.godot` (diff file, lines 7-12).
  - **Step 7.** `step7-static-guards.log`: 16/16, no script error. The documents are reviewed below.
- ⚠️ Cannot verify from the diff: the commit-message trailers (the two attribution lines). The diff file gives only the subject lines. Controller: check with `git log -2 --format=%B aa24dd7`.

### Strengths

- The scene is laid so that each mutation parts exactly its own side's two cells and nothing else on that side. The four logs show it.
- The comparison reuses the suite's own `run_alike`, `_alike` and `_said`, so the test compares what the other three-way tests compare.
- The message is precise: "was behind tick 0" with labels by side and entry. Fast and built stay alike under every mutation, as they should, since the product's condition bypasses `_take`. So the log also shows the difference comes from the reference's path.
- The implementer found and fixed their own restore bug in `run_mut.sh`. They added a `cmp` of the tree against the checkout, and every log now ends with "tree restored: equal to the checkout".
- The implementer's concern about the brief's Step 5 sentence is correct (verified).
  - The archived `gap/arch/logs/task-2/mutation-14c-condition-take-control.log` reads "RUN INVALID: 36 script error line(s)", so its two failures are not evidence.
  - `mutation-17c-…-control.log` reads 42/42.
  - The plan's sentence that 14c and 17c "already fail two tests" is wrong, not the implementation.
- The document sentences are true as written and each names its logs:
  - `tests/unit/test_static_guards.gd:2170-2189`
  - `tests/COVERAGE.md:1221` (the F1 row: "passing" was correctly weakened to "the three runs alike again", since the new test fails under the controls by its count check)
  - `tests/COVERAGE.md:1222` (the new row)
  - design `docs/superpowers/specs/2026-12-28-pass-speed-design.md:300`
  - A grep of `tests`, `docs`, `src` for "three chosen", "mutation-14" and "cell left of a sky cell" leaves only historical mentions and the plan itself (CLAUDE.md's clause is the controller's).
- No other scene or pinned figure changed: every hunk in `test_liquid_bridge_rest.gd` is new lines, plus one line in `run_tests()` at `:109`.

### Issues

#### Critical (Must Fix)
None.

#### Important (Should Fix)
None.

#### Minor (Nice to Have)

1. **Function name differs from the brief, and the report gives the wrong name.**
   - Where: `tests/unit/test_liquid_bridge_rest.gd:109,1506`.
   - The function is `_test_direct_entries_beside_a_sky_cell_three_ways`. The brief's Interfaces section says `_test_rest_direct_entries_beside_a_sky_cell_three_ways()`. The result name `rest_direct_entries_beside_a_sky_cell_three_ways` (`:1574`) matches the brief.
   - The code follows the suite's own convention (`_test_crowd_of_laid_readbacks_three_ways` returns `rest_crowd_…`), so the code is acceptable.
   - The report's "The scene" section names the function `_test_rest_direct_…`, which does not exist. That is a report inaccuracy.

2. **The first/second split per side is inferred, not checked.**
   - Where: `:1530-1533` (comment), `:1570` (check).
   - `[entered_alone, entered_open] = [4, 4]` proves every named open cell took a direct entry: only 8 candidate cells, one entry per cell per build. That is what the mutations need.
   - Which cell took which entry rests on the comment's claim that "an aired cell cannot take the first entry", i.e. that the aired cells still hold air at each build. Nothing in the test checks that.
   - A future scene change that drained one aired cell and aired one emptied cell would keep [4, 4] with one side taking two first entries.
   - Stricter evidence without touching `src/`: in the FAST note, assert `count > 0` of each `BESIDE_SECOND` cell's gas, or check each named cell's slot words against the merge.

3. **Hard-coded width in the constants.**
   - Where: `:1411-1414`.
   - `BESIDE_FIRST`, `BESIDE_SECOND` and `BESIDE_HAND_SKY` write `2 * 10 + 8` and so on, not `BESIDE_WIDTH`. A change of the room's width would silently move the named cells.

4. **Brief error, for the controller.**
   - The plan's Step 5 claim that controls 14c and 17c "already fail two tests that pin which cells take a direct entry" is not true of any valid run. The archived 14c run is INVALID; 17c passes 42/42. Only `control-left`, `-right` and `-above` fail `rest_direct_paths_write_the_worlds_own_words`.
   - The plan text or ledger should be corrected, if it is kept as a record.

### Assessment

**Task quality:** Approved

**Reasoning:** The test meets all five requirements. All four mutations fail it with their own side's two cells named, the four controls show three alike runs failing only on the pinned counts, and the whole suite is 1154/1154 with no warning and no script error. The document sentences are accurate and cite logs. The remaining items are a naming discrepancy against the brief and a stricter way to check which cell takes which entry.
