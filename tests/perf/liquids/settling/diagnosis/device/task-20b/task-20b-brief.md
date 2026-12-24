# Task 20b (normal): the settle stage's device form keeps a pass's class sums

Written by the controller on 2026-12-23, on the owner's word ("yes rewrite"), rulings R324 and R325. This file is the whole requirement: no plan file holds this task. Where it names a figure, use the figure verbatim.

## Where this fits

Repository `/Users/zholobov/src/gd-alchemy-proto`, branch `feature/liquids`, base `4ce266d`, not pushed. Godot 4.8, GDScript and GLSL compute stages. The liquid solver has a CPU reference, the twin (`src/liquids/twin/`), and a device form (`src/shaders/liquids/`). The settle stage on the device is `src/shaders/liquids/liq_settle.glsl` (constants in `src/shaders/liquids/liquid_settle.glslinc`); `tests/integration/liquids/liquid_settle_pack.gd` (`LiquidSettlePack`) is the same form in GDScript, function for function under the same names, and the shader is its transcription. Both are held equal to the twin, word for word, by tests. Task 20 put the stage into the device's substep; the windowed runner passes 11 of 11 on Vulkan and on Metal.

The stage is correct and slow. A count made at the pause (`tests/perf/liquids/settling/diagnosis/device/task-20/cost-probe/task-20-cost-probe.md`; read its items 1 to 3 first) shows where the work goes on the scene `poured` at tick 57:

- two functions, `slopes` (pack line 560) and `next_class` (pack line 735), make 70 to 80 percent of the stage's member-walk steps in phases 0 to 2;
- 75 to 80 percent of those phases' steps repeat, inside one pass, a walk already made in that pass for the same key (`slopes` for the same class, `next_class` for the same `under`), and no repeat gave a different result (0 of them, in every state counted);
- on the device the stage's four phases took 46.8, 36.8, 29.0 and 0.9 ms there (Vulkan), and a tick's call on `poured` has a mean of 244 ms and a longest of 1.09 s on both drivers.

## Goal

In the device form of the settle stage (the pack and the shader), the slopes of a class and the next class under a density are formed once a pass and read again from a memo of the pass, where today each is formed by a walk of the pair's two runs at every asking. **No result changes.** The twin is not touched; no pin, hash or judged figure moves; the stage on the device still equals the twin word for word on every state.

## Files

- Modify: `tests/integration/liquids/liquid_settle_pack.gd`, `src/shaders/liquids/liq_settle.glsl`, `src/shaders/liquids/liquid_settle.glslinc`
- Test: `tests/unit/test_liquid_settle_pack.gd` (new tests), `tests/integration/liquids/liquid_settle_states.gd` (new cases), and whatever count or derivation those cases move in `tests/unit/` and `tests/integration/liquids/` (each one listed in the record with its old value, its new value and its derivation)
- Records: `tests/perf/exact_arith/STAGES_REREAD.md` (the rows of the changed and new functions, a dated bullet; ruling R293), `tests/perf/liquids/REPORT.md` (a subsection with the times after, beside the times before), `tests/perf/liquids/settling/logs/device/task20b.md` and the logs beside it
- Not touched: `src/liquids/twin/` (no line), any `.tres`, `project.godot`, `src/liquids/*.gd`, any other stage

## The invariant the memo rests on (check it by reading before you write a line; say in the record which functions you read)

Between `begin_pass()` and `apply_best()` nothing that the walk of `slopes` or of `next_class` reads is stored. The two walks read a particle's amount (`W_AMOUNT`), its cell (`side_of`, from the position words), its class (`W_SUBSTANCE` and `substance_density`) and the cell lists. The builders of a pass (`moves_from`, `swaps`, `exchanges_from`, `shares`, `exchange_shares` and everything they call) store only the best candidate's globals and, through `due`, the scratch (`work` in the pack, `settle_work` in the shader), which neither walk reads. The particles are stored in `apply_best` and `finish_pair` alone, and after `apply_best` the next read of either memo is behind the next `begin_pass`.

Read every function that can run between `begin_pass` and `apply_best`, in the pack and in the shader, and confirm it. If you find a store that breaks it, stop and hand back with the function and the line.

## Interfaces (the same names in the pack and in the shader; the shader keeps its own forms: callee first, out parameters for two-word values)

Constants, in the pack and, by name and value, in `liquid_settle.glslinc` (the guard `tests/unit/test_liquid_shaders.gd` holds every int constant of the pack to the include; follow `PACED_KEYS`' precedent, and write the values in the form the guard's reader takes):

- `CLASS_MEMO = 8`: the classes whose slopes a pass keeps.
- `UNDER_MEMO = 9`: the askings of `next_class` a pass keeps (`RHO_END` and eight classes, so a pair of eight classes is whole in both memos).

Globals of an invocation (pack: member variables, sized in `_init` as `paced_keys` is; shader: globals, each array read below its count alone, every word written before it is read, as `paced_keys` is):

- `slope_count` (0 to `CLASS_MEMO`), the kept classes `slope_rho`, and the four words kept for each: a's slope high and low, b's slope high and low (pack: one array of `CLASS_MEMO * 4` words named `slope_words`, in the order `slopes` returns them; shader: `slope_a_hi`, `slope_a_lo`, `slope_b_hi`, `slope_b_lo`, the low words `uint`).
- `under_count` (0 to `UNDER_MEMO`), the kept askings `under_key` and their answers `under_next`.

Functions:

- `slopes_walk(rho_k)`: today's `slopes`, its body unchanged statement for statement.
- `slopes(rho_k)`: same signature and result as today. It looks for `rho_k` among the first `slope_count` entries of `slope_rho`; found, it returns the four kept words and walks nothing; not found, it calls `slopes_walk(rho_k)`, keeps the class and the four words when `slope_count < CLASS_MEMO` (and raises `slope_count`), and returns them. With the memo full it walks, keeps nothing and returns the walk's result.
- `next_class_walk(under)`: today's `next_class`, its body unchanged.
- `next_class(under)`: the same over `under_key`, `under_next`, `under_count` and `UNDER_MEMO`.
- `begin_pass()` also sets `slope_count = 0` and `under_count = 0`, beside the statements that clear the best candidate.

No call site changes: `transfer_change`, `optimum` and `xshare_g` call `slopes`; `exchanges_from` calls `next_class`.

**No bound is added.** A pair of more classes than a memo holds is served by the walk, so the result is the same for any count of classes. A cap that could change a result is a law; if one seems needed, stop and hand back.

Out of scope, the perf plan's: `read_key`, `first_of_key`, `is_paced`, `gain_of`, the enumeration walks (`swaps`' and `exchange_shares`' inner walks), `exchange_with`, `change_receiver`, and any gather of a pair's members into arrays. Do not touch them, however tempting the count makes them.

## The order of work

1. **Read**: the count's report (items 1 to 3), the pack's header and the functions above, the shader's header (its sections "The loops", "The rule of a value read from a buffer", "The cost") and the two functions, `tests/unit/test_liquid_settle_pack.gd`, the settle guards of `tests/unit/test_liquid_shaders.gd` (lines near 1010 and 1247 to 1361), clause 12 of `tests/integration/liquids/test_liquid_parity_stages.gd` (`compare_settle`, near line 1320).
2. **Baseline**: import, then the unit suite through the wrapper. Expected: 1 049 run, 1 049 passed, the wrapper's last line "no script error". If the base is not that, stop and hand back.
3. **Step A, the names with no change of behaviour** (so that the failing-first run is a valid run and not a script error): in the pack and the shader, `slopes_walk` and `next_class_walk` take today's bodies; `slopes` and `next_class` call them and keep nothing; the constants, the globals and `begin_pass`'s two resets are in place, the counts never raised. Unit suite: green, 1 049.
4. **Step B, the failing tests**, in `tests/unit/test_liquid_settle_pack.gd` (the file's own form of a test and of a message; a message gives what was expected and what was got):
   - **`settle_pack_memo_equals_the_walk`**. On a laid pair of `CLASS_MEMO + 2` = 10 classes (ten liquids of ten distinct classes; `LiquidSettleStates.heavy_props` and `light_props` show how a table gains a substance), once side by side and once one over the other: on a pack object with the pair set and `begin_pair()` and `begin_pass()` run, ask `slopes(c)` for the ten classes densest first. Each equals `slopes_walk(c)`; `slope_count` after the nth distinct class is `min(n, CLASS_MEMO)`; each asked again gives the same four words and moves no count; the ninth and tenth are not kept and still equal the walk. Then the chain: `next_class(RHO_END)`, then `next_class` of each answer down to 0 (eleven askings), each equal to `next_class_walk` of the same key; `under_count` rises 1 to `UNDER_MEMO` and stays; each asked again gives the same answer.
   - **`settle_pack_memo_is_a_passs`**. On a pair where a particle's crossing changes a class's slopes: `begin_pair()`, `begin_pass()`, keep `v1 = slopes(c)`; move a particle of class `c` across with the pack's own `cross_over(i)`; then (a) without a new `begin_pass`, `slopes(c)` still returns `v1` while `slopes_walk(c)` does not (the kept words are what is read: this is why the reset is owed); (b) after `begin_pass()`, `slope_count == 0`, `under_count == 0`, and `slopes(c) == slopes_walk(c) != v1`.
   - **New cases in `LiquidSettleStates.cases()`**, "more classes than the memo holds", one side by side and one one over the other, in the file's own form, so that the pack's test on the states, the twin's tests and the device's clause 12 all run them. Lay them so that gravity is open and the pair is not loud, so that `slopes` is asked for more than `CLASS_MEMO` classes in one pass and `exchanges_from` walks the whole chain of classes; and, if you can, so that a pass's best candidate rests on a class past the memo's room (see the device mutations below). The twin says what the right result is.
   Run the unit suite through the wrapper: the two new tests fail on the counts (`slope_count` stays 0), by assertion, in a run the wrapper calls valid; the new cases pass already (Step A changed no behaviour). Keep the log.
5. **Step C, the memo**, in the pack and then in the shader. Unit suite green.
6. **The texts**: the pack's header (its paragraph on the class sums "formed again by one scan of the two runs for every slope") and the shader's header ("The loops": the memo's two scans run to `slope_count` and `under_count`, each at most its constant, and why no word of an array is read before it is written; "The rule of a value read from a buffer": a kept slope is a value formed from particle words and used later in the same pass, before any store to the particles, and dies at `begin_pass`; "The cost": what a pass walks now, with the count's figures by reference). Say what is, not what was changed: no "now", no "previously". `STAGES_REREAD.md`: the rows of `slopes`, `next_class`, `begin_pass` and the two new functions, the functions' count (70 becomes 72 for the stage; the totals in "What the table holds" follow), a dated bullet in the header's form.
7. **The mutations, each seen red through the wrapper** (a mutation is edited in, run, and taken out; `git diff` of the two files is empty of it at the end; keep each log):
   - Pack, the unit suite: P1 `begin_pass` does not reset `slope_count`; P2 `slopes` with the memo full returns entry 0's words where it should walk; P3 `next_class` with the memo full returns 0 where it should walk. Each must fail at least the new tests; say which other tests each turns red (P1 should turn the states' parity red as well: a slope kept across an apply is wrong).
   - Shader, windowed on Vulkan, the stage parity alone (the scratch runner `one_test.gd`, kept as `tests/perf/liquids/settling/diagnosis/device/task-20/scratch/one_test.gd.txt`: copy it to your scratch directory as `one_test.gd`; it takes test file stems after `--`, here `test_liquid_parity_stages`): S1 `begin_pass` does not reset `slope_count`; S2 `slopes` with the memo full returns entry 0's words; S3 `next_class` with the memo full returns 0. S1 and S2 must be red. S3 is red only if a new case's best candidate rests on a class past the memo's room: try to lay the case so; if after an honest try it does not show on the device, say what you tried, and say plainly that S3 is held by the pack's test and by reading alone.
   - Not asked: a mutation that leaves `under_count` unreset. The classes of a pair stand for the pair's life (the pack's header, rulings R183 and R184), so it changes no result; the reset is there so that one invariant carries both memos, and `settle_pack_memo_is_a_passs` holds it by the count.
8. **The gates of record**, in this order, one Godot process at a time, one window at a time:
   - `godot --headless --import --path .`
   - `tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd` : every test passes (1 049 and the new ones), no warning, "no script error".
   - `GODOT_SAFE_TIMEOUT=600 tests/godot_safe.sh --path . --headless -d --script tests/integration/run_integration_tests.gd` : 11 run, 1 passed, 0 failed, 10 skipped.
   - `GODOT_SAFE_TIMEOUT=900 tests/godot_safe.sh --path . --rendering-driver vulkan -d --script tests/integration/run_integration_tests.gd` : 11 of 11.
   - the same without `--rendering-driver vulkan` (Metal is this machine's default driver): 11 of 11.
   For each windowed run, read the log's driver line (`grep -m1 -E "^(Vulkan|Metal) [0-9]" <log>`) and quote it in the record (ruling R320): a run is called a driver's only after that line is read.
   Every scene hash and every pinned figure must stand as it is. The twelve 96x72 scenes' hashes are pins the twin gave (Task 20) and the windowed runner holds the device to them on both drivers; the only figures that may move are counts of cases that the new cases raise.
9. **The times after** (measurements; take the probe lock for each, read `uptime` before and after; a timing under load is not a measurement and the record says which were). The scratch runners are kept as text under `tests/perf/liquids/settling/diagnosis/device/task-20/scratch/`: copy each to your scratch directory without the `.txt`.
   - Clause 12's line of each windowed gate (the stage's compile time and its slowest runs), before (Task 20's gate logs `gate_windowed_vulkan_fix1_task20.log` and `gate_windowed_metal_fix1_task20.log` under `tests/perf/liquids/settling/logs/device/`) and after.
   - `profile_poured.gd`, Vulkan: the device's four settle phases at the hash point of tick 57 of `poured`. Before: 46.8, 36.8, 29.0, 0.9 ms (113.5 ms), the other 18 stage calls 3.8 ms; the twin in GDScript 27.3, 28.2, 24.3, 5.3 ms.
   - `submissions.gd`, Vulkan then Metal: for the twelve scenes a tick's call of twelve substeps, the mean, the longest, how many calls at or over 100 ms and at or over 500 ms; and the six game scenes' hashes against the twin's. Before, Vulkan / Metal: `poured` mean 243.5 / 244.0 ms, longest 1 085.6 / 1 088.2 ms (tick 58), 89 of 159 calls at or over 100 ms, 22 at or over 500 ms; `wash` longest 106.9 on both; `fill` longest 88.8 / 88.3 ms, mean 46; the other nine scenes 26 to 53 ms.
   - `crowd_scale.gd`, Vulkan: one pair of n slivers, n = 64, 128, 256, 512 (before: 10 to 25 ms on the device, 1 to 8 ms on the twin), then n = 1 200 once with `GODOT_SAFE_TIMEOUT=900` (before: the twin 511 ms, the device 399 815 ms for one dispatch, equal results). If the wrapper stops the 1 200 run at its limit, record STOPPED and go on; do not repeat it.
   No threshold is set on any time: the figures are reported as they are, whatever they are. The acceptance is equality.
10. **The record and the commit.**

## The record

- Logs under `tests/perf/liquids/settling/logs/device/`, named `*_task20b*.log`: the baseline, the failing-first run, the six mutations, the gates of record, the timing runs.
- `tests/perf/liquids/settling/logs/device/task20b.md`, in the form of `task20.md` beside it: what was changed, the invariant and the functions read for it, each run with its clock times (read `date`), its load, its log and its last line, the driver lines, every count that moved with its derivation, the mutations with what each turned red, the times before and after in one table, and what was not done.
- `tests/perf/liquids/REPORT.md`: a subsection under the liquids' device sections, "Since the settle stage keeps a pass's class sums (the settling plan's Task 20b, 2026-12-23)" (the date `date` gives when you write it), with the before and after table and the load.
- The report file: `/Users/zholobov/src/gd-alchemy-proto/.superpowers/sdd/2026-11-23-liquid-settling/task-20b-report.md` (git-ignored workspace; write it with the Write tool). The full report goes there. Your final message gives only: the status (DONE, DONE_WITH_CONCERNS, NEEDS_CONTEXT or BLOCKED), the commit, one line of test totals for each gate, the times before and after in a few lines, and your concerns.

## The commit

One commit, staged by path (never `git add -A` or `git add .`, never `project.godot`), not pushed:

`perf(liquids): the settle stage's device form keeps a pass's class sums: slopes and the next class formed once a pass, every result as it was`

ending with these two lines:

`Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`
`Claude-Session: https://claude.ai/code/session_01Mphjp6WuMjWByxDGmy43dV`

Commit only a tree whose gates of record are green on both drivers. If something stops you, commit nothing and hand back.

## The run rules

- Every Godot run under `-d` goes through `tests/godot_safe.sh`, runs expected to fail included (the failing-first run, every mutation). A run the wrapper calls INVALID or STOPPED is neither red nor green and is not a source. Never set `GODOT_SAFE` by hand. Give every run a time limit (`GODOT_SAFE_TIMEOUT`, and the shell tool's own); stdin from `/dev/null`.
- One Godot process at a time; one window at a time. Headless before windowed; Vulkan before Metal. The unit suite takes about 5 minutes, the whole windowed runner about 10 minutes a driver. Never `--generate-spirv-debug-info`.
- The probe lock (ruling R146): `/private/tmp/claude-501/-Users-zholobov-src-gd-alchemy-proto/e6fe5d56-2f23-429b-9707-b2c5bddbdd7b/scratchpad/PROBE_OF_RECORD.lock`. Before each run check that it is absent and wait if it is there (a lock older than 20 minutes is stale: say so and go on). For a timing run of your own, write it, run, remove it.
- Read the count of Godot crash reports before your first run and after your last (`ls ~/Library/Logs/DiagnosticReports/ | grep -ic godot`; 2 before this task). A new crash report stops the task: say so and hand back.
- The owner's rule on stopping processes, verbatim: "Signal only a process that this session started. Everything else on this Mac (other terminal tabs, other Claude sessions, browsers, games, other runs) is not yours to stop. Never run `pkill` or `killall`, with any pattern or flags, and never `kill` a pid taken from a listing (`pgrep`, `ps`, `lsof`). On macOS an option after the pattern of `pkill`/`pgrep` is read as a second pattern: `pkill -f name -n` once ended every other terminal tab and browser tab here (2026-12-15). Stop your own run by the pid it had when you started it (`kill $!` in the same command, or the literal pid), or with TaskStop for a background task. Give every run a time limit. Put this rule in every subagent's brief. When a subagent says it stopped something, check what its command could match before calling it harmless. The hook `~/.claude/hooks/signal-guard.py` enforces this for shell commands. When it refuses a command, do not rephrase the command to get it through: ask me." If a hook refuses a command, do not rephrase it: stop and say so in the report. The hook also refuses a shell command whose text merely holds one of those command words, and one that runs a script made in the same command: write a script in one command and run it in the next.
- A wait loop carries a bound and prints "gave up"; it never tests a process listing against a pattern its own command line holds; none is left running at hand-back. Do not start a run with a trailing `&` inside a command: use the shell tool's own background mode, or run in the foreground.
- Other Godot processes on this machine are other projects' and are left alone.
- GDScript and GLSL only; never `@warning_ignore`; no `.tres` changed; no line of `src/liquids/twin/`.
- No subagents: you do this task yourself, and the review comes from the controller after your report.
- Read `date` before writing any clock time.
- Scratch: `/private/tmp/claude-501/s/920716249564/scratchpad/t20b` (make it). Nothing of the scratch is committed; copy the runners you used and changed into the report's folder list by naming them, and the controller persists them.

## When to stop and hand back (NEEDS_CONTEXT or BLOCKED, with what the runs showed; commit nothing that is not green)

- The base is not green, or the invariant does not hold as written.
- After Step C a state, a scene or a clause differs from the twin and the cause is not a slip in the memo that you can show and mend.
- A pin, a hash or a judged figure would have to move.
- A cap seems needed; a driver refuses the shader (say the driver's message); a new crash report appears; a hook refuses a command.

A hand-back with facts is a good outcome. A figure moved to make a line turn equal is not.
