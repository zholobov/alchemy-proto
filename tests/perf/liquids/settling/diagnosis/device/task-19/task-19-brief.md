### Task 19 (normal): `liq_settle.glsl`, bit-equal to the twin phase by phase

**Files:**
- Create: `src/shaders/liquids/liq_settle.glsl`, `src/shaders/liquids/liquid_settle.glslinc`
- Modify: `src/shaders/liquids/liquid_math.glslinc`, `tests/unit/shader_fixtures/routines_only.glsl`; `src/liquids/liquid_dispatch_plan.gd`, `liquid_gpu_frame.gd` (the scratch buffer `settle_work`, two words a particle slot, a row of `non_state_rows`), `liquid_gpu_solver.gd`; `tests/perf/exact_arith/gpu_liquid_math.gd`, `tests/perf/exact_arith/REPORT.md`
- Test: `tests/unit/test_liquid_dispatch_plan.gd`, `test_liquid_shaders.gd`; `tests/integration/liquids/test_liquid_parity_stages.gd`

**Interfaces:**
- Consumes `LiquidSettlePack` (the stage is its transcription, line for line under its names), `LiquidSettleStates`, Task 18's routines.
- Produces: `less64`, `sub64` and `mul64_32` in `liquid_math.glslinc`, each called by the routines' fixture; `liquid_settle.glslinc` with the stage's constants as `const int` lines (`SETTLE_PASS_CAP` to `SIZE_MIN_Q`, held to `LiquidConstants` by `shaders_settle_constants_agree`, headless); `liq_settle` in `LiquidDispatchPlan.STAGE_FILES`, with `dispatches_of("liq_settle_0")` to `("liq_settle_3")` one dispatch each (`["liq_settle", phase, OVER_NODES, SET_DECLARED]`, the cover `liq_cell_sort` has) and `dispatches_of("liq_settle")` the stage in the twin's sense, 24 dispatches: for each phase the five of `liq_cell_lists`, then the phase. `SUBSTEP_STAGES` does not name it yet: the stage is standalone on the device as it was on the twin. It asks `idle()` first, as every substep stage does, and writes the flag by an atomic OR.

- [ ] **Step 1: Write the failing tests:** headless, `plan_settle_dispatches` (the 24 rows and the four single ones), `shaders_settle_constants_agree`, and the shader guards' tests naming `liq_settle.glsl` and `liquid_settle.glslinc` among the files they scanned; windowed, a clause of `test_liquid_parity_stages`: the stage alone, the twin's `LiqSettle.run_phase` against `run_stage("liq_settle_<phase>")`, every buffer compared, on every state of `LiquidSettleStates` and on the stage parity's scenes after their stage 14, with the tally of kinds and branches met whole, and each case again over slots past `live` that hold words; and the whole stage, `LiqSettle.run` against `run_stage("liq_settle")`.
- [ ] **Step 2: Run: the headless two fail; windowed, FAIL at phase 0.** - [ ] **Step 3: Transcribe**, a phase to "equal" before the next; the re-read rule (R165) read at every store, each exception named in the stage's header with its parity row.
- [ ] **Step 4: The exactness probe:** new sections of `gpu_liquid_math.gd` after (l) for the three routines on Task 18's rows; run it on Metal and with `--rendering-driver vulkan`; every row equal; the RESULT lines into `tests/perf/exact_arith/REPORT.md`.
- [ ] **Step 5: Run both gates; then windowed on Vulkan, then Metal:** the stage's clauses equal on both; the whole-substep and tick tests still differ, by the stage's absence from the substep alone.
- [ ] **Step 6: Commit** `feat(liquids): liq_settle.glsl, bit-equal to the twin phase by phase`

