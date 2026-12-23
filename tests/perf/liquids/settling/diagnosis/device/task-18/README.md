# Task 18's records (the settling plan, Phase C; 2026-12-23)

Task 18 wrote the twin's settle stage (`LiqSettle`) in the form the device will run it, in GDScript: `LiquidSettlePack` (`tests/integration/liquids/liquid_settle_pack.gd`), one invocation a cell, the plain walk, classes and class sums re-formed by scans, every value past a signed word held as two words through `LiquidMath`. It is held equal to the twin by headless tests over the states of `LiquidSettleStates`. No shader was written and no line of the twin changed. Commits `beef3a8` (the task) and `1b5c718` (the review's fixes) on base `636bbc3`.

| file | what it is |
| --- | --- |
| `task-18-brief.md` | the plan's text of the task |
| `task-18-context.md` | the task as it was run: the controller's pre-flight (the twin's files, the names GLSL and Metal take, the eight carried notes, what the tests must be) |
| `task-18-report.md` | the implementer's report over two rounds (the task and fix round 1), with every command that ran Godot, the 36 mutation checks, and a dated note of the controller at its end |
| `review-18-report.md` | the one review, fourteen named risks: the pack is the twin's law and transcribable; one Important finding (a tie of an exchange's two tries exists and no state laid it), five Minors |
| `review-18-fix-report.md` | the scoped re-check of the fix commit: every finding addressed, three Minors |

The run logs and the record are beside the baseline: `tests/perf/liquids/settling/logs/device/task18.md` and the logs named `*task18*` there.

## What happened, in order

1. The pack was written with no cap: decision 7's stop ("should a cap prove necessary, Task 18 stops") did not arise. The paced keys' array of 64 is bounded exactly by the pass cap of 32.
2. The scratch `settle_work` keeps two flag bits a particle beyond the decision's letter (out at the pair's start, upper at the pair's start): what is read once at the pair's start and cannot be read again with no arrival log. Ruling R306 lets them stand; the review confirmed both are needed.
3. Of 36 mutations of the pack, four passed every test. Two are equal forms. One is the order of two stores (the re-read rule, R165), which GDScript cannot see: Task 19's windowed parity is its first test. The fourth was the order of an exchange's two tries, which the implementer held to be undecidable by any state.
4. The review found that a tie of the two tries exists in a pair side by side, where the exchange with change has no receiver, and laid a state of seven particles. Ruling R307: the state (`exchange_tries_tie`) and a name of `MUST_MEET` for it, the name seen unmet first; the pack with the tries the other way then fails the states test. The five Minors rode with the round (the twin's asserts at the same reads, the text guard, the order test's count and a duplicate run dropped, two sentences of the record, an unreachable name held at none).
5. The re-check traced the tie's value and the state's outcome by its own arithmetic and found three Minors of wording and precision (ruling R308).

## The outcome

Unit suite 1 047 of 1 047, no warning, no script error; integration headless 11 run, 1 passed, 0 failed, 10 skipped. 191 states, 86 names met, two names held at none, nineteen outcomes derived by hand, 1 024 drawn pairs, the scene of every kind, both orders of invocation and any content of the scratch.

Left for later (the ledger's rulings, `carry-forward.md` and `final-review-minors.md` of the workspace):

- Task 19: the stage's transcription, the GLSL of `less64`, `sub64` and `mul64_32` with the exactness probe's sections, the stage's rows of `STAGES_REREAD.md`, two comment sentences of the pack to reword.
- The stage's cost on the device is unmeasured: one invocation does a pair's whole work, on the order of n^3 particle reads a pass and up to 32 passes. In GDScript a cell of 61 particles over 32 passes takes 361 ms a stage.
- The final review: the twin's asserts that guard the callers of `pass_amount`, `cross` and `swap` are not in the pack; the text guard cannot refuse a two-word join built from two allowed shifts; its list of GLSL's names is from memory; the tally's count of the tie does not apply the pace.
