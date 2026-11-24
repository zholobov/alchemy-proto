# Brief: spike 4, the sink rate through quiet liquid (verify, then measure the options)

The owner's words, verbatim, on the question below: "first verify with exact tests and only then present me with choice based on exact facts".

You continue in spike 1-3's worktree, `/private/tmp/claude-501/-Users-zholobov-src-gd-alchemy-proto/e6fe5d56-2f23-429b-9707-b2c5bddbdd7b/scratchpad/spike1` (detached at `1eb324e`, the cumulative spike patch applied, no commits). W = `/Users/zholobov/src/gd-alchemy-proto/.superpowers/sdd/2026-11-02-liquids-integer-solver`. Throwaway: no commits, no pushes, no subagents, no edit of the repo at `/Users/zholobov/src/gd-alchemy-proto` except under `W/spike-4/`. Every Godot run under `timeout` and with `< /dev/null`.

## The question

The builder check of `docs/superpowers/specs/2026-11-23-liquid-settling-design.md` (W/settling-design/builder-check.md, question 3) read the laws and said: under spike 3's winner W, a mercury particle in full water cells takes an equal-amount swap in the phase y-even and another in y-odd, two rows a substep, so up to 24 cells a tick, against roughly 0.93 cells a tick under stage 13b today (`twin_mercury_sinks`). No spike log shows it. The controller put two options to the owner:

- **A. Pace the sinking.** A heavier particle passes down through lighter liquid (and a lighter one up through heavier) only at a rate set by data: the two densities and the medium's viscosity.
- **B. Accept fast sorting.** W as built.

The owner wants exact facts before choosing. Your job: establish them.

## Phase 1: verify (always)

Run W (`WIN` of `W/spike-3/tools/variants.sh`) with `SPIKE_SHARE_MIN=1024` (the design's call C1), and V0 (no switches, the tree's laws today), on these scenes. Each scene starts from a pool already at rest (run it to sleep first, then place the tracer), so the sink is through quiet liquid, which is the case in question:

1. `twin_mercury_sinks` itself (`tests/unit/test_liquid_probes.gd:423`, its `_tracer_run`): the same pool and tracer, so the figure is comparable with its pins (first move at substep 22, row 7 at substep 60 under V0).
2. A deep column: one mercury particle of `SPAWN_AMOUNT_Q` placed in the top row of a rested water pool at least 40 rows deep at 96x72.
3. The same with oil and with acid as the medium.
4. A sand grain (sediment) in the rested water pool.
5. Rising: one water particle at the floor of a rested mercury pool; one oil particle at the floor of a rested water pool.
6. A cell's worth of mercury (eight particles of `SPAWN_AMOUNT_Q`) placed as one cell in the top row of the rested water pool.

For each scene and each arm, print exact integers: the tracer's row (and `pos_y`) at every substep for the first 3 ticks, then its row at every tick to the floor (or 200 ticks); the substep and the law (advection, stage 13b, the settle stage's swap, exchange or share) that moved it across each row; ticks from placement to the floor; whether its amount stays whole or is shared out (if shared, the amount per row per tick, since a drop smeared into shares is itself a fact the owner needs).

Then one hand derivation: for the first swap the stage takes on scene 1 under W, the `(dcomp, dgrav)` of that candidate by the design's laws (S6, S7), written out, equal to what the probe prints. That makes phase 1's central claim an exact equality, as the project's tests are.

If W's sink is within a factor of two of V0's on scenes 1, 2 and 4, stop after phase 1: there is no choice to put. Say so.

## Phase 2: measure the options (only if phase 1 shows the fast sink)

Build the pace as a switch in `src/liquids/liq_spike.gd`, as spikes 1-3 built theirs. Requirements on the law:
- Generic, from data only: the densities of the two classes and the medium's `viscosity_ppm`, plus at most one named constant with its reason. No rule keyed to a situation or a substance (the project's "emergent, not rules").
- Integer, order-free (the reversed walk equal), and bit-exact on a GPU in principle (say what it needs: a stored word, a clock, nothing).
- It paces only the passage of one class through another (a swap, an exchange, an exchange share between different classes across a vertical face). It must not slow a one-liquid pool's levelling or its shares within a class.
- Aim the rate at a physical terminal speed: today's stage 13b gives about 0.93 cells a tick for mercury in water, and that is the reference, not a target to hit exactly. Report the rates it gives.
- Try at most three forms. Candidates to consider (your choice, with reasons): a per-particle credit toward a whole cell kept in a reserved word (spike 2's A2 kept a viscosity credit in `W_RESERVED_0`); a clock gate with no stored word; a paced fraction by S12's own form. Keep the one that meets the gates below best, and report the others' figures.

Then run both arms, B = W at 1024 q and A = W at 1024 q with the pace, on:
- phase 1's scenes (the sink and rise rates);
- the two-liquid pours: water poured on mercury (design 9's scenario 2), and mercury poured into a rested water pool (the case where the pace matters most), both at the sandbox's size: ticks to sorted (to a 64th of a cell per column, C3) and to asleep after the stop;
- 16b's 58-scene family and the eight outside scenes: at rest counts, within 50 ticks of the stop, the median wait, sorted counts (strict and to a 64th) — the sets of `run_family.sh`;
- the one-liquid pours (`run_pours.sh`) and the viscosity heap (`run_visc.sh`): to show the pace leaves one-liquid levelling unchanged (equal figures, or say how they differ);
- scenarios 4 and 5 (`run_scn.sh`): the bubble's credited tick and the wash's landing and eroded figures;
- the reversed walk (`run_reverse.sh`) on A.

Per-tick ASCII frames of the mercury-into-water pour under both arms (as `frames_W.txt` of spike 3), for the owner to see what each looks like.

## Persist (the owner's standing instruction: "always persist all results, reports etc")

- Logs under `W/spike-4/logs/`, tools under `W/spike-4/tools/`.
- The cumulative patch: `W/spike-4/spike.diff` (the whole worktree against `1eb324e`, as spike 3's).
- Your report: `W/spike-4/report.md`. If that write is refused, put the whole report in your reply and say so; the controller saves it.

## Report

Lead with a table: scene x arm (V0, B, A) -> cells a tick and ticks to the floor; then the costs table (B against A on every set above). Then the mechanism (which law moves the tracer, the hand derivation), the pace law exactly as built with its constant and reason, what it needs on the GPU, and anything that surprised you. Reply in at most 20 lines: the report's path, the headline figures, and whether phase 2 ran.
