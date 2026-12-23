# Spike: the film-front pump, three candidate laws and one control, measured

Status: DONE_WITH_CONCERNS (the concerns are at the end).

Brief: `spike-pump-brief.md`. A throwaway spike on scratch copies.
Nothing in the repository was edited, stashed, added or committed. The
only files written are this report and `spike-pump-logs/`. The copies
stay under `/private/tmp/claude-501/s/920716249564/scratchpad/pump/`.
Each statement below is marked **measured** or **inferred**.

## In short

- **V0 reproduces both known figures** (measured). `width:33:Oil` falls
  asleep at 1260 with end hash 2112695692109813350. `width:90:Oil` is
  awake at 2600 and holds the exact cycle of period 45 throughout the
  last 400 ticks.
- **V1, V2a and V2b each put both boxes to sleep** (measured):

  | variant | `width:33:Oil` | `width:90:Oil` |
  |---|---|---|
  | V1 | 286 | 1517 |
  | V2a | 272 | 1474 |
  | V2b | 282 | 1610 |

  In each variant every one of the six scenes sleeps, and the total
  amount at the end equals the total at the start.
- **The fronts end at about the same place** (measured). In the two Oil
  boxes the front still ends as a lone particle short of the wall, but
  further on than under V0: column 32 of 33 (V0: 30), and 82, 83 and 85
  of 90 (V0: 74).
- **Unit suites, 1027 run each** (measured). The base fails 1 test
  (`twin_lone_tracer_pool_rests`).

  | variant | failed | wall time |
  |---|---|---|
  | V1 | 24 | 256 s |
  | V2a | 21 | 269 s |
  | V2b | 25 | 244 s |

  Most failures are replay pins that moved. The hand-derived claims that
  fail are these:
  - V1: `settle_open_grid_edges`, `settle_books`,
    `driver_runs_settle_after_advect`. All three state the phase order
    0, 1, 2, 3 that V1 changes.
  - V2a and V2b: `settle_loud_pair_takes_only_relief`.
  - V2a and V2b: `scenario_1_fill_eleven_sixteenths_rests`. A cell
    stands over a cell at 1 tick's end; the design's condition is 0.
- **Boundary-walk control on V0** (measured). With the tick boundary's
  merge and split walk run at every tick's end, there is no pump in
  either box: `width:33:Oil` falls asleep at 246 and `width:90:Oil` at
  1291. The film reaches the wall in both boxes, and no particle ends
  over `SIZE_MAX_Q` (largest 131 072 q).

## Base, copies, runner

- **The copies.** The base `/private/tmp/claude-501/s/920716249564/scratchpad/g1`
  was copied (`cp -R`) to `.../pump/v0`, `v1`, `v2a` and `v2b`. Each copy
  was imported once (`godot --headless --import --path <copy>`, under
  `timeout 600`, `< /dev/null`; no script error), then edited.
  - For the unit suite, each variant copy was imported again first, as
    the brief asks.
  - The base was neither run nor changed.
- **Trace copies.** Passive trace copies were also made: `v0_t`, `v1_t`,
  `v2a_t`, `v2b_t`. Each is a variant plus print statements that fire
  only while the runner sets an Engine meta flag.
  - Each trace copy ends with the same hash as its variant:
    - 33 boxes: `v1_t` -1969951510523873996, `v2a_t`
      268307540572879653, `v2b_t` -7536787243683313161, `v0_t`
      2112695692109813350.
    - The 90 boxes agree with their variants at every printed tick
      (checked at 500).
  - So the prints change nothing.
- **The runner** is `spike/pump.gd` in each copy, beside a `.gdignore`
  (copied as `spike-pump-logs/pump.gd`). It is `d3plain.gd` extended,
  with the entry guard kept as its first statement.
  - Same laying and same run as `d3plain.gd`: a substep a call,
    `n % 12`, skip on.
  - It adds:
    - the total amount at the start, at every T line and at the end;
    - the nonzero velocities at every T line (every 25 ticks);
    - over the last 400 ticks of the planned run: the state hash after
      every substep, checked against every earlier substep of that
      window (repeats and periods), and the particles whose words
      changed in each substep (the count per substep and the cells they
      ended in);
    - at the end: rows 3 and 4 cell by cell (q, eighths, particle
      count), the film's front, its range and largest step, and the
      largest particle;
    - `--boundary=1`: the boundary walk, run as the probe runs it (see
      the control below).
- **Every run.**
  - Scene runs: no `-d`, under `timeout` (3000 s, or 6600 s for widths
    of 64 and up), `< /dev/null`.
  - The exit status and the count of "SCRIPT ERROR" are written into
    each log by `run_one.sh` and `run_trace*.sh`.
  - Every run exited 0 with no script error.
  - The three unit suites ran under `-d` through
    `/Users/zholobov/src/gd-alchemy-proto/tests/godot_safe.sh`. Its last
    line in all three: "godot_safe: no script error".

## The variants (what was changed; diffs in `spike-pump-logs/diff_*.diff`)

### V1: vertical pairs first

`stage_settle.gd` `run`: `for phase in range(PHASES):` became
`for phase: int in [2, 3, 0, 1]:`. The per-cell lists are still rebuilt
before each phase, and `run_phase` still takes horizontal pairs for
phases under 2. Nothing else changed (`diff_v1.diff`, 12 lines).

### V2a: no relief against a flowing face

**The face word.**
- Faces are indexed as follows (`liquid_state.gd`):
  - `u_index(x, y)` is the face left of cell (x, y) and right of
    (x - 1, y);
  - `v_index(x, y)` is the face above (x, y) and below (x, y - 1).
- Signs (`stage_gradient.gd` header and `_loss`): u is positive
  rightward and v is positive downward. "u rightward out of a
  pressurised left cell and v downward out of a pressurised cell above."
- So for a horizontal pair a = (x, y), b = (x + 1, y), the face word is
  `u[u_index(x + 1, y)]`. For a vertical pair a = (x, y), b = (x, y + 1),
  it is `v[v_index(x, y + 1)]`. Both are positive toward b, so no sign
  change is needed.
- Stage 13 (`stage_g2p.gd`) samples `s.u` and `s.v` after stage 12's
  wall zero. Nothing between stage 13 and the settle stage writes u or v
  (checked by grep: stage 13b buoyancy, stage 14 advect and the settle
  files do not touch them). So the word the pair reads is the word
  stage 13 read this substep. No phase writes it.

**The change** (`settle_pair.gd`, `settle_whole.gd`, `settle_share.gd`):
- `LiqSettlePair` reads `flow`, that one face word, once when the pair
  is formed.
- `against(t)` is true when `flow >= REST_SPEED_Q and t < 0`, or when
  `flow <= -REST_SPEED_Q and t > 0`. Here t is the candidate's net
  amount, positive from a to b.
- In each builder, right after the candidate's `dcomp` is formed, the
  line `if dcomp < 0 and pair.against(<net>): continue` (or `return` in
  `_try`) drops it before it is offered. The net is:
  - moves: t, the particle's whole amount (signed);
  - swaps: `a_i - a_j` (the signed sum of the two transfers);
  - exchange tries: `net`;
  - shares: t.
- Exchange shares and exchanges with change carry a net of 0 by
  construction, so they are against nothing and were left alone.
- Because a refused candidate is never offered, a later builder that
  reads "the best so far leaves compression as it is" sees the best
  without it.
- The pair reads only its two cells and that one word (`diff_v2a.diff`,
  83 lines).

### V2b: nothing against a flowing face

As V2a, but without `dcomp < 0 and` (`diff_v2b.diff`). Most candidates
it refuses beyond V2a's have `dcomp > 0`, which could never be taken
anyway.

### The variants' check (instrumented `width:33:Oil`)

Brief: around tick 300, print for the pair at the front the face word,
the candidates the new clause refuses and the candidate taken.

**Neither V2 variant has a pump at tick 300** (measured). V2a falls
asleep at 272 and V2b at 282 (`trace_v2a_t_300.log` shows no pair line
because the box is asleep). So the check was run over the whole run
instead.
- Logs: `trace2_v2a_t.log`, `trace2_v2b_t.log`, `trace3_v2a_t_w33.log`
  and `trace3_v2b_t_w33.log` (refusals, the candidate taken, and every
  relief taken).
- For V0: `trace_v0_t_300.log` and `trace3_v0_t_w33.log.gz` (gzipped,
  11 MB raw). The V0 trace copy prints what V2a's clause would refuse,
  and refuses nothing.
- All trace logs are under `spike-pump-logs/logs/`.
- The trace copies' diffs against the base are `diff_v*_t.diff`.

**V0 at the pumped face (30, 4) | (31, 4)** (measured):
- At ticks 300 and 301 the face word is 985 every substep. p235's
  velocity after stage 13 is 853 or 854.
- At tick 1258 the face word alternates 985 and 1 020, and p235's
  velocity alternates 655 (blended from rest) and 1 241 (carried).
- Over the whole V0 run, the relief back over the face (MOVE_BA of the
  particle that stage 14 carried over) is taken 11 453 times at that
  face, from tick 174 on. The face word at those takes ranges from 910
  to 1 509, so it is at least `REST_SPEED_Q` toward b every time, and
  V2a's clause sees every one of them.
- Shorter episodes of the same thing at the front as it advanced:

  | face | takes | from tick | face word |
  |---|---|---|---|
  | (18, 4) \| (19, 4) | 106 | 10 | 1 184 to 3 523 |
  | (22, 4) \| (23, 4) | 28 | 37 | 1 031 to 2 185 |
  | (26, 4) \| (27, 4) | 76 | 89 | 664 to 2 129 |

- **The clause does see the pump**: the pumped particle's sample is
  never over the rest speed while the face word is under it.

**V2a** (measured). 43 refusals over the whole run (36 moves, 7 shares,
all with dcomp < 0). They all come at the substep where the front's
floor particle is first carried over a face, at the front as it
advances:

| substeps | pair |
|---|---|
| 113, 114 | (18, 4) \| (19, 4), (19, 4) \| (20, 4) |
| 338, 340 | (21, 4) \| (22, 4) |
| 673, 674 | (24, 4) \| (25, 4) |
| 1011, 1013 | (26, 4) \| (27, 4) |
| 1654 | (29, 4) \| (30, 4) |

- Face words at these refusals: 686 to 1 534.
- In each case, with the move back refused, the over-full floor cell is
  relieved instead in two steps:
  1. a MOVE_AB to the next floor cell, with the flow;
  2. vertical MOVE_BA moves from that floor cell up into the empty
     film cell above it, with the upwelling (face words -756 to -151).

  For example, at substep 673: MOVE_AB (25, 4) to (26, 4), then MOVE_BA
  (25, 4) to (25, 3) and (26, 4) to (26, 3).
- So the film's front advances one or two columns, and no pump forms.
- After substep 1654 there is no refusal at all. At tick 250 the front
  face (32, 4) | (33, 4) reads 749, but no particle there moves (every
  velocity is 0).
- The box falls asleep at 272.

**V2b** (measured). 19 649 refusals, broken down as:

| kind | dcomp < 0 | dcomp = 0 | dcomp > 0 |
|---|---|---|---|
| moves | 61 | 1 393 | 18 171 |
| shares | 9 | 15 | 0 |

The relief sequence at the front is the same as V2a's, at nearly the
same substeps (113, 339, 674, 995, 1428, 2018). The box falls asleep at
282.

**Clause scope (inferred, not measured).** The clause in either form
acts only where a candidate moves amount against the face word, and at
these fronts that is the pump's own return. What the extra refusals of
V2b change elsewhere was not traced. Its hashes differ from V2a's from
tick 25 on.

## Scenes and measures (measured)

Every run below exited 0 with no script error. Live counts at the end
equal those at the start (176 for w16, 363 for w33, 704 for w64, 990
for w90). The total amount at the end equals the start's in every run.

**First tick asleep; the film's front in row 3** (column of width, the
front cell's fill in eighths, its particle count); **the largest step
between neighbouring film cells**:

| scene | V0 | V1 | V2a | V2b |
|---|---|---|---|---|
| `width:33:Oil` | **1260**; front 30/33 (3.09 e, 1 p); step 2002 q | **286**; front 32/33 (2.86 e, 1 p); step 2043 q | **272**; front 32/33 (2.86 e, 1 p); step 2033 q | **282**; front 32/33 (2.86 e, 1 p); step 2002 q |
| `width:90:Oil` | **awake at 2600**; front 74/90 (3.10 e, 1 p); step 2030 q | **1517**; front 82/90 (2.68 e, 1 p); step 2018 q | **1474**; front 83/90 (2.63 e, 1 p); step 2018 q | **1610**; front 85/90 (2.54 e, 1 p); step 2027 q |
| `width:16:Oil` | **63**; front 15/16 (3.10 e, 1 p); step 2043 q | **63**; front 15/16 (3.10 e, 1 p); step 2044 q | **74**; front 16/16 (2.89 e, 1 p); step 2023 q | **74**; front 16/16 (2.89 e, 1 p); step 2004 q |
| `width:33:Water` | **128**; front 33/33 (0.89 e, 1 p); step 421 769 q (an empty column 29 inside the film) | **101**; front 32/33 (2.87 e, 1 p); step 2014 q | **105**; front 33/33 (2.77 e, 2 p); step 1942 q | **107**; front 33/33 (2.77 e, 2 p); step 1941 q |
| `width:64:Oil` | **968**; front 62/64 (2.64 e, 1 p); step 2031 q | **929**; front 61/64 (2.69 e, 1 p); step 2036 q | **854**; front 61/64 (2.69 e, 1 p); step 2009 q | **959**; front 62/64 (2.64 e, 1 p); step 2009 q |
| `width:90:Acid` | **851**; front 86/90 (2.50 e, 1 p); step 2017 q | **866**; front 86/90 (2.50 e, 1 p); step 2016 q | **824**; front 86/90 (2.50 e, 1 p); step 2028 q | **825**; front 86/90 (2.50 e, 1 p); step 2021 q |

**End hashes:**

| scene | V0 | V1 | V2a | V2b |
|---|---|---|---|---|
| `width:33:Oil` | 2112695692109813350 | -1969951510523873996 | 268307540572879653 | -7536787243683313161 |
| `width:90:Oil` | 4815637429314542916 | -4212389955315745020 | 8108792156165237274 | -2940876927017275866 |
| `width:16:Oil` | 1915649483234027728 | -8178029574193869802 | -6898299266406532238 | -3285935943948132401 |
| `width:33:Water` | -7514268025630576658 | 8527256851701231493 | -1277057951610703183 | -4444809474199531225 |
| `width:64:Oil` | -5650593926102586677 | -6323692393710697104 | 2984782566138873726 | 3537790217580168731 |
| `width:90:Acid` | 3266372342422651685 | 7688497081462070651 | -7018182751609089738 | -1912004476098157398 |

**Film thickness (row 3, eighths, least to most over the film's
columns) and the largest particle (q):**

| scene | V0 | V1 | V2a | V2b |
|---|---|---|---|---|
| `width:33:Oil` | 3.09 to 3.53; 422 699 | 2.86 to 3.33; 403 158 | 2.86 to 3.33; 402 981 | 2.86 to 3.33; 403 086 |
| `width:90:Oil` | 3.10 to 4.21; 477 855 | 2.68 to 3.92; 439 255 | 2.63 to 3.88; 434 899 | 2.54 to 3.82; 426 950 |
| `width:16:Oil` | 3.10 to 3.31; 410 258 | 3.10 to 3.31; 413 908 | 2.89 to 3.12; 388 899 | 2.89 to 3.12; 388 959 |
| `width:33:Water` | 0.00 to 3.61; 440 867 | 2.87 to 3.32; 389 609 | 2.77 to 3.24; 380 481 | 2.77 to 3.24; 380 684 |
| `width:64:Oil` | 2.64 to 3.57; 407 538 | 2.69 to 3.61; 417 273 | 2.69 to 3.61; 417 236 | 2.64 to 3.57; 411 523 |
| `width:90:Acid` | 2.50 to 3.79; 411 303 | 2.50 to 3.79; 413 091 | 2.50 to 3.79; 405 021 | 2.50 to 3.79; 422 949 |

**Notes on the tables.**
- Every film is a ramp. Its largest step between neighbours is always
  1 941 to 2 044 q, the dead band's level (`2 * SHARE_MIN_Q - 1`).
  - The one exception is V0's `width:33:Water`. There column 29 of row 3
    is empty and columns 30 to 33 hold 0.89 to 0.92 e each (the
    record's own V0 end).
  - The step at the front itself is the front cell's whole fill, since
    the next cell is empty (the "front cell" figure above).
- Floor row 4 ends at 7.96 e or more in every cell of every run. Its
  largest step between neighbours is at most 2 040 q.
- Cell-by-cell fills of rows 3 and 4 for every run are in
  `spike-pump-logs/summary.md`, along with the nonzero velocities at
  every printed tick and the window lines. Raw lines are in
  `spike-pump-logs/logs/<variant>_w<w>_<liquid>_b<0|1>.log`.
- **Runs that never sleep: only V0's `width:90:Oil`** (measured). Over
  its last 400 ticks (substeps 26 401 to 31 200):
  - every substep from 26 446 on equals the one 45 substeps before it
    (4 755 repeats, the only period seen is 45);
  - every substep stores a particle word: 2 particles in 4 693
    substeps, 1 in 107;
  - every storing particle ends its substep in cell (74, 4).
- Every other run sleeps before its window. Its window holds only the
  sleep's own period-1 repeats, or nothing.

## Per variant: what happened at the front

**V0** (measured, and the record's):
- The pump at the face (30, 4) | (31, 4) in `width:33:Oil` runs from
  tick 174 to 1259. It is preceded by shorter episodes at the front's
  earlier positions (the table above).
- In `width:90:Oil` the cycle at (74, 4) holds over the whole last 400
  ticks, with the period 45 the record gives.

**V1** (measured, `trace3_v1_t_w33.log`; the trace prints every relief
taken, and what V2a's clause would refuse):
- In `width:33:Oil`, V2a's clause would refuse nothing, ever: no
  relief against a flowing face is offered and taken.
- Every relief in the run (14) is a vertical MOVE_BA from a floor cell
  up into the empty film cell above it. They come in pairs at substeps
  113 and 114, 264 and 265, 461 and 462, 714 and 715, 1039 and 1041,
  1466 and 1467, and 2058 and 2059, in columns 19, 21, 23, 25, 27, 29
  and 31.
  - Each moves a particle of 121 000 to 131 000 q, the floor
    particle(s) that stage 14 had carried over into a full floor cell.
  - The face is upwelling: v from -846 to -230.
- **Inferred**: with the vertical phases first, the over-full floor cell
  past the front is relieved upward into the film before the horizontal
  phase can return the particle. So the front advances a column at a
  time, and the pump has no return to repeat.
- `width:90:Oil` (measured, `trace3_v1_t_w90.log`, end hash equal to
  V1's own run). Here too V2a's clause would refuse nothing.
  - There are 21 relief events, each a pair of vertical MOVE_BA from the
    floor up into the film, in columns 41, 43, ..., 81.
  - They come at ticks 14, 28, 45, 67, 92, 121, 155, 193, 236, 283, 335,
    393, 457, 527, 605, 691, 789, 898, 1023, 1167 and 1343.
  - The face words are -846 to -220.
  - So the front advances two columns per event, at a slowing pace,
    until the last event at tick 1343 (column 81, front 82). Nothing
    stores after it, and the box falls asleep at 1517.
  - V0's pump at (74, 4) (from tick 925) never forms: the front passes
    column 74 at tick 789 and 898 by moving up.

**V2a and V2b**: the check above (measured in `width:33:Oil`).

**V2a in `width:90:Oil`** (measured, `trace3_v2a_t_w90.log`, end hash
equal to V2a's own run):
- 147 refusals (moves and shares, all with dcomp < 0, face words 673 to
  1 502), in 32 pair-passes.
- They fall at the ticks of the front's advances: 14, 35, 63, 90, 132,
  185, 230, 297 and 298, 378, 443, 545, 704 and 705, 906, and 1181.
- At each, the same relief sequence as in the 33 box follows: a forward
  MOVE_AB, then vertical moves up into the film. The front reaches
  column 83.
- After tick 1181 there is no refusal and no relief. The box falls
  asleep at 1474.
- V2b's 90 box was not traced.

**What the variants do to the fronts** (measured). In every variant the
Oil fronts still stop short of the wall as a lone particle:

| scene | V0 | V1 | V2a | V2b |
|---|---|---|---|---|
| `width:33:Oil` | 30 | 32 | 32 | 32 |
| `width:64:Oil` | 62 | 61 | 61 | 62 |
| `width:90:Oil` | 74 | 82 | 83 | 85 |

There is no pump at those fronts: each box sleeps. Inferred: each front
stopped where the floor particle under it no longer samples the
upwelling over `REST_SPEED_Q`, not traced in these runs.

## Unit suites (measured)

Each variant copy was imported first (`run_unit.sh`), then:

```
/Users/zholobov/src/gd-alchemy-proto/tests/godot_safe.sh --path <copy> --headless -d --script tests/unit/run_unit_tests.gd
```

| variant | run | passed | failed | wall | wrapper's last line |
|---|---|---|---|---|---|
| base (record) | 1027 | 1026 | 1 | n/a | no script error |
| V1 | 1027 | 1003 | 24 | 256 s | no script error (exit 1) |
| V2a | 1027 | 1006 | 21 | 269 s | no script error (exit 1) |
| V2b | 1027 | 1002 | 25 | 244 s | no script error (exit 1) |

`twin_lone_tracer_pool_rests` fails in all three and in the base, so it
is ignored. Logs: `spike-pump-logs/logs/unit_<v>.log` and
`failnames_<v>.txt`.

Each failing name is classed from its message, with the test's own
comment read where the message alone left it open. **PIN** means a
replay pin moved: a hash, a rest or sleep tick or substep, or a figure
the test's comment says is pinned by replay. **CLAIM** means a
hand-derived claim no longer holds; expected and observed are quoted.

| test | V1 | V2a | V2b | class |
|---|---|---|---|---|
| `scenario_1_fill_eleven_sixteenths_rests` | F | F | F | V1: **PIN**, [asleep from, substeps, hash] [27, 311, -4589759090389596094] became [26, 300, -8043735843076861140], every condition held. V2a and V2b: **CLAIM**, "ticks with a cell over" (the design's "no cell over", the measure's over) expected 0, observed 1 (pins also moved: [27, 305, ..], [26, 297, ..]) |
| `scenario_2_water_poured_on_mercury` | F | F | F | **PIN**: [the twin's water, sorted from, asleep from, substeps, hash] expected [5199189, 30, 40, 429, ..]; V1 [5242880, 31, 39, 415, ..], V2a [5242880, 37, 48, 521, ..], V2b [5242880, 40, 49, 536, ..]. The sorting conditions held |
| `scenario_2_water_laid_on_mercury` | - | - | F | **PIN**: everything as expected but the hash (-1271157183540752830 became 5126706724628163131) |
| `scenario_1_spigot_fill_rests` | F | F | F | **PIN**: hash. V2a: still at 26, asleep from 27, run/skipped 311/277; V2b: still at 26, asleep from 28, 318/270 (expected 27, 28, 317/271) |
| `scenario_4_bubble_to_atmosphere` | F | - | F | **PIN**. V1: SET_ENERGY 23 became 22, the bubble's-cell row [6, 152, 4063449, ..] is absent, and the hash moved (replay figures of the scene). V2b: hash only |
| `scenario_5_stream_washes_sand` | F | F | F | **PIN** (the scene's replay figures and hash). The last two sediment requests [17, 168, 6407], [19, 168, 6407] move to ticks 20 and 22 (V1) or 16 and 18 (V2a), or are gone (V2b: 5 requests, removes 6 became 4); downstream 14 became 15, 11 or 8 |
| `scenario_figures` | F | F | F | **PIN** (figures gathered from the scenario tests). V1: "fill" largest fill 1047893 became 1047979, "bubble" most particles 9 became 8, "wash" 1048575 became 1048576. V2a and V2b: "fill" largest fill 1047893 became **1135957**, which is over a cell by 87 381 q at a hash point, and largest live 108 became 106 |
| `settle_pit_holds_a_cell` | F | - | F | **PIN**: [asleep from, well's fill, fill above, hash] [30, 1048571, 570193, ..] became [31, 1048576, 570532, ..] (V1) and [30, 1048576, 570604, ..] (V2b). "At most a cell, a sixteenth above" held |
| `settle_deep_column_creep_sleeps` | F | F | F | **PIN**: [asleep from, substeps] [14, 149] became [15, 157] (V1), [24, 271] (V2a), [13, 142] (V2b). "Asleep within 60 ticks" held |
| `settle_open_grid_edges` | F | - | - | **CLAIM**: "run() leaving the same words" (as the four phases by hand, in the order 0 to 3) expected true, observed false. run()'s moves b to a expected 1, observed 2 |
| `settle_books` | F | - | - | **CLAIM**: [books kept, books_bad, moves taken, shares taken] expected [true, 0, 3, 2], observed [true, 0, 4, 2] |
| `settle_loud_pair_takes_only_relief` | - | F | F | **CLAIM**: for nine beside one at -16 384 and at -16 383, the best move expected [1, 0, -17179869184, -3940649673949184, 2] (a MOVE_AB relief) with run moves a to b 1 and 4; observed [0, -1, 0, 0, 2] (no candidate) and 0 moves. Inferred, not traced: the test's state has a u word at that face over the rest speed against the relief |
| `driver_runs_settle_after_advect` | F | - | - | **CLAIM** (the comment derives the figures by hand): [.., live particles of cells 39 and 40, steam alive, steam escaped from cell 16] expected [.., 7, 7, 1, 786432], observed [.., 7, 6, 1, 0]. The comment's "before stage 15 the pair (6, 1)\|(7, 1) of gas alone moves one steam particle into (7, 1)" no longer happens first |
| `inputs_spigot_full_cell_hands_nothing` | F | - | - | **PIN** (the comment: tick 1's row is "pinned by replay"): tick 1's row [786432, 262144, 786432, 786432] became [1048576, 0, 1048576, 1048576] |
| `inputs_spigot_held_on_in_the_cauldron` | F | F | F | **PIN**: the first twelve figures held. Tick 12's figure 678500 became 431807 (V1) or 616821 (V2b; V2a kept 678500), plus the delivered total, the largest fill and the last hash. The laws held: off the law 0, misspawned 0, above FRAC_ONE 0 |
| `rest_water_laid_on_mercury_three_ways` | F | - | F | **PIN**: the three runs alike (0 steps differing). The clauses-denied series and the builds [23, 19, 0] became [30, 12, 0] (V1) and [31, 11, 0] (V2b): the rest's timing |
| `rest_stream_washes_sand_three_ways` | F | - | - | **CLAIM** as stated: [the sand that is powder, edge eroded] expected [2097152, 1], observed [2090745, 1] (6 407 q still afloat at the run's end). Inferred: the scene rests later, the same move as `scenario_5`'s last request |
| `rest_trapped_gas_under_a_pool` | F | F | F | **PIN**: alike in all three runs. Builds 13 became 12 (V1) or 11 (V2a, V2b), and the well's [water, energy, room, ..] [1048150, 4798631, 426, ..] became [1047941, 4797672, 635, ..] (V1), [1047966, 4797789, 610, ..] (V2a), [1047882, 4797399, 694, ..] (V2b) |
| `rest_golden_scene_three_ways` | - | F | F | **PIN**: hash 7086510944476677214 became -3026067694336475094 (V2a); alike in the three runs |
| `liquids_golden_hash` | - | F | F | **PIN**: hash; 228 substeps as expected |
| `golden_scene_shape` | - | F | F | **PIN**: [live, FLUID cells] [78, 1] became [80, 1], plus the hash; rates, spigot and rooms as expected |
| `liquids_golden_mirror_every_tick` | - | F | F | **PIN**: the mirror law holds at every point; live at the last 78 became 80, plus the hash |
| `liquids_determinism_twice` | - | F | F | **PIN**: the two runs are equal, 20 different values; the last hash moved |
| `liquids_skip_on_off` | - | F | F | **PIN**: the skip counts [277, 11, 288, 0] and [277, 119, 396, 0] became [288, 0, 288, 0] and [327, 69, 396, 0] (V2a); hashes equal skip on and off |
| `liquids_save_load_mid_run` | - | F | F | **PIN**: save and load agree; the continuation hash moved |
| `liquids_sleep_vacuity` | F | - | - | **PIN**: the rows of ticks whose hash changed with fewer chunks active, [[1, 0], [3, 4], [8, 4]], became [[1, 0], [3, 4], [4, 4], [8, 4]]; the 12 hashes still equal the all-awake run's |
| `twin_bubble_rises` | F | F | F | **PIN**: hash only (every figure as expected) |
| `twin_splash_rests` | F | F | F | **PIN**: rest substep 115 became 119 (V1) or 118 (V2a, V2b), plus the hash, live 336 became 337, above 5 became 1 or 4 |
| `twin_pour_rests` | F | F | F | **PIN**: rest 112 became 153 (V1), 147 (V2a) or 154 (V2b), plus the hash, live and displaced |
| `twin_lone_tracer_pool_rests` | F | F | F | base failure, ignored |
| `tick_order_with_solver` | F | - | - | **PIN** (a replay figure, not a hash): every ordering claim held; the cauldron's cell 28 energy [1527963, 1527963, 1528315, 394] became [1379, 1379, 1379, 53] |
| `tick_light_pile_under_water_rises` | F | - | - | **PIN** (the comment: "every figure of the end and of the rests is a replay pin"): the rests [[1, 43, ..], [4, 43, ..], [4, 45, ..], [5, 45, ..]] became [[1, 45, ..], [2, 45, ..], [3, 43, ..]]; 1 hash change in the quiet 100 ticks (the rest tick, RISE_REST_TICKS = 13, a pin); the end figures moved |
| `tick_light_bed_under_pool_comes_to_rest` | F | F | F | **PIN** (BED_REST_TICKS = 11 is "a replay pin"): hash changes in the quiet 100 ticks 21 (V1), 14 (V2a), 2 (V2b). Also V1: 3 gas requests of 52 428 q where the scene had none; the asserted size claim (no request under 10 quanta) held |

## The control with the boundary walk (V0 only, measured)

**How the walk was run.** The probe runs the boundary on a bare twin
under `--boundary=on` (`settling_probe.gd`, around its line 600):
`solver.apply(LiquidEdits.new(), no_spawns, s.spigot.duplicate(), tick)`
after every tick's twelfth substep. `LiquidTwinSolver.apply` then runs
`LiqCellLists`, `LiqApply`, `LiqCompact`, `LiqSpawn`, `LiqCellLists`,
`LiqMergeSplit` (the mend, the merge and the division of 6.11) and
`LiqCompact`. It wakes the twin only when the walk reshaped something.
The runner does exactly that with `--boundary=1`. Same laying, same
substeps. It took well under an hour of seat time.

| scene | first tick asleep | end hash | live (start) | film front | thickness (e) | largest step | largest particle | over `SIZE_MAX_Q` |
|---|---|---|---|---|---|---|---|---|
| `width:33:Oil` + walk | **246** | -9026395124073475609 | 422 (363) | 33/33 (2.76 e, 4 particles) | 2.76 to 3.24 | 1 998 q | **131 072 q** | 0 |
| `width:90:Oil` + walk | **1291** | -9071139663642443665 | 1 168 (990) | 90/90 (2.32 e, 3 particles) | 2.32 to 3.68 | 2 027 q | **131 072 q** | 0 |

- Totals equal the start's in both.
- No tick's walk lowered the live count (no mend or merge took a
  particle).
- The floor row ends at 8.00 e in every cell in both boxes.
- The window is empty: both boxes sleep before it.
- Nonzero velocities at the printed ticks: 0 at every T line of the 33
  box.

The question it answers (measured): **with no particle allowed to stay
over a quarter of a cell, neither box pumps**. Both films reach the
wall, so no front stands short of it. Inferred, not traced: once the
size rule divides the front's particle (404 742 q in V0's 33 box), a
half can cross into the empty cell beside it, so the film spreads to
the wall. The pump needs a front short of the wall (diagnosis 3), so it
never forms.

## What was not established

- **V2b's `width:90:Oil` was not traced.** V1's and V2a's were (above).
- **Why the fronts stop where they do** under the variants (32 of 33,
  61 to 62 of 64, 82 to 85 of 90), and why no floor particle is pumped
  there. Not traced.
- **V2b's extra refusals** (1 393 moves and 15 shares with dcomp = 0)
  and their effect on the other scenes and the unit failures. Not
  traced.
- **Why V2a and V2b leave a cell over a cell at one tick's end** in
  `scenario_1_fill_eleven_sixteenths_rests`, and **why the "fill" figure
  reaches 1 135 957 q** in `scenario_figures`. Not traced. Inferred: a
  relief refused against a flowing face leaves a cell over for that
  substep or tick, which is what the clause does by construction.
- **`settle_loud_pair_takes_only_relief`**: that its state holds a
  face word over the rest speed is inferred from the clause; the word
  was not printed.
- **The boundary control's mechanism** (a half crossing into the empty
  cell) is inferred; no trace was run with the walk on.
- **The GPU path was not touched.** The variants change only the twin.
  None of the 1027 tests' failures above is a parity test, though,
  which does not prove the parity tests compare the settle stage.

## Processes

- Processes stopped: **none**. No `kill`, `pkill` or `killall` was run.
  Every Godot run ended by itself, all exiting 0 (unit suites: exit 1
  with "no script error"). No `timeout` fired. The wrapper
  `godot_safe.sh` ends its own `tail` at each run's end, as it always
  does; that is the wrapper's own child, not a signal from this seat.
- **Concern: from about 13:16 to 13:19, seven Godot processes of mine
  ran at once**, against the brief's limit of six. Two trace runs were
  started while the queue still had five runs going; the queue's limit
  file only gated new launches. It went back to six when the first
  trace ended (about 13:19). Nothing was stopped to fix it.
- Wait loops: the queue (`queue.sh`) waits on its own children with a
  bounded slot wait ("gave up" after 2 400 polls; never hit). No
  `pgrep` or `ps` pattern was used. At hand-back no run or loop of mine
  is left running: the last two trace runs ended at about 13:52, exit 0.
