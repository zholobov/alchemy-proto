# `CLAUDE.md`: what the pass-speed hygiene plan made inexact, with a wording for each

**Applied.** The owner asked what the issue was and then said "yes apply" (2026-12-30, about 23:35); the controller applied the four wordings to `CLAUDE.md` in the commit that holds this paragraph. Each was checked against the code first, and the applied text parts from the wording below in three places:

- Item 1 names the function: "the condition at the head of `LiquidBridge.build`'s two direct entries" (the wording below says "the build's"), and carries the controller's note as a clause: "a fourth, `LiquidBridge._take`'s sky test widened with the condition left, fails no unit test, so there the marker alone tells of the copy".
- Item 2 says "`CellWorld`'s" where the wording below says "`CellWorld`'s sums": the two walks also mark `CellWorld.room`, `is_room_taking`, `body_coverage` and `e_ambient`, which are not sums.
- Item 2 ends "is made in the function and in each walk that marks it" where the wording below says "in both walks": `refresh_list` marks eight functions that `refresh_cell` does not (`CellWorld.mass_of`, `thermal_mass`, `thermal_mass_of`, `e_ambient`, `GasField._kind_from`, `tau_of`, `_density_from`, `_perm_from`).

Items 3 and 4 are applied as written (the runner's rule as a new item of Conventions behind the one on Godot runs; the probe behind the gas probe in Key Commands). No test reads `CLAUDE.md`'s text, so no suite run was owed. What follows is the file as it stood before the wordings were applied.

For the owner. The plan did not edit `CLAUDE.md` (ledger ruling H-R4: the file is the owner's), and no agent of the plan was allowed to. The four items below are the final whole-branch review's (`final-review.md`, its section "For the owner: CLAUDE.md"), copied word for word; the counts are as they stand at the branch's head (152 markers, 1153 unit tests). Items 1 and 2 are sentences that are now narrower than the code; items 3 and 4 are things the file does not mention yet. None is wrong in a way that misleads a run: the guards and the runner enforce what the sentences would say.

The controller's note on item 1: its last clause ("shown on three chosen changes alone") was confirmed and widened after the review: with `_take`'s sky test widened to the cell left of a sky cell and the build's entry condition left, the whole unit suite still passes 1153 of 1153 (`logs/final-evidence/whole-suite-mutation-14.log` in the plan's archive). For that kind of change the marker alone tells of the copy.

---

Not to be edited by a fix. Counts as they will stand after I2.

1. **Conventions, the forms item.** "A line `# In place: ...` marks every place a form repeats a law function's statements ... and `guard_in_place_copies_listed` pins the list: a change to such a law function is made in the function and in each copy (the differential fails until both are changed)".
   Exact: "A line `# In place: ...` marks every place a form repeats a law function's statements (`<Class>.<function>`, or words for a helper that left `src`) and four places outside the forms that do the same (`GasField.refresh_cell`, `GasField.refresh_list`, `LiquidBridge._drop_liquid`'s whole-cell drop, the condition at the head of the build's two direct entries); `guard_in_place_copies_listed` pins the list and `guard_in_place_no_near_miss` fails on a line that looks like a marker and is not one: a change to such a law function is made in the function and in each copy (a form's differential fails until both are changed; for the four other places the tests the guard's comment names, which for the build's entry condition were shown on three chosen changes alone)".
2. **Conventions, the W1 to W5 item.** "`GasField.refresh_list` repeats `refresh_cell`'s statements ... so a change to a law function of the field is made in both".
   Still true, but narrower than the code. Exact: "... so a change to a law function either walk writes in place (the field's, `CellWorld`'s sums, `GasPass._sole_gas`: each marked `# In place:`) is made in the function and in both walks".
3. **Conventions, nothing on the runner's rule.**
   Exact: "A unit suite lists every test it defines: `run_tests()` calls each `_test_...` function by name in its own body, a helper that is not a test is not named `_test_...`, and a suite whose `run_tests()` returns an empty Array fails (`unit_runner_every_suite_lists_its_tests`)."
4. **Key Commands, nothing on the probe.**
   Exact: "# Paint probe: the powder form and the paint's displacement, each against its reference in one process; it quits 0 whatever its figures (tests/perf/passes/REPORT.md, section 8); no -d" and `godot --path . --headless --script tests/perf/passes/paint_probe.gd`.
