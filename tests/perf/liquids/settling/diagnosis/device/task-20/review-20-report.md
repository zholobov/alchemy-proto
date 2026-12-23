# Review of Task 20 (61bc8c0..4928deb): the settle stage in the device's substep, the windowed pins, the stall probe

Reviewer: task-scoped gate (spec, then quality). Read-only. No Godot run made.

### Spec Compliance

- ❌ Issues found:
  - **Where some pins came from.** For one scene the only twin run behind the pins is INVALID (I1). The context says "A figure the twin can give is taken from the twin, headless". The figures of `laid` at its new 70 ticks are `GOLDEN_96_LAID` -7634901640062891814, `LAID_MOVED` [4, 8] at 70 ticks and the hash-point facts behind `LAID_ASLEEP` 61. The only twin run that gives them is `scenes_twin2_task20.log`, which the wrapper called `RUN INVALID: 2 script error line(s)`. Yet part 5 of the record cites that run as the twin judging "every scene clean".
  - Everything else the brief, the context and R311 to R318 ask is there:
    - the wiring;
    - 89 and 90 derived by hand;
    - the three crossing files;
    - the new tick-parity, driver and boundary clauses, each seen red and then green;
    - the four rest scenes' judges read `rest_clauses`; no UNMET label is left; `stale_unmet` and `open_width` are gone;
    - R312 and R316 lengths, R314, R317 and R318;
    - the stall probe's lines in "A device that fails a wait", beside the 6 060;
    - the five riders.
- ⚠️ Cannot verify from the diff and the logs:
  - **A Vulkan gate of the committed files.** This is the known defect: `gate_windowed_vulkan_task20.log` ran on Metal. The controller is running it. The one whole Vulkan run of the pinned files is `all_lines_vulkan_task20_pinned.log` (12:37 to 12:48, Vulkan 1.2.357, 11 of 11). It ran with `LISTED` raised. The record says the files were restored afterwards and compared with copies, which I cannot check.
  - **What rests on that defect.** Three texts claim Vulkan 11 of 11 from a gate:
    - `tests/perf/liquids/REPORT.md` (new subsection: "the windowed runner passed 11 of 11 on each");
    - the commit message ("windowed 11 of 11 on Vulkan and on Metal");
    - `task20.md` lines 453 and 470.
  - **The brief's "twice and on both drivers".** It does not bind here, because context call 4 lets a twin-given figure come from the twin. Still, the device held the new pins on Vulkan once (the every-line run) and on Metal twice.

### Strengths

- **The `src/` change is exactly the wiring.**
  - `SUBSTEP_STAGES` gains `liq_settle` between `liq_advect` and `liq_surface`.
  - Every other `src/` hunk is a comment: the solver's header, the dispatch plan's two comments, rider 5 in `liq_settle.glsl`.
  - No twin file, `.tres`, cap or bound is touched.
- **The unit test derives the substep by hand.** `plan_substep_rows` gives 60 + 3 + 24 + 1 = 88, then 89 with the turn and 90 with the spigot. It checks the last 29 rows against `settle_rows_by_hand()`, not against a copied figure. `plan_settle_dispatches` now holds the stage's place: once, after `liq_advect`, before `liq_surface`.
- **The new windowed clauses can fail, and the red run shows they do** (`windowed_red_vulkan_task20.log`):
  - the width box: the device's hash -8282001926929301054, 176 live, 0 rises;
  - the credit through a save: `[4, 0, 4, 0, 4, 0, ...]` where `[4, 60_672, 5, 55_808, ...]` was expected;
  - the passage: its per-substep differences.
  - Each compares device words with twin words through `end_of_run` (live count, state, verdict, counts) or `LiquidParity.compare`, or holds a device hash against a twin pin. Nothing is compared to itself.
- **The driver's clause 16 holds the device to the twin.** It uses a pin with its source named: `TestLiquidSettleScenes.SAVE_HASH`, the headless twin's own replay. By that test's own break analysis, a save that dropped word 14 would end at [4, 60_672]. The clause cannot pass that way.
- **R313's condition a holds.**
  - `LiquidGpuFrame._waited` and `settle` set `_doubt` only. `_prove` adds seal reads and logs only on failure.
  - No pin of the scenario, tick or driver tests counts proofs, reads or dispatches on a scene whose waits cross 500 ms.
  - `f["slow"]` counts the readback's slow road (a fault), not doubt. The `[dispatches, reads]` pins are calm's and calm_fixed's, whose waits stay under 30 ms.
- **The pins I spot-checked all match the twin logs.** Fourteen pins across nine scenes, plus lost read clause 20 and the six game hashes; risk 6 below lists them.
- **The record is candid.** Its tables mark every INVALID and STOPPED run, and keeps the stall-probe run without the lock apart. All four hand-backs came with figures, not with moved pins.
- **The REPORT's stall-probe figures check out** against both probe logs and both submission logs, with one exception (M1). This includes the new Metal 4.8 reading: a read behind a failed wait comes back as "a part of each" (14 681, 1, 30, 488 and 4, 1, 4, 7).

### Issues

#### Critical (Must Fix)

None.

#### Important (Should Fix)

**I1. `tests/perf/liquids/settling/logs/device/task20.md:508` (and `task-20-report.md` part 5, "Twin, judged headless: clean"): pin provenance rests on an INVALID run, and "clean" is not what the logs show.**

- **What is wrong.** Part 5 says: "The twin, headless, judged again: every scene clean (`scenes_twin2_task20.log`, and `scenes_twin3_bubble_task20.log` for the bubble)."
  - `scenes_twin2_task20.log` ends `godot_safe: RUN INVALID: 2 script error line(s) ... Not a green run.`
  - Only bubble and ledge were run again validly (`scenes_twin3`).
  - The other ten scenes were judged under the committed judge text only in that INVALID run.
  - For `laid` at 70 ticks it is the only twin source at all. The valid `scenes_twin_task20.log` ran laid at 60 ticks (hash 5631548653964183950). The valid `derived_twin_task20.log` gives the asleep tick but no hash.
- **"Clean" is also not so.** In every twin run, every scene fails one clause: `the readbacks that took the slow road: expected 0, got -1`. That clause is device-only (`f["slow"]` is -1 on the twin).
  - So part 5's "the judges read only that state, the world and the counts of substeps" is not quite true either.
- **Why it matters.**
  - CLAUDE.md: a run the wrapper calls INVALID "is not a green run, whatever its totals say".
  - The context makes the twin the source of every twin-given pin.
  - The record's own run table labels the run INVALID; its summary then uses it as evidence.
  - The final review and any later re-pin will lean on this provenance.
  - The values are very likely right: the device holds them on both drivers in valid runs, and the script error sits in `judge_bubble`, after the ten scenes ran. But provenance is the point of the rule.
- **Fix (cheap).**
  1. One valid headless run of the scratch `scenes_twin.gd` over the committed tree. At least `laid`; ideally all twelve, about 17 minutes. Log it as `scenes_twin_committed_task20.log` and cite it in part 5.
  2. Re-word "clean" as "clean but for the device-only slow-road clause, -1 on the twin".

#### Minor (Nice to Have)

**M1. `tests/perf/liquids/REPORT.md`, new subsection "Godot 4.8 ...", the bullet on the longest submissions: "The other eleven 96x72 scenes stay under 107 ms".**

- The second Vulkan run of `submissions_vulkan_task20.log` ("the distribution" run) reads wash at 107.2 ms.
- Say "at most 107.2 ms (wash)".
- These step-5 runs also ran `laid` at its old 60 ticks, before R316. One clause could say so.

**M2. Same subsection: "On 4.6.2, Metal gave such a wait up."**

- No run of the wired stage was made on 4.6.2. This is an inference from 1 002 ms being under 1 088 ms.
- Word it as one ("would have given such a wait up").

**M3. Rider 3 (`liquid_parity_scenes.gd` `edge_slabs`, (12, 8) over (12, 9)) is not held by any test.**

- `test_liquid_parity_stages.gd`'s tally counts "a FLUID cell with a pressing AIR cell under it" and requires it met at least once.
- If the hand-laid case stopped pressing, nothing would fail. The second instance is shown only by `rider3_task20.log`, a scratch run.
- The rider's aim ("no longer rests on the one instance") calls for a count of at least 2, or a named check of (12, 9)'s `p_air` after stage 3c.

**M4. Docstring lines past the paragraph width, and one odd wrap:**

- `test_liquid_scenarios_gpu.gd` header ("...twin's, word for word), and the device is held to them. The scenes and the readers are");
- `facts()` docstring ("...readbacks built]. A scene's own facts are under "own" (bubble_own,");
- `test_liquid_lost_read.gd` clause 20 ("...42 and 6 before it); behind a loss the three are false, 0 and 0, a refusal");
- `test_liquid_parity_stages.gd` clause 12's first line;
- `liquid_gpu_solver.gd` ("14b, the turn), and submits" as a short line).

**M5. Wording left behind by the new pins:**

- `judge_ledge`'s "the device sleeps through the others" is now empty, since `LEDGE_WOKEN` is [12, 0].
- `LAID_SCALED_BURST` (0 at tick 88) pins the absence of the old law's burst. Either say so ("no burst at tick 88") or retire the pin.

**M6. `LAID_REQUEST_TICKS = 2` (`test_liquid_scenarios_gpu.gd`) is a named pin for a figure partly derivable.**

- It equals the two paints plus `LAID_TRAPS.size()`, which ties it to the traps pin rather than adding a second pin.
- `level` passes the literal 2 the same way.

**M7. Small quality points.**

- Underscore functions are called across classes: `SettlingScenes._registry()` in `compare_width_box`, and `TestLiquidProbes._fresh()` in `save_mid_passage`.
- The tracer-finding loop is duplicated in `compare_passage` and `save_mid_passage`, and leaves `tracer = -1` silently if the scene has no mercury.

**M8. Clause 10 (`test_liquid_parity_tick.gd`) shows the passage's shape only by inequalities** (`> 0`, `>= 0`, `!= 0`).

- The twin's figures are stable facts: `[61, 61, 81, 10, 1152, 14, 82, 14]` on both drivers.
- Parity itself is held by the per-substep equalities, so this is coverage polish.
- Pinning them, or deriving the leftover 1152 as sink:1's record does, would catch a change in the scenario itself.

**M9. The pin-taking runner is not in the repository.**

- The scenarios test's header now says its figures "are taken from the twin, headless, judged by these functions".
- The runner that does it (`task-20-scratch/scenes_twin.gd.txt`) sits in the gitignored SDD workspace.
- Move it beside the records (persist-results rule), or say in the header that a device replay gives the same figures.

### The named risks, one line each: what you checked and what you found

1. **The wiring and its counts.**
   - Checked: the diff of `SUBSTEP_STAGES`; `plan_substep_rows` and `plan_settle_dispatches` (by-hand rows, the stage's place); the windowed 89, 90, 1069, 1098 and 1077 in driver, boundary, apply and scenarios; `rest_costs`, which builds `want` from `dispatches_of`.
   - Found: every count is derived in the text or computed from the plan. None is copied from a run.
2. **Nothing but the wiring under `src/`.**
   - Checked: the three `src/` hunks, and `git diff --name-only` for twin and `.tres` paths.
   - Found: comment-only apart from the one constant. No twin, `.tres`, cap or bound.
3. **Tick parity clauses 10 and 11.**
   - Checked: `compare_passage` and `compare_width_box` read whole, `end_of_run`, and the red run.
   - Found: device against twin by equalities at every substep and boundary. The box's two hashes are held against the twin's headless pin `FRONT_BOUNDARY`, with 12 rises held headless by `apply_box_boundaries_replayed`. Both clauses failed red. Nothing is compared to itself. (Clause 10's shape checks are weak: M8.)
4. **Driver clause 16.**
   - Checked: `save_mid_passage`; `SAVE_HASH` and the break analysis in `_test_settle_save_load_mid_passage`; the red run.
   - Found: the uninterrupted hash comes from the device's own run and is held against a named twin pin. Dropping the credit would end at [4, 60_672] and fail.
5. **The scenario test (its parts a to e).**
   - **(a) The four judges read `rest_clauses`.** Checked `rest_clauses` and `rest_readings` in `liquid_scenarios_96.gd`. `rest_clauses` is not vacuous: it fails when `rest < 0`, and it reads `f["readings"]`, which `facts()` now sets. No UNMET label is left, and `stale_unmet` is gone.
   - **(b) Clause counts per scene, base against head.** No clause was dropped or loosened beyond the rulings. `stale_unmet` gave way to `rest_clauses`. fill_10's tick-edge guard became a rest guard; the scene drop keeps its own mid-tick guard (`DROP_REST[1] == 0 or DROP_REST[2] == 0`, line 1110). laid_scaled's mercury check is tightened to whole.
   - **(c) Ledge and bubble.**
     - Ledge: [3, 0], [3, 0] and 0 stay derived; the count above becomes the pin `LEDGE_ABOVE` = 1, named and observed.
     - Bubble: every row is checked for liquid and gas both and for figure == `liquid_energy_share`, the exact clause R318 set. Count and band are pins, labelled observed. The 5.22 bound re-derives: 4_800_512 / 2^30 * 309_165 = 1382.22, minus 1378, plus 1.
     - Note on the bubble: `LiquidBridge` itself computes the figure as `world.liquid_energy_share`. So the share equality is close to definitional; the "both", count and band checks carry the gate. That is ruling-mandated, and I make no finding of it.
   - **(d) The implementer's own decisions.** No gate is lost by any of them (fill_10's guard, the [asleep from, moving, speed] form, the whole mercury, `LAID_REQUEST_TICKS`; M6 is wording only).
   - **(e) Scene lengths.** laid 70, laid_scaled 130 and poured 160; nothing else moved.
6. **The pins.**
   - Checked against the twin logs: all six game hashes (each scene's `game__*.log` ROW "hash"); every figure of fill, fill_10, laid_scaled and poured (`scenes_twin_task20.log`, valid); laid at 70 (INVALID `scenes_twin2` only: I1); bubble's 23 rows, distances -6 to +7 and [0, 17, 3, 3] (`scenes_twin3`, `derived_twin`); ledge [12, 0], 21 and 1, with 115_200 and 81_920×2 at tick 13; wash and drop pins; lost read [1, 44, 4] (`lost20_twin`).
   - Found: all equal to the code.
7. **Condition a (no pin depends on the 500 ms doubt mark).**
   - Checked: `DOUBT_USEC`, `_waited`, `settle` and `_prove` in `liquid_gpu_frame.gd`; every count-of-reads pin in the scenario test (`f["run"][2]` is for calm only, `f["slow"]` is a fault count); tick parity and driver (small grids only).
   - Found: no pin depends on the doubt path.
8. **R314 (the readback parity).**
   - Checked: the hunks touch only `readback_time`, `costs` and clause 7's docstring.
   - Found: the crowd's line uses `laid` (an upload, waited for); the sandbox lines keep `run_substeps(0, 2)`; clauses 1 to 6 are untouched; the line says what it measures; a new failure line holds that each timed readback was built.
9. **Lost read clause 20.**
   - Checked: `lost20_twin_task20.log` gives [1, 44, 4], by tick [[12, 0] ×3, [8, 4]].
   - Found: the docstring's "two substeps longer than the 42 and 6" is true.
10. **The REPORT's new figures.**
    - Checked against the four logs: Metal 2002 and 2003; 1480 (part 4a); 4005 and 4003; Vulkan 6805, 4609, 4542 and 6567; 1085.6, 1091.4 and 1088.2; the 22 calls of ticks 44 to 69, the same on both drivers; the word counts 14 681, 1, 30, 488 and 4, 1, 4, 7; the 6 060 in `settling/REPORT.md:628`.
    - Found: all match but M1 and M2. The subsection stands inside "A device that fails a wait", beside the 6 060.
11. **The riders.**
    - All five are done (diff hunks).
    - Rider 3 ran on Metal through the gate's stage parity, but no test holds it (M3).
12. **Test quality.**
    - No `expect` asserts nothing, and no test only prints. Clause 12's added timing is printed by design.
    - No `@warning_ignore`; the one `float()` in the diff is a test's print, moved.
    - The tick parity grew by 164 net lines, for two clauses. The scenario test is net +1 line.
    - The rest is under M4 to M9.
13. **INVALID and STOPPED runs.**
    - The table marks three (bubble_edits' first try, `scenes_twin2`, the profile's first form) and the stall run without the lock. No gate's evidence is among them.
    - But part 5's summary cites `scenes_twin2` as evidence (I1).

**Gate-log noise.**
- `gate_unit_task20.log` and `gate_integration_task20.log`: nothing but the tests' own seams and the refused-table lines.
- `gate_windowed_metal_task20.log`:
  - the known lines: one "Never signaled fence"; "Attempted to free invalid ID"; one "Uniforms were never supplied" (also in `windowed_metal_task19.log`);
  - the tests' deliberate refusals and lost-read seams;
  - no fence timeout. No new noise.

### Every command that ran Godot (or "none"); processes stopped (or "none")

- Godot: none.
- Processes stopped: none.
- Recommended for the controller: besides the Vulkan gate it is running, one headless twin run of the committed scenario judge, then the record's wording fixed (I1). The command is the scratch's: `GODOT_SAFE_TIMEOUT=1500 tests/godot_safe.sh --path . --headless -d --script <scratch>/scenes_twin.gd -- laid` or with no names, for all twelve. It is headless, so it needs no window.

### Assessment

**Task quality:** Needs fixes

**Reasoning:** The wiring, the derived counts, the new parity clauses, the re-pins and the stall-probe record are correct and well evidenced. The one Important item is in the record and is cheap to fix: one scene's twin-side source for its pins is an INVALID run that the summary calls clean. One valid headless run and a reworded line close it. M1 and M2 are wording fixes in REPORT.md.
