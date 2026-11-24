# Spike 1: discrete pair settling on the twin (THROWAWAY)

You are running a throwaway experiment for the liquids solver of a Godot 4.6.2 / GDScript
project ("Alchemy Prototype", repo `/Users/zholobov/src/gd-alchemy-proto`, branch
`feature/liquids` at `1eb324e`). The owner approved one design direction for the
"settling redesign" and asked for this spike to find out, cheaply, whether it works
before a design document is written. Nothing you write is kept in the product: you
report figures and the reasons behind them, and hand back your patch as a file.

W = `/Users/zholobov/src/gd-alchemy-proto/.superpowers/sdd/2026-11-02-liquids-integer-solver`
(the plan's git-ignored workspace). Your files go in `W/spike-1/`.

## The problem (read before anything else)

1. `W/playtest-1/` holds the owner's playtest investigation: `pour_probe.gd` (the sandbox's
   96x72 bowl with the CPU twin attached, the spigot pouring one liquid) and its logs. Read
   `mercury_60_300.log` and `mercury_nopit.log` at least. Root cause found there: a fast
   stream packs floor cells far over a cell (the bowl's single lowest cell, (48, 70), ends with
   71 particles = 5.5 cells), the wall test parks those particles on the floor edge at zero
   velocity; stage 7's density correction relieves the over-full cell through its top face,
   and stage 13's bilinear sample gives a particle lying on the floor edge ~1/65536 of that
   face's velocity, which the rest rule zeroes; so the surplus never leaves, and the
   over-full cell's correction keeps blowing out the cell above (an empty cell under the
   surface) and stirs the pool for ever (~300 of 720 particles moving 24 s after the pour).
   Water does the same. With the pit walled off the pool sleeps, but as 55 cells of
   mercury squeezed into the 23-cell bottom row (rest in a wrong state).
2. `tests/perf/liquids/poured_pools/README.md` (read it all): plan Task 16b's study of why
   poured two-liquid pools never rest. Three pumps (M1 hunting in the 2 percent band, M2 the
   hole pump, M3 the vent), and 21 candidate laws K1..K21 tried as add-ons to stages 7, 13b
   and 14, none of which rests AND sorts poured pools. Its conclusion: those stages act
   through fields every particle within reach reads in the same substep, so a move the state
   calls for by one particle is made by two or three; "a cure needs each face to pass at most
   what the state calls for ... choosing which particle moves". `step-3-traces.md` has the
   traces if you need them. Do NOT retry K1..K21 as add-ons: that road is measured.
3. The design: `docs/superpowers/specs/2026-11-02-liquids-design.md`, sections 6.1 (substep
   order, lines 111-134), 6.4 (rest and sleeping) and 6.6 (buoyancy, the support rule).
   The twin's driver is `src/liquids/twin/liquid_twin_solver.gd` (`_run_substep`, line 388);
   stages are `src/liquids/twin/stage_*.gd`, constants `src/liquids/liquid_constants.gd`,
   state `src/liquids/twin/liquid_state.gd` (look up how a stage marks the changed flag
   `s.changed[s.flag]` and how particle words are read and written).

## The law under test

A new twin stage, "settle", that moves whole particles between neighbouring cells by
discrete descent of one potential, run on disjoint pairs of cells so its result cannot
depend on processing order (the GPU must later get the same answer in any thread order;
you write no GLSL, but keep the stage order-free by construction and say what a shader
would need).

- **Pairs.** Four phases: horizontal pairs (x even, x+1), horizontal (x odd, x+1), vertical
  (y even, y+1), vertical (y odd, y+1). In a phase every open cell is in at most one pair;
  a pair with a wall cell or off the grid is skipped. A pair's decisions read only its two
  cells' particles. Start with all four phases every substep, rebuilding the per-cell lists
  (`LiqCellLists.run(s)`, which the driver already runs at the top of each substep) after
  advection and between phases; a variant runs one phase per substep, rotating.
- **Potential** of one cell (row y, y grows downward, grid height H, cell height 1): its
  contents stacked densest first (a cell's fill per density class, from its particles'
  amounts; gas and sediment by their `density_q` like liquids), layer k of density rho_k
  from height b_k to b_k + f_k inside the cell (fills in cell units, b_0 = 0); gravity term
  `g * rho_k * (h_base * f_k + ((b_k + f_k)^2 - b_k^2) / 2)` with `h_base = H - 1 - y`; plus a
  compression term on `e = max(0, fill_all - 1)`, `e^2`, compared FIRST (lexicographic:
  a move that lowers the summed compression of the pair always beats gravity; among equal
  compression the gravity term decides). The convex `f^2 / 2` term is what levels a part-filled
  surface row; the stacking is what sorts; the compression term is what relieves a crowded
  cell wherever its particles lie.
- **Moves.** Per pair, repeatedly take the single candidate that lowers the pair's potential
  most, strictly: move one particle from one cell to the other, or swap one particle of
  each cell; stop when none lowers it, or after a cap (start at 32 moves a pair a pass).
  Candidates enumerated in a fixed order (list order), ties to the first. A moved particle's
  new position: its mirror across the shared face (so it stays the same distance from the
  face, inside the other cell); a swap exchanges the two particles' positions. Velocity and
  carry: kept (variant: the axis across the face zeroed). Set the changed flag whenever
  anything moves.
- **Integers.** Use integers throughout (GDScript ints are 64-bit): choose scales so no
  product passes 2^62 (e.g. fills at 2^12 a cell and densities shifted down), and assert it.
  Exactness of the decision only has to be deterministic; record the scales you chose.

## Variants to run, in this order

- **V0** baseline: the laws in the tree (reference figures for every scene).
- **V1** settle stage after stage 14 (`LiqAdvect`), before stage 15; stage 7's density
  correction off (divergence only; both the push and the R26 pull); stage 13b unchanged.
- **V2** V1 with stage 13b off (sorting by the settle stage's swaps alone).
- **V3+** your own iterations from what V1 and V2 show (e.g. one phase a substep, the
  moved axis' velocity zeroed, a minimum gain before a move, the correction kept on one side,
  the stage placed elsewhere). At most four of these; each recorded with its reason. Stop
  early if a variant passes the goal below.

## Scenes and measures

1. **The playtest pour**, both liquids: `godot --path <worktree> --headless --script
   W/playtest-1/pour_probe.gd -- Mercury 60 200 20 0` (and `Water`). About 2.4 s a tick at
   baseline, so a 200-tick run takes ~8-10 min: run it with Bash `run_in_background` and wait
   for it (Monitor with an until-loop on the output file, or bounded waits), never with
   a foreground timeout it would exceed. Measures (the probe prints most): tick the solver
   falls asleep (`solver._asleep` true and stays), moving count after the pour stops, the
   fullest cell and cells over 1.25, holes under drawn liquid, the pit's fill, the top row's
   fills (flat = every cell of the top part-filled row within one particle's amount of each
   other), and the map.
2. **Task 16b's family of 58 scenes**: the probes and scenes live in
   `tests/perf/liquids/poured_pools/laws-and-probes.diff` (new files `tests/probes/*.gd`,
   `src/liquids/liq_knobs.gd`; the patch is against `d3df064` and its edits to the twin's
   stages will NOT apply to `1eb324e`: take only the new files, e.g. with `git apply
   --include='tests/probes/*' --include='src/liquids/liq_knobs.gd'`, and make them run on
   the tree; the knob set "0" means the laws in force). `c3.gd` prints each scene's
   criteria ("rest" and "every criterion met", see its header and the README's "How to
   rerun"). Run the whole family on V0 first to confirm you reproduce the README's figures
   under the laws now in the tree, then on each variant.
3. For every variant also note the motion while the stream runs and right after it stops
   (moving count and top speed over time against V0), so the owner can see whether the
   feel changed (over-damped or teleporting would show here), and the books: per-substance
   amount totals must be identical before and after the settle stage (it only moves
   particles).

**Goal (a variant "passes"):** on both playtest pours and on the 58 scenes: the solver falls
asleep within 50 ticks of the spigot stopping, no cell over one cell by more than one
particle's amount, no hole under the surface, the top part-filled row flat within one
particle, heavier liquid under lighter in every column, books unchanged. Report how close
each variant gets, by class of scene (one-liquid fills, step 1's two-liquid scenes, the
generated pours, the partial-top-layer class the README says nothing cured).

## Rules

- Work ONLY in a throwaway git worktree:
  `git -C /Users/zholobov/src/gd-alchemy-proto worktree add --detach
  /private/tmp/claude-501/-Users-zholobov-src-gd-alchemy-proto/e6fe5d56-2f23-429b-9707-b2c5bddbdd7b/scratchpad/spike1 1eb324e`,
  then `godot --headless --import --path <worktree>`. Never edit, commit or check out
  anything in `/Users/zholobov/src/gd-alchemy-proto` itself (except writing your files under
  `W/spike-1/`) or in `/Users/zholobov/src/gd-alchemy-proto-manual`. Make no commits anywhere,
  push nothing. Leave the worktree in place at the end (the controller removes it).
- No subagents. No GLSL. No unit tests required (it is a spike); do not run the unit suite.
- Godot hazards: a parse error or failed assert under `-d` hangs headless, so run probes
  without `-d`, always under `timeout` and with `< /dev/null`; a script run with `--script`
  from outside the project cannot alias a global class with `const X := SomeClass`; zsh
  fails on unmatched globs (quote them). Other projects' Godot processes run on this machine:
  kill only processes you started.
- Never use `@warning_ignore`. Substance data (`.tres`) unchanged.

## Deliverables

- `W/spike-1/report.md`: per variant, the law as built (exact enough to rebuild), the
  figures per scene and per class against V0, the motion comparison, what failed and the
  mechanism you traced for it (substep traces where a scene does not rest), the integer
  scales, what a GLSL version would need (per-substep lists, pair threads, word sizes), and
  your verdict: does discrete pair settling make poured pools rest in a right state, and
  what would the design have to add. Plain prose, figures as figures.
- `W/spike-1/spike.diff`: `git -C <worktree> diff` of your final state (and one per variant
  if they differ in more than switches), and the raw logs under `W/spike-1/logs/`.
- Your reply to the controller: at most 15 lines: the verdict, the best variant, its key
  figures against V0, and any concern.
