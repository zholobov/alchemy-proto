# The painted sand block that stays awake: a design draft

**A draft for the owner's decision after the playtest of 2027-01-03. Nothing in it is approved and nothing in it is built.** Asked for by the owner on 2026-12-30 ("do all 6", item 4: a sand block remedy on paper). It lays out what is known, the ways the block could be dealt with, what each was measured to do, and the controller's pick.

**The answer in short.** No change to the paint fixes the block. Two rounds of measuring found four separate ways in which air gets pressed into the pores, the last of them in the powder pass and not in the paint, and the same slow wait shows up with no paint at all (steam under a poured heap). The root is that air seeps through sand slowly by design. The pick is to leave the laws as they are and, if the playtest shows that the awake block is felt, to make a still pile cheap to keep awake, which changes no result.

## 1. What this is about, and why now

A block of sand painted in place in the sandbox, stroke by stroke, keeps the cell world awake for about two and a half minutes after the last stroke (1 553 ticks for a block 12 rows deep), though no grain moves in that time. A block 30 rows deep stays awake about fifteen minutes (9 213 ticks). A heap poured from above sleeps four seconds after the last grain (41 ticks). The difference is not in the sand. It is in the air: painting sand in place presses air into the pores, and that air then leaves through the pile slowly.

The owner chose on 2026-12-28 to leave the law as it is until the playtest and to judge the block by eye (item 33 of the playtest checklist, `doc/notes/2026-11-02-manual-checklist-integer-build.md`). This draft is so that, whatever the owner sees there, the choice afterwards rests on measured facts.

Why it matters at all:

- **Cost.** While the 12-row block is awake a tick costs 14.7 ms (gas 7.2, powder 6.2, heat 1.2; headless), against about 0.6 ms at rest: 23 seconds of processor time after the last stroke, with nothing moving on screen. For 30 rows a tick costs 42 ms.
- **What a player meets.** The sandbox's `P` readout shows the pores at 6.5 times their share after the strokes. A second substance brought to the block in those minutes meets sand that is, by the laws, full of compressed air.
- **It grows faster than the block.** 2.5 times the rows cost about 6 times the ticks.

## 2. What is known

Ticks awake by the way the sand is laid, on the merged code (`95a7d50`):

| Way of laying the sand | The last tick in which powder moved | Ticks awake after the last paint |
|---|---|---|
| `stroke`, 12 rows: two 3 by 3 blobs a tick from the floor up | 33 (the last paint) | 1 553 |
| `stroke`, 30 rows | not read (the last paint is tick 120) | 9 213 |
| `events`, 12 rows: the whole block in one tick | 0 | 1 502 |
| `bare`, 12 rows: laid by hand with empty pores | never | 1 254 |
| `bare`, 30 rows | never | 6 478 |
| `pore`, 12 rows: laid by the tests' fixture, each cell with exactly its pore share | never | 1 |
| `pour`: a heap poured from above | 105 | 41 |
| steam painted under a poured heap for ten ticks | | 716 after the last steam |

The laws at work, each as its design states it and not a defect of the build:

- **The paint's displacement** (core design 6.1 and 6.4, gas design 9.1 rule 8, ruling R23; `GasDisplacement.run`). Before a blob is filled, its gas above what the filled cells will hold is pushed into the exits around it. For the paint every cell outside the blob that is in bounds and not a wall is an exit, a sand cell included, and the exits of a blob cell get equal shares. A sand cell's gas capacity is a twentieth of a free cell's (`R_MIN_Q`), so an equal share raises its pressure twenty times as much. A cell painted while it holds compressed air keeps the pore share of what it holds.
- **The pile link** (gas design 4.3 and 9.1 rule 4; `GasPass._list_link`). A pair with a pile cell in it moves, a tick, a quarter of the transfer that would equalise it at full permeability (`PORE_SHIFT` 2), and nothing when the two pressures differ by less than the band (`PRESSURE_EPS_Q`, half a percent of ambient).
- **The powder pass's push-back** (core design 6.1; `PowderPass._push_gas_back`). A grain that enters a cell keeps the cell's pressure in the pore and pushes the rest of the cell's gas back.
- **Exact sleeping.** A chunk sleeps only when nothing in it or beside it was written. A quantum of air moved through a pore is a write.

What no test holds today: the design's gate "asleep within 30 ticks of rest" (`tick_thin_pour_sleeps`, `tick_settled_pile_sleeps`) lays its sand with a fixture that keeps exactly the pore share and discards the rest. No test lays a block by the sandbox's own paint events and waits for sleep.

## 3. Why it takes so long

Measured on 2026-12-30 by a measuring seat on scratch copies of the merged code, in two rounds. The record is `docs/superpowers/sdd-records/2026-12-30-before-playtest/sand-variants/`; every figure below is from its two reports, each checked against its logs by the controller.

**The pile link's rate sets the pace.** A link closes a quarter of its pair's pressure gap a tick. Summed over a cell's links that is a diffusion of pressure through the sand at 1/8 cell² a tick, so pressure that must leave through the top of a block L cells deep fades with a time constant of about 3.2 L² ticks. The time awake is that constant times the logarithm of how far the pores were over-filled.

What the counts show for the 12-row stroke:

- 812 of the block's 855 pile-to-pile links still move air at tick 399, and 606 at tick 999. The band does not ration the flow; it only decides where the decay ends.
- The excess in the pores falls by a factor of 0.65 every 100 ticks, steadily, from tick 99 to tick 1 199.
- The air leaves through the pile's top, and the sky takes it tick for tick. Pooling and the path to the sky never hold it back.
- The last writer in every awake chunk is a pile link. No chunk is kept awake by heat alone.

A model of the integer link law in one column, taking nothing from the probe, gives 1 391 and 7 020 ticks for the two `bare` depths against the measured 1 254 and 6 478, and 10 321 against 9 213 for the 30-row stroke. It runs 8 to 12 percent slow everywhere, in the same direction: the bowl's shallower edges drain the deep centre sideways.

**What follows for any remedy.** A block sleeps within a few dozen ticks only if its pores end the painting within about 3 percent of their share. Halving the over-filling saves only about 160 ticks at 12 rows. So a remedy either leaves the pores at their share, or changes the link's rate, or accepts the wait and makes it cheap.

## 4. How the pores get over-filled

The paint is the one place in the cell world where matter appears from nothing. A poured grain trades places with the air it falls through, and a poured heap rests at ambient pressure. Painted sand has to push its air somewhere.

The seat found four routes by which air ends up in the pores. Each was found only after the one before it was closed:

1. **Straight into the sand beside the blob.** Every cell outside the blob that is not a wall is an exit, a sand cell included. A blob cell whose only neighbour outside the blob is sand gives the sand everything.
2. **A painted cell keeps the pressure it holds** (ruling R23). When several blobs are laid in one tick, the earlier ones compress the air of cells the later ones fill, and each such cell keeps that compression in its pore.
3. **The links read the exits before pooling levels them.** The displaced air sits in the free cells beside the pile at several times ambient pressure until the gas pass. That pass runs the pile links first and pooling last (gas design 4.5), so in every paint tick a quarter of that difference goes into the sand.
4. **Grains that shuffle carry pressure into the pile.** While a stroke is painted its edges settle. The powder pass runs before the gas pass, and its push-back puts pressure into pile cells: 10 million quanta over the 12-row stroke once routes 1 to 3 are closed. Levelling the free air before the powder pass takes that to 6 million. What is left is located and not explained: full pile cells under the top row whose gas rises by 100 000 to 190 000 quanta while their powder stays unchanged.

Route 4 is not in the paint. And the steam scene has no paint route at all: steam leaves the heap within 4 ticks, the pressure it built in the pores stays behind, and the world is awake 716 ticks.

## 5. What a remedy has to meet

**Goal.** A pile at rest does not cost the player anything they can feel: either it sleeps soon after the last change, or keeping it awake is cheap.

**Not goals.** Changing how fast gas moves through sand for its own sake. The pour, which is fine as it is.

**What would make a remedy a failure even if the block slept:**

- a rule that knows a block was painted (the owner's standing rule: behaviour emerges from generic laws, not from rules for a situation);
- a chunk put to sleep while a law would still change it (exact sleeping);
- air that is lost or made (the books close today in every run);
- losing "matter painted into a sealed vessel raises its pressure";
- any state that never sleeps.

**Constraints.** Integer fixed-point. Every law is held by a test that fails when the law is broken, and a law that changes takes its reference and its `# In place` copies with it. The sixteen state hashes of the pass-speed work are the bar for "nothing else moved".

## 6. The approaches

Every figure is ticks awake after the last paint. "Pores" is the gas in a sand cell when the 12-row stroke's painting ends, as a percentage over the share. "Tests" is the number of the suite's 1 150 unit tests that fail with the change in and nothing else touched.

| | What changes | stroke 12 | stroke 30 | events 12 | pour | steam | pores | tests | hashes changed |
|---|---|---|---|---|---|---|---|---|---|
| start | nothing | 1 553 | 9 213 | 1 502 | 41 | 716 | 556% | 0 | 0 |
| A | the paint's exits take no powder cell | 885 | 4 697 | 1 502 | 71 | 689 | 47% | 0 | 0 |
| C | a painted cell keeps the pore share of ambient air | 1 557 | | 151 | 40 | 692 | 554% | 1 | 0 |
| G | A and C | 754 | 4 392 | 151 | 40 | 723 | 33% | 1 | 0 |
| I | free air levelled before the links, in a paint tick | 1 552 | 9 117 | 1 484 | 71 | 716 | 550% | 3 | 0 |
| J | A, C and I | 688 | 3 952 | 5 | 39 | 689 | 24% | 4 | 0 |
| N | J with the levelling before the powder pass | 581 | 3 561 | 5 | 38 | 688 | 20% | 5 | 0 |
| E | a pile link moves a half, not a quarter | 781 | 4 322 | 776 | 40 | 391 | 467% | 15 | 0 |
| H | A, C and E | 371 | 2 016 | 141 | 39 | 377 | 28% | 16 | 0 |
| M | J and E | 297 | 1 674 | 5 | 64 | 387 | 17% | 17 | |
| F | the band doubled | 1 390 | | 1 298 | 39 | 493 | 556% | 31 | 4 |
| B, D | the paint's shares by exit capacity (alone, with C) | 1 551, 1 560 | | 1 502, 151 | 39, 40 | 705, 706 | 513%, 510% | 3 | 0 |

Air is conserved in every run of every row. No row changes a line of the gas probe.

### 6.1 Leave the laws as they are

What the owner chose until the playtest. Nothing changes, nothing is risked. The block costs what section 1 says, and so does any pile whose pores something over-filled: steam under it, a painted block, a pile in a vessel whose pressure changed.

### 6.2 Leave the laws, and make a still pile cheap to keep awake

The awake tick of a still pile is 14.7 ms, of which the powder pass is 6.2 ms spent finding out that no grain can move. Spike 3 (`tests/perf/passes/spike-3/README.md`) measured result-identical speed-ups on exactly this scene:

- its nine candidates together take the awake tick from 14.8 to 10.8 ms, with all sixteen hashes equal and the unit suite passing 1 150 of 1 150;
- one more, not built there because it puts a new duty on code that writes powder (marks kept by cell, so the powder pass skips cells nothing touched), was bounded at about 3.2 ms of the same tick.

**For:** no result changes, so no law, test or hash moves. It helps every awake pile however its pores came to be over-filled, the steam scene included. It is work of a kind already done twice and merged.

**Against:** the block is awake as long as before, and the `P` readout shows the same over-filled pores. The largest single saving (the powder walk written once, spike 3's P6) repeats about nine functions of the cell world's law text in place, and the per-cell marks are a new duty on writers, which is the owner's call.

### 6.3 Change the paint's rule

Rows A, C, G, I, J and N. Three changes, each closing one route: the paint's exits take no powder cell; a painted cell keeps the pore share of ambient air and not of what it holds (ruling R23 reversed); a tick whose paint displaced gas levels its free air before anything reads it.

**What it buys.** The block laid in one tick is fixed outright: 1 502 ticks to 5, pores 0.2 percent over the share (J). The stroked block is halved and not fixed: 1 553 to 688 (J) or 581 (N), because route 4 is not in the paint. The pour sleeps as soon as before (39 ticks against 41), and the sixteen probe hashes are unchanged; the pour's own pinned hash in the unit suite does change with the levelling. A sealed vessel keeps its pressure rise: free air at 1.105 of ambient when the painting ends under J, against 1.074 rising to 1.093 on the merged code.

**What it costs.**

- **A state that never sleeps.** In a sealed pocket painted full (a lid, sand below, the last free row painted), the merged code sleeps after 3 163 ticks. With the first two changes in (G, and J), the world did not sleep in 8 000 ticks: the pressure ends flat, yet 30 chunks stay awake moving at most 96 quanta a tick. This is not explained. It is one of the failures section 5 names.
- **The levelling costs every paint tick** 2.1 ms in the open vessel (12.8 to 14.9), and 9 ms in a sealed one (26.2 to 35.3), where the whole body is levelled.
- **Tests.** The displacement's reference differential; two pinned hashes (`tick_golden_pour`, `scenario_5_stream_washes_sand`); the timed doubles, which would need the new step; with the levelling before the powder pass, one bridge rest test as well.
- **A painted grain and a fallen grain would treat compressed air differently**, since the powder pass keeps the cell's pressure in the pore and the paint no longer would.

**Verdict: not as it stands.** No player lays a block in one tick; that is the probe's case. For the block a player does lay, this halves a wait of minutes and brings a state that never sleeps.

### 6.4 Change the link's rate

Row E alone; H and M with the paint's changes. `PORE_SHIFT` 1: a link moves a half of the equalising transfer.

**What it buys.** It is the only lever on the root, so it is the only one that moves every slow case, the steam scene included: each is halved (stroke 1 553 to 781, 30 rows 9 213 to 4 322, steam 716 to 391). With the paint's changes on top the stroke reaches 297 to 371 ticks.

**What it costs.**

- **It changes the world's physics, not an input's rule.** Gas goes through every pile twice as fast: a pocket of pressure under sand vents in half the time.
- **It sits on the edge of stability.** In two dimensions a half a link is the largest step at which the scheme does not grow; a checkerboard of equal pores would flip every tick, keep its size and never fade. No run showed this and every run slept, but nothing proves it cannot happen. Gas design 4.3's sentence "pile-to-pile pairs keep the quarter clamp, so the scheme stays stable in full cells" would no longer hold as written.
- **15 unit tests fail**, 13 of them in the gas pass's own suite, on numbers: the tests that ask for a quality (a sealed row unchanged, a difference never growing) still find it.
- **It halves; it does not end.** A 30-row block is still awake seven minutes.

**Verdict: not now, and not as a constant flipped.** If the owner wants gas through sand quicker, the form to design is two quarter steps a tick, which doubles the rate and keeps the quarter's stability, at the cost of running the links twice. That is a design of its own and was not measured.

### 6.5 Dropped

- **Widen the band** (row F). Ten to fourteen percent for 31 failing tests and four changed hashes, because pooling and the lift of rising gas share the constant. It also leaves piles resting with twice the pressure slope.
- **Shares by the exits' capacity** (rows B and D). No effect on the stroke: a blob cell whose only exits are sand still gives the sand everything.
- **A sleeping rule for a pile "within the band".** The chunks of a slow pile are kept awake by links that move air at or above the band, so such a rule would need a looser threshold of its own. That is row F by another name, and it puts a chunk to sleep while a law would still change it.
- **The paint removes the air it replaces.** Not measured. It would end "painting into a sealed vessel raises its pressure", and since route 4 is in the powder pass it would not be expected to do better for the stroke than row N.

## 7. The controller's pick

1. **Leave the laws as they are** (6.1). Nothing measured here is a remedy for the block a player lays, and the one family of changes that fixes a case brings a state that never sleeps.
2. **If the owner's eye at the playtest says the awake block is felt** (item 33), take 6.2: make the still pile cheap. It is the only approach that changes no result, and it pays for every over-filled pile, not only a painted one. It would be the sand half of the third pass-speed round that spike 3 measured, so the two questions can be answered together.
3. **If the owner wants the wait itself shorter,** that is a question about how fast gas should move through sand (6.4), to be designed as two quarter steps a tick and measured before anything is built.

The paint's rule (6.3) is worth returning to only if the never-sleeping pocket is explained and mended first, and then only for what it does for strokes.

## 8. What is not known

Each of these is one more measuring round in a scratch copy; none was run because the pick does not rest on them.

- **Route 4's last writer.** Which statement of the powder pass raises full pile cells under the top row while their powder stays unchanged, and whether it is a law working as written or a defect.
- **Why the sealed pocket never sleeps** with the paint's two changes in.
- **Whether a half a link ever fails to fade** in a real scene, and what two quarter steps a tick cost and buy.
- **The playtest's configuration.** Every figure here is headless with the reference solver and no liquid in the vessel. The device solver with liquid present was not swept.
- **The missing test.** No test lays a block with the sandbox's own paint events and waits for sleep. Whatever is chosen, that test belongs with it; on the merged code it would pin 1 553 ticks and take about 23 seconds to run.

## 9. What the owner is asked, after the playtest

One choice, with the eye's verdict on item 33 in hand:

- **Leave it.** Nothing is built. This draft is the record of why.
- **Make the still pile cheap.** A plan for the sand half of a third pass-speed round, every result identical.
- **Shorten the wait.** A design for the link's rate as two quarter steps a tick, measured first.
