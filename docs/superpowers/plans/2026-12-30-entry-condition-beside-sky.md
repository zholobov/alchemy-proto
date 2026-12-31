# The Build's Entry Condition Beside a Sky Cell Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A unit test that fails when `LiquidBridge._take`'s test of a sky cell is changed and its copy in the condition at the head of `LiquidBridge.build`'s two direct entries is left, for a change that acts in an open cell on any of the four sides of a sky cell.

**Architecture:** One new three-way differential test in the rest suite, on a hand-laid world in which sky cells have an open cell on each of their four sides and merge portions arrive in those cells by both direct entries. Test-side alone: `src/` is not changed. Four mutation runs in a scratch copy prove the test.

**Tech Stack:** Godot 4.8, GDScript. No new dependency.

**Spec:** There is no design document of its own. The owner asked for it in one line on 2026-12-30 ("push and continue with the hygiene gap"), after the controller described it as "a unit test with liquid beside a sky cell on the liquid bridge's direct entry, so that a missed copy of `_take`'s sky test fails a test. It is test-only and changes no results." What binds it:
- the pass-speed design `docs/superpowers/specs/2026-12-28-pass-speed-design.md`, section 15 (what holds a copy to its law function) and section 9 (every result identical);
- the record of the plan that found the gap, `docs/superpowers/sdd-records/2026-12-30-pass-speed-hygiene/README.md`, "small things left", item 1;
- `CLAUDE.md`, Conventions.

## The gap, as measured

`LiquidBridge._take` (`src/cells/liquid_bridge.gd`) hands a merge portion out by the sky when `world.mask[cell] == CellWorld.MASK_SKY` and into the world otherwise. The condition at the head of the two direct entries in `LiquidBridge.build` (the line under the three markers `# In place: LiquidBridge._take`, `# In place: LiquidBridge._enter_escaped`, `# In place: LiquidBridge._enter_overflow`) repeats that test as `mask_a[cell] == CellWorld.MASK_OPEN`: a cell that passes it never reaches `_take`.

The hygiene plan's Task 2 changed `_take`'s test in the product and in `ReferenceLiquidBridge`'s copy (`tests/unit/reference_liquid_bridge.gd`) and left the condition:

- widened to the cell under a sky cell (`world.mask[cell - world.width]`): `rest_crowd_of_laid_readbacks_three_ways` fails (its mutation 17);
- widened to the cell left of a sky cell (`world.mask[cell + 1]`): the rest suite passes 42 of 42, and the whole unit suite passes 1153 of 1153 (its mutation 14 and the controller's run at the plan's close).

The cause: every scene of the rest suite lays its sky as a top row (`LiquidTestHelpers.ring_world(..., true)`) or as one cell, so no scene has a merge portion arriving in an open cell that stands left of, right of or above a sky cell. The game's own vessel does lay such cells: `Vessel` (`src/cells/vessel.gd`) makes the two side columns above the rim sky, so the open cells of columns 1 and `w - 2` there stand beside a sky cell.

The specs of the two mutations, word for word, are in `/private/tmp/claude-501/s/920716249564/scratchpad/hyg-task-2/specs/14-condition-take.json` and `17-condition-take-below-sky.json`; their logs, with the controls `14c` and `17c`, are unpacked in `/private/tmp/claude-501/s/920716249564/scratchpad/gap/arch/logs/task-2/`. The tools that applied them are `/private/tmp/claude-501/s/920716249564/scratchpad/hyg-task-2/bin/mutate.py` and `run_mut.sh` (the scratch tree they name is gone: make a new one).

## Global Constraints

- **No result changes.** `src/` is not changed by this plan: `git diff <base>..HEAD -- src` is empty. No `.tres` is changed. `project.godot` is never in a commit (the checkout shows ` M project.godot`, the owner's editor's line: leave it).
- **`CLAUDE.md` is not edited by the task** (nor permissions or any configuration). The controller corrects its one clause after the task.
- **Every Godot run under `-d` goes through `tests/godot_safe.sh`**, runs that are expected to fail included (a failing-first run, a mutation run). A run the wrapper calls INVALID or STOPPED is not a green run. Never set `GODOT_SAFE` by hand (`GODOT_SAFE_TIMEOUT` and `GODOT_SAFE_MAX_ERRORS` are allowed). Every run carries a time limit. One Godot run at a time.
- **Mutations are made in a scratch copy** under `/private/tmp/claude-501/s/920716249564/scratchpad/gap/`, never in the checkout, and never staged.
- **Never use `@warning_ignore`.** The whole unit suite ends with 0 WARNING lines.
- **A rule counts as held only by something that fails when the rule is broken**: each claim of the test's comment and of the documents about what the test holds names a logged run.
- **The unit runner's rule**: the new test is a `_test_...` function called by name in `run_tests()`; a helper that is not a test is not named `_test_...`.
- **Commits**: stage by path, never `git add -A` or `git add .`; no push; the commit message ends with the two attribution lines the dispatch gives.
- **Stopping processes**: the rule of the owner's global instructions, given in the dispatch word for word.
- When a document speaks of the person who owns the project it says "the owner", never a pronoun.

## Review Focus

- A test that passes for the wrong reason: the scene must be shown to have met a direct entry in each cell it is for, by something the test itself checks, so that a later change of the scene that moves a portion off a direct entry fails the test and does not quietly stop holding the condition.
- A differential that compares too little: the three runs are compared as the suite's other three-way tests compare them (every word of the world, the messages, the counts), not by a sum.
- A mutation log that shows a failure of another test alone (mutation 17 fails `rest_crowd_of_laid_readbacks_three_ways` already): each of the four logs must show the new test's own `[FAIL]` line.
- Pinned figures of other tests: the crowd scene and the rest suite's other scenes are not changed, so none of their pinned figures moves.
- Sentences that now say too little or too much: the guard's comment in `tests/unit/test_static_guards.gd`, `tests/COVERAGE.md` and the design's section 15 each say the entry condition is held "for the three changes tried" or the like, and one of them names mutation 14 as a change no test catches.

---

### Task 1: A three-way test of the direct entries on the four sides of a sky cell

**Files:**
- Modify: `tests/unit/test_liquid_bridge_rest.gd` (the new test and its scene; `run_tests()` lists it)
- Modify: `tests/unit/test_static_guards.gd` (the comment above `guard_in_place_copies_listed` alone: no code, `IN_PLACE_COPIES` unchanged)
- Modify: `tests/COVERAGE.md`, `docs/superpowers/specs/2026-12-28-pass-speed-design.md` (section 15's sentence on the entry condition)
- Not changed: anything under `src/`, `tests/unit/reference_liquid_bridge.gd`, `CLAUDE.md`, the scenes of the suite's other tests

**Interfaces:**
- Consumes: the rest suite's own helpers as they stand (`dress(t, mode)` and the modes its three-way tests run, `_alike`, `_lay`, `StubLiquidSolver`, `LiquidTestHelpers.ring_world`, the bridge's counts `entered_alone` and `entered_open`); `a.mask[cell] = CellWorld.MASK_SKY` laid by hand as the suite already does at one place.
- Produces: `_test_rest_direct_entries_beside_a_sky_cell_three_ways()` returning the suite's result Dictionary under the name `rest_direct_entries_beside_a_sky_cell_three_ways`.

**What the test must be:**

1. **The scene.** A world of the suite's kind in which, for each of the four sides (left, right, above, below), at least two open cells stand on that side of a sky cell, with the sky cells themselves in the scene. It must hold the vessel's own two cases by their layout (an open cell under a sky cell of a top row; an open cell beside a sky cell of a side column) and, laid by hand, an open cell above a sky cell.
2. **What arrives.** A stub solver hands readbacks whose merge slots put liquid, in one build, in each of those open cells and in the sky cells (so `_take`'s sky branch runs in the same builds). For each side, one of its cells takes the build's first direct entry (the entry into an empty cell: `held == 0` and the fill within `CellWorld.PORTION_MAX_Q`) and another takes the second (an open cell that holds portions and has the slots free). None of those cells is the escaped cursor's and none has an overflow entry, so the condition's first term alone decides.
3. **Three ways.** The run is made in each mode the suite's three-way tests use and compared as they compare.
4. **The scene is shown to be met.** The test checks, on the product's run, that the direct entries were taken where the scene means them (by `entered_alone` and `entered_open`, laid so that those counts can be reached only with the cells named, or by evidence at least as strict that needs no change of `src/`), and that liquid left by the sky.
5. **The message.** On a difference the test's message says which cells differ between the runs (or enough that a mutation log shows which side's cells parted).

- [ ] **Step 1: Read.** `LiquidBridge.build`'s loop from the three markers to the end of the second direct entry and `_take`; in the rest suite, `dress`, `_alike`, the crowd scene (`_crowd`, `_crowd_readback`, `_test_rest_crowd_of_laid_readbacks_three_ways`) and the test that lays a sky cell by hand; `tests/unit/reference_liquid_bridge.gd`'s copy of `_take`; the specs and logs of mutations 14, 14c, 17, 17c named above.

- [ ] **Step 2: A scratch tree.** `git archive HEAD | tar -x -C /private/tmp/claude-501/s/920716249564/scratchpad/gap/tree` in one command (the folder made first), then `godot --headless --import --path <that tree>` in the next, with a time limit. Copy the two tools from `hyg-task-2/bin/` into `/private/tmp/claude-501/s/920716249564/scratchpad/gap/bin/` and point them at the new tree and at this plan's log folder (`<workspace>/logs/task-1/`, the workspace path is in the dispatch).

- [ ] **Step 3: Write the test in the checkout, list it in `run_tests()`, and run the rest suite** through the wrapper:
`tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd -- --suite=test_liquid_bridge_rest < /dev/null`
Expected: `Total: 43  Passed: 43  Failed: 0`, the wrapper's "no script error". Log: `logs/task-1/step3-rest-suite.log`.

- [ ] **Step 4: The four mutations, each in the scratch tree** (the test file copied in first), each changing `_take`'s test in `src/cells/liquid_bridge.gd` and in `tests/unit/reference_liquid_bridge.gd` and leaving the condition, each run on the suite `test_liquid_bridge_rest` through the wrapper and the tree restored behind it:

| Name | The term added to `_take`'s test with `or` |
|---|---|
| `left` (mutation 14's spec, unchanged) | `(cell + 1 < world.cell_count and world.mask[cell + 1] == CellWorld.MASK_SKY)` |
| `right` | `(cell >= 1 and world.mask[cell - 1] == CellWorld.MASK_SKY)` |
| `below` (mutation 17's spec, unchanged) | `(cell >= world.width and world.mask[cell - world.width] == CellWorld.MASK_SKY)` |
| `above` | `(cell + world.width < world.cell_count and world.mask[cell + world.width] == CellWorld.MASK_SKY)` |

Expected in each log: `[FAIL] rest_direct_entries_beside_a_sky_cell_three_ways`, the message naming cells of that side taken by each of the two direct entries; the wrapper's "no script error (exit status 1)". Logs: `logs/task-1/mutation-left.log`, `-right.log`, `-below.log`, `-above.log`. If a mutation does not fail the new test, the scene is wrong: mend the scene, not the mutation.

- [ ] **Step 5: The four controls**, each the mutation of Step 4 with the condition changed to agree (as the specs `14c` and `17c` change it: `and not (<the same term over mask_a>)` behind the condition's first term). Report what each run shows and why (a control may fail a test that pins which cells take a direct entry; the new test may fail there by its own check of item 4, and its three runs must be alike there: say in the report which part of the message shows that). *Corrected by the controller on 2026-12-31, after the task: this step first said "the controls `14c` and `17c` already fail two tests". That was written from the totals of the hygiene plan's archived `14c` log, which is a run the wrapper called INVALID (an out-of-bounds read in the changed condition); the archived `17c` log passes 42 of 42. The task's own `control-left.log`, run on `14c`'s spec as it stands with its bound check, is the valid run of that control.* Logs: `logs/task-1/control-left.log` and the three others.

- [ ] **Step 6: The whole unit suite in the checkout** through the wrapper. Expected: `Total: 1154  Passed: 1154  Failed: 0`, 0 `[FAIL]`, 0 WARNING, 0 SCRIPT ERROR, the wrapper's "no script error". Log: `logs/task-1/whole-suite.log`. And `git diff --stat HEAD -- src` prints nothing.

- [ ] **Step 7: The documents.** The comment above `guard_in_place_copies_listed` (its sentences on the build's entry condition: what holds `_take`'s test now, with the new test and the four logs named as "`logs/task-1/mutation-<side>.log` of the plan `2026-12-30-entry-condition-beside-sky`", and what is still not held, said in general words: a change that acts in a cell no scene lays). `tests/COVERAGE.md`: a row for the new test, the sentences that say "three changes" or name mutation 14 as uncaught, and the `Run:` line's total. The design's section 15 sentence on the entry condition. After the comment changes, run the suite `test_static_guards` once more (it must pass: the comment is no marker line; log `logs/task-1/step7-static-guards.log`).

- [ ] **Step 8: Commit** by path: the three test-side files and the design document, in one commit or two (the test with its listing; the documents), each message saying what and why.

- [ ] **Step 9: The report** at the path the dispatch gives: what the scene is (the cells, by side and entry), each log's result line, what the controls show, anything left open.
