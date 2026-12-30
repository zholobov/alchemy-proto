# The `CLAUDE.md` item on the forms F1 to F9: where it differs from the tree

Written by the controller on 2026-12-30 for the owner. The item below was shown to the owner in round 2's plan (Task 11, Step 2), confirmed with the plan on 2026-12-28, and added to the Conventions of `CLAUDE.md` character for character by Task 11 (`6d1b5ac`, line 39). Task 11's implementer and its reviewer checked each of its statements against the tree and found seven that are not exactly true. None sends a writer to a wrong action: the item's rule (a change to a law function is made in the function and in each marked copy; a reference is changed only when the law itself changes) holds. The controller ruled that no agent rewords an instruction the owner confirmed; this file gives the differences and a wording that is exact, for the owner to take, change or leave.

## The item as it stands

> - Each of the pass-speed forms F1 to F9 (design 2026-12-28, sections 9 and 15) is written once in `src/cells`, with no switch. The form it replaced is its reference under `tests/unit/reference_*.gd` (a subclass that overrides the walk and holds the helpers that left `src`; `ReferenceGasDisplacement` for the static displacement), installed into a `CellTick` by `PassSpeedHelpers.set_references`. What holds a form to its reference: a differential test (`*_is_the_reference_*`) with a mutation check a law copy, a count pinned in a test, the third tick of every scene in `tests/unit/test_pass_speed_soak.gd`, and gate E4's hashes. A line `# In place: <Class>.<function>` marks every place a form repeats a law function's statements, and `guard_in_place_copies_listed` pins the list: a change to such a law function is made in the function and in each copy (the differential fails until both are changed), and a reference is changed only when the law itself changes.

## The seven differences

| | the item says | the tree has |
|---|---|---|
| (a) | the differentials are named `*_is_the_reference_*` | twelve differentials: six match that pattern; five are named `*_are_the_reference_*` (`powder_walks_`, `advection_walks_`, `pooling_walks_`, `bridge_apply_walks_`, `bridge_build_walks_are_the_reference_walks`); `gas_field_refresh_touched_is_the_reference` has nothing behind `reference` |
| (b) | the third tick of every scene of the soak | twelve scenes: ten run a pair with a reference third tick; `soak_timed_doubles_in_step` runs no pair; `soak_reference_tick_is_the_references` runs a pair whose third tick is a product tick, to show that the run stops on it |
| (c) | a marker reads `# In place: <Class>.<function>` | 103 markers: 92 have that form; 11 are words for a helper that left `src` (`gas_advection.gd` 4, `gas_displacement.gd` 2, `gas_field.gd` 4, `liquid_bridge.gd` 1); and `# In place: LiquidBridge._holds_liquid` (`liquid_bridge.gd:918`) stands above a test and a call, not above repeated statements |
| (d) | the reference is installed into a `CellTick` by `PassSpeedHelpers.set_references` | `set_references` installs the heat, powder, gas and bridge references; the advection, pooling and field references are made by `ReferenceGasPass.run`, and the displacement's is called by `ReferenceBridgeWalks._displace` |
| (e) | the references are `tests/unit/reference_*.gd` | that pattern also matches two files of earlier work, `reference_handoff_pass.gd` and `reference_liquid_bridge.gd` |
| (f) | a count pinned in a test holds each form | F1's displacement by arrays has no count of its own |
| (g) | the third tick holds each form | the paint's displacement (`CellTick._displace_blob_gas`, `src/cells/cell_tick.gd:737`) calls the product's `GasDisplacement.run` in the reference tick too, so the third tick does not hold F1's displacement on the paint's path; `displacement_run_is_the_reference_run` alone does |

## A wording that is exact (the controller's proposal; not applied)

> - Each of the pass-speed forms F1 to F9 (design 2026-12-28, sections 9 and 15) is written once in `src/cells`, with no switch. The form it replaced is its reference under `tests/unit/` (`reference_heat_pass.gd`, `reference_powder_pass.gd`, `reference_gas_pass.gd`, `reference_gas_advection.gd`, `reference_gas_pooling.gd`, `reference_gas_field.gd`, `reference_bridge_walks.gd`: each a subclass that overrides the walk and holds the helpers that left `src`; `ReferenceGasDisplacement` for the static displacement). `PassSpeedHelpers.set_references` installs the heat, powder, gas and bridge references into a `CellTick`, and those make or call the others. What holds a form to its reference: a differential test (twelve, named `*_is_the_reference*` or `*_are_the_reference_*`) with a mutation check a law copy; a count pinned in a test (the displacement by arrays has none); the reference third tick of the ten pair scenes in `tests/unit/test_pass_speed_soak.gd` (the paint's displacement runs the product there too, so `displacement_run_is_the_reference_run` alone holds it); and gate E4's hashes. A line `# In place: ...` marks every place a form repeats a law function's statements (`<Class>.<function>`, or words for a helper that left `src`), and `guard_in_place_copies_listed` pins the list: a change to such a law function is made in the function and in each copy (the differential fails until both are changed), and a reference is changed only when the law itself changes.

Each statement of the proposal was checked against the tree at `43da042` by the same means as the table (the reviews of Task 11, `task-11-review.md` and `task-11-rereview-1.md` in the archived working folder).

## The final review's reading (2026-12-30)

The final whole-branch reviewer read the item against the tree and found the seven differences as listed here, none of them sending a writer to a wrong action. Of the seven it holds (f) and (g) to be the two that matter: F1's displacement by arrays has no count, and the third tick does not hold it on the paint's road. It adds one more: "every place a form repeats a law function's statements" is true of the forms F1 to F9 and says nothing of law text repeated by earlier work, which carries no marker (`GasField.refresh_list`, `LiquidBridge._drop_liquid`) or of the entry condition of the build's direct paths; the comment of `guard_in_place_copies_listed` now names those three places.

## What was applied (2026-12-30)

The owner's word on the questions of the round's close, 2026-12-30 at about 12:08: "for the other questions do your recommendations" (`owner-answers-2026-12-30.md`). The controller's recommendation on this one is the proposal above, so the proposal replaced the item in `CLAUDE.md`, with one phrase changed.

Before applying it the controller checked each statement of the proposal against the head `ac2815d` by script: the seven reference files and their base classes, `ReferenceGasDisplacement` (a `RefCounted` of static functions), the four references `PassSpeedHelpers.set_references` makes, the twelve differentials by the names their suites list, the twelve tests of the soak, the 103 markers (92 of the form `<Class>.<function>`, 11 in words), and the two tests the proposal names. One phrase was not exact: the pattern `*_is_the_reference*` also matches `soak_reference_tick_is_the_references`, which is a scene of the soak and no differential. The phrase

> (twelve, named `*_is_the_reference*` or `*_are_the_reference_*`)

was therefore applied as

> (twelve, named `*_is_the_reference_*` or `*_are_the_reference_*`, and `gas_field_refresh_touched_is_the_reference`)

which the twelve match (six, five and one) and no other test of `tests/unit` does.

The final review's eighth point is not in the item: the three places that repeat law text without a marker (`GasField.refresh_list`, `LiquidBridge._drop_liquid`, the entry condition of the build's direct paths) are named in the comment of `guard_in_place_copies_listed`, the first of them also in the `CLAUDE.md` item on W1 to W5, and markers on them are one of the candidates held for the work after the playtest. No test opens `CLAUDE.md`.
