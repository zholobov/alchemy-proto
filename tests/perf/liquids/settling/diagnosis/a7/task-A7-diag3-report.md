# Task A7, diagnosis 3: boxes that hold still and never sleep

Seat: diagnosis only. No file in the repository was edited outside this
report and its log directory; no git command that writes was run. The
tree is the snapshot `e0e41749` (`git archive` into
`/private/tmp/claude-501/s/920716249564/scratchpad/a7diag3/t`), and an
instrumented copy of it (`.../a7diag3/ti`) made by
`task-A7-diag3-logs/instrument3.py` (diff: `instrumentation3.diff`).
Scripts and logs: `task-A7-diag3-logs/` (named `logs/...` below).

The instrumentation is passive: `LiquidState.set_particle` counts every
store of a motion word that differs, by the stage that made it (the
settle stage by the candidate kind it applied, or `Settle:finish` for the
sink pace's credit stores) and by word, and lists them when tracing; the
Jacobi sweep counts its flips (`out != cur`) and their largest size. No
value is changed. Check: `width:16:Oil` run by `logs/d3.gd` on the
instrumented copy ends with the record's first sleep (63), hash
(1915649483234027728) and taken counts ([0, 61, 86, 0, 0, 9989, 0, 0]),
field for field (`logs/d3_16oil_test.log`, under the wrapper with `-d`:
no script error).

The driver `logs/d3.gd` runs a box exactly as `settling_probe.gd`'s
`_run_twin` runs a FORM_TWIN scene: a bare twin, one substep a call
(`run_substeps(n % 12, 1)`), skip on, a tally handed in, and **no tick
boundary**: the width boxes are FORM_TWIN and the probe gives a bare
twin a boundary only in the sink set under `--boundary=on`. So the size
rule (mend, merge, split) never runs in these scenes; the brief's
question on it has the answer "nothing: it is not called".

## Summary

| scene | measured class | what stores at the end | sleeps |
|---|---|---|---|
| `width:64:Oil` | converging (the share tail, risk 2) | S10's paced shares (S12) along row 3, every one a strict descent, until S11's band | **tick 968** (cap 800) |
| `width:90:Acid` | converging (the same) | the same | **tick 851** (cap 800) |
| `width:90:Oil` | **cycling**: the share tail ends at about tick 1 140, then the pump of `width:33:Oil` at its front, which at tick 1 575 falls into an exact cycle of 45 substeps | two floor particles pumped over the face (74, 4) \| (75, 4) and put back, every substep | **never**: run to 2 400, the state at substep n equals the state at n - 45 for every n from 18 947 to 28 800 |
| `width:33:Oil` | a creep, not a cycle | one floor particle pumped over a face and back every second substep (stage 13's push from S22's pressing film, stage 14's crossing, S9's relief to the mirror), its y velocity never rested | **tick 1260** (cap 400) |
| `sink:oil_in_water` | still rising at S18's pace, never stopped | the sink credits (S18's "Awake") | arrives substep 2 481 (tick 207), **asleep tick 208** (cap 200) |

Four of the five hold no cycle: in their runs the hash of every
substep that ran is new until the pool sleeps (the only repeat is the
sleep's own, period 1), and each sleeps when run on; each was cut by its
set's cap. `width:90:Oil` does hold one, and it is not the pressure
solve's 2-cycle of diagnosis 1 (whose signature, the same cells flipping
40 times a substep with no particle store, is seen in none of the five:
here every substep stores particle words): it is the floor pump of
`width:33:Oil` with its y creep gone, a cycle of two particles' x
positions, velocities and carries and of the pressure, of period 45
substeps (the hash at a tick's end repeats every 15 ticks, 180
substeps, the least multiple of 45 and 12). The size rule
plays no part in the four boxes: they are FORM_TWIN scenes and no tick
boundary runs in them.

## `width:33:Oil`: a slow creep, not a cycle; sleeps at tick 1260

**Answer.** The film is finished by tick 250 (no share after it; its
profile at 410 equals the one at 1262 quantum for quantum). What keeps
the box awake from 250 to 1259 is one floor particle (p235, 149 795 q, in
floor cell (30, 4), just under the film's last column) pumped across the
face to (31, 4) and back every second substep: stage 13 gives it an x
velocity of 655 to 1 636 toward the column with no film, stage 14 carries
it over the face, and the settle stage's relief (a MOVE_BA with dcomp < 0:
(31, 4) is then over a cell) puts it back at its mirror and seats x only.
Its y velocity (-20 to -43) is never seated and never rested (the rest
rule needs both axes under `REST_SPEED_Q`, and x is over it at every
stage 13), so the particle creeps up its cell by 20 to 43 q a tick; no
state comes round again. When it has risen 28 671 q its x sample from
rest falls to 655, the rest rule zeroes both axes (substep 15 102), and
the pool sleeps at tick 1260 (first tick asleep), with the record's
measure field for field what it was at 400 but for that particle.

### Runs (measured)

- `logs/d3_33oil.log`: `width:33:Oil` from its start to 1600 ticks or
  sleep (`d3.gd --scene=width:33:Oil --ticks=1600 --trace_from=400
  --trace_to=401 --save_at=400`), no `-d`, under `timeout 7200`, exit 0,
  no script error. It ends `END first_sleep 1260 taken [0, 92, 11700, 0,
  0, 73206, 0, 0] reps 1 hash 2112695692109813350`. The one REP is the
  sleep (period 1). At tick 400 the row's figures are the record's
  (`moving 1 nonzero 1`, reached 30/33, above_max 8, largest 422 699).
- Stores by tick (T lines every 25): shares only stop at tick 250 (the
  last T line with `Settle:SHARE` is 225: 538 stores). From 250 to 1250
  every tick has exactly: `LiqG2p/2` (vel_x) 12, `LiqAdvect/0,1,12,13`
  (both positions and carries) 12 each, `Settle:MOVE_BA/0,2,12` 6 or 12;
  `LiqG2p/3` (vel_y) 0 to 12; Jacobi flips 0 in most ticks and 216 to
  343 (largest 27 to 46, cells (28..33, 4), the floor row's right end) in
  stretches where the crossing alternates. Nothing else stores.
- `logs/d3_33oil_end.log`: the same scene loaded from the tick-400 save,
  run to 1300 with p235 watched every 10 ticks and ticks 1248 to 1261
  traced; it reproduces the first run's hashes (tick 450:
  6958885489041084200 in both) and its end (first sleep 1260, hash
  2112695692109813350). p235 by tick (pos_x, pos_y, vel_y): 410
  (2 031 615, 301 510, -20), 650 (.., 295 784, -41), 850 (.., 289 290,
  -30), 1240 (2 031 613, 273 829, -43; vel_x 665 at the tick's end),
  1258 (2 031 605, 273 061, -42; vel_x 655), 1259 (2 031 523, 273 043,
  0, 0). pos_x stays within 120 q of the face x = 31 * 65 536 = 2 031 616
  the whole time.
- One round of the pump, tick 1258 (substeps 15 097 and 15 098, traced):

```
15097 LiqG2p p235 vel_x 655 -> 1240, vel_y -42 -> -43
      LiqAdvect pos_x 2031605 -> 2031708 (over the face into (31,4)), pos_y 273061 -> 273057
      cand MOVE_BA a(30,4) b(31,4) i 235 dcomp -142078859840 dgrav -580405462549170
      Settle:MOVE_BA pos_x 2031708 -> 2031523 (the mirror), vel_x 1240 -> 0, carry_x 11 -> 0
15098 LiqG2p p235 vel_x 0 -> 655, vel_y -43 -> -42
      LiqAdvect pos_x 2031523 -> 2031577 (stays in (30,4)), pos_y 273057 -> 273054
```
  and the end: substep 15 101 crosses and is put back as before; at 15
  102 the only store is `LiqG2p p235 vel_y -43 -> 0` (the rest rule: the
  blend from vel_x 0 is under 655 on both axes, both set 0); 15 103
  stores nothing but one Jacobi flip; 15 104 is asleep.
- The film (PROF lines of `d3_33oil_end.log`, each column's amount in
  row 3 in units of 1024 q): `451 449 447 ... 397 395 0 0 0` at 410, 1000
  and 1262 alike: a ramp of 2 units (about 2 047 q, the dead band's
  level) a column over columns 1 to 30, and columns 31 to 33 empty. The
  floor row under 31 to 33 holds 1 021, 1 019 and 1 018 units.

### Clauses (the statements, and what is inferred)

- The push: `stage_g2p.gd` (stage 13, liquids 6.1, with the rest rule of
  6.4 and S20's field-at-rest blend) samples the face field between
  (30, 4) and (31, 4); measured, the blend from 0 gives 655 to 1 636 q a
  tick toward (31, 4). Inferred, not traced in the solve: the floor row
  carries the film's weight in `p` under columns 1 to 30 and none under
  31 to 33, so the projected face field there points right (the Jacobi
  flips are in cells (28..33, 4) only).
- The crossing: `stage_advect.gd` (stage 14) moves p235 by its step, 73
  to 136 q, over the face.
- The return: `stage_settle.gd` `apply` -> `LiqSettlePair.cross` (S9's
  whole move, "lands at its mirror across the shared face, seated"), the
  candidate a MOVE_BA with dcomp < 0, i.e. relief of S6's compression
  term (cell (31, 4) is over a cell with p235 in it); `_seat` zeroes only
  the velocity and carry across the face (S9: x in a horizontal pair).
  The mirror puts p235 back as deep inside (30, 4) as it had gone past
  the face, so the next push carries it over again.
- What keeps it moving in y: the rest rule (liquids 6.4, in
  `stage_g2p.gd`) zeroes a particle only when both axes are under
  `REST_SPEED_Q` = 655, and x is over it at every G2P while the pump
  runs; S9 seats x and not y. So the field's small vertical sample (-20
  to -43) is kept and integrated, and the particle rises.
- Why it stops: inferred from the watch, not traced inside stage 13:
  as p235 rises in its cell its u sample takes less of the floor row's
  face and more of row 3's, and at pos_y about 273 050 the blend from 0
  first falls to 655 or under.
- Why the film's front stays at column 30: measured at tick 400
  (`logs/dcells.gd`, `logs/dcells_33oil_400.log`, the tick-400 save
  listed cell by cell), cell (30, 3) holds one particle, p238 of 404 742
  q, and (31, 3) to (33, 3) hold none; the floor cell (31, 4) holds
  1 045 621 q in 8 particles, so p235's 149 795 q put it over a cell.
  (29, 3) holds two particles, the cells left of it one each. A share needs the key in both cells (S10)
  and a whole move of the cell's only particle into an empty cell at its
  level changes the potential by 0 (6.10, "a lone particle beside an
  empty cell ... gains nothing"). So the front is a lone particle of 0.38
  of a cell, and the box keeps the film's step there. Inferred: no tick
  boundary runs in a FORM_TWIN box, so nothing divides that particle
  (the size rule would halve anything over `SIZE_MAX_Q`, and a half could
  then cross); in the record 8 particles of this box are over
  `SIZE_MAX_Q`.

Nothing in this scene repeats a state: the hash at every substep that
ran is new (REP count 1, the sleep). It is a creep with a definite end,
not a cycle and not the pressure solve's 2-cycle (the Jacobi flips stop
in most ticks and the flag is set by particle stores in every substep).

### Since which law, and the law that drives it (measured)

`logs/d3plain.gd` lays the box as `SettlingScenes._width_box` does at
e0e4174 and runs it as the probe does, uninstrumented, so that it runs
on older snapshots (`git archive <hash>`, imported, the script put in
`diag/`). On e0e4174 it gives the instrumented run's hashes at 100, 200
and 300 (`logs/plain_t_33oil.log`). `width:33:Oil` (w 33, oil, 3
eighths), each run no `-d`, under `timeout`, exit 0, no script error:

| tree | laws | first tick asleep | end hash |
|---|---|---|---|
| `65e9fc6` (after A1) | the settle stage wired, no amendment law | **68** | 5597783116351251901 |
| `43c6e87` (after A3) | + S19, S20 | **67** | -2261117310734043060 |
| `f2d2e90` (after A4) | + S21, S22, S24 | **1260** (the pump; hashes equal e0e4174's at every 50th tick) | 2112695692109813350 |
| `e0e4174` (the record's) | + S25 and A5 to A7 | **1260** | 2112695692109813350 |
| `e0e4174` with S22's `air_pressure` returning 0 (`logs/variant_s22_off.diff`) | all but S22 | **67** | -2261117310734043060 (= `43c6e87`'s) |

Logs: `plain_65_33oil.log`, `plain_43_33oil.log`, `plain_f2_33oil.log`,
`plain_nos22_33oil.log`, `plain_nos22_33oil_prof.log`.

So the clause that makes the push is **S22** (amendment 1, 5.3: "A
borne `AIR` cell with liquid at rest is not empty space";
`stage_density.gd` `air_pressure`, read by `stage_jacobi.gd` `terms` and
`stage_gradient.gd` as the AIR side's pressure): the film's row-3 cells
are `AIR` (under half a cell), borne by the `FLUID` floor, and press on
it with `p_a`; columns 31 to 33 hold no film and press with 0, so the
floor row's pressure steps down at the face (30, 4) | (31, 4). With S22
off and everything else as recorded the run is hash for hash the A3
tree's. S24 and S25 change nothing in this box (one liquid; the box has
one `FLUID` row, so no vertical face between two `FLUID` cells); the
A4 tree equals e0e4174 at every printed tick.

S22 also changes how far the film goes. Without it (the PROF lines of
`plain_nos22_33oil_prof.log`) the film's front stops at column 27, a
lone particle (count 1 in that cell), the ramp 495 down to 445 units,
level by tick 50, asleep at 67; with it the front reaches column 30 and
the ramp's shares run to about tick 250, before the pump's 1 000 ticks.

## `width:64:Oil`: converging, the diffusion tail; sleeps at tick 968

**Answer.** From tick 750 on only the film's shares in row 3 store
(before that, shares with short episodes of 2 to 4 moving particles),
every one a strict descent left to right down a smooth ramp, and the
pool sleeps at tick 968 (first tick asleep; the last substep that ran
was 11 596). The record's cap of 800 ticks cut it 168 ticks short. No
state repeats. This is the design's risk 2, the diffusion tail of a wide
pool, at oil's pace (S12, 3/14).

### Runs (measured)

- `logs/d3_64oil.log`: `width:64:Oil` from its start (`d3.gd
  --scene=width:64:Oil --ticks=1600 --trace_from=800 --trace_to=801
  --save_at=800`), no `-d`, `timeout 7200`, exit 0, no script error. At
  tick 800 the hash is the record's, 4962606423909391308 (the
  instrumentation is passive over 9 600 substeps). It ends `END
  first_sleep 968 taken [0, 114, 401, 0, 0, 531141, 0, 0] reps 1 hash
  -5650593926102586677`; the one REP is the sleep.
- Stores by tick: from tick 25 on, every T line shows `Settle:SHARE/6`
  (amounts only) 750 to 1 390 stores a tick, with short episodes (ticks
  75, 125, 275, 325, 450, 550, 725) of 2 to 4 particles with velocity
  (stage 13 and 14 stores), each gone by the next T line, and Jacobi
  flips of largest 2 to 6 (45 in the episodes). From tick 750 to 950
  nothing but shares (1 086 to 1 290 a tick), Jacobi largest 2 or 3.
  The front: columns reached 29 at tick 1, 33 at 25, 41 at 75, 48 at
  225, 53 at 350, 58 at 575, 62 at 750 and to the end.
- The shares at tick 800 (the trace, substep 9 601): every share in
  phase 0 passes left to right, a(x, 3) to b(x + 1, 3) for x from 9 to
  58, amounts 239 q at the left (the least a paced share above the band
  gives: an optimum of about 1 116 q, 3/14 of it) rising to 621 q at
  x = 44 and falling to 223 q at x = 58; every dcomp 0 and every dgrav
  negative. So the film is a ramp draining toward the right end, and the
  left end is already at the band.

- `logs/d3_64oil_prof.log`: the same scene loaded from the tick-800
  save, 200 ticks, a PROF line every 10 (row 3's amount by column in
  units of 1 024 q; `sq` the sum of squares of the row-3 and floor-row
  amounts, which is the potential's gravity term up to constants while
  only horizontal transfers run), ticks 965 and 966 traced. It reproduces
  the first sleep (968) and the end hash. Row 3's total stands at
  25 209 439 q throughout (no vertical transfer); 62 columns hold oil;
  `sq` falls at every line and never rises:

| tick | row 3, column 1 (units) | column 62 | sq - its final value |
|---|---|---|---|
| 810 | 479 | 296 | 145 747 626 558 |
| 850 | 472 | 313 | 87 971 089 110 |
| 900 | 464 | 327 | 38 923 969 722 |
| 950 | 458 | 335 | 7 024 150 518 |
| 966 | 456 | 337 | 14 455 696 |
| 967 to 970 | 456 | 337 | 0 |

  The end profile is a straight ramp of 2 units a column, 456 down to
  337 over columns 1 to 62 (each step under 2 048 q: S11's band reached in
  every pair), columns 63 and 64 empty in row 3 (a lone particle at the
  front again, as in the 33 box), the floor row 1 023 or 1 024 units but
  1 021 and 1 019 under the two empty columns.
- The end, traced: the share stores a substep fall by 8 a substep, 90,
  82, 74, ..., 10, 2 (substeps 11 584 to 11 595: the pairs drop under the
  band one after another down the ramp); 11 596 stores nothing but three
  Jacobi flips of 2 (the solve following the last share); 11 597 is
  asleep.

### Inferred

- Converging, not cycling: every substep after tick 750 stores amounts
  by shares alone, every share is a strict descent of one potential
  that only those shares change (6.10, "Descent ends": with no cell over
  a cell and no velocity, the stage alone cannot cycle), the measured
  `sq` falls monotonically, and the hash never repeats. The Jacobi's
  flips are the solve following the shares' changes of weight (largest
  2 or 3) and stop with them; no pressure 2-cycle forms (the floor and
  the film are two rows: diag 1 found the lock needs about five).
- The clause that makes the stores is S10's share with S12's pace in
  phase 0 and 1 pairs of row 3 (`LiqSettleShare.shares` and `take`,
  `stage_settle.gd` `apply`), and the clause that ends them is S11's
  band. The time is set by the pace: a paced share passes 3/14 of the
  optimum, the optimum being half the difference, so the row relaxes as
  a diffusion with about 3/28 of a cell's difference passed per pair a
  substep; the end is a ramp at the band's slope.
- The record's 800-tick cap (settling_scenes.gd, `ticks`: 800 at 64 and
  90) is what made this scene read "never".

## `width:90:Acid`: converging, the diffusion tail; sleeps at tick 851

**Answer.** The same mechanism as `width:64:Oil`: from tick 650 on only
row 3's shares store, all strict descents, the potential's measure falls
at every line, no state repeats, and the pool sleeps at tick 851 (first
tick asleep; last substep run 10 188), 51 ticks past the record's cap.

### Run (measured)

- `logs/d3_90acid.log` (`d3.gd --scene=width:90:Acid --ticks=1600
  --every=25 --save_at=800 --trace_from=800 --trace_to=801`), no `-d`,
  `timeout 7200`, exit 0, no script error. Tick 800's hash is the
  record's, 1392443363132306820. `END first_sleep 851 taken [0, 119, 388,
  0, 0, 626257, 0, 0] reps 1 hash 3266372342422651685` (the REP is the
  sleep).
- Stores: shares only at every T line from 650 to 825 (1 224 to 1 700 a
  tick; the Jacobi's largest flip 2 or 3 at every line but 650's, 4 577, a tick of shares
  alone, not traced); before 650, episodes of 2 to 5 moving
  particles at ticks 75, 150, 200, 325, 525 and 625, each gone by the
  next T line. The front: 46 columns at 25, 63 at 175, 75 at 375, 83 at
  625, 86 at 750 to the end. The trace at 800: 43 shares in substep 9
  601, no other candidate.
- `sq` (as above) falls at every PROF line from tick 1 (133 615 208 230
  880) to 850 (113 657 597 140 146) and stands from there; row 3's total
  moves by under 0.3 % (whole moves at the front and over the floor).
  The end ramp: 484 down to 320 units over columns 1 to 86, 2 a column
  (the band), columns 87 to 90 empty in row 3.

### Inferred

The same as for `width:64:Oil`: S10's paced shares (S12, acid 3/8) in
row 3, ended by S11's band; the 800-tick cap made it read "never".

## `width:90:Oil`: cycling; an exact cycle of 45 substeps from tick 1 575

**Answer.** The film's shares behave as in `width:64:Oil` and stop at
about tick 1 140 (`sq` stands from 1 150). From tick 925 the pump of
`width:33:Oil` runs at this box's film front (74 of 90 columns): two
floor particles of cell (74, 4), p587 (149 610 q) and p589, are pushed
over the face to (75, 4) by stage 13 and put back to their mirrors by
the settle stage's relief. While p587 still had a y velocity (19 q a
tick, sinking) the state crept; at substep 18 901 or 18 902 (tick 1 575)
its y velocity went to 0, and from then the state is periodic: the state
after substep n equals the state after n - 45 for every n from 18 947 to
28 800, the end of the run (9 854 repeats; at a tick's end the hash
repeats every 15 ticks, 180 substeps, e.g. tick 1 675's hash is tick
1 660's and tick 2 050's). It never sleeps: a true cycle, not slow convergence, and not
the pressure solve's 2-cycle (every substep of it stores particle
words). Its clauses are the pump's (below).

### Runs (measured)

- `logs/d3_90oil.log` (`d3.gd --scene=width:90:Oil --ticks=2400
  --every=25 --save_at=1100 --trace_from=800 --trace_to=801`), no `-d`,
  `timeout 3300`. Tick 800's hash is the record's,
  -8434201569625461689; the trace at 800 holds 67 shares and no other
  candidate. The front: 46 columns at 50, 62 at 325, 70 at 625, 74 from
  775.
- Stores by tick (T lines): shares (1 284 to 1 556 a tick) to 1 125
  (884), none from 1 150. From 925: `LiqG2p/2` 24, `LiqAdvect/0` 24,
  `Settle:MOVE_BA/0,2` 24 a tick (two particles a substep), from 1 025
  `LiqAdvect/1` 12 (one of them moving in y); Jacobi flips 0 at most
  lines (66, largest 35, at 1 200). `sq` (row 3 and the floor) falls at
  every PROF line to 1 150 (115 954 382 673 566) and stands from there.
- `logs/d3_90oil_trace.log`: from the tick-1100 save (it reproduces the
  run's hashes at 1 150 and 1 250), ticks 1 300 and 1 301 traced. Every
  substep: `LiqG2p` p587 vel_x 0 -> 774 or 775 and p589 vel_x 0 -> 720;
  `LiqAdvect` p589 x +60 and p587 x +64, pos_y +1 or +2; two candidates
  `MOVE_BA a(74,4) b(75,4)`, i 589 (dcomp -188 160 507 444) and i 587
  (dcomp -141 019 429 776), each put back to its mirror with vel_x 0.
  p589's x at the substeps' ends: 4 915 197, 4 915 142, 4 915 197, ...
  (the face at 75 * 65 536 = 4 915 200); no store of its y, vel_y or
  carries in the two ticks. p587's pos_y 309 116 at 1 300, rising by 1
  or 2 a substep (it sinks: y grows downward).
- The run on: `logs/d3_90oil.log` ran its 2 400 ticks (exit 0, no
  script error): `END first_sleep -1 taken [0, 79, 32213, 0, 0, 790070,
  0, 0] reps 9854`. The first REP: substep 18 947 equals 18 902 (period
  45); every later substep repeats (REP lines printed for the first 20
  and every 500th, all of period 45, the last at 28 446). TICKREP: tick
  1 675 = 1 660, 2 050 = 1 675's hash (-5029575419495313578), 2 225 and
  2 300 = 1 700's (4815637429314542916).
- p587 watched every 25 ticks from the tick-1100 save
  (`logs/d3_90oil_watch.log`, pos_x, pos_y, vel_x, vel_y at the tick's
  end): 1 400 (4 915 196, 311 016, 0, 19), 1 550 (4 915 198, 313 866, 0,
  19), 1 575 (4 915 144, 314 341, 656, 19), 1 600 (4 915 142, 314 342, 0,
  0), and from there pos_y 314 342 and vel_y 0 at every line, pos_x and
  vel_x taking the cycle's values (4 915 142, 0), (4 915 199, 695),
  (4 915 144, 656).
- One full period, traced (`logs/d3_90oil_cycle.log`: from the tick-1100
  save, ticks 1 600 to 1 604 traced; it reproduces the main run's REP
  lines hash for hash). Substeps 19 201 to 19 245 (19 246 equals 19 201):
  - 19 201 to 19 214 and 19 231 to 19 245: p587 crosses every second
    substep, x 4 915 142 -> 4 915 199 (vel_x 0 -> 695, stays in (74, 4),
    not seated) -> 4 915 309 (vel_x 695 -> 1 316, over the face) -> put
    back to 4 915 090 -> 4 915 147 -> 4 915 257 -> back to 4 915 142;
    p589 crosses every substep with vel_x 720 or 678 from 0, its mirror
    walking outward by 4 q a round (4 915 166, 4 915 177, 4 915 162,
    4 915 181, ...) until it lands at 4 915 142 and does not cross (19
    214); Jacobi 18 flips a substep, largest 27.
  - 19 215 to 19 217: the two change step (p589 1 322 and 681 from its
    carried velocity, p587 656 from 0, one store-free crossing each).
  - 19 218 to 19 230: both cross every substep from 0 (p587 695 or 696,
    p589 720), p589 exactly 4 915 198 <-> 4 915 141, p587's mirror
    walking 1 q a round (4 915 194, 4 915 147, 4 915 195, ..., 4 915 199,
    4 915 142) until it lands at 4 915 142 and does not cross; Jacobi 0.
  - No store of either particle's y, vel_y or carry_y in the period; no
    other particle stores; no share.

- The film at rest in the cycle (PROF at 2 725, `logs/d3_90oil_watch.log`):
  row 3 a ramp 539 to 396 units over columns 1 to 74, columns 75 to 90
  empty; the floor row 1 024 or 1 023 but for columns 75 to 79 (1 021,
  1 019, 1 019, 1 021, 1 022), the cells just past the front.

### Clauses (measured where the trace shows it, inferred where said)

- The same four as the 33 box's pump: the push of stage 13 from S22's
  step in the floor row's pressure at the film's front; stage 14's step
  over the face; the relief MOVE_BA (S6's compression term: (75, 4) is
  then over a cell, dcomp -188 160 507 444 and -141 019 429 776) applied
  by S9's `cross`, which mirrors and seats x.
- Why it closes instead of creeping: neither particle has a y velocity
  in the period, so nothing changes between rounds but the x words, the
  carries and `p`; the mirror and the 12-substep step quantise those
  into a finite set, and the joint orbit closes after 45 substeps.
- Why it never ends: every G2P blend from rest in the period gives vel_x
  656 to 720, all over `REST_SPEED_Q` = 655 (656 once, at 19 215), so the
  rest rule never fires. Inferred: in the 33 box the creep in y moved the
  particle to where the sample fell to 655 and the rest rule ended it;
  here p587's y velocity went to 0 at tick 1 575 while its x sample
  stayed over the rest speed (the watch shows vel_x 656 at that tick's
  end), and with no y velocity nothing moves it out of the orbit. How
  vel_y became 0 at that substep (the rest rule on both axes at a sample
  under 655, then S20's blend from 0 rounding a small vertical sample to
  0) was not traced: the substep lies between two saves.

## `sink:oil_in_water`: still rising at its pace; arrives at tick 207, asleep from 208

**Answer.** The tracer was never stopped: it rises one row every 60 or
61 substeps (60.5 on average) from its start, and the record's cap of
200 ticks (`SINK_TICKS`) ends the run two rows short. Run on, it enters
row 29 at substep 2 481 (tick 207), the next substep stores nothing but
the solve's adjustment, and the pool is asleep from substep 2 483: the
first tick asleep is 208. While it rises the only stores are the sink
pace's credits; the pressure solve flips nothing.

### Run (measured)

- `logs/d3sink.gd`, `logs/d3_sink_oil.log`: the scene as the probe's
  `_run_twin` runs a well's sink scene (the pool to its first sleep by
  `_rest_twin`'s rule: rested at substep 1; the tracer made by
  `SettlingScenes.tracer`; substeps `run_substeps(n % 12, 1)` with the
  skip off for the first `SINK_DETAIL`), on past the cap to 320 ticks or
  three ticks asleep; no `-d`, `timeout 7200`, exit 0, no script error.
- Crossings: substeps 61, 122, 182, 243, ..., 2 300, 2 360 (rows 70 to
  31: the record's 39, at the record's substeps), then 2 421 (row 30) and
  2 481 (row 29, the target). 41 rows in 2 481 substeps; the steps
  alternate 61 and 60.
- Stores: in every printed tick (each tenth, 10 to 200),
  `Settle:finish/14` (the sink credit, word 14) 96 a tick, 8 a substep,
  and nothing else; Jacobi flips 0. Tick 207: two `Settle:SWAP/1` stores (the last
  passage), 79 credit stores and 93 Jacobi flips, then nothing. `END
  arrived substep 2481 first_sleep tick 208 reps 1 waits 2460 taken [0,
  0, 0, 41, 0, 0, 0, 0] hash -5305559281661656282`: 41 swaps, one a
  row, and 2 460 waiting pair-phases (60 a row).

### Clause and pace

- The pace is S18's (design 6.9; `settle_sink.gd`, `LiqSettleSink`): oil
  rising in water has `g` = 1 092 a substep (the design's table: 60.0
  substeps a row). Measured 60.5: one row in two takes 61. Inferred from
  the law's words, not traced: "when a paced candidate is taken, its
  holder's accrued credit pays POS_ONE, and the holder's gain as well
  when the pair's upper row is even", so after a passage with an even
  upper row the credit starts a gain lower, and 65 536 / 1 092 = 60.02
  needs 61 substeps from there.
- What keeps it awake while it rises is S18's "Awake" clause: the
  waiting holders' credits grow and are stored through
  `LiquidState.set_particle` (a motion word), in `LiqSettleSink.finish`.
  Inferred: the 8 stores a substep are the eight water particles of the
  cell above the tracer, each valued on its own as the holder of its
  paced swap (S18: "every upper particle is valued on its own").
- The scene needs nothing but time: 41 rows at 60.5 substeps is 207
  ticks, and the cap is 200. The design's risk 15 has it ("oil rising
  through 41 rows of water takes over 200 ticks").

## Question 4: what in the scene each needs

### The diffusion tail (`width:64:Oil`, `width:90:Acid`, `width:90:Oil`)

First tick asleep, the boxes laid at three eighths of a cell a column
(the record's rows; **bold** measured here past the cap), and the boxes
of water at half a cell (`width:half:*`, the record's):

| w | water (pace 1/2) | acid (3/8) | oil (3/14) | mercury (1) | water, half a cell |
|---|---|---|---|---|---|
| 16 | 27 | 48 | 63 | 13 | 28 |
| 33 | 128 | 153 | **1 260** (the pump; the film level by about 250) | 37 | 99 |
| 64 | 363 | 502 | **968** | 123 | 318 |
| 90 | 580 | **851** | **never** (the film level by about 1 140, then the pump, a cycle from 1 575) | 157 | 537 |

Measured: at every width the order is the pace's (mercury, water, acid,
oil), and at every liquid the time grows with the width, about as its
square (water 16 to 64: 13 times for 16 times the square; acid 16 to
90: 18 times for 32). Acid over water is 1.2 to 1.8 (the paces give
4/3), oil over water 2.3 at 16 and 2.7 at 64 (the paces give 7/3). The
half-cell water boxes rest a little sooner than the three-eighths ones
at 33, 64 and 90. Inferred: what these scenes need is a width that puts
the tail past the cap at a pace that slow; neither the laying nor the
liquid as such. The record's caps (400 at 16 and 33, 800 at 64 and 90)
are under the tail for oil at 64 and 90 and acid at 90, and over it for
everything else in the set.

What S22 does to the tail (measured, `logs/plain_nos22_64oil.log`:
`width:64:Oil`'s laying on e0e4174 with S22's `air_pressure` returning
0): 150 to 340 particles carry velocity at ticks 50 to 200 (with S22,
none after tick 25 but in short episodes), the pool is asleep at tick
241, and the film then covers 51 columns, front a lone particle, its
profile within the band but not a ramp (487 to 464 units, rising and
falling). With S22 the film reaches 62 columns and the tail runs to 968.
Inferred: with S22 the box is still early and its film then spreads
further by shares and whole moves, which is the long part; without it
the box churns for 200 ticks (why was not traced) and ends with a
shorter film. So the tail at 64 is S10 to S12's pace acting over the
reach S22 gives the film.

The oil boxes at half a cell (`d3.gd --scene=box:<w>:Oil:4`, the
record's `width:half` laying with oil; no `-d`, `timeout`, exit 0, no
script error): at 33 columns (`logs/d3_box33oil4.log`) the film reaches
all 33 columns, shares alone from tick 150 (750 falling to 570 a tick),
asleep at tick **273** (water's half box: 99, so 2.8 times); no pump.
At 64 columns (`logs/d3_box64oil4.log`) the film reaches all 64
columns by tick 650, shares alone at the end, asleep at tick **847**
(water's half box: 318, so 2.7 times; the three-eighths oil box: 968).
So oil at half a cell has the same tail, a little shorter, as water's
half boxes have against theirs.

### The pump (`width:33:Oil`, `width:90:Oil`)

Measured: in `width:33:Oil` it needs S22 (above); `width:90:Oil`'s pump
was not run without S22. Inferred from the traces, the rest of
what it needs is particular: a film front pinned by a lone particle short
of the wall (columns 31 to 33 empty in row 3, so S22's pressing stops at
the face (30, 4) | (31, 4)); a floor particle of the cell under the
front that the field pushes over that face faster than `REST_SPEED_Q`;
and the face's other cell full enough that the crossing puts it over a
cell. `width:64:Oil` and `width:90:Acid` also end with a front short of
the wall (62 of 64, 86 of 90) and the same step in S22's pressing, but
no floor particle pumps at their ends; `width:90:Oil` (front 74 of 90)
pumps two, from tick 925, and with no y velocity left the pump closes
into a cycle and never ends; `width:16:Oil` (front 15 of 16)
and the water and acid boxes at 33 rest, and so does the oil box at 33
laid at half a cell, whose film reaches the wall (273, above). So the
same law gives the pump in two boxes of the sixteen, by where one or two
particles happen to sit, and whether a pumped particle still moves in y
decides between a creep that ends (33) and a cycle that does not (90).
What would tell more cheaply than these runs (not run): `width:90:Oil`
from its tick-1100 save with S22 off, and a box laid so that its film
front stops short of the wall with a floor particle under it.

## What was not established, or not traced to a clause

- Why the G2P sample of the pumped particle in `width:33:Oil` falls as
  it rises (the reason its pump ends at 1 260); measured only that it
  does, to 655 at substep 15 102.
- The step in the floor row's pressure at a film's front: inferred from
  S22 (the borne AIR cells over the film press with `p_a`, those past
  its front do not) and confirmed only in effect, by the S22-off runs
  (`width:33:Oil` then sleeps at 67); not traced inside the solve.
- In `width:90:Oil`: how p587's y velocity went to 0 at tick 1 575 (the
  substep lies between two saves and was not traced); why the pump began
  at tick 925 and not before; whether it needs S22 (not run).
- The 4 577 Jacobi flips at one substep of `width:90:Acid`'s tick 650.
- Why `width:64:Oil` with S22 off churns 150 to 340 moving particles
  from tick 50 to 200.
- In the sink: that the 8 credit stores a substep are the eight waters
  above the tracer (inferred from S18, not listed by particle); that the
  60.5 substeps a row against the table's 60.0 is the even-row payment
  clause (inferred).
- No clause of the design or amendment 1 says what a pool does when a
  relief (S6 compression, S9 mirror) and the field's push act on the
  same particle at the same face in every substep; the pump is the
  composition of four clauses each followed as written, and its end in
  `width:33:Oil` comes from the G2P rest rule, not from any settle
  clause. In `width:90:Oil` nothing in either document ends it.

## Scratch, logs and processes

- Godot runs: all headless, each under `timeout` (900 to 3 300 s), at
  most two at once; the one run under `-d` went through
  `tests/godot_safe.sh` and had no script error; every other run had no
  `-d`. Every run ended by itself (exit 0) or by its `timeout`; none was
  signalled by me. Processes stopped: none.
- Logs and scripts kept in `task-A7-diag3-logs/`; the scratch directory
  `/private/tmp/claude-501/s/920716249564/scratchpad/a7diag3/` (trees,
  saves) removed at the end.
