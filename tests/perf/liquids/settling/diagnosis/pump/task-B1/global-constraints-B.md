# Liquid Settling, Amendment 2: Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The settling probe measures the width boxes as the game runs a tick (twelve substeps, then the tick boundary), the second open finding of the run of record (the film-front pump) is closed with its measured cause, and two unit tests hold that cause. No law changes.

**Architecture:** One task, B1, in two parts with a run of the machine between them. Part 1 changes the probe's scene library and runner under `tests/perf/liquids/settling/` and adds the tests. The controller then runs the twenty boxes on the tree. Part 2 writes the record into `REPORT.md` and the dated notes into the two designs. Nothing under `src/` is touched.

**Tech Stack:** Godot 4.8, GDScript; the headless unit runner `tests/unit/run_unit_tests.gd` and the integration runner `tests/integration/run_integration_tests.gd`, both through `tests/godot_safe.sh`; the settling probe `tests/perf/liquids/settling/settling_probe.gd` and its queue `run_arm.sh`.

**Spec:** `docs/superpowers/specs/2026-12-21-liquid-settling-amendment-2-design.md` ("amendment 2"; approved by the owner on 2026-12-21; cited by its calls, C24 to C29). It amends `2026-11-23-liquid-settling-design.md` ("the design") and `2026-12-14-liquid-settling-amendment-1-design.md` ("amendment 1"). Its evidence is under `tests/perf/liquids/settling/diagnosis/pump/` (`README.md` first).

**Where this plan fits:** In place on `feature/liquids`. Before B1 the controller commits the approved amendment, this plan and the records under `diagnosis/pump/` alone (`docs(liquids): settling amendment 2, its plan and the pump's records`); that commit is B1's base. The ledger is the settling plan's, `.superpowers/sdd/2026-11-23-liquid-settling/progress.md`; B1's brief, report and review go beside it as `task-B1-*`; rulings go on from R277. After B1 the settling plan goes on from the GPU exactness probe and its Task 15.

## Global Constraints

- **No law changes (C24).** No file under `src/` changes: `git diff --stat <base> -- src` is empty at every hand-back. No substance file (`data/substances/*.tres`) changes. `settling_gates.gd` and `settling_measure.gd` are not edited: no gate's threshold or reading changes.
- **GDScript only; never `@warning_ignore`**; a warning is fixed at its cause.
- **A Godot run must never abort the engine.** Every run under `-d` goes through `tests/godot_safe.sh`, runs expected to fail and mutant runs included. A run the wrapper calls INVALID or STOPPED is neither green nor a test "seen to fail". Never set `GODOT_SAFE` by hand.
- **Stopping processes** (the owner's rule, word for word): "Signal only a process that this session started. Everything else on this Mac (other terminal tabs, other Claude sessions, browsers, games, other runs) is not yours to stop. Never run `pkill` or `killall`, with any pattern or flags, and never `kill` a pid taken from a listing (`pgrep`, `ps`, `lsof`). Stop your own run by the pid it had when you started it (`kill $!` in the same command, or the literal pid), or with TaskStop for a background task. Give every run a time limit." When the hook refuses a command, do not rephrase it: hand back and say so.
- **No wait loop is left running at a hand-back** (ruling R202): a wait loop has a bound, prints "gave up" when it passes it, and never tests a pattern its own command line holds.
- **Probe processes:** at most eight at once (the owner, 2026-12-14), never more; a run of record carries no `-d`. A unit or integration run is one process. Before any Godot process, check that the probe lock is absent: `/private/tmp/claude-501/-Users-zholobov-src-gd-alchemy-proto/e6fe5d56-2f23-429b-9707-b2c5bddbdd7b/scratchpad/PROBE_OF_RECORD.lock`.
- **Git:** `project.godot` carries a line of the owner's editor and is never staged. Stage by the paths a step names; never `git add -A` or `git add .`; never `git stash`, `git checkout`, `git restore` or `git clean`; never push.
- **The records stay.** Nothing under `tests/perf/liquids/settling/diagnosis/` or `logs/record/` is edited; nothing under `diagnosis/` is run or loaded as project code. The report's text of 2026-12-20 stays as written and gains dated notes.
- **A figure that differs goes to the controller.** A pin, a row or a count that differs from this plan's figure is reported with its log and stops the step; it is not re-pinned in the task (amendment 2, acceptance 2).
- **Commit trailer:**
  ```
  Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>
  Claude-Session: https://claude.ai/code/session_01Mphjp6WuMjWByxDGmy43dV
  ```
- **Tiers** (the owner's rule of 2026-11-22): B1 is a normal task, its implementer and its one reviewer at Opus high; never the max effort; one agent at a time.

## Review Focus

- **A `--boundary` value that is neither `on` nor `off`** (`--boundary=yes`, `--boundary=`). The switch is now three-way, so a mistyped value would silently pick a form. It is refused with one line and exit status 2, as an unknown set is. Checked in Step 7.
- **A PASS that is not the acceptance.** H3, H4 and H5 judge the rows at rest alone, so they pass over a box that never slept. The acceptance is the count in their lines, `21 at rest`. Checked in Step 9.
- **The sink set must not change form by default.** A default run of a sink scene stays bare and gives the record's row; only `--boundary=on` gives it the boundary. Checked in Step 7 on `sink:1`.
- **A bare run of a box must still be the record's.** `--boundary=off` gives `width:16:Oil` the row of `logs/record/` but for its time field, with no `"boundary"` key, so the pump can be shown again. Checked in Step 7.
- **Names that are not boxes.** `width:vessel` is in the width set and takes no boundary from the switch (its form has one); no scene of another set takes one. Pinned by `scenes_width_boxes_relaid` (Step 2).

## What amendment 2 left to the plan, decided here (ruling R277)

1. **The one place that says which scenes take the boundary:** `SettlingScenes.takes_boundary(scene: String) -> bool`, true for the twenty boxes (`width:<w>:<liquid>`, `width:half:<w>`) and for nothing else.
2. **The switch:** the probe's `_boundary_mode: String`, `""` (unset: each set's own form), `"on"` (the sink set as well) or `"off"` (no bare twin takes one). The opening line's suffix is none, `, a boundary a tick` (as today) and `, no boundary`.
3. **The arm:** `tests/perf/liquids/settling/logs/record_width/`.
4. **The record's run is the controller's** (machine time, no agent waiting on it), as in amendment 1's plan. The implementer hands back after Step 8 and is resumed for Steps 10 to 13.
5. **The tests' form was run before this plan was written** (`diagnosis/pump/pincheck/`): twelve substeps by `run_substeps(0, SUBSTEPS)`, then the boundary, to the first tick whose twelve substeps were all skipped. It gives the amendment's pins on the committed tree, and on the two mutant copies the figures Step 5 expects. The two tests add about 30 s to the unit suite (now about 250 s); the box stays amendment 2's, since its pins are the probe's own rows.
6. **"Seen to fail first"** for tests of a behaviour no code change makes: each test is first run on the other's form (Step 3), which is amendment 2's first mutant, and the second is run against the walk's division switched off on a scratch copy (Step 5). On that copy the pair is run alone: the whole suite there meets script errors in the division's own tests and is no valid run.
7. **`scenes_width_boxes_relaid`** (`tests/unit/test_settling_measure.gd`) pins the boxes' caps by hand and is re-derived: C26 changes them.
8. **Two rows of `tests/COVERAGE.md`** are added beside the last liquids rows (the end of the section "6 Reproducibility"); the settling plan's Task 22 places them.

## File map

- `tests/perf/liquids/settling/settling_scenes.gd`: `takes_boundary`, the 90 boxes' cap, the header's forms and its `width` paragraph.
- `tests/perf/liquids/settling/settling_probe.gd`: the three-way switch, the boundary for the boxes, `live_rises`, the header.
- `tests/unit/test_settling_measure.gd`: `scenes_width_boxes_relaid` re-derived.
- `tests/unit/test_liquid_settle_scenes.gd`: `width_box_bare_keeps_lump_at_front`, `width_box_with_boundary_levels_to_wall`, their replay.
- `tests/COVERAGE.md`: two rows.
- `tests/perf/liquids/settling/logs/record_width/`: created by the controller's run (twenty logs, `queue.txt`, the vessel's log copied in, `gates.log`, `rows.md`).
- `tests/perf/liquids/settling/REPORT.md`; `docs/superpowers/specs/2026-11-23-liquid-settling-design.md` (6.11, 10.2, 12 item 2); `docs/superpowers/specs/2026-12-14-liquid-settling-amendment-1-design.md` (8.5).
- Not changed: `src/**`, `settling_gates.gd`, `settling_measure.gd`, `run_arm.sh` (its list already holds the twenty boxes).

---

