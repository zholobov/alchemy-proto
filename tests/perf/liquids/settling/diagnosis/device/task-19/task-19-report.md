# Task 19 report: `liq_settle.glsl`, bit-equal to the twin phase by phase

Status: DONE_WITH_CONCERNS. Commit `2c45d28` on `feature/liquids` (base `bf2d84b`), not pushed; `project.godot` left unstaged. The run record is `tests/perf/liquids/settling/logs/device/task19.md`.

## 1. What was built, file by file

Created:
- `src/shaders/liquids/liq_settle.glsl`: the stage. LiquidSettlePack transcribed function for function under its names, 70 functions, ordered so that each callee is defined before its callers (GLSL needs that; no prototypes, which the guards' function readers would misread). Local size 16 x 16, dispatched over the nodes; `main` asks `idle()` first, returns past the grid, and calls `invocation(y * width + x, k.part)`. Bindings: 0 the scalars (read-only), 1 `particles`, 2 `changed`, 3 to 12 read-only (`cell_start`, `cell_particles`, `obstacle`, `type`, `p`, `fill_all`, `dominant`, `substance_density`, `substance_viscosity`, `driver`), 13 `settle_work`. Includes: math; grid with PARTICLES, SUPPORT, DRIVER, STORE; readback with KEY alone; apply with RUNS alone; settle. The header says what is the GLSL's own (section 3), the loops (section 4), the re-read rule (no exception), and the cost.
- `src/shaders/liquids/liquid_settle.glslinc`: 28 `const int` lines, the pack's own constants that no other include declares (KIND_SEDIMENT, SETTLE_PASS_CAP, SETTLE_RHO_SHIFT, SETTLE_PV_W, QUIET_SPEED_Q, SHARE_CEIL_Q, SHARE_MIN_Q, SHARE_PACE_Q, SINK_Q, PHASES, VERTICAL_FROM, RHO_END, GUARD_SHIFT, GUARD_LIMIT_HI, CAP_SHIFT, the eight kinds NONE to CHANGE, PACED_KEYS, WORK_WORDS, WORK_GAIN_MASK, WORK_OUT, WORK_UPPER). No function, no buffer.

Modified:
- `liquid_math.glslinc`: `less64`, `sub64`, `mul64_32` after `mul64`, each with its comment (the form of Task 18's report); the header names them and the probe's sections (m) to (o).
- `liquid_readback.glslinc`: new section `LIQUID_READBACK_KEY` holding `same_key` (moved from `liq_merge_split.glsl`); the header lists the section.
- `liq_merge_split.glsl`: `same_key` removed, `#define LIQUID_READBACK_KEY` with a comment above its readback include.
- `liquid_apply.glslinc`: header only, the RUNS section names the settle stage as a reader.
- Hash lines (`// include-hash`) rewritten in the 28 other stages and the routines fixture to the new texts of the math (`e98ede74...`), readback (`829fef33...`) and apply (`02a37c3e...`) includes; grid's `902d1b85...` unchanged; settle's `8ac3e8ba...` new. The procedure differed from the brief's: I computed the md5 of each include with the guard's own law (carriage returns dropped, md5 of the text) by a scratch script and wrote the lines, then imported and ran the unit suite once, which holds every line (`guard_liquids_spirv_no_float_type`, which reads each stage's lines against its includes' texts, passed in `unit_task19.log`). I did not first run the suite to read the lines from its message.
- `tests/unit/shader_fixtures/routines_only.glsl`: `#define LIQUID_READBACK_KEY`, the settle include and its hash line, calls of `less64`, `sub64`, `mul64_32`, `same_key` and a read of `PACED_KEYS`; header "five includes".
- `src/liquids/liquid_dispatch_plan.gd`: `liq_settle` in STAGE_FILES; constants SETTLE and SETTLE_FILE; `dispatches_of` names `liq_settle_0` to `_3` and `liq_settle`; header and docstring.
- `src/liquids/liquid_gpu_frame.gd`: SETTLE_WORK = "settle_work", SETTLE_WORK_WORDS = 2; the row `[settle_work, 2 * capacity_of(w, h)]` after the readback's in `non_state_rows` (before the apply's rows, which must end the list); header "Ten buffers".
- `src/liquids/liquid_gpu_solver.gd`: header paragraph of `run_stage`'s names.
- `src/liquids/liquid_math.gd`: header sentence reworded (the GLSL functions came with the stage; sections (m) to (o) hold them).
- `tests/integration/liquids/liquid_settle_pack.gd`: the two comments of ruling R308, no statement (the diff holds only `##` lines).
- `tests/perf/exact_arith/gpu_liquid_math.gd`: OP_LESS64 = 15, OP_SUB64 = 16, OP_MUL64_32 = 17, WORDS_OF_OP 1, 2, 2, sections (m), (n), (o) on test_liquid_math.gd's rows (the 16 less rows, 10 sub rows and 1024 drawn pairs of seed 47 drawn as the unit test draws them; the 16 mul rows and 1024 drawn rows of seed 53), the kernel's three cases, the CPU side through LiquidMath, a copy of `_draw64`.
- `tests/perf/exact_arith/REPORT.md`, `STAGES_REREAD.md`: sections 8 and 9.
- Tests: `test_liquid_dispatch_plan.gd`, `test_liquid_shaders.gd`, `test_static_guards.gd`, `test_liquid_gpu_frame.gd`, `test_liquid_parity_stages.gd` (section 6).

## 2. The brief's Interfaces, statement by statement

- Consumes LiquidSettlePack (line for line under its names): yes; section 3 lists every place the text differs and why it is the same value. LiquidSettleStates: clause 12 runs every state of `cases()` and tallies them. Task 18's routines: the stage calls LiquidMath's GLSL twins.
- `less64`, `sub64`, `mul64_32` in `liquid_math.glslinc`, each called by the routines' fixture: yes (fixture main); `guard_liquids_spirv_no_float_type` read the fixture's module.
- `liquid_settle.glslinc` with the stage's constants as `const int` lines, held by `shaders_settle_constants_agree`, headless: yes. The brief's range "SETTLE_PASS_CAP to SIZE_MIN_Q": the pack reads no SIZE_MIN_Q, so the include holds none; the test holds every int constant of the pack (but WORK_STALE, the CPU's stale fill) declared once among the stage's five includes with the pack's value, and the pack's constants are LiquidConstants' by definition (`const SETTLE_PASS_CAP := LiquidConstants.SETTLE_PASS_CAP`, and so on), so the include is held to LiquidConstants through them; the twin's own figures (guard, class end, phases, kinds) are checked against LiqSettlePotential, LiqSettle and LiqSettleChoice.
- `liq_settle` in STAGE_FILES: yes, not in BOUNDARY_FILES nor SUBSTEP_STAGES (`plan_settle_dispatches`).
- `dispatches_of("liq_settle_0")` to `("liq_settle_3")` one dispatch each, `["liq_settle", phase, OVER_NODES, SET_DECLARED]`: yes.
- `dispatches_of("liq_settle")` 24 dispatches, per phase the five of `liq_cell_lists` then the phase: yes.
- SUBSTEP_STAGES does not name it: yes (unchanged).
- Asks `idle()` first: yes, the first statement of `main`.
- Writes the flag by an atomic OR: through the grid include's `set_particle`, the stage's only store to `particles`, whose atomic OR on `changed[flag_word()]` follows a changed motion word; the stage's own text holds no atomic.

## 3. Every difference of the stage from the pack, and why the value is the same

- Asserts dropped: the pack's header gives them as a stop where the twin stops; a state the solver takes stops neither.
- The walk reads the lists through the apply include's `run_first`, `run_count`, `run_particle`, which clamp; on lists that are a prefix sum (the cell lists when a phase runs) the clamps change nothing, and `run_end(c)` is `cell_start[c + 1]`. `run_end` is the one function the pack does not have.
- Two-word values are `int hi` / `uint lo` through out parameters where the pack has `[hi, lo]`; the slopes' four words four out parameters; the cursor an `ivec2`, a key's read an `ivec3`, as the pack has them. Values the pack hands LiquidMath as unsigned are cast to `uint`, the same 32 bits; each is non-negative where cast but the low words, which are bit patterns either way.
- The pack's members are the invocation's globals, each at the value the pack's `_init` leaves; `paced_keys` is read below `paced_count` alone.
- `clamp` for `clampi`: at every call the low end is at most the high end (optimum's range is a point when empty; a share's limits stand either side of 0; the credit's are -POS_ONE and POS_ONE), where the two agree.
- `gain` is `sink_gain` (liq_viscosity.glsl has its own `gain`; `guard_liquids_shared_functions_one_text`). `same_key` is the readback include's, the text liq_merge_split had (one law: substance, kind, the two solutes); `set_particle` is the grid include's, as the pack says.
- `mark_paced` stores while `paced_count < PACED_KEYS` where the pack asserts it: the bound cannot bind (the header gives the count), and it keeps every index inside the array.

## 4. Loop bounds

- Every walk of the pair's two runs: `for (turn = 0; turn < 2 * k.capacity && walk_more(at); turn++)`, with the pack's own extra condition where it has one (`reached < amount`, `counted < crossing`, `crossed < m`). Each turn moves one cursor one entry inside its run; each run is at most capacity entries; so `walk_more` ends the walk by `2 * capacity` turns.
- The passes: `taken < SETTLE_PASS_CAP`, the pack's own condition.
- `exchanges_from`'s classes: `n < 2 * k.capacity && rho_c > 0`: each turn takes a class strictly under the one before among the runs' live particles, whose amounts do not change while a pass values, so there are at most as many turns as the runs hold particles.
- `is_paced`: `n < paced_count`, at most PACED_KEYS.
- No `while (true)`; no count a state can reach. A comment at each loop group says why (the header's "The loops").

## 5. Red and green evidence

- Red unit, first try: `unit_task19_red_invalid.log`, **RUN INVALID** (3 script error lines): `test_liquid_gpu_frame.gd:249` named `LiquidGpuFrame.SETTLE_WORK`, absent at the base, so that file did not parse (1030 run, 1023 passed, 7 failed). The reference was removed (the row's name is a literal in the test).
- Red unit: `unit_task19_red.log`, 1049 run, 1041 passed, 8 failed (`gpu_non_state_rows_no_state`, `plan_dispatches_and_groups`, `plan_settle_dispatches`, `guard_liquids_shaders_integer_only`, `guard_liquids_spirv_no_float_type`, `shaders_stage_texts_agree`, `shaders_names_clear_of_metal_functors`, `shaders_settle_constants_agree`), no script error.
- Red windowed Vulkan: `windowed_vulkan_task19_red.log`, clause 12 failing in every phase (`liq_settle_0` 7, `_1` 89, `_2` 10, `_3` 87, `liq_settle` 172 cases, each again over stale slots), `run_stage` refusing the unknown names; no script error.
- Green: clause 12 alone on Vulkan and Metal (`clause12_alone_vulkan_task19.log`, `clause12_alone_metal_task19.log`), 0 failures; then the full gates (section 7).
- Teeth: `clause12_alone_mutation_vulkan_task19.log`, `exchange_shares()` dropped: 124 failures over all five stage names; the file restored (`cmp` equal) before anything else ran.
- Phase by phase: I wrote the stage whole in scratch before the first device run, and the first run with it showed every phase and the whole equal on both drivers. The brief asked for one phase brought to equal before the next is written; that order was not followed, and nothing in the record shows phases taken one at a time. The clause compares each phase alone, so the evidence is per phase.

## 6. Windowed results, by driver, test by test

Vulkan `windowed_vulkan_task19.log` (08:26:17 to 08:31:36) and Metal `windowed_metal_task19.log` (08:33:40 to 08:38:59): 11 run, 4 passed (rb_obstacle_mask_blocks_liquid, liquid_gpu_smoke, liquid_table_refused, liquid_parity_apply), 7 failed (liquid_parity_stages, liquid_parity_tick, liquid_gpu_driver, liquid_parity_readback, liquid_parity_boundary, liquid_lost_read, liquid_scenarios_gpu), no script error, as the base. Every test's line is the same on both drivers once timings and loads are masked, and the same as the red run's but liquid_parity_stages' (whose differences by step went from the base's two plus clause 12's ten names to the base's two, `substep = 1; 37 of 60 kept, two substeps = 1`). liquid_lost_read's line is the red run's, so its read counts did not move.

The new clause's lines:
- Vulkan: `liquid_parity_stages: clause 12 compared 1020 settle cases (204 states and scenes on 21 solvers, 1020 stage runs and as many over stale slots) in 45437 ms; liq_settle compiled in 17.7 ms; guard_closed_by_an_out_particle 173.4 ms over its ten runs; edge_fill_at_the_words_end 2505.2 ms over its ten runs; the slowest run edge_fill_at_the_words_end, liq_settle, 635.1 ms`
- Metal: `liquid_parity_stages: clause 12 compared 1020 settle cases (204 states and scenes on 21 solvers, 1020 stage runs and as many over stale slots) in 44469 ms; liq_settle compiled in 19.8 ms; guard_closed_by_an_out_particle 173.2 ms over its ten runs; edge_fill_at_the_words_end 2501.5 ms over its ten runs; the slowest run edge_fill_at_the_words_end, liq_settle, 633.6 ms`

Case count 204 x 5 stages = 1020, plus 1020 over stale slots; every MUST_MEET met, no NEVER_MET met, exchange_tries_tie compared, every solver released.

## 7. Compile time and slowest-state times

- Compile: cold, in the clause-alone runs, 1086.3 ms Vulkan, 1061.4 ms Metal; in the full runs 17.7 ms and 19.8 ms. That the drop is the earlier tests' compiles of every stage file being cached is an inference.
- `guard_closed_by_an_out_particle` (61 particles; 361 ms in GDScript): 173.4 ms Vulkan, 173.2 ms Metal over its ten runs.
- `edge_fill_at_the_words_end` (2049 particles; 4.7 s in GDScript): 2505.2 ms Vulkan, 2501.5 ms Metal over ten runs; its whole-stage run 635.1 / 633.6 ms, one submission of 24 dispatches; its phase runs about 154 ms each on the mean (an inference from the sums). Under Metal's second, at about two thirds of it.

## 8. Exactness probe

`exact_probe_metal_task19.log` and `exact_probe_vulkan_task19.log`: 24361 rows in 15 sections, (m) 1040 of 1040, (n) 2068 of 2068, (o) 2080 of 2080 words on both:

```
RESULT liquid_math: 34663 of 34663 equal | driver metal
RESULT liquid_math: 34663 of 34663 equal | driver vulkan
```

Into REPORT.md: a probe 4 paragraph for (m) to (o) with the two lines, the commands paragraph, and fact 33.

## 9. STAGES_REREAD.md

- A dated bullet "Read again (2026-12-23, the settling plan's Task 19; ruling R293)".
- The new table `liq_settle.glsl` after `liq_seal.glsl`'s paragraph: its 70 functions in 31 rows, line numbers the tree's at `2c45d28`. Verdicts: clear for the walks, the readers and every valuing function (they store only `settle_work`, from which no value of theirs is formed and used behind its store); carried (F16) for the sums (`slopes`, `gain_of`, `begin_pass`, `begin_pair`'s flags of the first walk); held by order for `due`'s `g`, `cross_group`'s test, `pass_word`'s `whole`, `pass_amount`'s `held`; by value (F07) for `seat` and `exchange_words`; the best candidate's fields outside the rule by subject (F16). No place, no law, no exception.
- `same_key`'s row added under the readback include (L241); its row dropped from `liq_merge_split` and that table's line numbers from L443 on lowered by 5 (heading says so); the readback include's line numbers moved by +9 and +24, the apply include's by +3 (read from the files); the math include's line lists 20 functions.
- Counts: 237 functions over 34 files (58 in five includes, 179 in 29 stages); atomics unchanged at 39; the note that a phase's invocations share no cell.

## 10. Godot commands (each `-d` run through `tests/godot_safe.sh`, stdin `/dev/null`)

| start to end | command | wrapper's last line |
| --- | --- | --- |
| 07:56:00 to 07:56:02 | `godot --headless --import --path .` | (no wrapper; clean) |
| 07:56:06 to about 08:00 | `GODOT_SAFE_TIMEOUT=580 tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd` | `godot_safe: RUN INVALID: 3 script error line(s) (Godot's exit status 1). Not a green run.` |
| 08:03:01 to 08:07:27 | the same | `godot_safe: no script error (Godot's exit status 1).` |
| 08:08:39 to 08:13:40 | `GODOT_SAFE_TIMEOUT=1800 tests/godot_safe.sh --path . --rendering-driver vulkan -d --script tests/integration/run_integration_tests.gd` | `godot_safe: no script error (Godot's exit status 1).` |
| 08:16:26 to 08:16:27 | `timeout 300 godot --headless --import --path .` | (no wrapper; exit 0) |
| 08:17:12 to 08:18:08 | `GODOT_SAFE_TIMEOUT=300 tests/godot_safe.sh --path . --rendering-driver vulkan -d --script <scratch>/settle_only.gd` | `godot_safe: no script error (Godot's exit status 0).` |
| 08:18:22 to 08:19:17 | the same without the driver flag (Metal) | `godot_safe: no script error (Godot's exit status 0).` |
| 08:19:40 to 08:20:37 | the Vulkan one, the stage mutated | `godot_safe: no script error (Godot's exit status 1).` |
| 08:20:45 to 08:20:46 | `timeout 300 godot --headless --import --path .` | (exit 0) |
| 08:20:46 to 08:25:16 | `GODOT_SAFE_TIMEOUT=580 tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd` | `godot_safe: no script error (Godot's exit status 0).` |
| 08:25:47 to 08:25:48 | `GODOT_SAFE_TIMEOUT=200 tests/godot_safe.sh --path . -d --script tests/perf/exact_arith/gpu_liquid_math.gd` | `godot_safe: no script error (Godot's exit status 0).` |
| 08:25:57 to 08:25:58 | the same with `--rendering-driver vulkan` | `godot_safe: no script error (Godot's exit status 0).` |
| 08:26:09 to 08:26:10 | `GODOT_SAFE_TIMEOUT=600 tests/godot_safe.sh --path . --headless -d --script tests/integration/run_integration_tests.gd` | `godot_safe: no script error (Godot's exit status 0).` |
| 08:26:17 to 08:31:36 | `GODOT_SAFE_TIMEOUT=1800 tests/godot_safe.sh --path . --rendering-driver vulkan -d --script tests/integration/run_integration_tests.gd` | `godot_safe: no script error (Godot's exit status 1).` |
| 08:33:40 to 08:38:59 | the same without the driver flag (Metal) | `godot_safe: no script error (Godot's exit status 1).` |

Exit status 1 is the runners' "a test failed"; in every valid run the wrapper found no script error. The probe lock was absent before each run. No new crash report (newest 2026-12-16). The only WARNING lines: the engine's `Never signaled fence.` on Metal (once in each Metal run, as at the base).

## 11. Self-review

- Pack fidelity: the stage's statements were read once more, function by function, for the STAGES_REREAD rows; that it equals the pack rests on the device runs (2040 runs per driver equal to the twin, which the unit suite holds the pack to) and on the mutation being caught. Section 3's list is what the stage's text differs in.
- The guards hold the texts: names (Metal functors, keywords), integer only, no float type in SPIR-V, the hash lines, the constants, one text per function.
- No `@warning_ignore`, no `.tres`, no line of `src/liquids/twin/`, no statement of the pack changed. `project.godot` unstaged. Staged by path.
- After the windowed runs only `.md` files changed; the unit run of record ran before those edits, on the code as committed.

## 12. Concerns

1. Phase by phase was not done in the brief's order: the stage was written whole and the first device run showed all phases equal (section 5).
2. `same_key` moved into the readback include (a new section), which changed that include's hash and so the hash lines of the seven other stages that include it and the fixture's; the alternative was a second copy under a new name. The controller may prefer otherwise.
3. The apply include's header was edited (comment only) to name the settle stage as a reader of RUNS, which changed its hash and the five apply stages' hash lines with the fixture's; that comment was optional.
4. The hash lines were computed by script, not read from the guard's message first (section 1); the guard then passed.
5. The whole stage on the slowest state is one submission of 635 ms, about two thirds of Metal's second; once Task 20 puts it into a substep with the other stages, the substep's submission grows by that. A figure for Task 20 and the perf task.
6. The brief's constant range named SIZE_MIN_Q, which the pack does not read; the include holds the pack's constants.
7. The first red unit run was invalid (a parse error of the new test's own); its log is kept and named, and the valid red run followed.

## Processes stopped:

none
