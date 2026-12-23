# Task 19: what the plan's text cannot know (the controller's pre-flight, 2026-12-23)

The brief (`task-19-brief.md`) is the requirement. This file gives what the brief's text could not know when it was written, and the controller's calls where the brief and the tree cross. Where this file and the brief differ, this file is the later word and each difference is listed under "The calls made in this file".

## The state of the tree

- Base: `bf2d84b` on `feature/liquids`, not pushed. `git status --short` is ` M project.godot` alone, and that file is the owner's: never staged.
- Headless gates at the base: unit 1 047 run and passed, no warning, no script error (4 min 25 s to 5 min 20 s by the machine's load); integration 11 run, 1 passed, 0 failed, 10 skipped.
- Windowed at the base (Task 17's last runs, both drivers equal but for timings): 11 run, 4 passed (`rb_obstacle_mask_blocks_liquid`, `liquid_gpu_smoke`, `liquid_table_refused`, `liquid_parity_apply`), 7 failed. The seven fail by the settle stage's absence from the device's substep and by pins of the old laws; the all-lines tally is in `tests/perf/liquids/settling/logs/device/task17.md`. They stay failed through this task and are not yours to mend: `liquid_parity_stages` cannot print PASS before Task 20 (ruling R286), since its two whole-substep forms differ until the substep names the stage.
- So this task's windowed result is: the same four tests pass, the same seven fail, and inside `liquid_parity_stages` every new clause of this task prints equal, with its count of cases, on both drivers. The record says that and no more. It does not say the remaining lines are "by the stage's absence alone" unless a run of yours shows it: an inference is worded as an inference (rulings R300, R305).

## The pack is the source

- `tests/integration/liquids/liquid_settle_pack.gd` (`LiquidSettlePack`, Task 18) is the stage in the device's form, held equal to the twin headless on 191 states, 1 024 drawn pairs and a scene. The stage is its transcription, function for function under its names (70 functions; an object's member variables are the shader's globals). Read its header first: it states every form that is not the twin's line for line, the arithmetic, the scratch and the stores.
- Task 18's report: `tests/perf/liquids/settling/diagnosis/device/task-18/task-18-report.md`. Read sections 5 (the scratch), 6 (the three routines and the GLSL each will be) and 11 (fourteen things the pack's text does not say: the store orders, the two-word values' GLSL shapes, signed reads, no quotient past a word, the buffers the stage reads, the constants, the cost).
- `tests/integration/liquids/liquid_settle_states.gd` (`LiquidSettleStates`): `cases()` (191 states, each with its table in `props`: three tables are in use, and the states are of several grid sizes), `drawn(n, props)`, `tally(s, phase, seen)` with `MUST_MEET` (86 names) and `NEVER_MET` (2).
- Names: the pack's names are clear of GLSL's and Metal's (`value_under`, `cross_over`, `swap_places` stand for the twin's `less`, `cross`, `swap`). Keep them. Metal refuses a GLSL function named like one of its library's function objects (plus, minus, multiplies, divides, modulus, negate, equal_to, not_equal_to, greater, less, greater_equal, less_equal, logical_and, logical_or, logical_not, bit_and, bit_or, bit_xor, bit_not): Task 17 met that on `divides`. The unit guard `shaders_names_clear_of_metal_functors` (tests/unit/test_liquid_shaders.gd) reads every listed stage and include and fails if a listed file was not read: add the two new files to what it lists. The pack's own list of GLSL names is from memory, so the compile on both drivers is the test of names.
- A cap that could change a result is a law. If the stage cannot be written without one (an array size, a bound the driver demands that can cut a pair's work short), stop and hand back: do not add it.
- A loop bound that cannot change a result is not a cap, and every loop of the stage wants one. A shader loop that never ends hangs the device, which on this machine is as bad as an engine abort. Write each walk as a counted loop over what it walks (the two runs' lengths, the pass cap of 32, the paced keys' 64) and state the bound's reason in a comment where it is not the pack's own loop condition. Never `while (true)`.

## The brief's Interfaces, statement by statement

- **`less64`, `sub64`, `mul64_32` in `liquid_math.glslinc`.** Their GDScript forms and comments are in `src/liquids/liquid_math.gd`; the GLSL of each is written out in Task 18's report, section 6. That file's header carries a sentence saying their GLSL functions come with this task: reword it when they exist. Each is called by `tests/unit/shader_fixtures/routines_only.glsl`.
- **The include's hash lines.** `liquid_math.glslinc` (md5 `419d95e2795ff7615a136e2e45e03ba8` at the base) is named by a hash line in 32 files (the stages and the routines' fixture). The procedure that has worked: finish every edit of the include, import, run the unit suite (`guard_liquids_spirv_no_float_type` names each file and the line it wants), write the lines, import, run again. `liquid_grid.glslinc` is `902d1b850fc300ecc7566ed10faf4fe2` and should not change in this task; if it must, say why.
- **`liquid_settle.glslinc` and `shaders_settle_constants_agree`.** `shaders_stage_texts_agree` (tests/unit/test_liquid_shaders.gd) already holds every `const int` of a stage or include to the solver's constant by name and value. So the new test must hold more, or it passes at once and proves nothing: it holds that the include names every constant the pack reads (Task 18's report, section 11, item 8 lists them) and holds `GUARD_SHIFT` and `GUARD_LIMIT_HI` against `LiqSettlePotential`'s two (`GUARD_LIMIT_HI << 32 == GUARD_LIMIT`). The brief's "`SETTLE_PASS_CAP` to `SIZE_MIN_Q`" is a span of `LiquidConstants`; the list to hold is the pack's.
- **`settle_work`.** A row of `LiquidGpuFrame.non_state_rows` of `2 * LiquidState.capacity_of(width, height)` words (`non_state_rows` takes width and height; `LiquidApplyLayout.rows` forms its capacity the same way). Word 0 is the accrued credit; word 1 holds the gain in bits 0 to 15 and two flag bits (16: out at the pair's start; 17: upper at the pair's start; ruling R306). Any content will do: `begin_pair` writes both words of every slot of the pair's two runs before any is read, so the buffer is never cleared, never uploaded, never read back and in no parity compare. An invocation writes only the slots of its own pair's two runs, which no other invocation of the phase touches: plain stores, no atomics.
- **The read counts.** A non-state row is no row of `buffer_rows`, so the lost read's counts (`DOWNLOAD_READS`, `SLOW_READS` in tests/integration/liquids/test_liquid_lost_read.gd) should not move; the headless hold `lost_read_counts_follow_buffer_rows` tells if they do, and then they are recounted by hand with the derivation written, never copied from a run.
- **The dispatches.** `dispatches_of("liq_cell_lists")` is five rows today (the four parts and `liq_cell_sort`), so the stage in the twin's sense is 4 x (5 + 1) = 24. `OVER_NODES` and `SET_DECLARED` as `liq_cell_sort` has them. `SUBSTEP_STAGES` is not touched (Task 20's).
- **`idle()` first, the flag by an atomic OR**: as the substep's other stages do; read `liq_advect.glsl` for the form. `carried_below` is the grid include's, under `LIQUID_GRID_SUPPORT`, as `liq_advect.glsl` takes it; its equality to `LiqBuoyancy.carried_below` is Task 16's parity.
- **The re-read rule (R165) and its record.** `tests/perf/exact_arith/STAGES_REREAD.md` holds a row for every function of every stage; its header states the rule. This task adds the stage's functions' rows and a dated bullet (ruling R293). The pack's stores are written in the rule's order and Task 18's report (section 11, item 1) names each: keep the order of statements. No headless test can see this rule (the pack with a giver stored before its receiver passes every test): this task's windowed clauses are the rule's first test.
- **A headless test that pins a count** (the stage files, the hash lines, the frame's buffers or bindings): where the new stage or buffer moves one, the new figure is derived in the test's comment (the old figure and what was added), never copied from the failing run.
- **The exactness probe.** `tests/perf/exact_arith/gpu_liquid_math.gd` ends at section (l) `carry_of`; the three routines take the next letters, on the rows of `test_liquid_math.gd`'s two new tests (`liquid_math_less64_sub64`, `liquid_math_mul64_32_edges`). Run it through the wrapper on Metal and again with `--rendering-driver vulkan`; the RESULT lines go into `tests/perf/exact_arith/REPORT.md`.

## The windowed clauses, with what they must show

- The brief's Step 1 names them: the stage alone by phase (`LiqSettle.run_phase` against `run_stage("liq_settle_<phase>")`) on every state of `LiquidSettleStates.cases()` and on the stage parity's scenes after their stage 14, each case again over slots past `live` that hold words; and the whole stage (`LiqSettle.run` against `run_stage("liq_settle")`).
- Every buffer compared but `settle_work`.
- "The tally of kinds and branches met whole": `LiquidSettleStates.tally` and `MUST_MEET` say what the states meet on the twin; the clause holds that the device was run on states that meet all of it. `exchange_tries_tie` must be among them: it is the one state that holds the order of an exchange's two tries (ruling R307).
- The states are of three tables and several grid sizes. Group them so a solver is set up once for each table and size, not once a state; `tests/integration/liquids/test_liquid_parity_apply.gd` (491 cases, Task 17) is the nearest model. Print the clause's count of cases and its wall time in its line.
- Fixtures lay particles of at least `SIZE_MIN_Q` unless the mend is the subject (from Task 17: three windowed fixtures failed by slivers the size rule joins). This stage does not run the boundary's walk, so the pack's states are safe as they are.
- Transcribe a phase to "equal" before the next (the brief's Step 3). When a state differs, find the first differing word and its function before changing anything; do not move an expected figure, and do not drop a state.

## Cost, to measure and report (no cap)

- One invocation does a pair's whole work. Every valuation re-forms its class sums by a scan of the pair's two runs: on the order of n^3 particle reads a pass, up to 32 passes a pair. In GDScript the state `guard_closed_by_an_out_particle` (61 particles, 32 passes) takes 361 ms a stage and `edge_fill_at_the_words_end` (2 049 particles, one class) 4.7 s.
- Metal gives a dispatch about a second before the wait is lost (Task 17 measured `liq_merge_split` at 280 ms on a crowd of 1 024). So print, on both drivers: the stage's compile time, and the stage's time for the slowest states (those two and any slower you meet). If a state of `LiquidSettleStates` cannot finish on a driver, that is a finding to hand back with the figures: not a state to drop and not a bound to add.

## A rider (ruling R308): two comment sentences of the pack

Comments only, in `tests/integration/liquids/liquid_settle_pack.gd`, to reword while the file is open:
- about lines 773 to 775, "A tie needs both tries to leave the compression as it is..." is worded as a necessary condition; only the side-by-side case of equal fills is derived. Say: a tie was found side by side at equal fills, none in a vertical pair, and no necessary condition is proven.
- about lines 94 to 96, "so no two words are joined by one; the test's text guard holds both": the guard cannot refuse a join built from two allowed shifts. Say what the guard holds (no shift of a word's width, no literal past a word) and that the asserts and range rows hold the sums.
No statement of the pack changes. If the transcription shows the pack itself wrong or untranscribable at some line, stop and hand back with the line: the pack is Task 18's law and is not changed here.

## The run rules

- Every Godot run under `-d` goes through `tests/godot_safe.sh`, runs expected to fail included. A run the wrapper calls INVALID or STOPPED is neither red nor green. Never set `GODOT_SAFE` by hand. Give every run a time limit (`GODOT_SAFE_TIMEOUT`, and the shell tool's own); stdin from `/dev/null`.
- One Godot process at a time; one window at a time. Headless gates first; then windowed on Vulkan (`tests/godot_safe.sh --path . --rendering-driver vulkan -d --script tests/integration/run_integration_tests.gd`), then on Metal (the same without the driver flag). A windowed run of the whole runner is about five minutes before this task's clauses. Never `--generate-spirv-debug-info`.
- Before each run check that this file is absent, and wait if it is there: `/private/tmp/claude-501/-Users-zholobov-src-gd-alchemy-proto/e6fe5d56-2f23-429b-9707-b2c5bddbdd7b/scratchpad/PROBE_OF_RECORD.lock`
- The owner's rule on stopping processes, verbatim: "Signal only a process that this session started. Everything else on this Mac (other terminal tabs, other Claude sessions, browsers, games, other runs) is not yours to stop. Never run `pkill` or `killall`, with any pattern or flags, and never `kill` a pid taken from a listing (`pgrep`, `ps`, `lsof`). On macOS an option after the pattern of `pkill`/`pgrep` is read as a second pattern: `pkill -f name -n` once ended every other terminal tab and browser tab here (2026-12-15). Stop your own run by the pid it had when you started it (`kill $!` in the same command, or the literal pid), or with TaskStop for a background task. Give every run a time limit. Put this rule in every subagent's brief. When a subagent says it stopped something, check what its command could match before calling it harmless. The hook `~/.claude/hooks/signal-guard.py` enforces this for shell commands. When it refuses a command, do not rephrase the command to get it through: ask me." If a hook refuses a command, do not rephrase it: stop and say so in the report. The hook also refuses a shell command whose text merely holds one of those command words, and one that runs a script made in the same command: write a script in one command and run it in the next.
- A wait loop carries a bound and prints "gave up"; it never tests a process listing against a pattern its own command line holds; none is left running at hand-back.
- Other Godot processes on this machine are other projects' and are left alone. If the machine is loaded by something else, say so beside the timings; a timing under load is not a measurement.
- GDScript and GLSL only; never `@warning_ignore`; no `.tres` changed; no line of `src/liquids/twin/`.
- Stage by path, never `git add -A` or `git add .`, never `project.godot`; no push; no subagents.
- Read `date` before writing any clock time.
- Logs under `tests/perf/liquids/settling/logs/device/`: `unit_task19_red.log`, `unit_task19.log`, `integration_task19.log`, `windowed_vulkan_task19_red.log`, `windowed_vulkan_task19.log`, `windowed_metal_task19.log`, `exact_probe_metal_task19.log`, `exact_probe_vulkan_task19.log`, and the record `task19.md` in `task17.md`'s form. Scratch: `/private/tmp/claude-501/s/920716249564/scratchpad/t19`.

## When to stop and hand back (status NEEDS_CONTEXT or BLOCKED, with what the runs showed)

- A cap that could change a result is needed.
- A driver refuses the stage for a reason that is not a name of the families above.
- A state cannot finish on a driver, or the stage's dispatch nears Metal's wait.
- The device differs from the twin on a state where the pack equals the twin and the first differing word's cause is not found, or its cause is the pack or the twin.
- A hook refuses a command.

## The calls made in this file

1. `shaders_settle_constants_agree` holds the pack's list and the guard's two constants, not the brief's span (the span's equality is already held by `shaders_stage_texts_agree`).
2. The record's wording for Step 5: what the runs show; the remaining seven tests' reasons are Task 17's tally, not re-derived here.
3. The stage's rows in `STAGES_REREAD.md` are this task's (ruling R293), though the brief's file list does not name the file.
4. Every loop of the stage carries a bound that cannot change a result; that is not a cap.
5. The cost figures are part of the report; no cap follows from them in this task.
6. The rider of ruling R308 (two comment sentences of the pack) is in this task, though the brief's file list does not name the pack.
