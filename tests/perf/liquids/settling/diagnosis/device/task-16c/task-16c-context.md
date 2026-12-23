# Task 16c: what the task's text cannot know (the controller, 2026-12-22)

The task's text (`task-16c-brief.md`) was written on 2026-12-22 before Tasks 16 and 16b ran. This file is part of your requirements; where it and the brief differ, this file is the later word. The brief is the section "Task 16c" of `docs/superpowers/plans/2026-12-22-liquid-settling-phase-c-tasks.md` with the three sections that follow it; that file's sections "Global Constraints" and "Review Focus" bind you too.

## The state of the tree

- Your base is HEAD `e1f168c` on `feature/liquids`. Engine: Godot 4.8. Not pushed; nothing is pushed by you.
- At the base: unit suite 1 036 run, 1 036 passed, no script error, no warning (about 5.5 minutes; the runner has no filter). Integration runner headless: 11 run, 1 passed, 0 failed, 10 skipped. You do not re-run the base.
- `git status --short` shows ` M project.godot`: the owner's file, never staged.

## What Tasks 16 and 16b left

- Task 16 (commit `71c518d`): stage 7 is the outflow alone; stage 13 holds S20; stage 13b is gas alone; the include's `carried_below` and `supported` read the fit test; the push block's word 12 is `reserved_12`. `liquid_grid.glslinc`'s hash line is `ed4ae319780edc34f06ac084eb8356cb` in the 28 stages and the routines' fixture. **You do not edit `liquid_grid.glslinc`**, so no hash line moves.
- Every stage includes both `liquid_grid.glslinc` and `liquid_math.glslinc` (the grid include's `stencil` calls `mul_shr`; ruling R289).
- Task 16b (commit `4becf8c`): stages 1, 3, 3b and 3c equal the twin; stage 3c writes `p_air` and the cell's two mass words, and `inv_rho` with the slabs' thrust. `p_air` is formed in part 1's own invocation of `liq_normalise.glsl`. More of what it left:
  - `liq_normalise.glsl` part 1 has `type_of(c)`, the one function that forms a cell's type from `obstacle` and `fill_all`; 29 bindings, `p_air` the last (28). `liq_clear.glsl` has 22 bindings, `liq_p2g.glsl` 27. Neither driver refused a set.
  - `liq_p2g.glsl` holds `const int QUIET_SPEED_Q = 16384;` (held by `shaders_stage_texts_agree`).
  - `LiquidStateRange.fault` checks `slab_order`; `LiquidParity.pattern_state` gives `slab_order` the ids falling; `LiquidParityScenes.SCRATCH` holds `cell_sub_condensed`, `rest_liquid`, `cell_slab_amount`, `p_air`.
  - The hand state `edge_16` (`LiquidParityScenes.edge_state`, `edge_slabs()`, `EDGE_OBSTACLE` at (12, 10)) was extended with the states of S19, S21, S22 and S25, and the stage parity's `MUST_SEE` gained 15 names counted by `seen_in`. It already holds AIR cells that press (`p_air` above 0): over a FLUID cell at (8, 9), over the obstacle at (12, 9), in the bottom row at (4, 16), and one with liquid at rest over an AIR cell. Read its docstring before you lay a state of your own: some of your `MUST_SEE` names may be met there already (then the red of the name is shown on a list that holds it and a tally not yet written, and you say which state meets it).
  - No include changed in 16b: `liquid_math.glslinc` is `419d95e2795ff7615a136e2e45e03ba8` still.
- `tests/integration/liquids/test_liquid_parity_stages.gd`: `check()` prints after the count of differences "(by step: key = n; ...)" through `step_of` and `by_step`. Your Step 2 and Step 4 are read from that tally.
- Every stage's uniform set is formed from the shader's own binding declarations: a stage that gains a buffer (`p_air` here) needs no table edit on the GDScript side beyond what `shaders_bindings_of` and the frame's rows hold.

### The windowed state at your base (`tests/perf/liquids/settling/logs/device/task16b.md`, with its two logs)

Both drivers: 11 run, 3 passed, 8 failed, 0 skipped, no script error; the two drivers' lines equal but for timings and load averages.

- PASS: `rb_obstacle_mask_blocks_liquid`, `liquid_gpu_smoke`, `liquid_table_refused`.
- FAIL: `liquid_parity_stages`, `liquid_parity_tick`, `liquid_gpu_driver`, `liquid_parity_readback`, `liquid_parity_apply`, `liquid_parity_boundary`, `liquid_lost_read`, `liquid_scenarios_gpu` (its `GOLDEN_96_*` pins are the old device's; Task 20 re-takes them; change nothing in it).
- `liquid_parity_stages`: 35 differences, "not met" `[]`. By step: `stage liq_jacobi` 9, `stage liq_gradient` 9, the solve at 1, 2, 3, 39 and 41 sweeps, twice, 3 each (yours, 33 in all); `substep` 1 and `37 of 60 kept, two substeps` 1 (whole-substep forms). The first listed: `fill_pouring, stage liq_jacobi: p[136]: twin 6019, gpu 5945`.
- The others' first lines: `liquid_parity_tick` 204 differences, `golden_tick_5, substep 0 of the tick: cell_start[41]: twin 5, gpu 6`; `liquid_gpu_driver` 4, `the live count's law, 1 call(s): particles[48]: twin 222035, gpu 190781`; `liquid_parity_readback` 59, `cell_start[41]`; `liquid_parity_apply` 36, `case merge_cascade, liq_merge_split: live: twin 58, gpu 57` (Task 17's); `liquid_parity_boundary` 441, `golden, tick 7, the readback: slot_count[608]: twin 8, gpu 6`; `liquid_lost_read` 27, `cell_start[41]`.

- The five `driver` lines of `liquid_parity_stages` are not about the device (the twin's own driver runs `LiqSettle`; `LiquidParityScenes.twin_stages()` and `LiquidDispatchPlan.SUBSTEP_STAGES` gain it in Task 20). So `liquid_parity_stages` cannot print PASS before Task 20, whatever this task does.
- The Metal log holds one line `WARNING: Never signaled fence.`: the engine's own, in the base's Metal log too; not a finding.

## Riding with this task from Task 16b's review (ruling R297)

- `tests/integration/liquids/test_liquid_parity_stages.gd`, `_gas_lead` (near lines 410 to 430; its docstrings near 268 to 269 and 413 to 414): the tally "a cell of liquid where a gas ties its largest sum over every kind" counts a gas tie without holding that the gas's id is the lower one, while its docstrings say the counted tie is one an every-kind ranking would lead with the gas. Hold the lower gas id in the tally, so the name counts what it says; the hand state at (10, 3) (air id 1 against water id 4) meets it, and "not met" stays `[]`. Find the function by its name; the line numbers are the base's.
- `tests/unit/test_liquid_pressure.gd` near line 746: one docstring line is wrapped at about 110 columns against its paragraph's 72. Re-wrap it (you edit this file's comments anyway).

## Step 2's red runs: lay the list before the states

Wherever a tally list (`MUST_SEE` of `test_liquid_parity_stages.gd`, counted by `seen_later`) gains a name, show its red with the name in the list and the state that meets it not yet laid, so "not met" names it; then lay the state. That red may be shown on the twin alone by a headless scratch run of the fixture's `prepare()`, kept as a log, so no extra window is needed for it. The brief's Step 2 windowed run (after the states are laid) must then show "not met" `[]`.

## The re-read rule's record (ruling R293)

`tests/perf/exact_arith/STAGES_REREAD.md` is a snapshot of every function of every stage read against the re-read rule (R165), and says "a stage whose statements change wants the changed function read again and its rows here replaced". Replace, in your commit, the rows of the functions you change in `liq_jacobi.glsl` and `liq_gradient.glsl` (part 2's read of its own cell of the buffer it writes before the store, and the copy's read, are exactly what the record is for), in the record's own form, with the line numbers of your text. Touch no other stage's rows: Task 16's and 16b's were read again on 2026-12-23 (commit `e1f168c`; the header's dated bullet says so). Add your own dated bullet in that bullet's form (which tables, at which text, the count of functions if it moves, the count of atomics in "What the table holds" if it moves), and keep "What the table holds" true: part 2's read of its own cell of the buffer it writes, used as an operand of the comparison behind no store, and the copy's two reads, are rows to write with care.

## Carried notes that bind this task (`carry-forward.md`)

- The brief's fallback, if the flag cannot be had by parts: a sweep index in the push block needs a block a sweep; do not build it; hand back with the evidence.
- The re-read rule (R165): a value formed from a buffer read that the source assigns once is not used behind a store to its word. Part 2 reads `p_next[c]` (by the declared name) before its store; the copy reads both words before its store. In both, the comparison and the flag's `atomicOr` stand before the store to that word: a truth value formed from the read and used behind the store would itself be a value formed from a buffer read used behind a store to its word. The order inside one invocation changes no result (the flag is an OR, the word is the invocation's own).
- B4 is open (a gas pocket whose pressure solve overflows on the twin, 2 of 40 fixtures; the twin stops at an assert in `stage_viscosity.gd`, the device has no assert and would wrap): not this task's. No parity state of yours needs such a pocket; if a state you lay stops the twin at that assert, lay another and say so in the report.
- Risk 41 (the width box with its boundaries) is not this task's.

## The run rules

- Headless gates, both through the wrapper: `godot --headless --import --path .`, then `tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd`, then `GODOT_SAFE_TIMEOUT=600 tests/godot_safe.sh --path . --headless -d --script tests/integration/run_integration_tests.gd`. The wrapper's last line is the verdict: `RUN INVALID` or `RUN STOPPED` is neither green nor a test seen to fail. Never set `GODOT_SAFE` by hand.
- Windowed: `tests/godot_safe.sh --path . --rendering-driver vulkan -d --script tests/integration/run_integration_tests.gd`, then the same without the driver flag (Metal). One window at a time, about four minutes each; never with `--generate-spirv-debug-info`; stdin from `/dev/null`; output to a log file. A wrong form under the re-read rule fails on Vulkan alone: Vulkan first.
- Before any Godot process the probe lock is absent: `/private/tmp/claude-501/-Users-zholobov-src-gd-alchemy-proto/e6fe5d56-2f23-429b-9707-b2c5bddbdd7b/scratchpad/PROBE_OF_RECORD.lock`.
- Stopping processes (the owner's rule, word for word): "Signal only a process that this session started. Everything else on this Mac (other terminal tabs, other Claude sessions, browsers, games, other runs) is not yours to stop. Never run `pkill` or `killall`, with any pattern or flags, and never `kill` a pid taken from a listing (`pgrep`, `ps`, `lsof`). Stop your own run by the pid it had when you started it (`kill $!` in the same command, or the literal pid), or with TaskStop for a background task. Give every run a time limit." When the hook refuses a command, do not rephrase it: hand back and say so.
- A background wait loop carries a bound and prints "gave up"; it never tests `pgrep -f` or `ps | grep` against a pattern its own command line holds; before hand-back no wait loop of yours is still running.
- The sandbox runs the device: it is not handed to the owner between Task 14's commit and Task 20's.
- Git: stage by path; never `project.godot`; never `git add -A`; never push.
- Read the clock with `date` before writing any clock time in a record.
