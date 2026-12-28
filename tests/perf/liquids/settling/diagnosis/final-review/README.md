# The settling plan's final whole-branch review (2026-12-27): the record

The plan `docs/superpowers/plans/2026-11-23-liquid-settling.md` (with its amendments 1, 2 and 3 and the Phase C tasks) was reviewed as a whole after its last task. These files are the review's record, copied from the plan's working folder (git-ignored) so that they outlive it.

## What was reviewed and how

- Range `1d1a797` .. `bd4393d`, 119 commits, by one reviewer in two passes, **by reading**; the reviewer ran nothing. The second pass was asked for by the controller: the first had not compared the stages amendment 1 changed (stage 2, the pressing cell's terms of stage 8, the clear, the join, the mend, the compaction) against their device forms, a gap in the controller's brief.
- `final-review-brief.md`: the brief. `final-review.md`: the report (parts 1 to 6 the first pass, part 7 the second).
- `final-review-minors.md`, `carry-forward.md`, `carry-F.md`: the small findings the task reviews had parked for this review; the report's part 3 is their triage (115 rows: 14 gone, 22 fixed, 77 stand, 2 not determined).

## The verdict

No Critical and no Important finding; eight Minor (M1 to M8). The flat settle law at the head is amendment 3's S26 to S33 clause for clause on the twin and on the device, with the same branches on both sides; amendment 1's S19 to S22, S24 and S25 each have their code and no extra branch; the replaced law left no dead constant, function, file, buffer row or dispatch entry. The plan could be closed after eight text fixes.

## The fix round

- `final-fix-brief.md`, `final-fix-report.md`: the round, commit `221455b` (eight files, comment lines and two clauses of design documents; no executed line changed: each `.gd` file's text with its comment lines dropped equals `bd4393d`'s).
- **One item was not made**: the same stale sentence in `src/shaders/liquids/liquid_math.glslinc` (`less64` described as the first law's S7 compare). Every stage that includes the file carries an `// include-hash` line for it (30 stage files) and the unit guard `guard_liquids_spirv_no_float_type` fails when the include's text changes without them; the reviewer had said to leave it for the include's next real change, and the controller's ruling to take it now was wrong about the cost. The corrected text is kept as `glslinc-item2.patch`.
- `final-fix-recheck-brief.md`, `final-fix-recheck.md`: the scoped re-check: 8 of 8 addressed, no executed line changed, about 30 facts compared with their sources and none differing; four Minor, one fixed by the controller in `5eaa4ea` (a comment that said "at the head").

## The gates

All the controller's, in scratch copies of the tree made with `git archive`, every run under `-d` through `tests/godot_safe.sh` with a time limit:

| tree | runs | result |
| --- | --- | --- |
| `e12d9f4` | import, unit, headless integration, the windowed runner on Vulkan and on Metal | unit `Total: 1062  Passed: 1062  Failed: 0`; windowed `Total: 11  Passed: 11  Failed: 0  Skipped: 0` on each driver (`tests/perf/liquids/settling/logs/device/task22.md`) |
| `221455b` | import, unit, headless integration (15:13 to 15:17) | unit 1062 of 1062, no `[FAIL]`, no `WARNING`, no script error; headless integration `Total: 11  Passed: 1  Failed: 0  Skipped: 10` |
| `5eaa4ea` (the head the plan closes on) | the same (15:15 to 15:19) | the same |

No windowed run was made after `e12d9f4`: no shader text changed after it, and the windowed fixtures changed in comment lines alone.

## What the review leaves for the liquids plan's final review

1. The include's stale sentence (above), with the patch.
2. Eight branches of the flat law and of the slabs' density that nothing can reach (the report's M4 and M7): kept as measured code; none changes a result.
3. Four places where the twin asserts and the device has no guard, all on states the bridge cannot make (M5): the one remedy is a refusal at upload (`LiquidStateRange`), its own small task.
4. `tests/unit/test_liquid_state.gd` (2 364 lines): a split is owed.
5. The probe's tracer measure has no unit test (Task 22's M9).
6. The 73 parked rows the triage marks "stands, leave".
7. What the review did not check: any run; code the range does not change (the walk of `merge_run` against `_merge` as an equivalence, the compaction's scan, stages 4 to 6, 10 to 12, 14, 15).

## Open with the owner when the plan closed

Whether four liquids (same picture at rest; asleep 111 ticks later under the flat law) and the sliver set (8 of 12 scenes reach no fixed point within 600 substeps; nothing drawn changes) are accepted as known limits of the flat law: told to the owner on 2026-12-26, asked on 2026-12-27, not yet decided by the owner. Decided 2026-12-28: the owner accepted both as known limits.
