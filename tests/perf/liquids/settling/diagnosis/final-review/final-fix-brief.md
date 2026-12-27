# The settling plan's final review: the one fix round (the controller's brief, 2026-12-27)

The plan's final whole-branch review is back (`final-review.md` beside this file): no Critical, no Important finding; a short list of **text fixes** to make before the plan is closed. You make them. **No executed line of code changes in this round**: every change is a comment line of a `.gd` or `.glsl`/`.glslinc` file or a clause of a design document.

Repository: `/Users/zholobov/src/gd-alchemy-proto` (Godot 4.8, GDScript and GLSL; branch `feature/liquids`, worked in place, nothing pushed, never push). The head you start from is `bd4393d`. The tree is clean but one line of the owner's in `project.godot`: **never stage `project.godot`**.

## Read first

- `final-review.md`, its part 2 (findings M1, M2, M3, M6: each gives the file, the line, what is wrong and how the reviewer knows), part 7.2 (M8) and part 7.6 (the list restated whole, eight items). Read each place in the file itself before you change it, and check the reviewer's reason yourself (a `grep`, the lines around): if you find the review wrong on an item, do not make that change; say why in your report.

## The fixes

1. `src/cells/liquid_bridge.gd`, about line 174: "All are under the bound;" names the wrong bound eight lines after "the bound read at every tick's end is C33's" (1 580 945, 1 696 102 and 3 315 788 are above C33's 1 310 976). It means the portion's bound: "All are under PORTION_MAX_Q;" (the file's own way of naming a constant in a comment).
2. `src/liquids/liquid_math.gd`, about lines 222 to 223, the last sentence of `less64`'s comment ("The settle stage orders its candidates' values through this (liquid settling design, S7).") **and** the same sentence in `src/shaders/liquids/liquid_math.glslinc`, about lines 196 to 198 ("the settle stage's compare of its candidates' values, liquid settling design S7"). S7 left with the first law. Say what reads it at the head: check with `grep -n less64 -r src` (the reviewer: the guard N5, the optimum's clamp and the exchange share's cap in `liquid_settle.glslinc`; no twin caller, the GDScript routine being the reference of the GLSL one, held by `test_liquid_math.gd` and the exactness probe). Write what you find, not what this brief says. The review left the include's copy for later; the controller takes it now (ruling R458) and runs the windowed gate itself after your round. **In the `.glslinc` change `//` comment lines alone: no new line may end with a backslash or hold `/*` or `*/`.**
3. `docs/superpowers/specs/2026-11-23-liquid-settling-design.md`, line 427 (9.1's paragraph of 2026-12-26): "in no hash, save, upload, download or parity compare" is not exact: clause 12 of `tests/integration/liquids/test_liquid_parity_stages.gd` reads the device's order words by its own reader and compares them with the twin's (check it: the review cites `:1366-1375`, `:1614`, `:1649`). Correct the clause in place and mark the correction with its date and source in a short parenthesis, as the document's other corrections do (for example "(corrected 2026-12-27, the final review: ...)"): in no hash, save, upload or download, and in no compare of the state's rows; the stage parity reads the device's order words by its own reader (clause 12).
4. `tests/integration/liquids/liquid_settle_states.gd`, the header (lines 11 to 23 say the states were laid for the first law): add one sentence there saying that **the comment at a state gives what the first law did on it, kept as the reason the state was laid, and that the flat law's course on it is what the parity compares** (read the header and the passages at about `:455`, `:466-480`, `:884-885` first, and word the sentence so that it is true of them). Names stay. Comment lines alone.
5. `tests/integration/liquids/liquid_apply_states.gd`, about line 172: "The last case alone is laid here (laid_ceiling)" is no longer so: `laid_lone_over` (about `:547`) lays two more (`:542-543`). Reword so that it names all that is laid in this file (read the paragraph and both builders; keep the paragraph's reason for `laid_ceiling`). Comment lines alone.
6. `tests/unit/test_liquid_settle_pair.gd`, about line 378: drop ", or read a particle's flight after it crossed" from the test's "Break:" list (under the flat law a plan moves nothing, so no particle has crossed when flight is read; no test catches that break). Keep the sentence's grammar whole.
7. `tests/unit/test_liquid_settle_sink.gd`, about line 201: "pace at >= (mercury would lose a quantum)" names a break the test cannot catch: at a viscosity equal to `SHARE_PACE_Q` the paced gain is g * K / K = g. Check that arithmetic against the code (`LiqSettleShare.paces`, `paced_amount` or wherever the pace's test is), then drop the clause from the "Break:" list (or say in a half-line that pacing at >= is no break and why).

8. `docs/superpowers/specs/2026-12-14-liquid-settling-amendment-1-design.md` (the review's M8, its part 7.2): the document does not say that it is built. Its section 7 still reads "**The plan's GPU phase** has not begun" (line 271) and "Task 14 has not pinned any yet" (line 272); both were true on 2026-12-14. Do not rewrite those lines (they are the design as approved). **Add one dated paragraph at the end of section 7** (before "## 8. Acceptance"), in the form the document's other dated paragraphs have (see its lines 240, 259, 343): as built, noted 2026-12-27 by the settling plan's final review: the laws S19 to S22, S24 and S25 (S23 was withdrawn) are the twin's since the settling plan's Task 14 and the device's since its Tasks 16, 16b and 16c, the replay figures are pinned, and the windowed runner holds every device stage to the twin on both drivers; with a pointer to the settling design's 9.1 (its paragraph of 2026-12-27). **Name the commits only after you have read each one's subject** (`git log --oneline 1d1a797..bd4393d | grep -i "task 14\|16"` and the ledger `progress.md`: `grep -n "Task 14: complete\|Task 16: complete\|Task 16b: complete\|Task 16c: complete" progress.md`; the controller's notes give `4aee27a` for Task 14 and `71c518d`, `4becf8c`, `3b54d38` for 16, 16b, 16c: check them, do not copy them). Say nothing there about amendment 3 beyond what is true: amendment 3 replaced the settle law's pass loop, not S19 to S25.

## What you must show (mechanical checks, their output in the report)

- For every `.gd` file changed: its text with comment lines dropped is byte-equal to `bd4393d`'s. For each file `f`: `diff <(git show bd4393d:$f | grep -v '^[[:space:]]*#') <(grep -v '^[[:space:]]*#' $f)` prints nothing. (A change inside a line that also holds code is not allowed in this round.)
- For the `.glslinc`: the same with `'^[[:space:]]*//'`, and `git diff bd4393d -- src/shaders | grep '^+' | grep -E '\\$|/\*|\*/'` prints nothing but the `+++` header line.
- `git diff --stat bd4393d` lists only the files named above (nine files: two under `src/liquids` and `src/cells`, one include, two fixtures, two unit tests, two design documents).

## Gates of the round

From the repository's root, one Godot process at a time, each with a time limit, stdin from `/dev/null`:

1. `timeout 900 godot --headless --import --path . < /dev/null` (no `ERROR` line).
2. `GODOT_SAFE_TIMEOUT=1800 tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd < /dev/null` : expect `Total: 1062  Passed: 1062  Failed: 0`, no `[FAIL]`, no `WARNING`, and the wrapper's last line "godot_safe: no script error".
3. `GODOT_SAFE_TIMEOUT=1800 tests/godot_safe.sh --path . --headless -d --script tests/integration/run_integration_tests.gd < /dev/null` : expect `Total: 11  Passed: 1  Failed: 0  Skipped: 10`.

**No windowed run** (the controller runs it). Keep the three logs under `/Users/zholobov/src/gd-alchemy-proto/.superpowers/sdd/2026-11-23-liquid-settling/final-fix-logs/`.

## Rules

- **A Godot run must never abort the engine**: every run under `-d` goes through `tests/godot_safe.sh` as above; never set `GODOT_SAFE` by hand; a run the wrapper calls INVALID or STOPPED is not green.
- **Signal only a process that you started**, by the pid it had when you started it or by its task id; never by a name pattern, never a pid taken from a listing. Other Godot processes on this machine belong to other projects and to the controller (one long headless scan of the controller's is running): leave them alone. A hook enforces this on shell commands and may also refuse a command whose text holds a signalling command's name, or that runs a script made in the same command (make it in one command, run it in the next): if the hook refuses a command, do not rephrase it to get it through; report it.
- No `@warning_ignore`. Nothing under `src/` changed but comment lines. No test's body, pin or name changed. No `.tres` changed. Nothing loosened.
- Nothing you write may say or imply that the owner accepted four liquids or the sliver set as known limits (both are "told to the owner on 2026-12-26, not yet decided by the owner"). When you write about the project's owner, write "the owner" (never "he", "him" or "his").
- No subagents. No wait loop left running when you hand back. Logs are never read whole (`grep`, `tail`).
- Write your report with the file tool, not a shell heredoc.

## Git

One commit, staged by path (`git add -- <path>` for each file, or `git commit -m ... -- <paths>`); never `git add -A` or `git add .`; `project.godot` never staged; a new commit, never an amended one:

`docs(liquids): the final review's text fixes: comments that still spoke of the first law, one bound named, one clause of the design (the settling plan)`

ending with these two lines:

`Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>`
`Claude-Session: https://claude.ai/code/session_01Mphjp6WuMjWByxDGmy43dV`

## The report

Write `/Users/zholobov/src/gd-alchemy-proto/.superpowers/sdd/2026-11-23-liquid-settling/final-fix-report.md`: each item by number with the old and the new text and how you checked the reviewer's reason; any item not made and why; the mechanical checks' output; the gates' totals; the commit. Then answer in at most 8 lines: Status (DONE, DONE_WITH_CONCERNS, BLOCKED), the commit, the unit totals, items not made and why, your concerns.
