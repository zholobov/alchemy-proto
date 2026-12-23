# Task 16b: what the task's text cannot know (the controller, 2026-12-22)

The task's text (`task-16b-brief.md`) was written on 2026-12-22 before Task 16 ran. This file is part of your requirements; where it and the brief differ, this file is the later word. The brief is the section "Task 16b" of `docs/superpowers/plans/2026-12-22-liquid-settling-phase-c-tasks.md`; that file's sections "Global Constraints" and "Review Focus" bind you too, and its section "Task 16c" is NOT yours (read it only to know where your task ends: stages 8 and 9, `liq_jacobi.glsl`, `liq_gradient.glsl`, `liquid_dispatch_plan.gd`).

## The state of the tree

- Your base is HEAD `e3671ca` on `feature/liquids`. Engine: Godot 4.8. Not pushed; nothing is pushed by you.
- At the base: unit suite 1 036 run, 1 036 passed, no script error, no warning (about 5.5 minutes; the runner has no filter). Integration runner headless: 11 run, 1 passed, 0 failed, 10 skipped. You do not re-run the base.
- `git status --short` shows ` M project.godot`: the owner's file, never staged.

## What Task 16 left (commit `71c518d`), which the brief names as "as Task 16 leaves them"

- `liquid_grid.glslinc` changed in Task 16; its hash line in the twenty-eight stage files and in `tests/unit/shader_fixtures/routines_only.glsl` is now `ed4ae319780edc34f06ac084eb8356cb`. **You do not edit `liquid_grid.glslinc`**, so no hash line moves, unless `liquid_math.glslinc` gains a routine (its line is `419d95e2795ff7615a136e2e45e03ba8` today; then follow the procedure below).
- The include's `carried_below` and `supported` read the fit test (`fill_all[x] <= FRAC_ONE - amount` returns false). `rests_in_medium`, which `liq_p2g.glsl` part 1 calls, reads it through them.
- Every stage includes both `liquid_grid.glslinc` and `liquid_math.glslinc`: the grid include's `stencil`, compiled in every stage, calls `mul_shr` (ruling R289). So the shared routines are at hand in each of your three stages without a new `#include`.
- The push block's word 12 is `reserved_12`, 0. `LiquidConstants.DENSITY_STIFFNESS_Q` is gone. The brief's `QUIET_SPEED_Q` goes in as a `const int` line of `liq_p2g.glsl`, not through the push block.
- `liq_divergence.glsl` no longer reads `fill_all`, `fill_liquid` or `obstacle`; stage 7 is the outflow alone.
- `liq_g2p.glsl` part 1 (`buoyancy`) skips every particle that is not gas; part 0 (`g2p`) holds S20.
- `tests/integration/liquids/test_liquid_parity_stages.gd`: `check()` prints after the count of differences "(by step: key = n; ...)" through `step_of` and `by_step`. Your Step 2 and Step 4 are read from that tally. The four minority names of its `MUST_SEE` read the fit test.
- `tests/integration/liquids/liquid_particle_states.gd`: `MUST_SEE` holds 110 branches, 11 cases (`g2p_field_at_rest` is the new one).

### The windowed state at your base (`tests/perf/liquids/settling/logs/device/task16.md`, with `windowed_vulkan_task16.log` and `windowed_metal_task16.log`)

Both drivers: 11 run, 3 passed, 8 failed, 0 skipped, no script error; the two drivers' lines equal but for timings and load averages.

- PASS: `rb_obstacle_mask_blocks_liquid`, `liquid_gpu_smoke`, `liquid_table_refused`.
- FAIL: `liquid_parity_stages`, `liquid_parity_tick`, `liquid_gpu_driver`, `liquid_parity_readback`, `liquid_parity_apply`, `liquid_parity_boundary`, `liquid_lost_read`, `liquid_scenarios_gpu` (its `GOLDEN_96_*` pins are the old device's; Task 20 re-takes them; change nothing in it).
- `liquid_parity_stages`: 81 differences. By step: `stage liq_clear` 8, `stage liq_p2g` 12, `stage liq_mass` 13, `stage liq_density` 12, `stage liq_normalise` 1 (yours, 46 in all); `stage liq_jacobi` 9, `stage liq_gradient` 9, the solve at 1, 2, 3, 39 and 41 sweeps 3 each (16c's, 33 in all); `substep` 1 and `37 of 60 kept, two substeps` 1 (whole-substep forms). "Not met" `[]`. The first listed: `golden_tick_5, stage liq_clear: cell_sub_condensed[364]: twin 0, gpu 262144`.
- Its five `driver` lines are not about the device (the twin's own driver runs `LiqSettle`; `LiquidParityScenes.twin_stages()` and `LiquidDispatchPlan.SUBSTEP_STAGES` gain it in Task 20). So `liquid_parity_stages` cannot print PASS before Task 20, whatever this task does.
- The Metal log holds one line `WARNING: Never signaled fence.`: the engine's own, in the base's Metal log too; not a finding.

## Riding with this task from Task 16's review (comments only; ruling R292)

- `tests/integration/liquids/liquid_parity_scenes.gd` lines 69 to 70 (the `crowded` scene's purpose: "a cell that is not full, a full cell") name the full-cell clauses that the parity's `MUST_SEE` no longer counts: reword to the fit test ("a cell it fits, a cell it does not fit"). Line 729 (`gas_pocket`: "(4, 6): five eighths of water under a full cell, pulled on") speaks of the density correction's pull as in force: put it in the past ("which the density correction pulled on until the settling plan's Task 16"). You edit this file anyway; find the two sentences by their words, the line numbers are the base's.
- The header of `liq_p2g.glsl` (near lines 12 to 17: "LiqMass.run ... every live particle adds amount * rho_used") states R24's product for every kind. It is stale against S25 until you port stage 3b: restate it with the stage, as every header of a stage you change (`liq_clear.glsl`, `liq_normalise.glsl`) says what the stage now does and in which order it reads and stores.
- Not yours: the short comment line of `liquid_grid.glslinc` at line 51 (it waits for the include's next real change), and the two branches of `LiqBuoyancy` that `LiquidParticleStates.MUST_SEE` does not name.

## Step 2's red runs: lay the list before the states

In Task 16 one headless test (`particle_states_meet_every_branch`) passed in the whole red suite because the new states and the re-counted branch list went in with one edit, and its red had to be shown afterwards by a focused run with the states held out. Do it in the other order here: wherever a tally list (`MUST_SEE` of `test_liquid_parity_stages.gd`, or of `liquid_particle_states.gd` if you add names there) gains a name, run the red run with the name in the list and the state that meets it not yet laid, so "not met" names it; then lay the state. The windowed `MUST_SEE` of the stage parity is only run windowed: its "not met" red may be shown on the twin alone by a headless scratch run of the fixture's `prepare()` (Task 16 did the same check that way), kept as a log, so no extra window is needed for it. The brief's Step 2 windowed run (after the states are laid) must then show "not met" `[]`.

## The include-hash procedure (only if `liquid_math.glslinc` gains a routine)

1. Finish every edit of the include first (the lines are moved once, last).
2. Import, then the unit suite through the wrapper. `guard_liquids_spirv_no_float_type` fails and names each file with the line to write. The hash is the md5 of the include's text with carriage returns dropped; `md5 -q` on the file gives the same while it holds none.
3. Write the line in every file that names it, import again, run the unit suite again: the guard is clean. A stage that reads "changed after it was imported" needs the import.
4. A routine added to `liquid_math.glslinc` gets its call in `tests/unit/shader_fixtures/routines_only.glsl` and its twin in `src/liquids/liquid_math.gd` with a test, as the others have.

## Carried notes that bind this task (`carry-forward.md`)

- A3's review: `cell_sub_condensed` is bound in the stages that read or write it, and `LiquidParityScenes.SCRATCH` is extended (the brief has both).
- The re-read rule (R165): a value formed from a buffer read that the source assigns once is not used behind a store to its word. Stage 3c now stores the cell's two mass words: read every word of the cell that the stage needs before its first store, and say so in the stage's header.
- R92: an include that changes moves the hash line of every stage that includes it.
- The dominant's key goes through `dominant_of`, the clamp helper (`shaders_dominant_read_through_its_helper`).
- Risk 41 (the width box with its boundaries) is not this task's.
- B4 is open (a gas pocket whose pressure solve overflows on the twin, 2 of 40 fixtures): not this task's; do not chase a difference there, and no parity state of yours needs such a pocket.

## The run rules

- Headless gates, both through the wrapper: `godot --headless --import --path .`, then `tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd`, then `GODOT_SAFE_TIMEOUT=600 tests/godot_safe.sh --path . --headless -d --script tests/integration/run_integration_tests.gd`. The wrapper's last line is the verdict: `RUN INVALID` or `RUN STOPPED` is neither green nor a test seen to fail. Never set `GODOT_SAFE` by hand.
- Windowed: `tests/godot_safe.sh --path . --rendering-driver vulkan -d --script tests/integration/run_integration_tests.gd`, then the same without the driver flag (Metal). One window at a time, about four minutes each; never with `--generate-spirv-debug-info`; stdin from `/dev/null`; output to a log file.
- Before any Godot process the probe lock is absent: `/private/tmp/claude-501/-Users-zholobov-src-gd-alchemy-proto/e6fe5d56-2f23-429b-9707-b2c5bddbdd7b/scratchpad/PROBE_OF_RECORD.lock`.
- Stopping processes (the owner's rule, word for word): "Signal only a process that this session started. Everything else on this Mac (other terminal tabs, other Claude sessions, browsers, games, other runs) is not yours to stop. Never run `pkill` or `killall`, with any pattern or flags, and never `kill` a pid taken from a listing (`pgrep`, `ps`, `lsof`). Stop your own run by the pid it had when you started it (`kill $!` in the same command, or the literal pid), or with TaskStop for a background task. Give every run a time limit." When the hook refuses a command, do not rephrase it: hand back and say so.
- A background wait loop carries a bound and prints "gave up"; it never tests `pgrep -f` or `ps | grep` against a pattern its own command line holds; before hand-back no wait loop of yours is still running.
- The sandbox runs the device: it is not handed to the owner between Task 14's commit and Task 20's.
- Git: stage by path; never `project.godot`; never `git add -A`; never push.
- Read the clock with `date` before writing any clock time in a record.
