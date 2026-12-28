# Liquid settling, amendment 3: rest is stillness on screen; the settle stage is a plan and an apply

Date: 2026-12-26. Status: **approved by the owner on 2026-12-26** ("yes", to the question whether amendment 3 is approved as written), builder-checked the same day (section 14). The owner chose its direction and its candidate (section 4); this document is what that choice means as laws, gates and work. **Built** by its plan (`docs/superpowers/plans/2026-12-26-liquid-settling-amendment-3.md`, Tasks F1 to F10, 2026-12-26 and 27): the flat law is the twin's from Task F6's commit `2e12d47` and the device's from Task F9's `969507b`; H9 passed over 214 scenes and K11 was met on both drivers. Amended as built by the dated paragraphs below, each with the rulings that made it: R395 and R396 (8.4, H9's reference and the vessel), R425 (8.4 and section 11, the sliver set), R417 and R418 (8.1), R444 (8.3 and section 11, the two-liquid pour, the owner's decision of 2026-12-27); and section 11 gains the limits found while it was built.

It amends the settling design (`2026-11-23-liquid-settling-design.md`, "the design", cited by section) and its amendments 1 and 2, and through them the liquids design ("liquids"). Where they differ from this document, this document stands once approved, and the documents task writes it into them (section 10). It continues their numbers: the laws S26 to S33, the bounds N16 to N18, the controller's calls C30 to C40, the risks 44 to 57, and the gates H9 and K11.

The evidence is three throwaway spikes on the tree's sources at `079f573` (the tree's `src/` has not changed since: `git diff 079f573 HEAD -- src tests/unit tests/integration data` is empty), kept at `tests/perf/liquids/settling_spikes/`:

- `spike-5/`: the flat law on the twin (`report.md`, `report-2.md`).
- `spike-6/`: the same law on the device, held to the twin and timed (`report.md`).
- `spike-7/`: is anything worse or unrealistic under it (`report.md` to `report-4.md`, and the controller's runs under `logs/controller/`, whose `README.md` says what each file is).

**The law as measured is code, and this document is its statement in words.** It is `src/liquids/twin/settle_flat.gd` and the one clause in `src/liquids/twin/stage_merge_split.gd` of `spike-7/spike-4.diff` (the whole change against `079f573`), with exactly these switches on and every other switch off: `flat, change, both, paceup, paydue, loudx, liqfall, lone, loudway, rounds4, seatshare`. The spikes call that arm **LZ**; "the tree" below is the settle law the repository holds today (the design's S7 to S18 as built), and **FX** is the arm of the first six switches, the one spike 6 put on the device. Where section 5 and that code differ, the code is what was measured, and the difference comes back to the controller; gate H9 holds the build to it.

## 1. Intent

The settle stage is the liquid solver's cost on the device. The tree's stage is one invocation a pair that loops up to 32 passes, each pass valuing every candidate of the pair against every other (the design's S7): on the heaviest substep of the poured scene it takes 29.8 ms of the substep's 32.5 ms, and a tick of that scene costs 96 ms on average and 349 ms at its longest, after Task 20b (`spike-6/report.md`, section 1). The design left performance to "its own plan after this one" (C7). The stage's shape is what stands in that plan's way: the loop is serial inside a thread and its length turns on how the candidates fall out.

On 2026-12-24 the owner relaxed the design's first goal: a pool need not reach an exact rest, only a right state with "leftover motion too small to see". Spike 5 found a settle law of two bounded passes a phase; spike 6 showed that it equals the twin on the device word for word and takes about 1.5 ms where the tree's stage takes 29.8; spike 7 asked whether anything a player sees gets worse, found a short list, and built cures for most of it. The owner adopted the result on 2026-12-26 with what is left written down as known limits.

This amendment re-words goal G1 and the three gate clauses that leaned on its old wording; replaces the pass loop and its candidates (S7, S8, S10, S15, S17 and the valuing of S18) by the laws S26 to S32; adds one clause to the size rule (S33); and lists what is known to be worse than under the tree, each with its measured size and its probe. The potential, the phases, the pairs, the classes, the quiet gate, the dead band, the share's pace, the optimum, the sink pace's rate and credit, the guard N5, amendment 1's five laws outside the stage and amendment 2's reading of rest all stand.

**What does not change, which the relaxed goal might suggest:** pools still sleep. Under the candidate every scene of the gate sets that comes to rest does so at an exact fixed point (H3 passes in every set), the family's 58 scenes are asleep within 50 ticks of the stop in 58 of 58, and the tree's own gates pass in 79 of 81 lines in one sample and 44 of 46 in the other (`spike-7/logs/controller/part4/ctl10/tables/gates_LZ.txt`, `gates_LZs.txt`). The relaxed goal is used in three clauses (section 8), not as a licence to churn.

## 2. Goals, non-goals, anti-goals

**G1, re-worded (the owner's words: "leftover motion is too small to see").** Stillness. Within a stated number of ticks of the stop a poured pool's picture stops changing (no cell the layer draws changes its substance or its tone) and no particle holds a velocity; what the stage still passes after that is under what is drawn. The solver sleeps by exact P5 as before whenever a substep stores no motion word, and a state it sleeps in is an exact fixed point as before (H3). That a pool reaches that sleep, and by which tick, is measured and recorded, and is no longer promised.

G2 to G6 and amendment 1's G7 to G10 stand. Added:

- **G11 Bounded work.** A thread of the settle stage makes a number of walks of its pair's two cell lists that is fixed by the number of classes in the pair (N16), with no loop whose length turns on how the transfers fall out. On the machine of record the stage costs a tenth of the tree's on the heavy substep (K11).
- **G12 Nothing a player sees is later or worse than under the tree**, beyond the known limits of section 11, each of which is named with its size.
- **G13 The law built is the law measured** (H9).

Non-goals, each named:

- Exact sleep in every scene. Three hand-laid fixtures of three liquids and two gas-pocket fixtures are right on screen, or nearly, and never asleep (risks 46 and 49).
- The frame-time budget of liquids 2 as a whole. This amendment takes the settle stage out of the way; with it gone the four rebuilds of the cell lists a substep (about 2.1 ms) cost more than the stage (risk 54). That, and everything else in a tick, is still the performance plan's.
- The tree's own behaviours that spike 7 noted and did not cause: a burst of spray where a bubble surfaces (four of the tree's five wide-pool samples), bubbles left standing under mercury (19 in 40 fixtures), the open pressure bound B4 (the tree stops in 2 of 40 pocket fixtures), a pale top layer that can take 17 s to fade under the tree itself. They are on the owner's pause list.
- A cure for the known limits of section 11 inside this plan (C39).

Anti-goals: the design's and amendment 1's stand, word for word (no relocation farther than the neighbouring cell; no term keyed to a situation; no rest by tolerating a wrong state on screen; no float; no write whose value depends on thread order; no gate passed by loosening its figure without a derivation and a measurement). Added:

- A second settle law kept beside the first (C30).
- A cap in a thread that changes a result when met and is not a law of this document (the design's 9.1 rule stands: N17 is the one such cap, and it is refused at setup, never met in a run).

## 3. The approaches

### 3.1 How the law enters the tree (the controller's call C30)

1. **Replace (chosen).** The flat law is the one settle law, in the twin and on the device. The pass loop, its candidates, their tests and the device's `liq_settle.glsl` leave the tree; every replay pin moves once. One law to test, to port and to read.
2. **Both laws behind a setting (not chosen).** The tree's law as an "exact rest" mode. It doubles the unit tests and the device parity, keeps a 1 500-line shader that is the cost this work removes, and whichever law is not the default stops being run.
3. **The flat law while a pool moves, the tree's once it is quiet (not chosen).** It reads as the best of both and was not measured. The hand-over would itself be a law with a threshold; spike 5 found the flat law's rest to be a fixed point of the tree's stage in only 71 of 104 scenes, so in the other 33 the tree's law would start work on a pool the player sees as still; and the device would carry both stages.

### 3.2 Which arm (measured; the owner chose LZ)

Each arm is the one above it and more. "The ring" is 130 scenes on the twin, each run twice, the second with its inputs a tick later; a drawn time is "later" only when the arm's sooner sample is more than 10 ticks after the tree's later one (`spike-7/tools/judge2.py`; ruling R345).

| | the tree | FX | LV = FX + `liqfall, lone, loudway` | **LZ = LV + `rounds4, seatshare`** |
| --- | --- | --- | --- | --- |
| on the device, the heavy substep's settle phases | 29.8 ms | 1.5 ms | not run | not run (K11, C35) |
| on the device, a poured tick: mean, longest, calls of 100 ms or more | 95.8, 348.8, 82 of 159 | 21.3, 51.1, 0 | not run | not run |
| counted steps a substep on the poured state at tick 57 (the twin) | 442 142 before Task 20b | 6 209 | 6 802 | 6 802 |
| ring scenes later than the tree on a drawn time | | a short list (part 1) | 0 | **0**; 13 sooner |
| stranded drawn cells at the end, the family, a sample | 27 and 36 | 34 and 34 | 1 and 0 | **2 and 3** |
| scene-ticks with a denser liquid drawn over a lighter, the family | 1 528 and 1 071 | | | **610 and 359** |
| laid fixtures wrong at their end, of 53 | 8 | 8 | 5 | **2** |
| two liquids poured (`pour2:wm`, `pour2:mw`): sorted, ticks after the stop | +24 and +23; +14 and +16 | late without `loudx` (spike 5: +45) | | **+15 and +15; +16 and +16** |
| a lone cell of oil under water rises | by tick 26 to 112 | never | never | by 27 to 114 |
| the wide deep pool after a pour: picture still, five samples, ticks after the stop | 31 to 173, median 61 | 123 (one) | 118 (one) | **72 to 139, median 113** |
| gas-pocket fixtures that stop the solver in 100 ticks, of 40 | 2 | | 1 | 1 |
| the tree's own gates | | 112 of 114 for FX without `loudx` (spike 5's F9: not K8, not K5) | 79 of 81 | **79 of 81 and 44 of 46** |

The tree's own figures for the stranded cells and the denser-over-lighter ticks differ between the columns' sources by which sets were counted; each row's two arms were counted alike (`spike-7/logs/controller/README.md`).

### 3.3 Switches built and not taken

Spikes 5 and 7 built some thirty more switches. None is part of the law. The ones that were candidates for a place in it, and why not: `loudfall` (superseded by `liqfall`: it read a pocket's gas as a second liquid and stopped the twin in 4 of 40 pocket fixtures); `ride` (it cured the stranded film with `lone`, met the tree's open bound B4 in one pocket fixture, and the film is cured without it); `uplight` (sorts the sealed wells from tick 2, and they then never sleep); `near` (put the pit's 537 q back and kept pools moving); `nodead` (the pit holds exactly a cell and the pool never sleeps). The rest are diagnostics and first builds; `spike-5/report-2.md` and `spike-7/report-2.md` to `report-4.md` have each.

## 4. What the owner decided

In the owner's words, in order:

1. 2026-12-24, on the settling goals: "i accept the amendment of leftover motion is too small to see. does this unlock the guy fixes and dies it remove the serial cpu stuff that locked our perf progress? lets spike tests for this if so" (read as "the gpu fixes" and "does it"). G1 is relaxed; spikes 5 and 6 are those tests.
2. 2026-12-24, offered: adopt the flat law as an amendment 3; with trading while moving (`loudx`); after one more spike on behaviour: "all yes, let's spike and confirm we are not making any behavior worse or unrealistic while we drastically improve perf". Spike 7 is that spike.
3. 2026-12-26, offered three ways after spike 7 (adopt the candidate now with the limits written down; one more traced round first; stay with the tree's law): "adopt". The candidate is LZ; the limits are section 11.

Everything else in this document is the controller's call or the spikes' construction, marked where it is made, for the owner to correct.

## 5. The laws

### 5.1 What stands

S1 (where the stage runs and what it reads), S2 (the four phases and their pairs, the cell lists rebuilt before each), S3 (classes, keys, a cell's order), S4 (who takes part; gas alone, C11), S5 (the quiet gate, amended by S31), S6 (the potential), S9's seat of a particle that crosses (its mirror across the face, its velocity and carry zeroed on the crossed axis), S11 (the dead band, 1 024 q), S12 (the share's pace), S13 (the optimum), S14 (what a share carries: amount, energy and solutes in proportion, floors), S18's rate, medium, constant, credit word and the credit's handling wherever a particle is made, split, merged, shared, saved or compacted; the guard N5; the size rule (6.11) with one clause more (S33); amendment 1's S19 to S25; amendment 2's C29. Exact P5 stands: the apply stores every word through `set_particle`, and a share's amount, a seat's velocity and a credit are motion words.

Replaced: S7 (the pass loop and the order of candidates), S8 (the exchange, one for many), S10 (the share's givers, receivers and remainder rule), S15 (the exchange share, whose closed form S29 keeps), S17 (the exchange with change, whose idea S28 keeps), and S18's valuing (the paced candidate, its holder as "the upper particle in it", its wait). `SETTLE_PASS_CAP` leaves. S9's swap leaves with the swap: every particle that crosses mirrors.

### 5.2 S26 A phase is a plan and an apply

For each of S2's four phases, after the lists are rebuilt:

- **The plan**, one thread a pair of the phase. It reads its two cells' lists and particle words as the phase found them, stage 3's fields, the pressure and the table. It writes **order words** of its own two cells' particles and nothing else. It plans the pair's single transfers (S27) and then its exchanges (S29), each on the pair's class sums and fills as the transfers planned before it leave them.
- **The apply**, one thread a particle. It reads its own particle words and its own order words, writes its own particle words, and clears its order.

The order words of a particle, for one phase: whether it **crosses**; whether it **gives** or **receives** a share, with the share's amount and the energy and two solute parts S14 gives it; whether a received share **seats** it (S32); and for the sink pace (S30) whether it is an **upper** particle, a **holder** (with its gain), on an **even** upper row, and whether it **pays**. A particle holds at most one of the three orders cross, give and receive in a phase, but for the giver of a crossing with change (S28), which crosses and gives; the plan asserts it where it writes a share. The order words are derived, live for one phase, and are no part of the state, the hash or the save.

**What a plan reads once**, on the pair as the phase found it, and does not form again after its own transfers: whether the pair is loud (S5), whether N5's guard is open (formed from the fills and the largest amount as the phase found them), and S31's third test. They serve every single transfer and every exchange of the pair. The class sums and the two fills are the plan's running figures and move with every transfer it plans.

No candidate is valued against another and nothing is done twice. Each transfer is at most its optimum on the sums it was planned on, and an exchange passes equal amounts both ways, so each planned transfer lowers S6's potential or leaves it (S6's two terms are convex in a class's transfer, and the optimum of S13 is their minimum in the design's order); the pairs of a phase share no cell, so the phase's result is the plans' and does not depend on the order of the threads of either pass. This is a law and a gate (H6).

**What the apply does to a particle with an order, in this order:**

1. a seat (S32);
2. a share given or received: the amount, the energy and the two solute amounts, down or up by the order's figures;
3. the credit of an upper particle (S30);
4. a crossing: the position word of the phase's axis mirrored across the pair's face, the velocity and the carry of that axis zeroed (S9). The thread finds the face from its own cell and the phase: with `c` its cell on the axis, the face is `c + 1` when `c` and the phase have the same parity and `c` when not.

### 5.3 S27 The single transfer (the plan's first step)

For each class of the pair, the densest first:

- `t` is S13's optimum of the class on the sums and fills as the plan stands, a to b positive. It reads gravity where the pair is quiet and N5's guard is open, or where S31's third clause holds; otherwise it is the compression point alone (`t_g` reads 0, as N5 says of a closed guard). `t = 0`: nothing for this class.
- **The delivery** (S28) of `|t|` of the class out of the giving cell. It yields the whole particles that cross and at most one share.
- **The share's amount**: under the dead band (S11) it is dropped; otherwise it is paced by the giver's substance (S12). The remainder of a crossing with change is dropped as well when, after the pace, it is under `SIZE_MIN_Q` or the taker would pass the share's ceiling.
- The sums and fills move by what was delivered.

This is the tree's moves and share in one step: the whole particles that fit under the optimum cross, and what is left under one particle passes as a share. What it does not do is the tree's move past the optimum (a whole particle crosses there while the potential still falls, which is until the particle is twice the optimum). That is the pit's 537 q (C32) and the lone particle beside an empty cell (S33).

### 5.4 S28 A delivery

One side of a transfer: at most `target` of class k out of one cell (the source) into the other. One walk of the source's list in S3's order, over its taking-part particles of the class (less those S29 and S31 pass over):

- **The prefix rule.** A particle crosses whole while the amounts crossed before it, plus its own, come to no more than `target`. The first that would pass `target` is the **stopper**; the walk ends there.
- **The giver** is the stopper. Two deliveries of S30 restrict who may cross whole: in the paced side only a holder that is due may cross whole or be the stopper, and in the lighter class's side without a passage no particle may. In those, where nothing stops the prefix, the giver is the first taking-part particle of the class that does not cross, and there is no stopper (so no crossing with change). Where every particle of the class crosses there is no giver and nothing more passes.
- **The share.** With `rest = target` less what crossed whole, above 0: the receiver is the smallest taking-part particle of the giver's key in the other cell under the share's ceiling (`SHARE_CEIL_Q`), the first on a tie; the share is the least of `rest`, the giver's amount and the receiver's room under the ceiling (and of S30's cap in a paced delivery).
- **The crossing with change.** When the other cell holds no such receiver, there is a stopper and `rest` is at least `SIZE_MIN_Q`: the stopper crosses whole and gives its amount less `rest` to the smallest other taking-part particle of its key that stays in its own cell and has the room under the ceiling (the first on a tie; one more walk of the source). So `rest` of the stopper's amount arrives across the face as a particle that is no sliver, and the change stays where it was. With no such particle there is no change and nothing passes for the remainder.

A delivery's total is what crossed whole plus the share, or plus `rest` for a crossing with change.

### 5.5 S29 The exchange (the plan's second step)

In a pair of two classes or more whose guard N5 is open, when the pair is quiet or by S31's first clause. Every delivery's walks in this step, and the sums of the amounts that can take part, pass over a particle that already holds an order of this phase (it crosses, gives or receives in a single transfer or an earlier exchange of the pair). The walk that names the holders (S30) does not.

- **The amounts that can take part**, by class and by cell, are summed once before the first class pair.
- For each two classes, `k1` denser than `k2`, in class order: `(g, h)` is S15's closed form on the class sums as the plan stands. `g = 0`: none. The exchange passes one class a to b (`k1` when `g < 0`, else `k2`) and the other b to a. Its amount is `t = min(t_max, |g| / (2 * h))`, truncated, `t_max` the least of the two classes' amounts that can take part on their giving sides and `FRAC_ONE`. `t = 0`: none.
- **The rounds.** With `v = t`: the delivery (S28) of `v` of the one class out of a, and of `v` of the other out of b. Equal totals: the exchange is made at that amount. Unequal: `v` becomes the lesser total and the two deliveries are made again, at most `SETTLE_ROUNDS` = 4 times in all; unequal after that, or 0, and there is no exchange of these two classes.
- **An exchange of two shares** (no particle crosses on either side) is dropped under `max(2, SHARE_MIN_Q)`, is paced by the more viscous of the two givers' substances (S12), and in a paced pair is held to S30's cap, at least 1. An exchange in which a particle crosses is made as delivered.
- A class takes part in at most one exchange of a pair in a phase: once two classes exchange, no later class pair holding either is asked. The fills stand; the sums move by `v` each way.

Three rounds are what spike 5 built; the fourth is for a paced pair, where the lesser delivery can change three times before the lighter class's crossing with change is found, and it is what raises a lone cell of oil under water (`spike-7/report-4.md`, section 5).

### 5.6 S30 The sink pace in the plan

S18's "where it acts", rate `g`, medium, `SINK_Q`, credit word and credit handling stand. A pair is **paced** when it is vertical and holds more than one class. In a paced pair:

- Every live particle of the upper cell is an **upper** particle.
- An exchange is planned only where it passes the denser class down. When one is wanted (`t > 0`), the upper cell's taking-part particles of that class become **holders**, each with the gain `g` of the two classes, once a class a pair a phase, a particle that already holds an order of this phase among them (so a particle of the denser class that crossed in a single transfer of this pair is a holder, gains, and pays for that crossing); no other exchange of either class is then asked in this pair in this phase, whether or not this one is made.
- A holder is **due** when its stored credit plus its gain is at least `POS_ONE`. In the delivery of the class passing down only a due holder crosses whole or stops the prefix.
- The lighter class's whole particles cross up only against a passage: when the down side moved a whole particle or a crossing with change, or when a due holder too large to cross whole gave the share (that share is then its passage).
- The down side's share is at most S18's cap, `FRAC_ONE * g / POS_ONE`. The cap holds a share only: a due holder's crossing with change passes its whole remainder.
- **Who pays.** A holder that crosses in any transfer of the phase pays `POS_ONE`, and so does a due holder that gave the share in an exchange whose other side moved at least one whole particle by the prefix rule (the stopper of a crossing with change on that side does not count); a holder that crosses on an even upper row pays its gain as well (S18's reason: it is an upper particle again in the next phase).
- **What is stored.** A holder's credit is its stored credit plus its gain less what it paid, held to `-POS_ONE` and `POS_ONE`. An upper particle that is no holder has its credit set to 0.

The pace's counts are the tree's: every sink scene is on its derived count under LZ (K9: 78 of 78, 532 of 532, 733, 1 221, 821, and 267 of 266 for water rising in mercury, as under the tree).

### 5.7 S31 Loud pairs (amends S5)

S5's reading of a loud pair stands (any live particle of the two cells at `QUIET_SPEED_Q` or more on an axis), and in a loud pair the single transfers ask compression alone, as S5 says, but for the third clause below.

1. **A loud pair whose guard N5 is open plans its exchanges as a quiet pair does** (`loudx`). The reason is K8: with S5 as written two poured liquids do not start sorting until the pool is quiet (spike 5: `pour2:wm` sorted 45 ticks after the stop for the tree's 24).
2. **In a loud pair's exchange a particle moving against the way a delivery would take it takes no part in that delivery** (`loudway`): for a delivery a to b, a particle whose velocity on the pair's axis is `-QUIET_SPEED_Q` or under; for b to a, `QUIET_SPEED_Q` or over. It is passed over by the walk of the delivery's giving cell, so it neither crosses nor gives, and it is left out of the amounts that can take part. It may still receive a share or take a crossing's change, and it is a holder like any other. The reason: sealed wells one cell wide, where the flow carries a particle one way and the exchange the other (sorted from tick 16 to 37 without it, 7 to 18 with it, the tree 5).
3. **A loud vertical pair whose guard N5 is open, whose upper cell is typed `FLUID` and whose particles that are no gas are of two classes or more asks its single transfers with gravity, as a quiet pair does** (`liqfall`). The reason, traced on `a3:5` (`spike-7/report-3.md`): a loud pair's exchange delivers the denser liquid into a lower cell that has room; the substep's own motion throws it back up; and the projection holds a `FLUID` cell incompressible whatever its fill, so only this stage can fill the room under it. Gas is not counted, so that a bubble is no second class: counted, it stopped the twin in 4 of 40 pocket fixtures.

Each clause is a statement about speeds, kinds, types and fills, as S5 is.

### 5.8 S32 A share that passes the face arrives seated

The receiver of a share that crossed the pair's face (not the change of a crossing, which stays in its cell) has its velocity on the pair's axis multiplied by its amount before the share over its amount after, the magnitude floored. Its own momentum on the axis stands; what the passed amount would have carried is taken, as S9 takes it from a particle that crosses. The carry word is not changed (S9 zeroes it for a particle that crosses; the seat does not).

The reason, traced on one state run under both laws (`spike-7/report-4.md`, section 3): the tree's stage passes whole particles through the faces of a deep pool and seats each at rest, so the stage damps the pool; the flat law passes shares there, and a share took no motion out. With the seat the deep narrow bowl's last drawn change comes 4 ticks after the tree's, for 23 without it.

### 5.9 S33 A lone particle is divided at the boundary (amends 6.11)

In the boundary's split pass a particle that neither clause in force divides is divided, by the split's own law, when all of these hold: it is liquid (`KIND_LIQUID`); no other live particle of its cell has its key; its amount is at least two slivers (`2 * SIZE_MIN_Q`, 32 768 q), so that neither half is a sliver; the cell, with the divisions made in it at this boundary, holds fewer than `MERGE_ABOVE` particles, so that the merge does not join the halves again; and it is not in flight (S4's test, on stage 3's fields as the last substep that ran left them). It counts in the split pass's cap of three a cell a boundary and needs a free slot, as every division does, so the pool's reserve and the device's cover stand.

The reason: the flat law moves no whole particle past its optimum, and a share and a crossing with change both need a second particle of the key. A lone particle of a key in a cell was therefore the end of every thin layer: the strips and steps spike 7 found (a strip of 14 cells in the wide pool; 34 stranded drawn cells over the family for the tree's 25 to 36). Divided, one half can cross. A falling stream's particles are in flight and stay as they were spawned.

It amends the design's C6 (C40).

### 5.10 What the laws give, by derivation

Each is a hand derivation a unit test pins (section 8.5).

- **A particle moves down exactly when it fits** (the design's S16, for the flat law). A lone particle of amount `m` in cell a over cell b, one class: `t_g = (FRAC_ONE + m - F_b) / 2` and the interval's top is `FRAC_ONE - F_b`; the particle crosses whole when `m` is at most both, which is `m <= FRAC_ONE - F_b`: it fits.
- **The worked change of 6.10.** Water, a horizontal pair at 600 000 and 400 000 q, the first particle of a an eighth (131 072 q): `t* = 100 000`; the eighth would pass it, so nothing crosses whole and it gives 100 000 to the smallest particle of b, paced to 50 000. The tree's figure.
- **The prefix.** The same pair at 900 000 and 300 000 q, a's first three particles eighths: `t* = 300 000`; two eighths cross (262 144) and the third gives 37 856, paced to 18 928.
- **The first passage of a sinking tracer** (6.10's pair: mercury 131 072 q and water 917 504 q over water 1 048 576 q). `h = 2 * (221 184 - 16 384) = 409 600`; the exchange's value at `t = 131 072` is the tree's swap's, -56 294 995 342 131 200; `|g| / (2 * h)` is over `t_max = 131 072`, so `t = 131 072`. The mercury particle is the one holder, gains 5 056 a substep and is due at substep 13; it crosses whole, one eighth of water crosses up, the two totals are equal in the first round. Six rows by substep 78, as under the tree.
- **The grain.** A sand grain of 16 573 q in a full cell of water (seven eighths and a particle of 114 499 q) over a cell of eight eighths of water. The exchange's amount is the grain's, 16 573. Once the grain is due it crosses whole (the prefix: 16 573 is no more than 16 573). On the water's side the first eighth would pass 16 573 and is the giver; the smallest water particle above, 114 499 q, receives 16 573 and holds an eighth. Equal totals in the first round; both cells stand exactly full. 821 substeps for 41 rows, the derived count.
- **The seat.** A particle of 100 000 q at 20 000 on the axis that receives 25 000 q: `20 000 * 100 000 / 125 000 = 16 000`.
- **The pit.** A pit cell with walls on both sides, 537 q over a cell, under a cell with room `r` of at least 537: a vertical pair with the pit as b. The interval is `[-r, -537]`; gravity asks a transfer down, which is held to the interval's nearest point, so `t = -537`: the pit gives 537 up. No particle is that small, the share is under the dead band and is dropped, and the pit rests 537 q over (C32). Any excess under 1 024 q rests the same way. (Beside an open cell with room in its own row the optimum would be `(537 + r) / 2` and would pass; a pit has no such neighbour.)

## 6. Numbers

### 6.1 Constants

| constant | value | what it is | whose |
| --- | --- | --- | --- |
| `SETTLE_ROUNDS` | 4 | the rounds of an exchange (S29) | as built (spike 5: 3; spike 7 part 4: 4) |
| `SETTLE_CLASSES` | 24 | the classes a pair's thread holds on the device (N17) | as built (spike 6) |
| `SETTLE_PASS_CAP` | removed | | with S7 |

Every other constant of the design's 7.1 stands at its value. S33 reads `SIZE_MIN_Q` and `MERGE_ABOVE`, S32 no constant. No stored word is added and none changes its meaning.

### 6.2 Bounds

In the design's manner: every intermediate one 32-by-32 product in two words or a 64-by-32 division, the twin asserting each where it is formed. N1 to N9 stand; the plan forms S6's slopes, S13's optimum and S15's `g` and `h` from its own class sums by the same arithmetic (N3, N4, N7), and N5 guards them as before.

- **N16 A thread's work.** With `n` the pair's classes, and counting one walk of one cell's list as a walk: the gather 2; the single transfers at most 3 a class (the prefix, the receiver, the change's taker); the amounts that can take part 2, and 2 more in a loud pair; and for each of the `n * (n - 1) / 2` class pairs at most 1 for the holders and `SETTLE_ROUNDS * 6` for the rounds. Every walk runs to its list's length. The apply has no loop. Measured on the twin: 6 802 list entries visited a substep on the poured state at tick 57, 220 in the heaviest thread (FX: 6 209 and 205; the tree: 442 142 before Task 20b).
- **N17 The classes of a pair.** A pair's classes are densities of distinct substances, so at most the table's count of distinct classes. The device holds `SETTLE_CLASSES` = 24 in a thread; the solver refuses at setup a table with more distinct classes, on the device and on the twin alike, so the cap is never met in a run (the registry has 19 substances).
- **N18 The seat.** `|v| * a` is a velocity word's magnitude, under 2^31, by an amount at most 2^20: one product in two words, divided by the amount after, a positive word at most `SHARE_CEIL_Q`; the quotient is at most `|v|`.

## 7. The device, the hash, the save

From spike 6, where FX ran as described; the twin is the reference and the formulation is the builder's.

- **Dispatches.** A phase is the cell lists (five dispatches, as the substep's start runs them), the plan, and the apply: 7, and 28 a substep where the tree's stage has 24. `liq_settle.glsl` and Task 20b's form of it leave the tree; two stages take its place, a plan over the nodes (the invocation whose cell is a pair's `a` plans that pair) and an apply over the particle slots.
- **The order words** are a buffer of their own, six words a particle slot as spike 6 laid it (the op bits, the share's amount, its energy, its two solute parts, the holder's gain), zero at setup, never uploaded or read back, outside the state's rows. The plan may keep marks of its own in the op word's upper bits (whether the particle takes part, its class index) for its later walks; the apply masks them.
- **On the twin** the order words are derived fields of `LiquidState`, cleared a phase, out of the hash: the spike kept them in statics, which `guard_liquids_hold_no_static_state` forbids.
- **What the cures add on the device**, none of them run there yet (C35): `liqfall` a count in the gather's walk; `loudway` a test in the delivery's walk and one more walk for the amounts; `rounds4` the loop's bound; `seatshare` one bit in the op word and one product and division in the apply; `lone` a clause in `liq_merge_split`, with a walk of the cell's list for "alone of its key" and S4's flight test on stage 3's buffers.
- **No variant compile.** Spike 6 built the plan twice, with and without `loudx`; the tree has the one law.
- **Parity.** The stage parity of Task 19 and the tick parity of Task 20 are taken again for the two new stages, phase by phase and the stage whole, on both drivers, over the settle states and the game's scenes; the boundary's parity (Task 17) gains states that take S33 and states that refuse it by each of its clauses.
- **The hash and the save**: unchanged in form. No word is added. Every replay figure moves.

## 8. Acceptance

### 8.1 C31 Where a gate names the tick of a sleep

G1's old wording stands in three kinds of clause: K1 (asleep within 50 ticks of the stop; the slack probe within 60), scenario 1 and scenario 2 of the design's 10.1 with K8 and amendment 1's C22 (asleep within 100), and K6 and K10 (asleep within 50 and by 100).

**The reading from now on.** Such a clause is met when the scene is **still by** the clause's tick T, which is both of:

- **the picture is still from a tick at or before T**: the tick of the last drawn change, the first tick whose picture every later tick of the run repeats (the stop, when nothing drawn changes after it), is at most T. A drawn change is a cell whose drawn substance or tone at a tick's end differs from the tick before, by the layer's own rule of what it draws (C38). This is the spikes' judge's `still_from` (`spike-7/tools/verdict.py`), not the first tick without a change, which is one later;
- **no velocity from a tick at or before T**: from that tick to the run's end no live particle holds a velocity word other than 0 (the probe's `nonzero` count is 0; the judge's `motion0`).

Both are read to the run's end, so a scene that goes still and changes again is not still by T. For that the run must go on past the rest: the probe's runs go on 100 ticks past the held rest, as every run of the spike's did (C38). The tick of the first sleep and of the held rest are recorded beside the verdict, and whether the scene is asleep at the run's end.

H3 stands as it is: every scene that is at rest passes the fixed-point check. **The counts "at rest by the run's end" become records**: the candidate's are the family 58 of 58, the eight outside 8 of 8, `rows` 19 and the heap 4, and by H9 the wired tree's are the same. A scene that ends its run still, by the two measures above, and not asleep is met and is listed in the report; it stops no task. A scene that ends its run not still goes to the controller as a lost gate. K6's order clause (the ticks to flat within a particle and the ticks to asleep do not fall from mercury to oil) stands on its own two measures: it is G6's, not G1's.

Measured under LZ, two samples each, ticks after the stop, by the measures just defined (`spike-7/logs/controller/part4/ctl10/tables/pours_times.txt`; "asleep" is the held rest):

| | picture still | no velocity | asleep | the tree: picture still, no velocity, asleep |
| --- | --- | --- | --- | --- |
| `pour:Water` | +15, +15 | +19, +19 | **+54**, +32 | +13, +15; +19, +19; +35, +30 |
| `pour:Mercury` | +22, +15 | +28, +20 | +29, +22 | +14, +17; +20, +21; +25, +33 |
| `pour2:wm` | +12, +13 | +18, +20 | +56, +66 | +20, +19; +31, +25; **+110**, +39 |
| `pour2:mw` | +22, +23 | +19, +18 | +26, +26 | +41, +29; +18, +20; +42, +60 |

The one clause this reading is needed for today is K1 in `pour:Water`'s first sample: the picture is still at +15, as under the tree, and shares under the drawn threshold pass for 3.5 s more. Every other clause of this kind is met under LZ by its old letter.

Amended 2026-12-26, as built in Task F5 (rulings R417 and R418): "ends its run still", read wherever a clause above asks it, has a picture half stricter than this section's letter, under which it was always true at a run's end: no drawn change in the run's last ten ticks, `still_from <= ticks_run - 1 - 10`, ten being the spike's judge's `QUIET` (`spike-7/tools/verdict.py`), beside the velocity half as defined above; a scene failing either ends its run not still, and its gate line is a FAIL (it goes to the controller as a lost gate), so that a picture still creeping at the last tick with no velocity is not listed as still. K8's "asleep by the end" is a record in which a pour that ends its run not still fails (this section's general rule; the list of counts above was not exhaustive), and K6's order clause counts a scene that never sleeps as later than any tick and prints "never" (`SettlingGates`, `C31_QUIET` and `NEVER`). On the record every line that reads C31 reads "still and not asleep: none; not still at the end: none" (`tests/perf/liquids/settling/logs/amendment3/h9/gates.txt`).

### 8.2 C32 K5's pit reads the dead band

K5 asks that the pit cell hold at most a cell. The design's own statement of a fixed point (7.4) is that a cell is over a cell "only by less than its smallest taking-part particle, or by less than the dead band". K5 reads: the pit cell holds less than a cell and the dead band, `FRAC_ONE + SHARE_MIN_Q` (1 049 600 q), and the cell above it is not a hole. Measured in `pour:Water`: 1 049 494 and 1 049 388 q under LZ's two samples (918 and 812 q over a cell), 1 049 113 q under FX (537 over); the tree's law gives 1 048 262 and 1 047 594 q, because its move past the optimum does the last relief (5.3). An excess under the dead band rests (5.10), so the bound is the law's and no figure under it is special.

### 8.3 C33 H4 while a pour runs reads the size rule's particle

H4 at rest stands: no cell over a cell and a particle. Its clause for the pours, "at every tick's end as well", was a measurement turned gate (the tree: none at any tick), and the design says of it that no law caps what advection carries into a cell (7.4). Under LZ one tick's end of one of four pour samples has a cell 14.5 % over a cell (tick 56 of `pour:Water`'s second sample, four ticks before the stop; not drawn differently: a full cell is drawn full). The clause reads: wherever the probe's H4 reads every tick's end today (the pour sets), at every tick's end of the run, pouring or settling, no cell's fill is above `FRAC_ONE + SIZE_MAX_Q + 256` q: the probe's own measure of "over" (the design's 10.2) with the largest particle the size rule leaves at a boundary, a quarter of a cell, in place of the cell's own largest particle, and its 256 q of slack kept. At rest H4 reads the cell's own largest particle, as it stands. The fullest cell at any tick's end is recorded with its tick.

Amended 2026-12-27 (the owner's decision of that day, ruling R444): **the two-liquid pour passes C33's bound, and it is accepted.** Found after this document was approved (`tests/perf/liquids/settling/logs/amendment3/readings/fullest.txt` and `first_law_fullest/README.md`, Task F7's record and the controller's run of the first law beside it): while water pours onto a shallow pool of mercury (`pour2:wm`), one cell at a time holds more than the bound at a tick's end under the flat law, the fullest 1 580 945 q at tick 128 (50.8 % over a cell), above the bound at three ticks (111, 128, 151), where the first law's fullest in the same scene is 1 209 894 q at tick 134 (15.4 %); `pour2:mw` reads 1 226 629 q at tick 71, under the bound. The gate read the set `pours` alone, so no gate saw it. The cause (`tests/perf/liquids/settling/logs/amendment3/pour2_trace/README.md`), traced pair by pair under the flat law at ticks 111, 128 and 151, both laws read at marks through the tick (why the first law's settle stage leaves less is, there, a reading and not a measurement): the settle law's single transfer goes to S13's compression point, whose pressure part hands the higher-pressure cell's whole excess to the lower-pressure cell whatever that cell already holds, so an excess travels a cell a phase down the pressure and stacks where the pressure dips; the rule is the settling design's own (its S6 and S13), which the flat law reads unchanged. The owner accepted it on 2026-12-27 as a known limit of this plan (limit 51), with a gate so that it cannot grow unnoticed; a fix is not part of this plan (its own spike later, if the owner asks). **The gate as built** (`tests/perf/liquids/settling/settling_gates.gd`, Task F10): H4 reads the set `pours2` at every tick's end as it reads `pours`, each row's `fill_most_tick`; `pour2:mw` is held to the bound, 1 310 976 q, and `pour2:wm` to its record figure, `H4_POUR2_WM_MOST_Q` = 1 580 945 q, which a later change of the law takes again by a run and may only lower without a new decision; every row of either set must carry the reading, by the set and not by the scene's name: a row without it fails with the scene and the key named, a reading that is not an array of two integers fails and says so, and a fill of 0 or less fails (the unit tests `gates_h4_pours2_read_the_accepted_figure` and `gates_h4_tick_end_rows_read_by_set`, the second from Task F10's review, fix round 1). Read over the record: `GATE H4 pours2: PASS`, `pour2:mw` 1 226 629 q at tick 71 and `pour2:wm` 1 580 945 q at tick 128, no other gate line changed (`tests/perf/liquids/settling/logs/amendment3/readings/gates_pours2.txt`, `gates_pours2_against_h9.diff.txt`). **What the gate does not read**: the fills inside a tick. Over each law's own worst ticks of `pour2:wm` the largest fill at any mark of a tick is 1 696 102 q under the flat law (61.8 %; tick 144, substep 2, after phase 0) and 1 655 216 q under the first (57.9 %; tick 156, after the advection) (`pour2_trace/README.md`); over all sixty ticks of the water's pour, 720 substeps a law, the largest fill after the advection is 1 843 313 q under the first law (75.8 %) and 1 637 704 q under the flat law (56.2 %) (the same README's table, from `first_every_tick_read.txt` and `flat_every_tick_read.txt` there); the stream's flow over-fills cells under both laws, and the laws differ in what their settle stage leaves.

### 8.4 The gates

- **H1, H2, H3, H5, H6, H7, H8, K2, K3, K4, K7, K9**: as they stand. H6's four scenes are also run with the threads of both passes in a seeded shuffled order (spike 7: equal in 4 of 4, and in 8 shuffled runs); the seed's rule is the builder's, and the spike's, one permutation a phase for a given count, is enough.
- **H4**: C33. **K5**: C32. **K1, K6, K8, K10**: C31.
- **H9 The law built is the law measured (C34).** The reference is the candidate's run in `spike-7/logs/controller/part4/ctl10/LZ/`, every line of it made under exactly LZ's switches:
  - the 162 `ROW` lines of the probe's sets (`deep`, `family`, `flips`, `game`, `heap`, `odd`, `order`, `outside`, `pockets`, `pours`, `pours2`, `rows`, `sink`, as the gate reader read them);
  - the end lines (`CRSR`) of the 17 scenes of the 96 by 72 runner (`run96__*.log`: the seven boundary scenes `b:`, the game's four `g:`, and `w:bowl:32:72`, `w:idle`, `w:pour2:Oil:Water`, `w:second:Mercury`, `w:second:Water`, `w:three`). The deep bowl `w:bowl:32:72` is among them: a deep pool after a pour, with the trail of risk 44.

  On the wired twin each of those scenes is run by the same runner and the same run rule (100 ticks past the held rest, C38), and its line equals the reference in `stop`, `rest`, `first_sleep`, `ticks_run`, `hash` and `twin_hash`, each where the reference has it. A scene that differs is traced to its cause before anything is pinned: either the build is brought to the law, or the difference is a ruling with the scene re-judged against the tree by spike 7's tools. Expected: none, since the build's one known departure from the spike's code is where the order words live.

  **The wide deep pool** (`w:bowl:96:72`, the vessel, about two hours on the twin) is run beside them and read against `spike-7/logs/VLS/run96__w_bowl_96_72.log` (stop 184, first asleep 278, 324 ticks, hash 1195740678890627274). That run was made without the fourth round. The fourth round changed nothing in the two pours of one liquid where both forms ran (`pour:Water` and `w:bowl:32:72` end on the same hash with it and without it), and it was not shown on the vessel itself. So an equal line confirms both; a line that differs is first re-run on the build with `SETTLE_ROUNDS` at 3, and only a difference that stands there is a difference of the build.

  **Amended 2026-12-26, after the approval (rulings R395 and R396), on two runs made while the plan was written:**
  - The vessel was run under LZ's full list (`spike-7/logs/controller/part4/ctl14/VLZ0/`): it ends on the same line as the run above (stop 184, first asleep 278, 324 ticks, hash 1195740678890627274). The fourth round changes nothing on the vessel; the reference is that line, and the clause about a re-run with three rounds falls away.
  - The reference above left out six of the probe's nineteen sets, which the candidate had never been run on: `width` (the twenty boxes; the vessel is the set's twenty-first scene), `slack`, `motion`, `eruption`, `trap` and `sliver`. They were run under LZ and under the tree's law by the same probe (`spike-7/logs/controller/part4/ctl15/`, 38 rows an arm). Under LZ every gate line of the five small sets passes as it does in the tree's record (K7's figures unchanged: the bubble credited at tick 7, the first landing speed 85 248; K1's slack probe at rest within 60), `eruption`, `trap` and the twelve `sliver` scenes end on the tree's own hash, and each of the twenty boxes comes to rest asleep at a fixed point with exact books, at the tree's tick or sooner in nineteen and two ticks later in one (`width:16:Oil`, 69 for 67), with the picture still sooner in the wide boxes (`width:64:Oil` from tick 165 for 270; `width:90:Oil` from 337 for 556). Among the small sets `motion:wash` is at rest two ticks later (26 for 24). No time is later by more than the judging rule's ten ticks in any of the 24 scenes with a course. The judge's one "worse" line (`width:half:90`, flicker) is its rule's letter, read in the record: the same creeping edge with 92 drawn changes for 90, ending four ticks sooner. **H9's reference gains these 38 `ROW` lines** (`ctl15/WLZ/`), so the build is held to all nineteen sets.
  - **Corrected 2026-12-26, in Task F6 of the plan (ruling R425): the line above is wrong for the `sliver` set, and the error is the spike's.** The set runs the settle stage alone, and in the spike's probe that walk (`SettlingMeasure.settle_alone`) called the tree's first law directly, past the spike's switch. Both arms of `ctl15/` therefore ran the first law on the twelve sliver scenes; their equal hashes and the five sliver gate lines say nothing of LZ. Run under the spike's flat law (the scratch spike copy with the walk patched to run `LiqSettleFlat`, held call by call to the tree's classes: 11 008 settle calls, 0 differing), 8 of the 12 scenes reach no fixed point within the set's 600 substeps: the sand sliver of 1, 7 or 50 q goes round the row of full cells by the crossing with change (S28) and the mercury's staircase is hardly levelled. With the cap raised to 6 000 ticks all twelve reach one, books exact, no cell over, no hole, the two walks equal: after 15 992 substeps in `sliver:8:1` (the first law's 326) and 67 287 in `sliver:33:1` (98). Nothing drawn changes in the 600 substeps (0 cell-substeps with a drawn change in each row; every cell stays exactly full). The set's gate lines H1 to H5 pass under the flat law, H3 to H5 reading "4 at rest" for the first law's 12. It is of risk 49's kind (right on screen and long awake) and is listed with the known limits. **H9's reference for the set is the spike's flat law's twelve rows**, not `ctl15/WLZ/sliver.log`'s; the runs, the patch and the tables are in `tests/perf/liquids/settling/logs/amendment3/sliver_check/` (README). The other five sets of that run (`width`, `slack`, `motion`, `eruption`, `trap`) went through the solver, where the switch acts, and stand as written; the count of 38 `ROW` lines stands.
- **K11 Cost (C35).** On the machine of record, by spike 6's two procedures and Task 20b's lock, on both drivers:
  - **the stage**: spike 6's T1, the four settle phases of the heavy substep, plan and apply dispatches, the lists not counted, the middle of three takes: at most 3.0 ms (the tree 29.8, FX 1.5). At step 1 of section 9 the state is the one spike 6 timed, `poured` at tick 57 as the device reaches it under the tree's law, so the figure stands beside spike 6's. On the tree at step 4, where that law is gone, the state is `poured` at tick 57 as the device reaches it under the law in force, and the figure is read against the same 3.0 ms;
  - **the call**: spike 6's T2, a call of the tick's twelve substeps (record, submit, wait; the boundary not in it), one run a driver: no call of `poured`, `wash` or `fill` takes 100 ms or more (the tree: 82 of `poured`'s 159; FX none, its longest 51.1 ms). The mean and longest call of each scene, and the longest whole tick with its boundary (the tree 398.7 ms, FX 116.0), are recorded and not gated.
- **The known limits have no gate of their own (C39).** They are the law's, and H9 holds the build to the law on the scenes that show them (the deep bowl and the vessel, `deep`, `pockets`). If H9 ends in a ruling for one of those scenes, the limit is measured again on the build by the spike's own runners and tools (`spike-7/tools/`, the input shift and the long runs among them), and a limit that has grown goes to the owner.

The count of gate lines and the floors are the measuring task's to restate from the wired tree, by the design's 10.2 rule, with one change to that rule that the relaxed goal calls for: **a clause lost on a tick of sleep alone, in a scene that is still by the clause's tick (C31's two measures, each read to the run's end), is met by C31 and recorded; a clause lost on anything drawn, on a state at rest, on the books or on a bound goes to the controller and the owner as before.**

### 8.5 Unit tests

Every law has a twin test with its quanta derived by hand in the comment, on pairs of a few particles, and a row in `tests/COVERAGE.md`:

- S26: an order written by the plan and carried out by the apply for each kind; a particle given two orders refused by the assert; the face from the cell and the phase in both axes and both parities; the order of the apply's four steps on a particle that receives, is seated and holds a credit; the threads of each pass in reversed and in shuffled order, equal.
- S27: the derivations of 5.10; the compression point alone in a loud pair and under a closed guard; the dead band at 1 023 and 1 024; the pace at each registry liquid's fraction; classes densest first with the second planned on the sums the first left.
- S28: the prefix on both sides of `target`; the stopper as giver; the receiver's tie and its ceiling; the crossing with change, its taker's tie and room, its floor at `SIZE_MIN_Q`; no receiver and no taker, nothing passes; energy and solutes in proportion for a share and for a change.
- S29: `g` and `h` by the closed form; the direction by the sign of `g`; equal totals in one round, in two, in four, and unequal after four; an exchange of two shares under the dead band, paced by the more viscous, and capped; a particle with an order passed over; a class in one exchange only.
- S30: the holder and its gain; due and not due on both sides of `POS_ONE`; the lighter class's whole particle refused without a passage and let through with one; the due holder's share as its passage; who pays, on an even and on an odd upper row; the reset of an upper particle that is no holder; the stored range; the first passage at substep 13 and six rows by substep 78.
- S31: each clause on both sides of each of its conditions (the guard, the speed at 16 383 and 16 384 in each direction, the upper cell's type, two classes that are no gas against one class and a gas).
- S32: the seat's figure, its sign both ways, a receiver at rest, a crossing's change not seated.
- S33: each of the five conditions on both sides; the cap of three with the two clauses in force; a divided particle's halves not joined by the merge at the same boundary.
- N16 to N18: a range row each; the table of 25 classes refused.
- The tests of the tree's candidates that have no law left (S7's choice among candidates and its cap, S8's tries, S10's remainder rule, S15's and S17's as candidates, S18's waiting candidate) are removed with them, their rows in `tests/COVERAGE.md` marked so. The tests of what stands (the potential, the optimum, the pace's amount, the gain and the cap, the pair's classes and who takes part) stand.
- Small full-pipeline scenes, pinned by replay: the design's list (10.4), re-pinned.

### 8.6 Pins

Every figure pinned by replay downstream of the substep moves, on the twin and for the 96x72 scenes of Task 20: the design's list (10.5) and amendment 1's (8.10), once more. They are re-pinned by replay, twice and with the skip on and off, on the tree as committed, in the task that wires the law in; none is edited by hand. `twin_mercury_sinks` keeps its claim and its pace's counts.

## 9. How it is built and measured

In the design's frame C10, on the tree's own code, in this order:

1. **The candidate on the device first, on a scratch copy (C35).** Before any file of the tree changes: in a worktree at `079f573` with `spike-4.diff`, the five cures are written into the spike's two shaders and `liq_merge_split`, the device is held to the spike's twin under LZ (0 differing words), and spike 6's times are taken again. This is the one part of the candidate that was never run.
   - **The parity must pass through every cure.** Spike 6's checks were chosen for FX: its settle states and scenes need not take a fourth round, a seat, S31's second or third clause, or S33, and none of its stage checks crosses the boundary where S33 acts. So the twin counts, over the states compared, the exchanges made in a fourth round, the seats, the pairs that asked gravity by S31's third clause, the particles passed over by its second, and S33's divisions; a cure whose count is 0 is not covered, and a state is added until each is above 0. The whole scenes are compared at every tick's hash point with the boundary in the tick, two liquids among them, on both drivers; and one check is turned red by a mutation of each cure.
   - **K11's two figures decide**: met, the plan goes on; not met, the figures go to the owner before anything is built.
2. **The law on the twin, standalone**, with its unit tests failing first: the plan and the apply as classes of their own (one class a file), the order words in `LiquidState`, called by the tests and not by the driver.
3. **One task wires it in**: the substep calls the new stage, the tree's pass loop and candidates leave with their tests, S33 enters the boundary's walk, the probe gains C38; it measures on the wired tree (every gate set, H9 first), and re-pins every replay figure in one green commit.
4. **The device**: the two stages in place of `liq_settle`, S33 in `liq_merge_split`, the parities of section 7 on both drivers, the game's scenes re-pinned from the twin, K11 on the tree.
5. **The documents** (section 10) and the coverage rows, which the settling plan's Tasks 21 and 22 then take with the rest, followed by that plan's final review.

Law tasks (2 and 3) are proof-heavy; the device task is a port against a reference with a parity check.

## 10. Amendments to the design, to amendments 1 and 2, and to liquids

Each written as a dated amendment in the document's own manner, citing this one.

- **The design.** Section 2: G1 re-worded, G11 to G13 added, the two anti-goals. Section 4: a note that 4.1's approach 1 stands and its pass loop is replaced. Section 6.1: S1's "four phases" each a plan and an apply. Sections 6.5 to 6.9: S7, S8, S10, S15 and S17 marked replaced by S26 to S29 with a pointer here, their text kept as the record of the law the spikes argued from; S18's valuing replaced by S30, its rate, medium, constant and credit kept. Section 6.3: S5 amended by S31. Section 6.6: S9's swap struck. Section 6.10: "Descent ends" restated for planned transfers; the derivations of 5.10. Section 6.11: S33, and the note that a lone drop is divided (C40). Section 7.1: the constants of 6.1. Section 7.3: N16 to N18. Section 7.4: the fill bound's fixed point gains "the flat law makes no move past the optimum, so a cell may rest over a cell by less than the dead band" (C32). Section 8: C6 amended (C40). Section 9.1: the dispatches, reads, writes and working state of section 7. Section 10.1: scenarios 1 and 2's sleep clauses by C31. Section 10.2: the measure "the picture is still" and the lost-gate rule's one change. Section 10.3: section 8.4. Sections 10.4, 10.5: 8.5, 8.6. Section 12: risks 44 to 57; risk 12 (the pair thread's work on the device) closed by N16 and K11.
- **Amendment 1.** C22 (K8's sleep clause read apart) is absorbed by C31. Nothing else changes: S19 to S25 are outside the stage.
- **Amendment 2.** Nothing changes; C29's reading of rest (as the game runs a tick) stands, and S33 is one more thing the boundary does.
- **Liquids.** Section 6.1: stage 14b is a plan and an apply a phase. Section 6.4: a paragraph "Amended 2026-12-26": what is promised of a poured pool is stillness on screen (G1), with exact sleep as before wherever it is reached. Section 5: the size rule's third clause. Section 8, P3: the settle stage's result does not depend on the order of the threads of either pass. Section 9: T7 gains K11.
- Elsewhere: `tests/COVERAGE.md`; `tests/perf/liquids/settling/REPORT.md` (the measuring task's record, with the candidate's known limits); `tests/perf/liquids/settling_spikes/README.md` (a line that the flat law is in the tree from the wiring commit); `CLAUDE.md` if a command changes.

## 11. Known limits, risks and probes

**What is known to be worse than under the tree, and accepted by the owner as a limit** (C39). Each is measured; none is cured in this plan; each has a follow-up named, to be taken up after the plan as its own piece of work if the owner wants it.

44. **A deep pool after a pour moves longer.** The wide deep pool, five samples a law (`spike-7/logs/controller/part4/ctl13/`):
    - the body: every particle's velocity is 0 from 3.7 to 4.8 s after the stop (median 4.1) for the tree's 2.8 to 3.5 s (median 3.2); every candidate sample is after every tree sample;
    - the pale top layer goes undrawn cell by cell until 7.2 to 13.9 s (median 11.3) for the tree's 3.1 to 17.3 s (median 6.1): longer as a rule, and the tree's own slowest sample is slower than any of the candidate's;
    - **while the stream pours, a trail of six to eight pale cells hangs under it in every tick**, where the tree draws under one. It is in the two deep bowls only and in none of the ring's scenes; it clears two to four seconds after the stop. **Not traced.** `seatshare` halved it from FX's.

    The first of the candidate's five samples was run without the fourth round (`spike-7/logs/VLS`; see H9: it changed nothing in the two one-liquid pours where both forms ran); the other four, the slowest among them, are LZ's own. (Settled on 2026-12-26: run under the full list, the vessel ends on the same hash; all five are LZ's.)

    Probe: H9's deep bowl and vessel lines; on a build that departs from the spike's law, five samples by the spike's runner with its inputs 0 to 4 ticks later and `ctl_vessel.py`, `ctl_plume.py` for the measures. Follow-up: one traced round on the trail and the top layer.
45. **The deep column is still later**: drawn-still from 14.2 s for the tree's 12.0 s (`deep:Water` run 240 ticks), with a cleaner end. Probe: H9's `deep` rows; on a build that departs, the same run of 240 ticks.
46. **Gas pockets under mercury**: in 100 ticks 2 of 40 fixtures never go drawn-quiet (the tree: none), 23 bubbles are left for 19, and the twin stops on the open bound B4 in 1 of 40 (the tree in 2). Probe: the pocket fixtures at every measuring run, 100 ticks; a record, as the design's risk 9 has them.
47. **A drop on a ledge runs out along it** (fixture `h:bead_ledge`: at rest 1.5 s for 0.3 s, 8 drawn changes for 1). It is S33 dividing the drop (C40).
48. **Two liquids in a sealed tube one cell wide trade places longer** (`c:prefix`, `c:small`: sorted from tick 18 and 17 for the tree's 5).
49. **Right on screen and never asleep**: three liquids laid in a narrow vessel (`f:three_uneven`, `f:three_keys`, `f:three`; shares pass with no particle moving; with S32 two of the three come to rest, and the tree does not sleep on `f:three` either), and under LV a sliver of mercury that crossed one face for ever in one of five samples of `a3:5` (1 540 q; not re-read under LZ). This is the relaxed goal at work; the cost is frame time while awake.
50. **The pit rests up to the dead band over a cell**: 918 and 812 q in `pour:Water`'s two samples (C32).
51. **A cell 14.5 % over a cell for one tick of a pour** (C33).

Amended 2026-12-27 (the owner's decision of that day, ruling R444): **limit 51 is larger in a two-liquid pour.** The tree's largest fill at a tick's end in a pour is in `pour2:wm`, water poured onto mercury: 1 580 945 q at tick 128, 50.8 % over a cell, while the pour runs, where the first law's largest in the same scene is 1 209 894 q at tick 134, 15.4 % (`tests/perf/liquids/settling/logs/amendment3/readings/fullest.txt`, `first_law_fullest/fullest_by_tick.txt`). It is above both the 14.5 % above and C33's bound, in a set C33's gate did not read; the cause is S13's pressure push, which stacks an excess at a dip of the pressure (8.3's amendment of the same day, `tests/perf/liquids/settling/logs/amendment3/pour2_trace/README.md`). Not drawn otherwise: a cell over a cell is drawn as a full cell of its majority (`first_law_fullest/README.md`). The owner accepted it on 2026-12-27 as a limit of this plan, with gate H4 reading the two-liquid pours at that figure (8.3); a cure is not part of this plan (its own spike later, if the owner asks).

**Found while the plan was built, told to the owner, not yet decided:**

Amended 2026-12-27 (written in Task F10 and set apart from the accepted limits above in its review's fix round 1; rulings R413, R415, R425 and R449): two more limits, of the kinds of 44 and 49, each the law's and not cured in this plan. They were found while the plan was built on 2026-12-26, **told to the owner on 2026-12-26 (R415, R425) and not yet decided by the owner** (44 to 51 were decided: the owner accepted them); whether each is a limit to accept is the owner's call. The first names a follow-up, as the heading above promises of the accepted ones; the second says why it names none. Amended 2026-12-28 (the owner's word of 2026-12-28, "accept"; the liquids ledger's ruling R480): **the owner accepted both as known limits of the flat law.**

- **Four liquids in one bowl sleep later** (`tests/perf/liquids/settling/logs/amendment3/four/README.md` and `tests/perf/liquids/settling/logs/amendment3/law_check/four/controller/README.md`). The runner's scene `w:four` (the vessel; mercury, water, oil and acid poured in turn, 30 ticks each, the pour stopping at 120, 600 ticks run): **the same drawn picture at rest under both laws, cell for cell** (four layers, one row each); the flat law first asleep at tick 379, the first law at 268, 111 ticks later; 1 199 particles live at the end for 1 099; and the flat law leaves 8 911 q of mercury a row high in one column (`unsorted 8911`, under the probe's sorted allowance of a 64th of a cell, 16 384 q, and not drawn: the cell shows water), where the first law leaves 0. `w:four:15` (15 ticks each) is first asleep at 352 with `unsorted 0`. Of limit 44's kind. Probe: the two scenes, records of the runner with no gate. Follow-up: one traced round, as limit 44's.
- **The sliver set is right on screen and long awake** (`tests/perf/liquids/settling/logs/amendment3/sliver_check/README.md`; the correction of 8.4). The set runs the settle stage alone on a row of full cells with a mercury staircase and a sand sliver: 8 of its 12 scenes reach no fixed point within its 600 substeps, the sand sliver going round the row by the crossing with change (S28); with the cap raised to 6 000 ticks all twelve reach one, books exact, no cell over, no hole, the two walks equal, after up to 67 287 substeps (`sliver:33:1`, the first law's 98); nothing drawn changes in any of them. Of limit 49's kind. Probe: H9's sliver rows (the reference is the flat law's, ruling R425). Follow-up: limit 49 names no round of its own ("the relaxed goal at work; the cost is frame time while awake"), so none is named here; if the owner does not accept it, what follows is the owner's to set.

**Risks of the build:**

52. **The cures were never on the device** (C35). Probe: step 1 of section 9, before anything is built.
53. **The build may not be the spike's law.** The spike's code is throwaway code behind thirty switches. Probe: H9, hash for hash, before any pin.
54. **With the stage cheap, the cell lists are the cost**: four rebuilds a substep, about 2.1 ms, more than the stage. A phase in which no particle crossed leaves its lists as they were, and the design's 9.1 leaves eliding that rebuild to the builder; on the device it needs a way to know without a readback. Not in this plan; the performance plan's first candidate.
55. **A pair of gas alone with two gases.** By S31's first clause a loud pair with an open guard plans exchanges, and C11 runs a pair of gas alone as a loud pair, so two gases in such a pair sort by their classes at S18's pace. By reading; no run was read for it. Probe: a unit scene, and the trap scene unchanged.
56. **S33 reads stage 3's fields at the boundary**, as the last substep that ran left them. After a spawn or an edit at an earlier boundary of a sleeping solver they are older than the particles. On both sides they are the same buffers, so parity holds; what a stale field does to one division was not looked at. Probe: Task 17's boundary parity with a spawn into a sleeping pool; the count of S33's divisions refused by the flight test in the measuring task.
57. **Sizes under S33.** More divisions make more particles: the live count and the pool's free slots over the gate sets, and the sizes' figures of the design's 10.2, are recorded with S33 beside the candidate's spike figures.

The design's risks 2 (the share tail on a wide pool), 9 (B4), 10 (drops on ledges, now C40), 15 (a pool awake while anything passes) and amendment 2's 39 to 43 stand. Risk 12 is closed (K11).

## 12. Left to the builder

- The names of the classes and constants; how the plan and the apply are split into classes on the twin (one class a file); where the order words live in `LiquidState` and how they are cleared.
- The GLSL formulation: the working storage of a thread, the marks in the op word, the workgroup sizes, whether the gather's second walk writes the marks.
- The probe's form of "the picture is still" (C38) and of the comparison against the spike's rows (H9).
- The reduced-size unit scenes and their names; the form of the asserts for N16 to N18.

Not left to the builder: any figure of 6.1; the order of the plan's steps and of the apply's steps; the order classes and class pairs are taken in; every tie's direction; S28's prefix rule and its stopper; who is a holder, who is due and who pays; S31's three clauses; S33's five conditions and its cap; the gates and their figures; and what happens when a gate is lost (8.4).

## 13. The controller's calls, for the owner's correction

- **C30** The flat law replaces the tree's law outright; the tree's stage, its tests and its shader leave (3.1).
- **C31** A gate that names the tick of a sleep is met by a still picture and no velocity by that tick, with the sleep recorded (8.1).
- **C32** K5's pit reads "less than a cell and the dead band" (8.2).
- **C33** H4's clause for a running pour reads "a cell and a quarter" (8.3).
- **C34** H9: the build is held to the spike's end hashes over the candidate's 162 rows and the 17 scenes of its 96 by 72 runner, and the vessel is read against the one run of it made without the fourth round (8.4).
- **C35** The cures go on the device first, on a scratch copy, and K11's figures (3.0 ms; no call of 100 ms) decide whether the plan goes on or returns to the owner (9, step 1). The figures are the controller's: twice FX's stage time, and the line the tree crosses in 82 of 159 calls.
- **C36** `SETTLE_ROUNDS` is 4 and `SETTLE_CLASSES` 24, named constants; a table of more classes is refused at setup (6.1, N17).
- **C37** The order words are derived fields, on the twin in `LiquidState` and on the device a buffer outside the state (7).
- **C38** The settling probe takes from the spike's probe (`spike-4.diff`: `spk_seen.gd`, `spk_course.gd`, `spk_run96.gd` and its change to `settling_probe.gd`), as tools of the tree with the tree's entry guard: the drawn picture and its stillness, formed by the layer's own rule of what it draws; the run rule, 100 ticks past the held rest; and the 96 by 72 runner with the vessel's scene. Its gate reader refuses a log above 200 MB (the reader that read a 2.9 GB log whole and aborted the engine on 2026-12-25; the owner's standing rule that no run may abort it).
- **C39** The known limits of section 11 are accepted as limits and cured in no task of this plan. They have no gate of their own: they are the law's, and H9 holds the build to the law on the scenes that show them (8.4). Amended 2026-12-27 (Task F10's re-check; ruling R450): the limits this call accepts are 44 to 51. The two found while the plan was built (four liquids, the sliver set: section 11's last part) were told to the owner on 2026-12-26 and are not yet decided by the owner; this call does not cover them. Amended 2026-12-28 (the owner's word of 2026-12-28, "accept"; the liquids ledger's ruling R480): the owner accepted the two; the limits this call accepts are 44 to 51, four liquids and the sliver set.
- **C40** The design's C6 ("a splash drop left on a flat ledge stays where it lands") is amended: a lone drop of two slivers or more that is not in flight is divided at the boundary and may then spread along the ledge (risk 47).

**Where the evidence did not settle something, and what was chosen:**

1. Section 5 is written from the spike's code under LZ's switches. Where its words and the code differ the code stands (H9), and the difference returns to the controller.
2. 5.10's derivations are the author's, made for this document from the laws as stated; the unit tests' first failing runs check them, and a figure that the law does not give is corrected there with a note here.
3. The known limits' sizes are from small samples: five of the wide pool a law, where the tree's own five range from 31 to 173 ticks. They are descriptions, not ceilings; the first draft gated them (a gate K12 at the candidate's worst of five) and the builder check showed the candidate failing that gate on its own data under one reading of "still by".
4. The trail under the stream (risk 44) is described and counted and not explained.
5. Two things the law does as built that a designer might not have chosen, kept because they are what was measured (section 14, part 2): a particle of the denser class that crossed in a single transfer of a paced pair is made a holder and pays for that crossing; and a due holder that gave the share pays only when the other side moved a whole particle by the prefix, not when it moved one by a crossing with change. Neither moved a sink scene off its derived count (K9).

## 14. The builder check (2026-12-26)

A fresh reader planned from the first draft, read the spike's code under the eleven switches against section 5, recomputed 5.10 and read section 8 as something to code (`tests/perf/liquids/settling_spikes/spike-7/builder-check-amendment-3.md`). It found the laws buildable and S33, S31's three clauses, the apply's order and every tie as the code has them. Each finding was checked against the code and the logs and is settled in the section named; none was a question for the owner.

**Its five questions** (all the controller's to settle):

1. *What H9 compares, and over how many ticks.* The spike's rows were run 100 ticks past the held rest, the tree's probe stops at it, and a row holds two hashes. Settled: the probe takes the spike's run rule (C38), and H9 compares `stop`, `rest`, `first_sleep`, `ticks_run`, `hash` and `twin_hash` (8.4).
2. *What K11 times once the tree's law is gone, and what a "call" is.* Settled: the stage figure on spike 6's state at step 1 and on the law's own tick 57 at step 4; a call is the twelve substeps without the boundary; the middle of three takes (8.4).
3. *Where the wide pool's five samples and the long column come from.* They exist only in the spike's runners. Settled by dropping the gate that needed them: the limits have no gate, H9 carries them (8.4, C39).
4. *Whether a scene that ends still and not asleep stops the measuring task.* Settled: no; the counts at rest are records (8.1).
5. *Whether step 1's parity must show each cure acting.* Settled: yes, by counts and a mutation each (section 9).

**Six places where the words left out what the code does** (all confirmed, each now in the words): the holders' walk does not pass over a particle with an order (S29, S30); a due holder that gave the share pays only against a whole particle moved by the prefix (S30); the guard, the loudness and S31's third test are read once a pair a phase (S26); S31's second clause reaches the giving cell's walk and the amounts, not the receiver or the change's taker (S31); the seat leaves the carry (S32); S18's cap holds a share and not a crossing with change (S30).

**One derivation of seven did not come out**: the pit, which gives 537 only as a vertical pair; and the candidate's own pit rests 918 and 812 q over, not "537 to 794" (5.10, 8.2, risk 50; inside C32's bound either way).

**Eleven gate clauses that could be coded two ways**: the hash and run length of H9, the state, the call and the take of K11, "still from" (the tick of the last drawn change, not the tick after), "no velocity" (the `nonzero` count), the samples and run lengths of the dropped K12, the counted floors against the lost-gate rule, K6's order clause, C33's slack and reach, and the shuffle's seed. Each has one reading now (8.1 to 8.4).
