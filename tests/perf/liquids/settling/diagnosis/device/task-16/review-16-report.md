Spec compliance: ✅
Task quality: Approved

# Review of Task 16 (base 0e537d8, head 71c518d)

Reviewer: the task's one reviewer, 2026-12-22 (clock read 23:14 at the start, 23:19 before writing). Read-only on the checkout; no Godot run; no process stopped. Scratch: /private/tmp/claude-501/s/920716249564/scratchpad/t16-review.

Read: the brief, the context, both global-constraint files, the implementer's report, the whole diff file (review-16.source.diff, 3 093 lines). Outside the diff, one focused check per named risk, listed under each risk below.

## Findings

### Critical

None.

### Important

None.

### Minor

1. **Two comments in a changed fixture still describe the old support test and the correction as in force.** `tests/integration/liquids/liquid_parity_scenes.gd:69-70` (the `crowded` scene's purpose: "a cell that is not full, a full cell") names the full-cell clauses that the parity's `MUST_SEE` no longer counts. It now counts "a cell it fits / it does not fit". `liquid_parity_scenes.gd:729` (gas_pocket: "(4, 6): five eighths of water under a full cell, pulled on") speaks of the density correction's pull in the present tense. The task edited line 572 of this same file to put the same kind of sentence in the past, and missed these two. Both are comments only. Fix: reword line 70 to the fit test ("a cell it fits, a cell it does not fit"), and put line 729's "pulled on" in the past ("which the density correction pulled on until the settling plan's Task 16"). A comment-only fix owes no window.
2. **A short line in the include's push-block paragraph.** `src/shaders/liquids/liquid_grid.glslinc:51` ("// the twin's switch of") was left by the rewrap. The implementer named it; it is cosmetic. Fix it the next time the include changes for a real reason (16b or 16c), so that the hash lines move once.
3. **The fit test's difference is unguarded against an out-of-range amount** (a remark, no defect within the design's ranges). `liquid_grid.glslinc:235,264` form `FRAC_ONE - particles[...W_AMOUNT]` in a signed word. This wraps only for an amount under `-2^31 + 2^20 + 1`. The twin forms the same difference in 64 bits (`stage_buoyancy.gd:258,292`) and asserts nothing about the amount there. `LiquidStateRange` does not check amounts either: its header lists the amount among "the words no stage indexes by". So an uploaded state holding such an amount would make the two sides answer differently, silently. The comment at `liquid_grid.glslinc:226-229` states the premise ("an amount is 0 to FRAC_ONE (R75)"). Fix, if the controller wants it: an assert of R75's range where the twin's `carried_below` and `supported` read the amount. Otherwise leave the comment as the record. Not this task's to change unasked.
4. **Pre-existing: two branches of `LiqBuoyancy` have no name in `LiquidParticleStates.MUST_SEE`.** They are `run`'s `term == 0` continue, and `supported`'s `rho_self == rho_amb` (a minority of another substance with the same density). The list before this task lacked them too, so this is not a regression of the re-count. It does mean "each branch of `LiqBuoyancy.run` is named" holds for every branch but these two. Fix (optional, a later coverage task): one gas minority in a medium of equal density, or one whose quotient rounds to 0.

## Part 1: spec compliance, statement by statement

The context's Interfaces:

1. Stage 7 is the outflow alone. Done.
   - `correction`, `at_free_surface` and the bindings `fill_all`, `fill_liquid`, `obstacle` are gone.
   - The rest is renumbered 0 to 5 with no gap.
   - The include of `liquid_math.glslinc` stays, for R289's reason. I confirmed it: `stencil` (liquid_grid.glslinc:142-163) lies outside every `#ifdef` section and calls `mul_shr`.
2. Word 12 is `reserved_12`, 0, in all four places (risk 5).
3. `DENSITY_STIFFNESS_Q` is removed (risk 6).
4. Stage 13b is gas alone (risk 3).
5. `carried_below` and `supported` use the fit test (risk 2).
6. Stage 3b moved to 16b: `liq_p2g.glsl` changed in its hash line only. Its header (lines 12-17: "LiqMass.run ... every live particle adds amount * rho_used") is now stale against the twin's S25. That staleness is 16b's, by the controller's split; noted, not a finding.
7. `MOTION_WORD_MASK` needs nothing.
8. `liq_spawn` and `liq_spigot` and word 14. I checked both:
   - `liq_spawn.glsl:119-121` and `liq_spigot.glsl:132-134` zero all `PARTICLE_WORDS` words of the slot, then store words 0 to 7.
   - No stage names `W_SINK_CREDIT`.
9. S20 in stage 13 (risk 1).

The Step 1 tests:

- `gpu_push_words_layout`: red, then green.
- `liquid_constants_pinned`: red, then green. The constant-map fact reads `get_script_constant_map()`.
- No new test for the mask, by the controller's call. `shaders_stage_texts_agree` passes in unit_task16.log.
- `particle_states_meet_every_branch`: red by R290's focused run (below).
- The value tests are hand-derived (risk 8).
- The parity's `MUST_SEE` is re-counted (risk 10).
- The tally by step is added to the message alone (risk 10).
- `buoyancy_at_a_words_ends` is re-read (risk 11).

Step 2 (red):
- The headless red run (unit_task16_red.log) fails `gpu_push_words_layout` and `liquid_constants_pinned` alone, with no warning and no script error.
- `particle_states_meet_every_branch` is shown red by the focused log (R290, judged below).
- The windowed red run (Vulkan) has keys for all four of the task's stages (risk 12).

Step 4 (green):
- Headless: 1 036 of 1 036, with no warning and no script error. Integration headless: 11 run, 1 passed, 10 skipped. The wrapper's verdict is "no script error" in every committed log.
- Windowed: as the context expects, on both drivers (risks 12 and 13).

Step 5: the commit message is the controller's.

Records: task16.md and the logs are committed beside the baseline, as the context asks.

On the rulings:

- **R289 holds.** `stencil` is always compiled and calls `mul_shr` (liquid_grid.glslinc:159-162). Without `liquid_math.glslinc` the stage cannot compile.
- **R290 holds.** particle_states_task16_red.log:
  - `particle_states_meet_every_branch` fails with "got 10 cases".
  - The not-met list is exactly the new stage 13, 13b and 14 names (27 of them), and "not listed []".
  - The g2p, buoyancy and advect value tests fail with it, as they must with their particles held out. The other four tests of the file pass.
  - The wrapper reads "no script error".
  - So it fails for the right reason: the re-counted list names branches that the old states do not meet. It is not a parse or runtime fault.
  - One remark: "a moving particle in a field at rest" is absent from the not-met list, so `g2p_state` already met it. The new case is still what pins S20's values (risk 8).
- **R291 holds.** For each of the four files, I compared the commit's text with lines that begin with `#`/`##` removed, at base and head: equal (md5 of both). `stage_divergence.gd` and `liquid_edge_states.gd` are comment-only by the same check.

⚠️ None of the Interfaces is unverifiable. The one item I can verify only through the committed logs, not by a run, is that the device equals the twin on the hand states. I did not re-run anything.

## Part 2: code quality

- **GLSL against the twin.** I checked the four stages line by line (risks 1 to 4). They agree in every test, side, order and store. All values are `int` and all comparisons are signed, as the twin's 64-bit comparisons are within word range.
- **The re-read rule (R165).**
  - `g2p` reads the amount (in `blends` and `carried_below`), the position, the four samples, `vel_x` and `vel_y` (both inside the `blend` calls), and only then calls `set_particle` twice. The second `set_particle` reads `W_VEL_Y`, which the first store did not touch.
  - `buoyancy` reads kind, amount, cell, substance and vel_y before its single store.
  - `advect` reads every word (lines 114-122) and `carried_below` (125) before its stores at 182-187.
- **Comments.** The four stage headers and the include's two function comments say what the code does. Two stale fixture comments remain (finding 1).
- **Tests.**
  - The new values are integer equalities with hand derivations in the comments (risk 8).
  - Each new test would fail on the production change it guards:
    - The FLIP term kept in a still field turns field particle 0 into (4125, -1576).
    - `<=` in the still-field test turns particles 1 to 4 to vel_x 2883.
    - `<` instead of `<=` in the fit test carries buoyancy particle 18 (100).
    - The old full test pushes buoyancy particles 20 and 26, makes advect particle 19 fall (vel_y 3276), and leaves field particle 5 unblended.
    - A 13b without the skip pushes the liquids and the ash.
  - The windowed red run shows that the device clauses catch the old device on all four stages.
- **Structure.**
  - `liquid_particle_states.gd` grows from 989 to 1 188 lines. It is a fixture of hand states; the new case `g2p_field_state` is its own function, and the tallies gain two small helpers (`_fit_side`, `_fit_bound`, `_rest_bound`). Acceptable.
  - `step_of` and `by_step` are small and static.
  - The committed logs are 2.3 MB, by the persist-everything rule.

## The named risks

1. **S20 in stage 13.** Checked `liq_g2p.glsl` `g2p` and `field_at_rest` against `stage_g2p.gd:91-133`.
   - The four samples are the same lattices with the same arguments: u and u_old at `(px, py - HALF, w, h - 1, w + 1)`, v and v_old at `(px - HALF, py, w - 1, h, w)`.
   - `field_at_rest` is `x > -rest && x < rest` on each of the four samples. That equals the twin's `absi(x) < REST_SPEED_Q` for every signed word: at -2^31 both are false, and both are strict.
   - When the field is at rest, `old_x = pic_x` and `old_y = pic_y` replace the saved samples alone, before the blends, as in the twin. The rest rule and the cap follow unchanged.
   - Order: every particle read comes before the two stores (Part 2).
   - Signedness: `rest` is `int` (k.rest_speed_q, 655), so `-rest` and every comparison are signed int.
2. **The fit test.** Checked `liquid_grid.glslinc:224-268` against `stage_buoyancy.gd:229-294`.
   - `fill_all` is `int[]` in every includer (liq_g2p:94, liq_p2g:66, liq_advect:76, routines_only:27).
   - `FRAC_ONE` is `const int` (liquid_math.glslinc:58) and the amount is an `int` particle word, so the comparison is signed, as the twin's is.
   - `FRAC_ONE - amount` cannot wrap for an amount in R75's range. It wraps only below -2^31 + 2^20 + 1 (finding 3).
   - Every caller passes the particle's own `W_AMOUNT`, read inside the predicate from `particles[i * PARTICLE_WORDS + W_AMOUNT]`, as the twin reads `s.particle(i, W_AMOUNT)`. The callers are `blends` (g2p:165), `rests_in_medium` (g2p:223, p2g:147), advect:125 and the fixture.
   - The other clauses (off grid or obstacle; the afloat clause for a non-gas particle against `k.fluid_fill_q`; the density comparisons `>=` and `<=`) are unchanged and equal the twin's.
3. **13b for gas alone.** `buoyancy` returns on `amount == 0 || kind != KIND_GAS`, then on `type != FLUID || rests_in_medium`, then on `term == 0`. These are the twin's tests in the twin's order (`stage_buoyancy.gd:212-219`), and all are free of side effects. The same particles are skipped.
4. **Stage 7 and its bindings.** The body equals `LiqDivergence.run` (stage_divergence.gd, `run`): the outflow in a FLUID cell, else 0. Where the uniform set comes from: `LiquidGpuFrame` (liquid_gpu_frame.gd:1167-1195) forms every stage's set from `LiquidShaders.bindings_of(text)`, the shader's own declarations. `LiquidDispatchPlan.passes_of` gives `liq_divergence` `SET_DECLARED` (liquid_dispatch_plan.gd:277-278), and `liq_divergence` is not in `EXCHANGED`. No table lists its bindings. `binding_fault` refuses a gap or a duplicate. No binding list can be left stale. The windowed runs confirm it: the stage compiles, binds and equals the twin.
5. **Word 12.** All four places agree: `PUSH_FIELDS[12] = "reserved_12"`, `push_words` passes 0 at index 12, the frame's header GLSL block, and the include's block. A grep for `density_stiffness` in `src/`, `tests/` and `tools/` (.gd, .glsl, .glslinc) finds no member read by any shader. The only `reserved_12` hits are the declarations, comments and the test.
6. **`DENSITY_STIFFNESS_Q` gone.** I grepped `src/`, `tests/`, `tools/` for `DENSITY_STIFFNESS` and `density_stiffness`, excluding logs, `.diff` records and the old float solver's own `pflip_density_correction.glsl` (an unrelated float constant). What remains:
   - comments that speak of the past (stage_divergence.gd:17,29; test_liquid_math.gd:333; test_liquid_scenarios.gd:864, inside a sentence framed in the past; settle_probe.gd:67; probe_twin_solver.gd:13);
   - the new fact and its message in test_liquid_constants.gd:29,92,94;
   - the probe record tests/perf/liquids/REPORT.md (a record).

   No code reads the name.
7. **Include hash.**
   - `md5 -q src/shaders/liquids/liquid_grid.glslinc` gives `ed4ae319780edc34f06ac084eb8356cb`; the committed blob (`git show HEAD:...`) gives the same, and the file holds no carriage return.
   - All 28 `.glsl` files under `src/shaders/liquids/` carry `// include-hash liquid_grid.glslinc ed4ae319780edc34f06ac084eb8356cb`; no file lacks it (`grep -L` empty).
   - `tests/unit/shader_fixtures/routines_only.glsl` carries the `res://` form with the same hash.
   - The old hash `3fa9d0dc…` appears nowhere.
8. **Hand derivations: my own arithmetic.** Quotients by orientation truncate toward zero, as the tests' Break notes say ("floor a negative quotient" is the mutant). FLIP 19/20, PIC 1/20, REST 655, `FRAC_ONE - SPAWN_AMOUNT_Q` = 1_048_576 - 131_072 = 917_504. Densities (`floor(ppm * 2^20 / 10^6)`): air 1200 → 1258, steam 600 → 629, water 1_000_000 → 1_048_576. GRAVITY_SUBSTEP_Q 3276.
   - Field case, particle 0, samples (654, -654, 654, -654): all four under 655, so at rest and old := pic.
     - vx = 3000 + 0 + (654 - 3000)/20 = 3000 + (-2346/20 = -117.3 → -117) = 2883.
     - vy = -3000 + 0 + (654 + 3000)/20 = -3000 + (3654/20 = 182.7 → 182) = -2818.
     - Rest rule: |2883| ≥ 655, kept. **(2883, -2818) agrees.**
   - Particle 1, (655, -654, 654, -654): 655 is not under 655, so not at rest.
     - vx = 3000 + (1309·19 = 24 871)/20 = 1243 + (-2345)/20 = -117 → 4126.
     - vy = -3000 + (1308·19 = 24 852)/20 = 1242 + 182 = -1576. **Agrees.**
   - Particle 3, (654, -654, -655, -654): not at rest.
     - vx = 3000 + 1242 - 117 = 4125.
     - vy = -3000 + (-1·19/20 = -0.95 → 0) + (−655 + 3000 = 2345)/20 = 117 → -2883. **Agrees.**
   - Particles 2 and 4 checked too: (4126, -1576) and (4125, -2818). Agree.
   - Particle 5, (10, 0), AIR. The cell below holds 917_505 > 917_504, so the particle does not fit; the water majority (1_048_576) ≥ water, so it is carried and blends. Samples: u faces 10 and 11, row 0, give 1000 and old 1007; v column 10, rows 0 and 1, give -3000 and old -2993. Not at rest.
     - vx = 2000 + (-7·19 = -133)/20 → -6 + (-1000)/20 = -50 → 1944.
     - vy = 0 + (-133/20 → -6) + (-3000)/20 = -150 → -156. **Agrees.**
   - Particle 6: 917_504 ≤ 917_504, so it fits and is in free flight: untouched (5, 5). Agrees.
   - Gas particle 18 (buoyancy): air (1258) in steam (629), sinking. The cell below (16, 3) is at 917_504 ≤ 917_504, so the carried test returns false and the particle is pushed. Term 3276·629 = 2 060 604 / 1258 = 1638 exactly (1258·1638 = 2 060 604). 100 + 1638 = **1738, agrees.**
   - Gas particle 19: (17, 3) at 917_505 is over the bound; the steam majority (629) ≥ 1258 is false, so it is not carried: **1738, agrees.**
   - Gas particle 25: steam (629) in water, rising. Dest (23, 1) at 917_505 does not fit; water 1_048_576 ≤ 629 is false, so it is not supported. Term 3276·(629 - 1 048 576) = -3 433 074 372 / 1 048 576 = -3274.03 → -3274. -100 - 3274 = **-3374, agrees.**
   - Also checked:
     - 20: water below at 917_505, carried: 100.
     - 23: 655_000 + 1638 = 656_638 > 655_360, so CAP.
     - 26: steam over steam, 629 ≤ 629, held: -100.
     - Advect 18: free flight, vel_y 3276, step 3276/12 = 273.
     - Advect 19: carried, x step 120/12 = 10.

   **All agree.** No value is a copy of the twin's output. Each is derivable from the fixture's words and the law, and the Break notes name the mutant each value catches.
9. **`MUST_SEE` (110) against the twin.**
   - `LiqG2p.run`: dead; WALL (not blended); AIR free flight; AIR carried; FLUID; S20's true side ("a moving particle in a field at rest"), with its false side met by every other blended particle; each of the four samples at 654 and 655; the fit test's two sides under an AIR particle, to the quantum; rest rule and cap as before.
   - `LiqBuoyancy.run`: dead; not gas (with a liquid and a sediment minority met by the skip); outside FLUID; majority; sinking in the bottom row, over an obstacle, over a cell it fits (and to the quantum), misses by one, does not fit with a lighter majority, does not fit and carried; rising in the top row, under an obstacle, under a cell it fits (and to the quantum), misses by one, does not fit with a heavier majority, held; push inside the cap; cap on each side.
   - `LiqAdvect`'s use of the fit test: both bounds named.
   - Every name is reachable. Each is met by a laid particle that I traced: 13b's 21/22/23/27/28/29 for the new ones, 5 for "a bubble under an AIR cell", and so on. The windowed logs report "not met []" and the focused red run "not listed []".
   - "A condensed particle afloat" left the list correctly: 13b can no longer reach it.
   - The one gap is pre-existing: `term == 0` and `rho_self == rho_amb` (finding 4).
10. **The parity test.**
    - `check()`'s `ok` expression is untouched. The diff changes only the format string (`(by step: %s)`) and its argument list (`by_step(failures)` inserted in place).
    - `step_of` and `by_step` read `failures` and return a string. Neither mutates anything.
    - The five correction names and `_at_free_surface` are gone; a grep finds no caller left.
    - Stage 7 on the twin now has no branch but a cell's type. FLUID and non-FLUID cells are met by the many other names: stage 8's FLUID names, "an AIR cell that holds particles", "an obstacle cell". No branch the twin still takes lost its name.
    - The four minority names were re-worded on the fit test, and the windowed logs report "not met []".
11. **`buoyancy_at_a_words_ends`.**
    - The case's code (liquid_edge_states.gd:454-490) still lays gas particles 6 to 11 (`KIND_GAS`, air and steam), and its `holds` asserts `not rests_in_medium` for 6 and 9 and the four word-end sums.
    - So 13b is still exercised at a word's two ends on gas.
    - The liquid rows 0 to 5 are now skipped on both sides, and the edge is equal: the green logs carry no `stage:liq_buoyancy` key, the red log one.
    - Only the comment changed (comment-only check above).
12. **Windowed claims.**
    - `windowed_vulkan_task16.log` and `windowed_metal_task16.log` give the identical tally: `stage liq_clear = 8; stage liq_p2g = 12; stage liq_mass = 13; stage liq_density = 12; stage liq_jacobi = 9; stage liq_gradient = 9; the solve at 1/2/3/39/41 sweeps, twice = 3 each; stage liq_normalise = 1; substep = 1; 37 of 60 kept, two substeps = 1`.
    - It has no key for divergence, g2p, buoyancy or advect, and none for cell_lists, wall_zero, save_vel, gravity, extrapolate, viscosity or surface.
    - Clause 10's lines would key as `stage liq_g2p` and its stale-slot form as `stage liq_g2p over the case's stale slots` (format at test_liquid_parity_stages.gd:723,742), so their absence covers clauses 1, 10 and 11.
    - `windowed_vulkan_task16_red.log` has `stage liq_divergence = 7`, `stage liq_g2p = 5`, `stage liq_advect = 3`, `stage liq_buoyancy = 4` and `stage:liq_buoyancy = 1`.
    - On both drivers, PASS: rb_obstacle_mask_blocks_liquid, liquid_gpu_smoke, liquid_table_refused. Totals: 11, 3 passed, 8 failed, 0 skipped. Wrapper: "no script error".
    - Not met `[]`; 81 differences; 247 comparisons; 22 edge cases with gaps `[]`; 11 particle cases with `[]`.
    - The driver lines are the base's five word for word (checked against windowed_vulkan_db36dd6.log).
    - Masking: I extracted the 11 `[PASS]/[FAIL]` lines of each log, replaced every `<number> us` or `<number> ms` with `Nus`/`Nms`, then every `(load a b c)` with `(load L)`. The two masked files are byte-identical (`cmp`). Before the load mask, the only differences were the load averages in liquid_parity_tick, liquid_parity_readback and liquid_parity_apply.
    - The per-test first differences and counts in task16.md (59 vs base 61, 489 vs 509, 10, 38, 39) match the logs.
13. **`liquid_scenarios_gpu`.** It is FAIL on both drivers, as the context expects until Task 20. `git diff --stat 0e537d8 71c518d` on `test_liquid_scenarios_gpu.gd` and `liquid_scenarios_96.gd` is empty, and no `GOLDEN_96` pin moved.
14. **Comment truth.**
    - The changed stage files, the include, the frame, the constants, the twin's stage_divergence.gd and the tests no longer state the correction, the stiffness or the full support test as in force. The exception is the two lines of `liquid_parity_scenes.gd` (finding 1).
    - The task numbers named are right: the twin at Task 14, the device at Task 16, 3b and the slabs at 16b.
    - The twin's diff is comment-only (verified).
    - `liq_p2g.glsl`'s header is stale against S25, which is 16b's.
15. **Constraints.** No `@warning_ignore` in the diff; the only hits are inside committed log text (a guard test's name). GDScript and GLSL only. No `.tres` changed. Every non-log file is `.gd`, `.glsl`, `.glslinc` or `.md`.

## ⚠️ Items

None blocking. One standing note: the device's equality on the hand states and scenes is taken from the committed windowed logs. No run was made in this review, by the instructions.

## Godot runs and processes

- Commands that ran Godot: none.
- Processes stopped: none.
- No wait loop was started.
