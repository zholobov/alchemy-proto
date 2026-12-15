# Diagnosis brief: why two-liquid pools do not settle as the design says

You are a diagnosis seat. Find root causes, with evidence. Build no fix in the repository.

## Where this fits

Godot 4.6.2, GDScript. An integer particle liquid solver (the "twin", `src/liquids/twin/`) got a new settle stage (stage 14b, `LiqSettle`) wired into its substep in the settling plan's Task 14. Three measuring arms were run over 138 scenes. One-liquid pools now rest. Several two-liquid checks fail. The owner chose to have the causes traced before anything else is built. This seat takes the two-liquid failures; the controller is tracing the others (the eruption, the still column, the sealed box) and you leave those alone.

Read first, in this order:

1. `.superpowers/sdd/2026-11-23-liquid-settling/global-constraints.md` (the plan's context and constraints; the Godot run rules R189 and the wait-loop rule R202 bind you).
2. `docs/superpowers/specs/2026-11-23-liquid-settling-design.md`: sections 6 (the laws S1 to S18), 7, 8 (the calls C1 to C11), 10.1 to 10.3 (scenarios, measures, gates), 12 (risks) and 14.
3. `tests/perf/liquids/settling/REPORT.md` from the heading "The stage wired in: the arms of the settling plan's Task 14" (line 368 on): the arms, the gates side by side, "The decisions of Step 5", "The other risks this task carries", "The size rule in motion", "Lost gates", "Not gates, and to be ruled on with them".
4. `.superpowers/sdd/2026-11-23-liquid-settling/task-14-report.md` (the builder's own account; its open questions 1 to 5).
5. The stage: `src/liquids/twin/stage_settle.gd`, `settle_pair.gd`, `settle_whole.gd`, `settle_share.gd`, `settle_sink.gd`, `settle_potential.gd`, `settle_choice.gd`; then `stage_mass.gd` (R24's line), `stage_buoyancy.gd` (`carried_below`, `supported`), `liquid_twin_solver.gd` (the substep's order and the size rule's line), `stage_merge_split.gd` (`run_sized`).

## The failures you own

The arms: M1 = R24 on, size rule on (the tree's defaults); M2 = R24 off, size on; M3 = R24 on, size off. The switches are `--r24=on|off` and `--size=on|off` on the probe.

| what | scene | M1 | M2 | M3 |
| --- | --- | --- | --- | --- |
| K1 outside | `lay:4:m` (set `outside`) | awake at tick 300, 59 moving, sorted from 288 | awake, 52 moving, 2 037 q unsorted | awake, 67 moving, 37 280 q unsorted |
| H8 | `game:poured` (set `game`) | not at rest at tick 90 nor 240: 110 moving, 6 762 q unsorted | 198 moving | 124 moving |
| H8 layering clause | `game:laid_scaled` | at rest, water in row 69 under mercury in row 68 | met | met |
| interface row (spec 10.1 scenario 2; not a probe gate, but the unit scene `scenario_2_water_poured_on_mercury` asks it) | the family's 47 two-liquid scenes | no interface row in 39 | 16 | 25 |
| K8 sorting time | `pour2:mw` (set `pours2`) | sorted +59 (floor 30) | +26 | +25 |
| K8 sorting time | `pour2:wm` | +29 | +36 | +17 |

Known from the builder's traces (facts read from logs, not explanations):

- `lay:4:m`: no state repeats in 96 substeps; 50 to 60 particles moving; pockets of water stand in the mercury's row 9 and lumps of mercury in row 8; the stage takes exchanges in every substep. Traces: `tests/perf/liquids/settling/logs/traces/lay4m_m1_substeps.log`, `lay4m_m2_substeps.log`.
- `game:poured`: from tick 70 to 239 between 55 and 174 of about 400 particles have a velocity at each tick's end, top speed 6 487 to 43 398 q, the stage takes moves, swaps, shares and exchanges every tick. Trace: `logs/traces/game_poured_m1_ticks.log`. The builder calls it "the game-size form of what `lay:4:m` shows"; that is a reading, not shown.
- `game:laid_scaled`: `logs/traces/game_laid_scaled_m1_end.log` against `game_laid_scaled_m3_end.log`.
- Under M1, where no interface row forms, beads of the denser liquid (a 64th of a cell or more) stand one row above the full row while pockets of the lighter stay in that row, in other columns; every column still reads sorted (K4 holds). The probe's `a1` is the unit scene's twin: under M1 it rests at tick 37 with no interface row, under M2 at tick 31 with the interface at row 9.
- Exchanges with change refused for want of a receiver under M1: 47 314 over the family, 44 994 over the two pours (risk 16).
- In the two-liquid pours the watched particle's pair is "loud" in a quarter to a third of its pair-phases and it moves almost only by unpaced candidates (125 against 2; 11 against 0).
- `pour2:mw` under M1 is re-sorted once more at ticks 227 to 229: ten particles move out of a pool with no velocity.
- Risk 19: arm M3 is the setting of spike 4's arm AX but for three choices the design made after the spike (the sink credit as a motion word, its mean at a merge, S3's order). 50 of 66 scenes differ from AX and nothing was traced to one of the three. The spike's code and figures: `tests/perf/liquids/settling_spikes/` (`README.md` first; `spike-4/spike.diff` is the cumulative throwaway code). The builder's comparison: `.superpowers/sdd/2026-11-23-liquid-settling/task-14-logs/risk19_m3_vs_ax.md`. Under AX the spec's figures were: `lay:4:m` awake too; `pour2` sorted +21 and +22, asleep +91 and +62. A difference from the spike is a lead, not a cause.

Every arm's log of every scene is under `tests/perf/liquids/settling/logs/m1/`, `m2/`, `m3/` (a `SCENE` line, a `ROW` dictionary and tables a scene).

## What to deliver

For each failure above, the root cause as a mechanism:

- the smallest state in which it shows (a few cells, the particles' classes, amounts and velocities as integers), taken from a real scene's trace or built by hand;
- the law that decides it: the file and line, and the spec's law by name (S-number, C-number), with the integers of the decision (the potentials or values compared, which candidate won or was refused and why);
- whether the built code follows the spec there (a defect of the code) or the spec's law itself gives this (a defect of the design), or the gate or scene asks for something the laws were never meant to give;
- an experiment that confirms it: the suspected cause taken away on a scratch copy and the symptom gone, or a hand-built state run through the stage showing the decision. State plainly for each cause whether it is proven by such an experiment, supported by traces only, or a guess.

Say which failures share a cause. If two-liquid churn has more than one cause, rank them by how much of the symptom each explains, with the measurement behind the ranking.

Then, separately and marked as proposals: candidate remedies for each cause, each a generic law on fills, densities, pressures and viscosities (never a rule keyed to a situation, a row, a scene or a substance; integer arithmetic; GDScript), with what it would put at risk (which gates could move, and why). Try a remedy on the scratch copy only if it is cheap, and then report what it did to the failing scene and to one scene that passes today (`a1` or a one-liquid pour), so a cure that breaks something else is seen. Recommend nothing you did not run without saying so.

Do not spend the round on the failures you do not own, on the vessel (`width:vessel` takes hours), or on re-measuring whole arms.

## Rules

- Change nothing in the repository: no edit, no new file outside the two places below, no git command that writes (no commit, stash, checkout, reset, clean, add). The working tree holds uncommitted work of Task 14 and its loss cannot be undone.
- Your scripts and logs go under `.superpowers/sdd/2026-11-23-liquid-settling/diagnosis/two-liquid/` (git-ignored; a script there runs with `godot --path . --headless --script <its path>`). An experiment that needs a changed law runs on a copy of the tree outside the repository: `rsync -a --exclude .git` the repository to `/private/tmp/claude-501/s/920716249564/scratchpad/diag2/tree/`, run `godot --headless --import --path` on the copy, and edit the copy alone. Keep each experiment's diff beside its log in your workspace directory.
- One scene: `nice -n 5 timeout 3600 godot --path . --headless --script tests/perf/liquids/settling/settling_probe.gd -- --set=<set> --scene=<name> [--ticks=<n>] [--r24=on|off] [--size=on|off] < /dev/null > <your log>`. Rough costs on this machine: the `outside` set 2 to 3 minutes, `game` 12 minutes, a `pours2` scene 15 to 35 minutes, the family 20 minutes; cut with `--ticks` and `--scene` wherever a shorter run answers the question.
- At most one Godot process of yours at a time, always under `timeout`, with `< /dev/null`, at `nice -n 5`. The machine is shared: other projects' Godot processes and waiters run on it and are not yours to stop. Stop only processes you started, by pid.
- No run of yours needs `-d`. If you do run under `-d`, it goes through `tests/godot_safe.sh` (also a run you expect to fail), a run it calls INVALID or STOPPED is not a result, and `GODOT_SAFE` is never set by hand.
- A wait loop carries a bound and prints "gave up" when it runs out, and never tests `pgrep -f` or `ps | grep` against a pattern its own command line holds. Before you hand back, no process of yours is still running.
- Dispatch no subagents.
- Keep `diagnosis/two-liquid/notes.md` as you go (a line per finding and per experiment with its log's name), so that a cut-off round loses nothing.

## Hand-back

Write the full report to `.superpowers/sdd/2026-11-23-liquid-settling/diagnosis/two-liquid-report.md`: a cause per failure in the form above, the shared causes, the proposals, what you could not explain, and every script and log by name. Return to the controller only: status (DONE, or what is unexplained), one line per cause with its standing (proven, supported, guess), one line per proposal, and the report's path.
