# Spike 5 report: a settle stage of bounded passes, under the relaxed rest goal

2026-12-24. A throwaway spike on the GDScript twin alone: no GLSL, no device run, no commit. The work was done in a detached worktree at `079f573` (`feature/liquids`); its whole change is `spike.diff`. The logs are in `logs/`, the tools and the list of arms in `tools/`, the running log in `logs/running-log.md`.

**The question.** The settle stage (stage 14b of the integer liquid solver, design `docs/superpowers/specs/2026-11-23-liquid-settling-design.md`) is what brings poured liquid to a right state at rest: no cell over-full, no hole, a flat surface, heavier under lighter. The stage in the tree is correct but serial in form: every pair of cells loops up to 32 times over "value every candidate, take the best, look again", and on the device that costs 37 ms for one substep of a heavy tick and 44 s for a crowd of 1 200 slivers in one cell. The owner relaxed the goal from exact rest to "leftover motion too small to see". Is there a settle law built only from steps that are small, bounded work for one GPU thread, that gives the right state under that goal, with the books exact and the result independent of thread order, and how much work per thread does it need?

## 1. The answer

**Found a law, with three reservations.** A settle law of two bounded passes a phase (a thread per pair plans, a thread per particle obeys; no pass loop, no candidate valued against another) brings every one of the 58 family and 8 outside scenes to rest at a fixed point within 50 ticks of the stop, with no cell over, no hole, nothing unsorted and a surface flat to under a sixteenth of a cell, and it does so with the books exact on every tick of every run, the same end hash with the threads of every pass reversed or shuffled, and the motion gate, the rows, the heaps and all nine sink passages as in the record; the rest it reaches is exact, not merely too small to see (flicker 0 and fill motion 0 q wherever it rests).

It costs 3 770 steps a substep where the stage in the tree costs 442 142 on the same state (the game's poured scene at tick 57) and 155 steps in its heaviest thread against 50 882; on the crowd of 1 176 slivers in one cell one thread makes 5 866 steps, growing in proportion to the crowd where the tree's count grows with its square (61 million at 256).

The reservations: two liquids sort later (pour2:wm is sorted 45 ticks after the stop where the tree needs 24 and gate K8 allows 30; the family's median wait for rest is 24 ticks against 21, its latest 43 against 37); the pit of pour:Water rests 537 q over a cell, inside the dead band, so gate K5 is not met by its letter (with the dead band off the pit holds exactly a cell, but that pool never falls asleep and two-liquid scenes sort much later, so that is no remedy); and a thread's work where liquids meet is up to 8.6 walks of its pair's lists with two liquids and 13.5 with three (16 and 38 by the bound), which stretches "a few".

The arm meant throughout is F9 (`LIQ_SPIKE=flat,change,both,paceup,paydue`). It is the last of a line of arms; each earlier one failed a gate, and section 4.2 gives the mechanism and a traced example for each.

## 2. The law as built (arm F9)

The law is the file `src/liquids/twin/settle_flat.gd` of `spike.diff` (class `LiqSettleFlat`), run in the place of the tree's settle stage when the environment's `LIQ_SPIKE` holds `flat`. Arm F9 is `LIQ_SPIKE=flat,change,both,paceup,paydue`. The switches are listed in `src/liquids/liq_spike.gd` and the arms in `tools/variants.sh`. The text below describes F9; section 4 says what each switch is for.

**What is kept from the laws in the tree.** Where the stage runs (S1), the four phases of disjoint pairs a substep (S2: horizontal pairs of even columns, of odd columns, vertical pairs of even rows, of odd rows), classes and keys (S3), who takes part (S4), the loud gate (S5), the potential (S6), how a crossing particle lands (S9), the dead band of 1 024 q (S11), the share's pace by viscosity (S12), the optimum single transfer (S13), a share's energy and solutes in proportion (S14), the closed form of the exchange of two classes (S15), the sink credit in word 14 with its rate, its due line and its cap (S18), the gravity guard (N5) and the size rule at the tick boundary (6.11). The pair's gather is the tree's own (`LiqSettlePair.new`), and the arithmetic is the tree's functions (`LiqSettlePotential.optimum`, `xshare_gh_closed`, `xshare_amount`, `LiqSettleShare.paced_amount`, `LiqSettleSink.gain_of` and `share_cap`), so every product and quotient is one the stage in the tree already forms in integers.

**What is replaced.** The pass loop of up to 32 passes a pair and its candidates (S7, S8, S10, S15's choosing, S17). Nothing is valued and compared: every transfer is computed once from the pair's class sums and carried out.

### The passes of one phase

Before each phase the per-cell particle lists are rebuilt (`LiqCellLists.run`), as the tree's stage does before each of its phases. Then two passes:

| pass | one thread per | reads | writes | work of one thread |
| --- | --- | --- | --- | --- |
| plan | pair of the phase | its two cells' lists; the words of the particles in them (substance, amount, velocity, the in-flight mark, energy, solute amounts, the credit word); the cells' fields the tree's gather reads (the stage 3 fields, the pressure, the table) | six order words of each particle of its two cells: the order bits, the share's amount, its energy and two solute parts, the credit gain | a fixed number of walks of its two lists (the bound is below) |
| apply | particle | its own words and its own six order words | its own amount, energy, solute amounts, credit; when it crosses, its position on the phase's axis (mirrored across the pair's face) and its velocity and carry on that axis (zero) | no walk: a fixed handful of operations |

That is **2 passes a phase and 8 a substep**, with 4 rebuilds of the lists (the tree's stage has the same 4). No pass reads what the same pass writes: the plan reads particle words and writes order words, the apply reads order words and writes particle words.

The pairs of a phase are disjoint, so each particle's order words have exactly one writer in the plan pass, and each particle writes only itself in the apply pass. No sum, least or greatest into a shared slot is needed. This is a departure from the letter of the constraint ("a thread writes only its own element's words"): the plan thread's element is the pair, and it writes into arrays indexed by particle. The writes cannot collide, because a particle stands in one cell and a cell is in one pair of a phase.

### The plan of one pair

1. **Gather** (one walk of each list): the pair's classes, each class's amount on each side, the two fills, who takes part, whether the pair is loud, whether the gravity guard is open. In a vertical pair of more than one class (S18's predicate, the "paced" pair) every particle of the upper cell is marked upper.
2. **Single transfers**, one class after another, densest first. The optimum transfer `t` of the class by S13, on the sums as the transfers before it left them; in a loud pair, or with the guard closed, the optimum is asked without gravity (relief only, S5). Then one walk of the giving cell's list: the class's taking-part particles cross whole while the amounts before one, plus its own, come to no more than `t` (the prefix rule). The first that does not cross is the giver of the remainder. One walk of the other cell's list finds its receiver, the smallest taking-part particle of the giver's key; the share is the remainder, held to the giver's amount and the receiver's room, dropped under the dead band, paced by viscosity. When no particle of the key stands in the other cell and the remainder is at least `SIZE_MIN_Q` (16 384 q), the remainder passes as a **crossing with change**: the particle that stopped the prefix crosses whole and gives its amount less the remainder to the smallest other particle of its key that stays in its own cell (one more walk of the giving list). The class's sums and the fills are updated by what was planned.
3. **Exchanges**, in a quiet pair with the guard open and at least two classes, for each two classes: S15's closed form on the sums as step 2 left them gives the direction and the amount `v`, at most what each side holds of its class among the particles that have no order yet. Each side is delivered as in step 2 (prefix rule, then a share or a crossing with change). Both sides must deliver the same amount, or one cell ends over a cell: when they differ, `v` is lowered to the lesser delivery and both walks are made again, **at most three rounds**; still unequal, no exchange in this phase. An exchange of two shares and no whole particle is dropped under the dead band and paced by the thicker liquid.
4. **The credit** in a paced pair. Only the denser class passes down. The upper cell's particles of that class are the holders and gain the pair's rate `g` (one walk). On the side going down only a holder at a cell of credit crosses whole, and a share is held to S18's cap. On the side going up a whole particle crosses only when a due holder passes in the same exchange: it crosses whole, or crosses with change, or (too large to do either) gives the share itself. The holder that passes pays a cell of credit; every upper particle that is no holder has its credit set to 0.

### The bound on a plan thread

Let `M` be the particles in the pair's two cells and `c` its classes. A delivery is at most three walks (the giving list, the other list, the giving list again), under `2M` steps. The gather is `M`; the single transfers `2M` a class; the exchanges one walk of `M`, then for each two classes one walk for the holders and three rounds of two deliveries, under `10M`. In all

    steps <= M * (2 + 2c + 10 * c(c-1)/2) + c + c(c-1)/2

which is `4M` for one class, `16M` for two, `38M` for three. The measured figures are in section 5: the greatest of any thread in any run, for each particle of its pair, was 8.6 steps with two classes and 13.5 with three (the three-liquid pour odd:three).

So the work of a thread is a fixed number of walks of its two lists, but "a few" is stretched: it is up to 16 walks' worth for two liquids, and it grows with the square of the number of liquids that meet in one pair. Nothing in it is a loop whose length depends on how far the state is from rest: the loops are over the pair's classes and a fixed three rounds.

Two smaller points of form. In the twin the walk that finds the taker of the change asks whether a particle is among the crossers by searching a short list; on a device that is the order bit the same thread has just written, so it is no walk inside a walk, and the step counter does not count it. And steps 2 to 4 of a plan thread read what its own earlier steps wrote (its copy of the sums, its particles' order bits); they read nothing another thread of the pass writes.

### Where it departs from the controller's sketch, and why

| the sketch | as built | why |
| --- | --- | --- |
| a pass over particles adds amounts into cell sums; the pair pass then has fixed work | no sum pass; the pair thread gathers by one walk of each list | who takes part and whether the pair is loud are read per particle (S4, S5), and the classes are per pair; the walk is the cheapest step of the thread |
| a pass over particles carries out the prefix rule, each particle finding the amounts before it | the pair thread walks the list once and writes each particle its order; the particle thread only obeys | a particle that finds its own prefix walks its cell's list, so a cell of `n` particles costs `n * n` steps; the pair's one walk costs `n`. The price is the write into particle-indexed arrays noted above |
| the remainder goes to the first of the key or in proportion, the gains summed by adds | one receiver: the smallest particle of the key | one writer, no adds; the smallest first keeps particles from growing to the ceiling and keeps slivers fed |
| each class's optimum from the same sums | classes in sequence inside the thread, densest first, each on the sums the earlier left | two classes planned on the same sums both take the same room, and a cell ends over a cell |
| a transfer never exceeds the optimum | kept; and a remainder with no receiver passes as a crossing with change, so the transfer is exactly the optimum | without it a cell beside a wall keeps a step of a fifth of a cell (section 4, F1); letting the particle cross past the optimum instead ("near") kept pools moving for 50 ticks |
| the exchange capped by S18's rate written as an amount | S18 kept whole: the credit word, holders, the due line, the pay, the cap | a lone particle's passage is paced by nothing but a credit: under an amount cap alone a 1/8 cell drop of water rose through mercury two rows a substep (section 4) |
| two liquids in full cells: "find what the parallel form does" | equal amounts both ways, each side by the prefix rule and a remainder, balanced in at most three rounds, else nothing this phase | see section 4 for what it costs: later sorting in some scenes, and the cases that needed the crossing with change |

### Against the brief's list of what is not allowed

- *Matter moved farther than the neighbouring cell*: none. A crossing lands in the pair's other cell; the change of a crossing with change stays in the giver's own cell; a share passes across the pair's face.
- *A term keyed to a situation*: none. The predicates are the tree's own and are local to a pair: who takes part (S4), the loud pair (S5), the open guard (N5), the paced pair (S18: a vertical pair of more than one class). Nothing names the pit, a ledge, a wall or a row.
- *Matter deleted by a threshold*: none. The dead band drops a transfer, never matter; the stage's books are compared before and after every run of it and never differed.
- *A write whose value depends on thread order*: none (section 6).
- *A rest reached by tolerating a wrong state*: one case to be ruled on. The pit of pour:Water rests 537 q over a cell inside the tree's own dead band of 1 024 q (section 4.1 b). No cell is "over" by the probe's measure (more than a cell and its largest particle) in any scene at rest, but K5 asks for at most a cell and the tree's laws give it.

## 3. The arms against the measures

**The arms.** `rec` is the record (`tests/perf/liquids/settling/logs/record`, the laws in the tree, without the new measures; for the width set it is `tests/perf/liquids/settling/logs/record_width`, the record made after the probe's width boxes changed on Dec 22). `R0` is the laws in the tree run again in the worktree with the new measures: its end hash equals the record's in every one of the scenes it ran (82 of 82: family, outside, heap, motion, pours, pours2 and game). `F1` is the controller's sketch as written (`LIQ_SPIKE=flat`). `F4` is `flat,near,xchange`, the best arm before the sink set was run. `F9` is `flat,change,both,paceup,paydue`, the arm this report recommends. The arms between are in the table by set of `logs/digest_all_arms.md` and in section 4.2.

**The measures.** The right-state measures are the probe's own (`SettlingMeasure`, the settling design's 10.1 and 10.2) and are read here as the probe prints them: `over` is the cells holding more than a cell and their largest particle, `holes` the empty cells under liquid, `short` the cells under liquid into which the smallest particle of the cell above would still fit, `spread` the difference between the highest and the lowest column of the pool's surface in quanta (a cell is 1 048 576 q, a sixteenth of a cell 65 536 q), `unsorted` the amount of a heavier liquid lying above a lighter one in a column, `fixed point` 1 when the state at rest is a fixed point of the solver (-1 when the scene did not come to rest in its run), `books` the ticks whose identity failed. "At rest" is the tick from which the pool is asleep; "stop" is the tick the pour ends; "sorted from" is the first tick from which nothing is unsorted (-1: never).

The new measures (ruling R327) are formed in `tests/perf/liquids/settling/spk_seen.gd` (in `spike.diff`) at each tick's end, from the twin's particles and not from a readback, by the layer's own rule (`LiquidLayer.sums_of` and `encode`, and the liquid branch of `cell_compose.gdshader`):

- `fill_all` of a cell is the sum of the amounts of its live particles; `dominant` is the substance with the largest summed amount in the cell (the lower id on a tie), taken over every substance in the cell, where the readback keeps four slots.
- **The drawn state of a cell** is `0` (nothing drawn) when `fill_all < FRAC_ONE / 16` (65 536 q); else it is the pair (dominant substance, tone), the tone "partial" when the layer's G byte `min(255, fill_all * 255 / FRAC_ONE)` is at most 191 (the shader's `l.g < 0.75`) and "full" otherwise. The compose shader reads neither the liquid texture's B byte (gas, sediment) nor its A byte, so no tint enters.
- **still at**: the first tick after the stop from which no cell's drawn state changes to the run's end. **flicker**: the cell-ticks whose drawn state changed in the run's last 50 ticks. **fill motion**: the greatest change of one cell's `fill_all` between two tick ends in the last 50 ticks. A run that ended at a held rest is read as unchanged from there to the scene's cap (section 7 says why that is sound).

In every table a figure of a flat arm that is worse than the tree's is not hidden by the layout: section 4 lists them all.

### The priority scenes: the two pours and the two-liquid pours

| scene | arm | stop | at rest | sorted from | over | holes | short | spread q | unsorted q | live | fixed point | books | still at | flicker (last 50 ticks) | fill motion q | moving, nonzero at the end | first asleep | ticks run | steps most (one thread) | steps most (a substep) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| pour:Mercury | rec | 60 | 85 | 0 | 0 | 0 | 0 | 57334 | 0 | 668 | 1 | 0 | - | - | - | 0, 0 | - | - | - | - |
| pour:Mercury | R0 | 60 | 85 | 0 | 0 | 0 | 0 | 57334 | 0 | 668 | 1 | 0 | 75 | 0 | 0 | 0, 0 | 85 | 106 | 0 | 0 |
| pour:Mercury | F1 | 60 | 91 | 0 | 0 | 0 | 0 | 56545 | 0 | 513 | 1 | 0 | 76 | 0 | 0 | 0, 0 | 91 | 112 | 48 | 2870 |
| pour:Mercury | F4 | 60 | 87 | 0 | 0 | 0 | 0 | 57217 | 0 | 525 | 1 | 0 | 72 | 0 | 0 | 0, 0 | 87 | 108 | 59 | 3014 |
| pour:Mercury | F9 | 60 | 95 | 0 | 0 | 0 | 0 | 57304 | 0 | 515 | 1 | 0 | 79 | 0 | 0 | 0, 0 | 95 | 116 | 51 | 2951 |
| pour:Water | rec | 60 | 95 | 0 | 0 | 0 | 0 | 41706 | 0 | 708 | 1 | 0 | - | - | - | 0, 0 | - | - | - | - |
| pour:Water | R0 | 60 | 95 | 0 | 0 | 0 | 0 | 41706 | 0 | 708 | 1 | 0 | 74 | 0 | 0 | 0, 0 | 95 | 116 | 0 | 0 |
| pour:Water | F1 | 60 | 101 | 0 | 0 | 0 | 0 | 51623 | 0 | 628 | 1 | 0 | 75 | 0 | 0 | 0, 0 | 101 | 122 | 52 | 3514 |
| pour:Water | F4 | 60 | 97 | 0 | 0 | 0 | 0 | 46399 | 0 | 629 | 1 | 0 | 78 | 0 | 0 | 0, 0 | 97 | 118 | 53 | 3502 |
| pour:Water | F9 | 60 | 92 | 0 | 0 | 0 | 0 | 29704 | 0 | 657 | 1 | 0 | 76 | 0 | 0 | 0, 0 | 92 | 113 | 52 | 3648 |
| pour2:mw | rec | 181 | 223 | 195 | 0 | 0 | 0 | 43986 | 0 | 1386 | 1 | 0 | - | - | - | 0, 0 | - | - | - | - |
| pour2:mw | R0 | 181 | 223 | 195 | 0 | 0 | 0 | 43986 | 0 | 1386 | 1 | 0 | 223 | 0 | 0 | 0, 0 | 223 | 244 | 0 | 0 |
| pour2:mw | F1 | 184 | 267 | 209 | 0 | 0 | 0 | 70919 | 0 | 1082 | 1 | 0 | 265 | 0 | 0 | 0, 0 | 267 | 288 | 169 | 11514 |
| pour2:mw | F4 | 179 | 255 | 215 | 0 | 0 | 0 | 61434 | 0 | 1071 | 1 | 0 | 255 | 0 | 0 | 0, 0 | 255 | 276 | 163 | 11257 |
| pour2:mw | F9 | 177 | 245 | 201 | 0 | 0 | 0 | 59724 | 0 | 1064 | 1 | 0 | 241 | 0 | 0 | 0, 0 | 245 | 266 | 220 | 13881 |
| pour2:wm | rec | 147 | 257 | 171 | 0 | 0 | 0 | 78884 | 0 | 1177 | 1 | 0 | - | - | - | 0, 0 | - | - | - | - |
| pour2:wm | R0 | 147 | 257 | 171 | 0 | 0 | 0 | 78884 | 0 | 1177 | 1 | 0 | 168 | 0 | 0 | 0, 0 | 257 | 278 | 0 | 0 |
| pour2:wm | F1 | 153 | 279 | -1 | 0 | 0 | 0 | 77959 | 2036455 | 982 | 1 | 0 | 197 | 0 | 0 | 0, 0 | 279 | 300 | 178 | 9543 |
| pour2:wm | F4 | 149 | never | -1 | 0 | 0 | 0 | 57474 | 65463 | 945 | -1 | 0 | 194 | 0 | 0 | 0, 0 | -1 | 470 | 191 | 9195 |
| pour2:wm | F9 | 157 | 258 | 202 | 0 | 0 | 0 | 72907 | 0 | 905 | 1 | 0 | 199 | 0 | 0 | 0, 0 | 258 | 279 | 193 | 10100 |

### A dozen family scenes (one liquid, two liquids, ledges and a well)

| scene | arm | stop | at rest | sorted from | over | holes | short | spread q | unsorted q | live | fixed point | books | still at | flicker (last 50 ticks) | fill motion q | moving, nonzero at the end | first asleep | ticks run | steps most (one thread) | steps most (a substep) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fill:11/16 | rec | 10 | 27 | 0 | 0 | 0 | 0 | 3832 | 0 | 116 | 1 | 0 | - | - | - | 0, 0 | - | - | - | - |
| fill:11/16 | R0 | 10 | 27 | 0 | 0 | 0 | 0 | 3832 | 0 | 116 | 1 | 0 | 23 | 0 | 0 | 0, 0 | 27 | 48 | 0 | 0 |
| fill:11/16 | F1 | 10 | 26 | 0 | 0 | 0 | 0 | 7055 | 0 | 110 | 1 | 0 | 22 | 0 | 0 | 0, 0 | 26 | 47 | 47 | 466 |
| fill:11/16 | F9 | 10 | 25 | 0 | 0 | 0 | 0 | 4753 | 0 | 111 | 1 | 0 | 20 | 0 | 0 | 0, 0 | 25 | 46 | 48 | 466 |
| fill:16/16 | rec | 10 | 29 | 0 | 0 | 0 | 0 | 9767 | 0 | 119 | 1 | 0 | - | - | - | 0, 0 | - | - | - | - |
| fill:16/16 | R0 | 10 | 29 | 0 | 0 | 0 | 0 | 9767 | 0 | 119 | 1 | 0 | 24 | 0 | 0 | 0, 0 | 29 | 50 | 0 | 0 |
| fill:16/16 | F1 | 10 | 27 | 0 | 0 | 0 | 0 | 8724 | 0 | 111 | 1 | 0 | 21 | 0 | 0 | 0, 0 | 27 | 48 | 51 | 452 |
| fill:16/16 | F9 | 10 | 29 | 0 | 0 | 0 | 0 | 10276 | 0 | 110 | 1 | 0 | 25 | 0 | 0 | 0, 0 | 29 | 50 | 48 | 459 |
| a1 | rec | 13 | 40 | 30 | 0 | 0 | 0 | 14301 | 0 | 158 | 1 | 0 | - | - | - | 0, 0 | - | - | - | - |
| a1 | R0 | 13 | 40 | 30 | 0 | 0 | 0 | 14301 | 0 | 158 | 1 | 0 | 29 | 0 | 0 | 0, 0 | 40 | 61 | 0 | 0 |
| a1 | F1 | 13 | 45 | 35 | 0 | 0 | 0 | 14423 | 0 | 133 | 1 | 0 | 36 | 0 | 0 | 0, 0 | 45 | 66 | 153 | 1450 |
| a1 | F9 | 13 | 40 | 30 | 0 | 0 | 0 | 13831 | 0 | 123 | 1 | 0 | 30 | 0 | 0 | 0, 0 | 40 | 61 | 180 | 2023 |
| a3:1 | rec | 43 | 62 | 51 | 0 | 0 | 0 | 14049 | 0 | 134 | 1 | 0 | - | - | - | 0, 0 | - | - | - | - |
| a3:1 | R0 | 43 | 62 | 51 | 0 | 0 | 0 | 14049 | 0 | 134 | 1 | 0 | 52 | 0 | 0 | 0, 0 | 62 | 83 | 0 | 0 |
| a3:1 | F1 | 43 | 64 | 52 | 0 | 0 | 0 | 14272 | 0 | 124 | 1 | 0 | 53 | 0 | 0 | 0, 0 | 64 | 85 | 135 | 1369 |
| a3:1 | F9 | 43 | 61 | 54 | 0 | 0 | 0 | 14594 | 0 | 108 | 1 | 0 | 51 | 0 | 0 | 0, 0 | 61 | 82 | 146 | 1677 |
| a3:5 | rec | 13 | 50 | 43 | 0 | 0 | 0 | 12802 | 0 | 133 | 1 | 0 | - | - | - | 0, 0 | - | - | - | - |
| a3:5 | R0 | 13 | 50 | 43 | 0 | 0 | 0 | 12802 | 0 | 133 | 1 | 0 | 48 | 0 | 0 | 0, 0 | 50 | 71 | 0 | 0 |
| a3:5 | F1 | 13 | 37 | 29 | 0 | 0 | 0 | 14313 | 0 | 118 | 1 | 0 | 34 | 0 | 0 | 0, 0 | 37 | 58 | 225 | 1315 |
| a3:5 | F9 | 13 | 49 | 42 | 0 | 0 | 0 | 5865 | 0 | 119 | 1 | 0 | 43 | 0 | 0 | 0, 0 | 49 | 70 | 204 | 1546 |
| a5 | rec | 19 | 41 | 34 | 0 | 0 | 0 | 15233 | 0 | 273 | 1 | 0 | - | - | - | 0, 0 | - | - | - | - |
| a5 | R0 | 19 | 41 | 34 | 0 | 0 | 0 | 15233 | 0 | 273 | 1 | 0 | 37 | 0 | 0 | 0, 0 | 41 | 62 | 0 | 0 |
| a5 | F1 | 19 | 47 | 35 | 0 | 0 | 0 | 18775 | 0 | 254 | 1 | 0 | 39 | 0 | 0 | 0, 0 | 47 | 68 | 154 | 2755 |
| a5 | F9 | 19 | 44 | 35 | 0 | 0 | 0 | 18547 | 0 | 228 | 1 | 0 | 39 | 0 | 0 | 0, 0 | 44 | 65 | 210 | 2910 |
| a8 | rec | 41 | 55 | 48 | 0 | 0 | 0 | 63266 | 0 | 138 | 1 | 0 | - | - | - | 0, 0 | - | - | - | - |
| a8 | R0 | 41 | 55 | 48 | 0 | 0 | 0 | 63266 | 0 | 138 | 1 | 0 | 53 | 0 | 0 | 0, 0 | 55 | 76 | 0 | 0 |
| a8 | F1 | 41 | 60 | 51 | 0 | 0 | 0 | 119103 | 0 | 130 | 1 | 0 | 56 | 0 | 0 | 0, 0 | 60 | 81 | 119 | 1295 |
| a8 | F9 | 41 | 60 | 55 | 0 | 0 | 0 | 62982 | 0 | 134 | 1 | 0 | 58 | 0 | 0 | 0, 0 | 60 | 81 | 113 | 1635 |
| a6 | rec | 130 | 156 | 145 | 0 | 0 | 0 | 14449 | 0 | 171 | 1 | 0 | - | - | - | 0, 0 | - | - | - | - |
| a6 | R0 | 130 | 156 | 145 | 0 | 0 | 0 | 14449 | 0 | 171 | 1 | 0 | 146 | 0 | 0 | 0, 0 | 156 | 177 | 0 | 0 |
| a6 | F1 | 130 | 155 | 152 | 0 | 0 | 0 | 14355 | 0 | 145 | 1 | 0 | 148 | 0 | 0 | 0, 0 | 155 | 176 | 169 | 1545 |
| a6 | F9 | 130 | 152 | 147 | 0 | 0 | 0 | 3691 | 0 | 144 | 1 | 0 | 147 | 0 | 0 | 0, 0 | 152 | 173 | 221 | 2012 |
| gen:1:3:8:4 | rec | 15 | 37 | 32 | 0 | 0 | 0 | 4594 | 0 | 115 | 1 | 0 | - | - | - | 0, 0 | - | - | - | - |
| gen:1:3:8:4 | R0 | 15 | 37 | 32 | 0 | 0 | 0 | 4594 | 0 | 115 | 1 | 0 | 32 | 0 | 0 | 0, 0 | 37 | 58 | 0 | 0 |
| gen:1:3:8:4 | F1 | 15 | 40 | 32 | 0 | 0 | 0 | 211844 | 0 | 117 | 1 | 0 | 33 | 0 | 0 | 0, 0 | 40 | 61 | 167 | 1208 |
| gen:1:3:8:4 | F9 | 15 | 45 | 41 | 0 | 0 | 0 | 13949 | 0 | 94 | 1 | 0 | 42 | 0 | 0 | 0, 0 | 45 | 66 | 187 | 1576 |
| gen:1:6:8:2 | rec | 15 | 41 | 34 | 0 | 0 | 0 | 18214 | 0 | 171 | 1 | 0 | - | - | - | 0, 0 | - | - | - | - |
| gen:1:6:8:2 | R0 | 15 | 41 | 34 | 0 | 0 | 0 | 18214 | 0 | 171 | 1 | 0 | 33 | 0 | 0 | 0, 0 | 41 | 62 | 0 | 0 |
| gen:1:6:8:2 | F1 | 15 | 44 | 34 | 0 | 0 | 0 | 18102 | 0 | 155 | 1 | 0 | 35 | 0 | 0 | 0, 0 | 44 | 65 | 178 | 1611 |
| gen:1:6:8:2 | F9 | 15 | 40 | 34 | 0 | 0 | 0 | 18270 | 0 | 132 | 1 | 0 | 32 | 0 | 0 | 0, 0 | 40 | 61 | 180 | 1918 |
| gen:1:11:11:4 | rec | 47 | 75 | 62 | 0 | 0 | 0 | 18054 | 0 | 185 | 1 | 0 | - | - | - | 0, 0 | - | - | - | - |
| gen:1:11:11:4 | R0 | 47 | 75 | 62 | 0 | 0 | 0 | 18054 | 0 | 185 | 1 | 0 | 66 | 0 | 0 | 0, 0 | 75 | 96 | 0 | 0 |
| gen:1:11:11:4 | F1 | 47 | 90 | 78 | 0 | 0 | 0 | 36067 | 0 | 194 | 1 | 0 | 83 | 0 | 0 | 0, 0 | 90 | 111 | 206 | 2144 |
| gen:1:11:11:4 | F9 | 47 | 75 | 64 | 0 | 0 | 0 | 18449 | 0 | 203 | 1 | 0 | 62 | 0 | 0 | 0, 0 | 75 | 96 | 220 | 2864 |
| gen:2:3:11:4 | rec | 15 | 34 | 31 | 0 | 0 | 0 | 12350 | 0 | 188 | 1 | 0 | - | - | - | 0, 0 | - | - | - | - |
| gen:2:3:11:4 | R0 | 15 | 34 | 31 | 0 | 0 | 0 | 12350 | 0 | 188 | 1 | 0 | 28 | 0 | 0 | 0, 0 | 34 | 55 | 0 | 0 |
| gen:2:3:11:4 | F1 | 15 | 38 | 30 | 0 | 0 | 0 | 244219 | 0 | 177 | 1 | 0 | 31 | 0 | 0 | 0, 0 | 38 | 59 | 155 | 1722 |
| gen:2:3:11:4 | F9 | 15 | 46 | 36 | 0 | 0 | 0 | 18770 | 0 | 181 | 1 | 0 | 37 | 0 | 0 | 0, 0 | 46 | 67 | 193 | 2294 |
| gen:2:11:13:4 | rec | 47 | 67 | 60 | 0 | 0 | 0 | 21291 | 0 | 270 | 1 | 0 | - | - | - | 0, 0 | - | - | - | - |
| gen:2:11:13:4 | R0 | 47 | 67 | 60 | 0 | 0 | 0 | 21291 | 0 | 270 | 1 | 0 | 60 | 0 | 0 | 0, 0 | 67 | 88 | 0 | 0 |
| gen:2:11:13:4 | F1 | 47 | 79 | 65 | 0 | 0 | 0 | 32610 | 0 | 268 | 1 | 0 | 67 | 0 | 0 | 0, 0 | 79 | 100 | 192 | 2718 |
| gen:2:11:13:4 | F9 | 47 | 80 | 67 | 0 | 0 | 0 | 21692 | 0 | 269 | 1 | 0 | 69 | 0 | 0 | 0, 0 | 80 | 101 | 228 | 3404 |

### By set

| set | arm | scenes | at rest | within 50 of the stop | median wait | latest rest (+ticks) | fixed point broken | over | holes | short | unsorted > 0 | spread < 1/16 | spread < 1/64 | books bad | still: median +ticks after the stop | still: latest +ticks | flicker > 0 | fill motion most q | moving at the end | steps most (one thread) | sum most (a substep) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| family | rec | 58 | 58 | 58 | 21 | 37 | 0 | 0 | 0 | 0 | 0 | 58 | 29 | 0 | - | - | - | - | 0 | - | - |
| family | R0 | 58 | 58 | 58 | 21 | 37 | 0 | 0 | 0 | 0 | 0 | 58 | 29 | 0 | 14 | 35 | 0 | 0 | 0 | 0 | 0 |
| family | F1 | 58 | 58 | 56 | 25 | 61 | 0 | 0 | 0 | 0 | 0 | 54 | 28 | 0 | 18 | 51 | 0 | 0 | 0 | 226 | 3398 |
| family | F4 | 58 | 58 | 55 | 26 | 99 | 0 | 0 | 0 | 0 | 0 | 58 | 32 | 0 | 18 | 96 | 0 | 0 | 0 | 217 | 2927 |
| family | F9 | 58 | 58 | 58 | 24 | 43 | 0 | 0 | 0 | 0 | 0 | 58 | 29 | 0 | 17 | 34 | 0 | 0 | 0 | 249 | 3531 |
| outside | rec | 8 | 8 | 8 | 15 | 18 | 0 | 0 | 0 | 0 | 0 | 8 | 6 | 0 | - | - | - | - | 0 | - | - |
| outside | R0 | 8 | 8 | 8 | 15 | 18 | 0 | 0 | 0 | 0 | 0 | 8 | 6 | 0 | 5 | 12 | 0 | 0 | 0 | 0 | 0 |
| outside | F1 | 8 | 8 | 8 | 15 | 20 | 0 | 0 | 0 | 0 | 0 | 8 | 6 | 0 | 5 | 13 | 0 | 0 | 0 | 50 | 756 |
| outside | F4 | 8 | 8 | 8 | 15 | 17 | 0 | 0 | 0 | 0 | 0 | 8 | 6 | 0 | 5 | 13 | 0 | 0 | 0 | 54 | 759 |
| outside | F9 | 8 | 8 | 8 | 15 | 16 | 0 | 0 | 0 | 0 | 0 | 8 | 6 | 0 | 5 | 13 | 0 | 0 | 0 | 56 | 802 |
| heap | rec | 4 | 4 | 4 | 15 | 32 | 0 | 0 | 0 | 0 | 0 | 4 | 1 | 0 | - | - | - | - | 0 | - | - |
| heap | R0 | 4 | 4 | 4 | 15 | 32 | 0 | 0 | 0 | 0 | 0 | 4 | 1 | 0 | 10 | 21 | 0 | 0 | 0 | 0 | 0 |
| heap | F1 | 4 | 4 | 4 | 14 | 32 | 0 | 0 | 0 | 0 | 0 | 4 | 1 | 0 | 9 | 21 | 0 | 0 | 0 | 26 | 842 |
| heap | F4 | 4 | 4 | 4 | 14 | 32 | 0 | 0 | 0 | 0 | 0 | 4 | 1 | 0 | 9 | 21 | 0 | 0 | 0 | 26 | 842 |
| heap | F9 | 4 | 4 | 4 | 14 | 32 | 0 | 0 | 0 | 0 | 0 | 4 | 1 | 0 | 9 | 21 | 0 | 0 | 0 | 26 | 842 |
| motion | rec | 2 | 2 | 2 | 13 | 14 | 0 | 0 | 0 | 0 | 0 | 2 | 2 | 0 | - | - | - | - | 0 | - | - |
| motion | R0 | 2 | 2 | 2 | 13 | 14 | 0 | 0 | 0 | 0 | 0 | 2 | 2 | 0 | 7 | 9 | 0 | 0 | 0 | 0 | 0 |
| motion | F1 | 2 | 2 | 2 | 11 | 14 | 0 | 0 | 0 | 0 | 0 | 2 | 2 | 0 | 7 | 9 | 0 | 0 | 0 | 96 | 383 |
| motion | F4 | 2 | 2 | 2 | 13 | 14 | 0 | 0 | 0 | 0 | 0 | 2 | 2 | 0 | 5 | 10 | 0 | 0 | 0 | 81 | 397 |
| motion | F9 | 2 | 2 | 2 | 11 | 14 | 0 | 0 | 0 | 0 | 0 | 2 | 2 | 0 | 7 | 10 | 0 | 0 | 0 | 88 | 383 |
| rows | rec | 19 | 19 | 18 | 19 | 72 | 0 | 0 | 0 | 0 | 0 | 15 | 12 | 0 | - | - | - | - | 0 | - | - |
| rows | F4 | 19 | 19 | 18 | 19 | 72 | 0 | 0 | 0 | 0 | 0 | 15 | 11 | 0 | 1 | 23 | 0 | 0 | 0 | 139 | 5553 |
| rows | F9 | 19 | 19 | 18 | 19 | 72 | 0 | 0 | 0 | 0 | 0 | 15 | 12 | 0 | 1 | 22 | 0 | 0 | 0 | 156 | 6462 |
| pours | rec | 2 | 2 | 2 | 30 | 35 | 0 | 0 | 0 | 0 | 0 | 2 | 0 | 0 | - | - | - | - | 0 | - | - |
| pours | R0 | 2 | 2 | 2 | 30 | 35 | 0 | 0 | 0 | 0 | 0 | 2 | 0 | 0 | 14 | 15 | 0 | 0 | 0 | 0 | 0 |
| pours | F1 | 2 | 2 | 2 | 36 | 41 | 0 | 0 | 0 | 0 | 0 | 2 | 0 | 0 | 15 | 16 | 0 | 0 | 0 | 52 | 3514 |
| pours | F4 | 2 | 2 | 2 | 32 | 37 | 0 | 0 | 0 | 0 | 0 | 2 | 0 | 0 | 15 | 18 | 0 | 0 | 0 | 59 | 3502 |
| pours | F9 | 2 | 2 | 2 | 33 | 35 | 0 | 0 | 0 | 0 | 0 | 2 | 0 | 0 | 17 | 19 | 0 | 0 | 0 | 52 | 3648 |
| pours2 | rec | 2 | 2 | 1 | 76 | 110 | 0 | 0 | 0 | 0 | 0 | 1 | 0 | 0 | - | - | - | - | 0 | - | - |
| pours2 | R0 | 2 | 2 | 1 | 76 | 110 | 0 | 0 | 0 | 0 | 0 | 1 | 0 | 0 | 31 | 42 | 0 | 0 | 0 | 0 | 0 |
| pours2 | F1 | 2 | 2 | 0 | 104 | 126 | 0 | 0 | 0 | 0 | 1 | 0 | 0 | 0 | 62 | 81 | 0 | 0 | 0 | 178 | 11514 |
| pours2 | F4 | 2 | 1 | 0 | 76 | 76 | 0 | 0 | 0 | 0 | 1 | 2 | 0 | 0 | 60 | 76 | 0 | 0 | 0 | 191 | 11257 |
| pours2 | F9 | 2 | 2 | 0 | 84 | 101 | 0 | 0 | 0 | 0 | 0 | 1 | 0 | 0 | 53 | 64 | 0 | 0 | 0 | 220 | 13881 |
| game | rec | 6 | 3 | 1 | 77 | 85 | 0 | 0 | 0 | 0 | 0 | 6 | 2 | 0 | - | - | - | - | 0 | - | - |
| game | R0 | 6 | 3 | 1 | 77 | 85 | 0 | 0 | 0 | 0 | 0 | 6 | 2 | 0 | 24 | 71 | 4 | 1048576 | 0 | 0 | 0 |
| game | F4 | 6 | 2 | 0 | 73 | 85 | 0 | 0 | 0 | 0 | 0 | 6 | 2 | 0 | 25 | 71 | 4 | 1048576 | 0 | 171 | 4208 |
| game | F9 | 6 | 3 | 1 | 84 | 94 | 0 | 0 | 0 | 0 | 0 | 6 | 2 | 0 | 28 | 71 | 4 | 1048576 | 0 | 202 | 4637 |
| order | rec | 4 | 1 | 1 | 37 | 37 | 0 | 0 | 0 | 0 | 0 | 4 | 3 | 0 | - | - | - | - | 0 | - | - |
| order | F1 | 4 | 1 | 1 | 24 | 24 | 0 | 0 | 0 | 0 | 0 | 4 | 3 | 0 | 20 | 23 | 3 | 915690 | 0 | 225 | 2396 |
| order | F4 | 4 | 1 | 1 | 25 | 25 | 0 | 0 | 0 | 0 | 0 | 4 | 3 | 0 | 19 | 96 | 4 | 793754 | 0 | 193 | 2341 |
| order | F9 | 4 | 1 | 1 | 36 | 36 | 0 | 0 | 0 | 0 | 0 | 4 | 4 | 0 | 17 | 30 | 3 | 753664 | 0 | 204 | 2793 |
| flips | rec | 4 | 4 | 4 | 22 | 27 | 0 | 0 | 0 | 0 | 0 | 4 | 1 | 0 | - | - | - | - | 0 | - | - |
| flips | F9 | 4 | 4 | 4 | 22 | 27 | 0 | 0 | 0 | 0 | 0 | 4 | 2 | 0 | 14 | 19 | 0 | 0 | 0 | 249 | 2953 |
| slack | rec | 1 | 1 | 1 | 15 | 15 | 0 | 0 | 0 | 0 | 0 | 1 | 0 | 0 | - | - | - | - | 0 | - | - |
| slack | F9 | 1 | 1 | 1 | 24 | 24 | 0 | 0 | 0 | 0 | 0 | 1 | 0 | 0 | 19 | 19 | 1 | 605890 | 0 | 64 | 13311 |
| sliver | rec | 12 | 12 | 12 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 12 | 12 | 0 | - | - | - | - | 0 | - | - |
| sliver | F9 | 12 | 12 | 12 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 12 | 12 | 0 | - | - | - | - | 0 | - | - |
| trap | rec | 1 | 1 | 1 | 2 | 2 | 0 | 0 | 0 | 0 | 0 | 1 | 1 | 0 | - | - | - | - | 0 | - | - |
| trap | F9 | 1 | 1 | 1 | 2 | 2 | 0 | 0 | 0 | 0 | 0 | 1 | 1 | 0 | 2 | 2 | 0 | 0 | 0 | 6 | 22 |
| eruption | rec | 2 | 0 | 0 | - | - | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | - | - | - | - | 0 | - | - |
| eruption | F9 | 2 | 0 | 0 | - | - | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | - | - | - | - | 0 | - | - |
| odd | rec | 4 | 4 | 3 | 26 | 191 | 0 | 1 | 0 | 0 | 0 | 3 | 0 | 0 | - | - | - | - | 0 | - | - |
| odd | F9 | 4 | 4 | 3 | 26 | 119 | 0 | 1 | 0 | 0 | 0 | 3 | 0 | 0 | 9 | 62 | 0 | 0 | 0 | 280 | 9759 |
| sink | rec | 9 | 0 | 0 | - | - | 0 | 0 | 0 | 0 | 1 | 9 | 9 | 0 | - | - | - | - | 0 | - | - |
| sink | F4 | 9 | 0 | 0 | - | - | 0 | 0 | 0 | 0 | 1 | 9 | 9 | 0 | 1 | 2 | 1 | 0 | 0 | 107 | 7050 |
| sink | F9 | 9 | 0 | 0 | - | - | 0 | 0 | 0 | 0 | 1 | 9 | 9 | 0 | 1 | 2 | 1 | 0 | 0 | 80 | 7080 |
| width | rec | 21 | 21 | 5 | 131 | 1291 | 0 | 0 | 0 | 0 | 0 | 10 | 0 | 0 | - | - | - | - | 0 | - | - |
| width | F9 | 20 | 20 | 5 | 147 | 1295 | 0 | 0 | 0 | 0 | 0 | 10 | 0 | 0 | 52 | 563 | 0 | 241 | 0 | 30 | 4821 |

### The sink set (K9: the substeps a tracer takes for its passage, against the count the pace derives)

| scene | the record | F9 | tracer whole (F9) | sorted from, record / F9 | first asleep (F9) | flicker, fill motion q (F9) | books (F9) | end hash equal to the record |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| sink:1 | PASS: 78 of 78 | PASS: 78 of 78 | true | 7 / 7 | 8 | 0, 0 | 0 | no |
| sink:cell_of_mercury_in_water | PASS: 532 of 532 | PASS: 532 of 532 | true | 45 / 45 | 46 | 1, 0 | 0 | no |
| sink:grain_in_water | PASS: 821 of 821 | PASS: 821 of 821 | true | 69 / 69 | 70 | 0, 0 | 0 | yes |
| sink:mercury_in_acid | PASS: 733 of 733 | PASS: 733 of 733 | true | 62 / 62 | 63 | 0, 0 | 0 | no |
| sink:mercury_in_oil | PASS: 1221 of 1221 | PASS: 1221 of 1221 | true | 102 / 102 | 103 | 0, 0 | 0 | no |
| sink:mercury_in_water | PASS: 532 of 532 | PASS: 532 of 532 | true | 45 / 45 | 46 | 0, 0 | 0 | no |
| sink:oil_in_water | PASS: first move 61 risen 39 whole true | PASS: first move 61 risen 39 whole true | true | -1 / -1 | -1 | 0, 0 | 0 | no |
| sink:sand_in_water | PASS: 821 of 821 | PASS: 821 of 821 | true | 69 / 69 | 70 | 0, 0 | 0 | no |
| sink:water_in_mercury | PASS: 267 of 266 | PASS: 267 of 266 | true | 23 / 23 | 26 | 0, 0 | 0 | no |

### The width boxes (a film or a layer laid across a floor of the named width; the record is `tests/perf/liquids/settling/logs/record_width`, the tree under the probe as it stands)

| scene | at rest, record / F9 | spread q, record / F9 | columns reached of all, record / F9 | particles above the size ceiling, record / F9 | over, holes, short (F9) | fixed point, books (F9) | still at, flicker, fill motion q (F9) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| width:90:Acid | 678 / 678 | 176337 / 176356 | 90 of 90 / 90 of 90 | 0 / 0 | 0, 0, 0 | 1, 0 | 295, 0, 0 |
| width:64:Acid | 393 / 394 | 124457 / 124342 | 64 of 64 / 64 of 64 | 0 / 0 | 0, 0, 0 | 1, 0 | 144, 0, 0 |
| width:33:Acid | 131 / 131 | 62101 / 61937 | 33 of 33 / 33 of 33 | 0 / 0 | 0, 0, 0 | 1, 0 | 35, 0, 0 |
| width:16:Acid | 37 / 37 | 28835 / 27981 | 16 of 16 / 16 of 16 | 0 / 0 | 0, 0, 0 | 1, 0 | 8, 0, 0 |
| width:90:Mercury | 164 / 164 | 167977 / 167102 | 90 of 90 / 90 of 90 | 0 / 0 | 0, 0, 0 | 1, 0 | 73, 0, 0 |
| width:64:Mercury | 99 / 98 | 115706 / 115658 | 64 of 64 / 64 of 64 | 0 / 0 | 0, 0, 0 | 1, 0 | 40, 0, 0 |
| width:33:Mercury | 36 / 36 | 55403 / 56264 | 33 of 33 / 33 of 33 | 0 / 0 | 0, 0, 0 | 1, 0 | 16, 0, 0 |
| width:16:Mercury | 12 / 12 | 22039 / 25869 | 16 of 16 / 16 of 16 | 0 / 0 | 0, 0, 0 | 1, 0 | 5, 0, 0 |
| width:90:Oil | 1291 / 1295 | 178533 / 178570 | 90 of 90 / 90 of 90 | 0 / 0 | 0, 0, 0 | 1, 0 | 563, 0, 0 |
| width:64:Oil | 750 / 751 | 126009 / 126143 | 64 of 64 / 64 of 64 | 0 / 0 | 0, 0, 0 | 1, 0 | 273, 0, 241 |
| width:33:Oil | 246 / 248 | 63419 / 63496 | 33 of 33 / 33 of 33 | 0 / 0 | 0, 0, 0 | 1, 0 | 64, 0, 0 |
| width:16:Oil | 67 / 70 | 29642 / 29530 | 16 of 16 / 16 of 16 | 0 / 0 | 0, 0, 0 | 1, 0 | 12, 0, 0 |
| width:90:Water | 473 / 473 | 174638 / 174487 | 90 of 90 / 90 of 90 | 0 / 0 | 0, 0, 0 | 1, 0 | 206, 0, 0 |
| width:64:Water | 275 / 276 | 122957 / 122274 | 64 of 64 / 64 of 64 | 0 / 0 | 0, 0, 0 | 1, 0 | 101, 0, 0 |
| width:33:Water | 93 / 92 | 61154 / 61087 | 33 of 33 / 33 of 33 | 0 / 0 | 0, 0, 0 | 1, 0 | 26, 0, 0 |
| width:16:Water | 28 / 27 | 27852 / 26934 | 16 of 16 / 16 of 16 | 0 / 0 | 0, 0, 0 | 1, 0 | 8, 0, 0 |
| width:vessel | 263 / not run | 90395 / - | 44 of 92 / - | 0 / - | - | - | - |
| width:half:90 | 479 / 478 | 174593 / 174839 | 90 of 90 / 90 of 90 | 0 / 0 | 0, 0, 0 | 1, 0 | 197, 0, 0 |
| width:half:64 | 279 / 278 | 122695 / 122738 | 64 of 64 / 64 of 64 | 0 / 0 | 0, 0, 0 | 1, 0 | 99, 0, 0 |
| width:half:33 | 94 / 93 | 60969 / 60823 | 33 of 33 / 33 of 33 | 0 / 0 | 0, 0, 0 | 1, 0 | 26, 0, 0 |
| width:half:16 | 27 / 27 | 28345 / 27141 | 16 of 16 / 16 of 16 | 0 / 0 | 0, 0, 0 | 1, 0 | 7, 0, 0 |

### The game set (four scenes of the game's own 96 by 72 world and two controls)

| scene | stop | at rest: record / F9 | first asleep: tree / F9 | sorted from: record / F9 | still at: tree / F9 | spread q: record / F9 | flicker: tree / F9 | end hash equal to the record |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| game:fill | 30 | never / never | 68 / 65 | 0 / 0 | 52 / 52 | 35777 / 31640 | 394 / 536 | no |
| game:fill_10 | 10 | 45 / 50 | 45 / 50 | 0 / 0 | 37 / 44 | 19578 / 20968 | 46 / 96 | no |
| game:laid_scaled | 10 | 95 / 94 | 95 / 94 | 0 / 0 | 81 / 81 | 60968 / 61286 | 1 / 1 | no |
| game:poured | 40 | 117 / 134 | 117 / 134 | 69 / 83 | 67 / 78 | 52189 / 51729 | 0 / 0 | no |
| game:calm | 0 | never / never | 2 / 2 | 0 / 0 | 1 / 1 | 0 / 0 | 0 / 0 | yes |
| game:level | 10 | never / never | 13 / 13 | 0 / 0 | 12 / 12 | 0 / 0 | 57 / 57 | yes |

"Never" at rest in fill, calm and level is the probe's reading of a run too short to hold a rest for its 20 ticks, under the tree as under F9; the gates H1 to H5 and H8 pass under both. The game's poured scene (two liquids) is the set's one clear difference: sorted 14 ticks later, still 11 ticks later, asleep 17 ticks later.

**Reading the last columns.** Where a row's flicker or fill motion is not 0, the run was one that the probe ends by a fixed tick count and not by a held rest, so that its last 50 ticks hold the pour and the settling themselves: the game set (80, 75, 130, 160, 11 and 24 ticks), the order set (40 to 70 ticks), the sink set (the tracer is passing), and slack (a rest at 24 in a scene capped at 60). Arm R0 shows the same on the game scenes it ran (game:fill: flicker 394 under the tree, 536 under F9, both with the pour inside the window). In every scene that came to a held rest at least 50 ticks before its cap, flicker is 0 and fill motion 0 q under every arm. (The width set's 241 q under F9 is width:64:Oil, at rest at tick 751 of a cap of 800: the window opens one tick before its rest.)

**The small sets.** flips (4 scenes), trap and slack ran under F9 and pass every gate the record passes (flips: at rest 22 ticks after the stop at the median and 27 at the latest, as the record; slack at rest at 24, the record 15, the line 60). The sliver set says nothing about the flat law: by the probe's own form it runs the tree's stage alone on a state (`SettlingMeasure.settle_alone` calls `LiqSettle.run`), and its lines are the record's. The eruption set's two rows have no settling in them and equal the record's.

The odd set (four scenes off the family's pattern) under F9: all four at rest at a fixed point, books 0, H1 to H5 pass as in the record.

| scene | at rest, record / F9 | sorted from, record / F9 | spread q, record / F9 | live, dead (record; F9) | still at, flicker (F9) | the greatest steps of a thread for each particle of its pair (F9) |
| --- | --- | --- | --- | --- | --- | --- |
| odd:pocket | 16 / 18 | 0 / 0 | 259451 / 243014 | 300, 0; 300, 0 | 5, 0 | 2.25 |
| odd:sealed (5 cells over in the record, 4 under F9; H4 has its own clause for this box) | 5 / 5 | 0 / 0 | 16772 / 17566 | 204, 0; 204, 0 | 1, 0 | 1.68 |
| odd:three (three liquids poured, the stop at 60) | 251 / 179 | 121 / 118 | 63462 / 62864 | 568, 0; 438, 0 | 122, 0 | 13.46 |
| odd:pile | 36 / 35 | 12 / 17 | 18716 / 21660 | 448, 0; 441, 7 | 13, 0 | 8.58 |

The three-liquid pour is the one run with three classes in a pair: it rests 72 ticks sooner than under the tree, and it is where a thread's work is greatest (13.46 steps a particle of its pair; the bound for three classes is 38).

### The gates over the whole of F9's logs

The probe's own gates, formed by the probe from every ROW line of F9's logs (`tools/gates.sh`; the output is `logs/gates/F9_gates.log`, to be read beside the record's `tests/perf/liquids/settling/logs/record/gates.log` and, for the width set, `tests/perf/liquids/settling/logs/record_width/gates.log`): 104 gate lines, which are the record's 109 less the five of the set `deep` (not run). 97 pass. The seven that do not:

| gate | the record | F9 |
| --- | --- | --- |
| K8 pours2 | PASS: pour2:mw sorted +14, last velocity +17, asleep +42; pour2:wm sorted +24, last velocity +30, asleep +110 | **FAIL: not met in pour2:wm**: pour2:mw sorted +24, last velocity +29, asleep +68; pour2:wm sorted +45, last velocity +49, asleep +101; nothing unsorted at the end in either |
| K5 pours | PASS | **FAIL: not met in pour:Water** (the pit 537 q over a cell, section 4.1 b) |
| H1 to H5 width | PASS, 21 of 21 boxes at rest (the width record) | read FAIL as incomplete (1 of 21 boxes missing: width:vessel, not run); "the rows given read PASS", 20 of 20 at rest |

The gates that pass, with the figures the gate prints (the record's in brackets where they differ): K1 family 58 of 58 at rest within 50 ticks of the stop; K2 family, the largest spread 10 716 q (10 725); K3 family and outside, 66 of 66 under a sixteenth of a cell, 35 within a 64th; K4 family and outside, sorted 58 of 58 and 8 of 8; K1 outside 8 of 8; K1 pours 2 of 2; K2 pours 57 304 q (57 334); K2 heap 19 279 q (19 398); K6 heap, ticks to asleep [5, 12, 17, 32] ([5, 13, 17, 32]); K7 motion, the bubble credited at tick 7 and the first landing speed 85 248; K9 sink, every count the record's; K10 rows; K1 slack; H6 order; H7 eruption; H8 game; and H1 to H5 (books, the guard, the fixed point, no cell over, no hole or short cell) in every set run.

## 4. Where it fails or is worse than the laws in the tree

### 4.1 What arm F9 still misses

**(a) Two liquids sort later, and K8 is not met in pour2:wm.** After the second pour stops, pour2:wm is sorted 45 ticks later under F9 and 24 under the tree; K8's line is 30. It still comes to rest with nothing unsorted, 101 ticks after the stop (the tree 110). pour2:mw is sorted at +24 (the tree +14; met) and at rest at +68 (the tree +42). game:poured is sorted from tick 83 (the record 69) and at rest at 134 (117). In the family the median wait is 24 ticks (21) and the latest 43 (37); the scenes that wait longest are all two-liquid ones.

Traced on gen:2:11:13:4 (two liquids, the pour stops at tick 47; `logs/smoke/trace_gen211134_R0.txt` and `_F9.txt`, one line a tick): under the tree the unsorted amount falls from 428 478 q at tick 54 to 5 270 q at tick 60 and is 0 at 63; under F9 it is still 725 930 q at tick 60, 149 642 q at 66 and 0 at 72. After that F9 spends six more ticks levelling by shares (spread 59 991 q at tick 72, 21 692 q at 78). Rest is at 80 against 67. By the stage's own counts in that run (`logs/smoke/dump_gen211134_F9_counts.txt`): of 6 659 exchanges that S15's closed form wanted, 2 233 were made, 3 456 could deliver nothing on one side, 970 were two shares under the dead band, and none was given up as unequal after the three rounds. Of the 1 072 wanted in paced pairs (the ones that sort), 905 were made. Over the run the tree took 219 swaps and 20 whole exchanges (S8's candidates); the flat law has neither, and it makes one exchange for each two classes of a pair in a phase where the tree's pair goes on for up to 32 passes. **The cause is not isolated further than that**: the three candidates are the missing swap of two whole particles, the single exchange a phase, and the exchanges with nothing deliverable on one side (a side with no particle small enough to cross, no particle of its key in the other cell, and no change possible).

**(b) The pit cell of pour:Water rests 537 q over a cell, so K5 is not met by its letter.** K5 asks that the pit cell (48, 70) hold at most a cell at rest: under F9 it holds 1 049 113 q (a cell is 1 048 576 q); under the tree 1 048 262 q. Every flat arm has it (537 to 794 q over). Mechanism: the relief of an over-full cell is the optimum single transfer, here 537 q. No particle is that small, so it would pass as a share, and a share under the dead band of 1 024 q is not made (S11). The tree gets the pit to a cell by a whole move: one particle leaves the over-full cell, which lowers compression (the first key of the potential), and a share then refills the cell to within the dead band from below. The flat law never moves more than the optimum, so it has no such step. 537 q is 0.05 % of a cell and changes no drawn byte, but it is a rest inside a tolerance where the tree's is not. **With the dead band off** (arm F10, F9 and `nodead`, run on pour:Water, pour:Mercury and six family scenes): the pit of pour:Water holds exactly 1 048 576 q and the surface's spread falls to 176 q (F9 29 704 q, the tree 41 706 q), nothing drawn changes from tick 75 on (flicker 0), no particle has a velocity; but the pool is not asleep 200 ticks after the stop, the stage still passing shares of a few quanta (the greatest change of one cell's fill between two ticks in the last 50 ticks is 14 q; 101 071 shares in the run against 29 497). That is the relaxed goal taken at its word: leftover motion too small to see, a better state, and a solver that never gets to skip the pool. The dead band off is not a better arm, though. Every scene that does fall asleep under F10 falls asleep later, and where two liquids meet it also sorts later and its picture stands later: a3:5 is sorted from tick 150 (F9 42, the tree 43) and still from 152 (F9 43). And a8, a ledge scene whose top layer reaches 8 of its 11 columns, rests with a spread of 65 543 q, 7 q over the sixteenth of a cell that K3 holds. So the dead band is doing two things in F9, ending the motion and (by the 537 q) spoiling K5 by its letter, and taking it away trades the second for the first. The eight scenes run:

| scene | stop | at rest: tree / F9 / F10 | sorted from: tree / F9 / F10 | still at: tree / F9 / F10 | spread q: tree / F9 / F10 | flicker, fill motion q (F10) |
| --- | --- | --- | --- | --- | --- | --- |
| pour:Water | 60 | 95 / 92 / never | 0 / 0 / 0 | 74 / 76 / 75 | 41706 / 29704 / 176 | 0, 14 |
| pour:Mercury | 60 | 85 / 95 / 160 | 0 / 0 / 0 | 75 / 79 / 76 | 57334 / 57304 / 31 | 0, 0 |
| fill:11/16 | 10 | 27 / 25 / 33 | 0 / 0 / 0 | 23 / 20 / 20 | 3832 / 4753 / 5 | 0, 0 |
| a1 | 13 | 40 / 40 / 69 | 30 / 30 / 37 | 29 / 30 / 38 | 14301 / 13831 / 7 | 0, 0 |
| a8 | 41 | 55 / 60 / 76 | 48 / 55 / 57 | 53 / 58 / 75 | 63266 / 62982 / 65543 | 0, 0 |
| a3:5 | 13 | 50 / 49 / 177 | 43 / 42 / 150 | 48 / 43 / 152 | 12802 / 5865 / 7 | 0, 0 |
| gen:1:3:8:4 | 15 | 37 / 45 / 67 | 32 / 41 / 34 | 32 / 42 / 33 | 4594 / 13949 / 11953 | 0, 0 |
| gen:2:11:13:4 | 47 | 67 / 80 / 144 | 60 / 67 / 82 | 60 / 69 / 85 | 21291 / 21692 / 13 | 0, 0 |

A narrower remedy was not tried: a relief of an over-full cell that is exempt from the dead band (the tree's move past the optimum does this work there), or reading K5 with the dead band's allowance. The second is a ruling, not a law.

**(c) A thread's work is more than "a few walks" where two liquids meet.** Section 5: up to 8.6 steps a particle of the pair as measured with two liquids (16 by the bound) and 13.5 with three (38 by the bound); the bound grows with the square of the classes in a pair.

**(d) The plan thread writes into particle-indexed arrays** (section 2). One writer an element, so thread order cannot matter and the order check agrees, but it is not "its own element's words".

**(e) Fewer, larger particles at rest.** Over the 72 scenes of the family, outside, heap and motion sets the pools at rest hold 10 561 live particles under F9 where the tree's hold 11 891 (11 % fewer); pour2:mw 1 064 against 1 386, game:poured 329 against 427, pour:Mercury 515 against 668. The books are exact, no particle is above the size rule's ceiling in either (the largest is 262 144 q in both), and none is dead at the end in either, so this is the size rule's merging at the tick boundary (6.11) at work on what the stage leaves, not matter lost. No measure of the brief reads the count, and the mechanism was not traced.

No other gate was found failing; the smaller differences either way (a few ticks sooner or later at rest, scene by scene) are in section 3's tables. The width boxes are neither better nor worse: against the record made after the probe's boxes took the tick's boundary (`tests/perf/liquids/settling/logs/record_width`, the tree under the probe as it stands), all 20 boxes run rest within 4 ticks of the tree's (width:90:Oil at 1 295 against 1 291, width:90:Water at 473 against 473) with the same columns reached and spreads within 4 000 q. The older width rows in `logs/record` were made before that change of the probe and are not the comparison; an earlier draft of this report read them and called F9 better, which was wrong.

### 4.2 What the earlier arms got wrong, each with its mechanism

These are the reasons for F9's switches. Each was seen in a whole set or a priority scene, traced on one example, and its remedy is in F9.

| arm | what failed | the mechanism, and the traced example | remedy |
| --- | --- | --- | --- |
| F0 (the first build) | K7: the wash's first landing speed 0, the gate asks above 64 210 (the tree 85 248) | my slip against S5: a loud pair asked the optimum with gravity on, so the pair beside the landing cell levelled the film the stream lands in. Traced with `tools/spk_wash.gd`: the landing cell held 2 to 4 particles where the tree's holds 9 to 13 | a loud pair asks for relief only (F1 on). K7 then passes in every arm: the bubble credited at tick 7, the landing speed 85 248 |
| F1 (the sketch as written) | 4 of 58 family scenes rest with a spread over a sixteenth of a cell (a8 119 103 q, gen:1:3:8:4 211 844 q, gen:1:3:13:4 252 574 q, gen:2:3:11:4 244 219 q; the tree is under a sixteenth in all) | "never more than the optimum" with no receiver. gen:1:3:8:4 at rest (`logs/smoke/dump_gen1384_f1.txt`): the wall cell (13, 8) holds 97 288 q of mercury alone, beside (12, 8) at 297 573 q; the water's optimum is 100 142 q; the two water particles there are 108 262 q and 108 181 q, both over the optimum, so neither crosses, and no water stands in (13, 8) to take a share | the crossing with change ("change") |
| F1, F0, F3 | rest in an unsorted state: pour2:wm rests with 2 036 455 q unsorted in one column (F1); gen:1:6:8:2 with 1 142 693 q (F0); a3:1 with 1 142 921 q (F3) | the exchange deadlock of two liquids in full cells. gen:1:6:8:2 (`logs/smoke/dump_gen1682_f0.txt`): the well cell (8, 10) holds water alone, 1 045 678 q, under (8, 9) of mercury alone, exactly full. Neither side has a particle of its key in the other cell to take a share, and no prefix of the mercury particles (197 152 q, 414 277 q, ...) equals a prefix of the water particles (101 212 q, 231 071 q, ...). Carried on from that state the tree sorts it in 3 ticks (1 exchange, 44 exchanges with change, 153 exchange shares); the flat law moves nothing in 60 ticks | the crossing with change inside exchanges ("xchange", part of "change") |
| F3, F4 (with "near": a whole particle may cross past the optimum when no share can be made) | pools keep moving: a3:5 rests at tick 82 (F3) and 112 (F4), the tree at 50, F1 at 37; F4's family has its latest rest 99 ticks after the stop (the tree 37); F4 never rests in pour2:wm (65 463 q unsorted at the cap of 470 ticks) | a3:5 tick by tick (`logs/smoke/trace_a35_tb.txt` against `trace_a35_r0.txt`): from tick 28 to tick 80 about 60 particles have a velocity, the unsorted amount and the spread rise and fall, and the stage makes five times the tree's shares (11 317 against 2 093). A crossing past the optimum is still a descent in its own pair, but it overshoots, the solver's other stages answer it with velocity, and the pool does not die down | "near" dropped; the unflat rest it was made for is met by the crossing with change, which moves exactly the optimum |
| F4 and every arm before it | K9: in sink:water_in_mercury the water tracer passes in 21 substeps, the pace derives 266 (the tree 267); 41 mercury particles die | my slip against S18. The pair is paced and no holder is due, so the mercury passes down as a share, up to S18's cap of 161 792 q, which is more than the whole 131 072 q particle (it empties into the receiver and dies); the water particle crosses up whole against that share. Nothing asked a credit of a whole crossing upward. The probe's CROSS lines show the tracer rising two rows a substep | "paceup": in a paced pair a whole particle crosses up only when a due holder passes down. 267 of 266 after it |
| F8 (F9 without "paydue") | 36 of 58 family scenes rest with 539 to 17 157 q unsorted (slivers of 500 to 800 q); game:poured with 5 346 q in 8 columns | a sliver of the lighter liquid under a large particle of the denser. a1 at rest (`logs/smoke/dump_a1_F8.txt`): cell (11, 9) holds 614 q of water among ten mercury particles, under (11, 8), which holds water and one mercury particle of 7 068 q. The exchange wanted is 614 q each way. The mercury particle is too large to cross whole against 614 q, so it gives a share; "paceup" then bars the sliver's whole crossing; and as two shares 614 q is under the dead band | "paydue": the due holder gives the share itself and pays a cell of credit for it, and the lighter liquid's whole particle may cross against it. 0 scenes unsorted after it |
| arms without "both" | later rest and a rougher surface in two-liquid scenes (smoke runs of 8 scenes, logs `Tf` against `Td`: a3:5 at rest 64 against 49, gen:1:11:11:4 100 against 90, a8's spread 105 157 q against 15 605 q; with "near", F4 against F6, the family's latest rest +99 against +52) | a class that moved in a single transfer of a pair was shut out of that pair's exchanges for the phase, so a pair that both levels and sorts did only one of them | "both": the exchanges are planned among the particles that hold no order yet, on the sums the single transfers left |

"hold" (a paced pair's holders gain even when no exchange is made) was tried for the same lateness as "both" and is not in F9: with "near" it did as well as "both" (F5: latest rest +53), without it worse (a8's spread 70 462 q in the smoke run `Te`).

## 5. The cost count

A step is one iteration of a walk over particles or over classes. Only the plan pass walks: its threads' steps are counted by `LiqSpike.thread` (in `spike.diff`). An apply thread makes no walk; there is one per live particle and phase.

**Passes.** 2 a phase, 8 a substep, and the 4 rebuilds of the cell lists that the tree's stage also makes. The tree's stage has no passes in this sense: in each phase every pair loops up to 32 times, and the length of the loop depends on the state.

**On the states the cost probe counted** (`tests/perf/liquids/settling/diagnosis/device/task-20/cost-probe/task-20-cost-probe.md`; the scene is run under the laws in the tree to the tick, then each stage is run once on a copy of the same state; `tools/spk_cost_scene.gd`):

| state | | phase 0 | phase 1 | phase 2 | phase 3 | a substep | the heaviest thread |
| --- | --- | --- | --- | --- | --- | --- | --- |
| poured, tick 57 (478 particles, 63 cells, 16 in the fullest) | the tree's stage, steps (the cost probe) | 154 535 | 147 518 | 131 317 | 8 772 | 442 142 | 50 882 (one pair) |
| | F9, steps of the plan threads | 1 156 | 1 175 | 955 | 484 | 3 770 | 155 |
| | F9, plan threads / apply threads | 31 / 478 | 31 / 478 | 29 / 478 | 35 / 478 | 126 / 1 912 | |
| fill, tick 52 (284 particles, 26 cells) | the tree's stage, steps (the cost probe) | 18 497 | 16 568 | 4 797 | 1 241 | 41 103 | not in the record |
| | F9, steps of the plan threads | 410 | 407 | 293 | 52 | 1 162 | 48 |

On poured the flat stage is 117 times fewer steps a substep and 328 times fewer in the heaviest thread; on fill 35 times fewer. The cost probe's counts were taken before Task 20b's memo, which cut the device's time for the same four phases from 113.5 ms to 37.1 ms; no step count was taken after it, so against the tree as it stands today the ratio in time is nearer 40 than 117. The cost probe measured about 0.9 µs a step on the device; at that figure 3 770 steps are about 3.4 ms a substep where the tree's four phases take 37.1 ms. That is arithmetic, not a measurement: no GLSL was written in this spike.

**At the heaviest ticks of whole runs** (the greatest over every substep of the run, from the probe's SPK lines):

| run under F9 | the greatest steps of one thread | the greatest sum of one substep | the most particles in one pair |
| --- | --- | --- | --- |
| pour:Mercury | 51 | 2 951 | 31 |
| pour:Water | 52 | 3 648 | 32 |
| pour2:mw | 220 | 13 881 | 35 |
| pour2:wm | 193 | 10 100 | 36 |
| game:poured | 202 | 4 637 | 39 |
| game:fill | 54 | 1 432 | 35 |
| game:laid_scaled | 23 | 1 279 | 11 |
| family, the greatest of 58 scenes | 249 | 3 531 | 51 |
| odd:three (three liquids) | 280 | 9 759 | 33 |

The greatest steps of one thread for each particle of its pair, over pairs of at least 8 particles: 8.44 in the family (a pair of 9 particles in the two-liquid scene gen:1:6:11:2), 3.00 in pour:Water, 1.66 to 2.18 in the eleven one-liquid fill scenes (from the replay run `logs/F9r`, whose SPK lines carry the figure). The odd set adds 8.58 (odd:pile) and, in the one run with three liquids, 13.46 (odd:three, a pair of 13). So one liquid costs a thread about 2 walks' worth of its pair, two liquids up to about 8.6, three up to about 13.5; the bounds are 4, 16 and 38.

**The crowd** (the cost probe's fixture, one pair, one cell of slivers; `tools/spk_crowd.gd`, phase 0):

| fixture | particles | the tree's stage, steps (the cost probe) | F9, steps | F9, the heaviest thread |
| --- | --- | --- | --- | --- |
| as laid, 64 | 63 | 7 101 | 452 | 449 |
| as laid, 256 | 251 | 28 867 | 1 768 | 1 765 |
| as laid, 512 | 502 | 57 896 | 3 526 | 3 515 |
| as laid, 1 200 (the over-full cell) | 1 176 | not counted (the device took 399.8 s for this one dispatch before Task 20b, 44.1 s after) | 5 877 | 5 866 |
| scaled, 64 | 63 | 3 637 285 | 339 | 336 |
| scaled, 128 | 126 | 16 342 753 | 649 | 646 |
| scaled, 256 | 251 | 61 168 437 | 1 272 | 1 269 |

The flat stage's steps grow in proportion to the crowd (339, 649, 1 272 for 64, 128, 256); the tree's grow with its square. On the over-full cell of 1 176 slivers the one thread makes 5 866 steps, 5.0 a particle, and in that one phase 467 slivers cross and the cell is relieved; the next three phases are 6 684, 7 557 and 3 087 steps. At 0.9 µs a step the heaviest thread is about 5 ms. At the as-laid sizes below 1 200 the cell is under-full (63 189 q to 503 509 q) and the stage changes no word of any particle, yet its one thread makes about 7 steps a particle (449 for 62): more than the 2 of a one-liquid pool. Why those walks are made where nothing moves was not looked into; they are inside the bound.

The twin's own time for the stage, a side figure only: 20 ms for the flat stage's four phases on poured at tick 57 against 137 ms for the tree's on the same machine and load; the probe's whole sets ran in about half the record's time (family 573 s against 1 522 s, game 960 s against 1 259 s, both on a loaded machine).

## 6. The order check and the books check

**Order.** The probe's `order` set runs four scenes twice, the second time with the stage's `REVERSED` flag, and gate H6 compares the end hashes. Under the flag the flat stage runs the threads of every pass in the opposite order (pairs and particles); with the switch `shuf` it runs them in a seeded shuffle instead (a different shuffle each phase and pass).

    LIQ_SPIKE=flat,change,both,paceup,paydue       tests/perf/liquids/settling/run_arm.sh F9 order
    LIQ_SPIKE=flat,change,both,paceup,paydue,shuf  tests/perf/liquids/settling/run_arm.sh F9shuf order

| scene | ticks run | end hash, threads in order | reversed | shuffled |
| --- | --- | --- | --- | --- |
| order:a1 | 60 | 2644642857072251227 | equal | equal |
| order:gen:2:6:13:2 | 60 | -5977931992706066726 | equal | equal |
| order:a3:5 | 70 | -6389728043035865111 | equal | equal |
| order:fill:11/16 | 40 | -1528019768351112152 | equal | equal |

H6 passes in both runs (`logs/F9/order.log`, `logs/F9shuf/order.log`; the hashes are in the ROW lines as `hash` and `hash_reversed`). It also passed under F0, F1, F2, F3, F4, F5, F6 and F8. It is what the form promises: a plan thread writes only the order words of its own pair's particles, an apply thread only its own particle.

**Replay.** The whole family and pour:Water were run a second time under F9 (`logs/F9r`): all 59 end hashes equal the first run's.

**Books.** The probe checks its tick identity on every tick of every scene (gate H1: amount by substance, energy, solute amounts across the whole tick), and the stage's own books before and after every run of the stage (`stage books` in the SCENE line; `LiqSettleFlat.run` compares `LiqSettle.books` and counts a difference). Under F9: H1 passes in every set run (family, outside, heap, motion, order, rows, game, pours, pours2, sink, width), `books 0` and `stage books 0` in every SCENE line. The same held in every earlier flat arm. The commands are the queue's (`run_arm.sh`), listed in section 8; the gates are read with

    grep -h '^GATE H1\|stage books' logs/F9/*.log

## 7. What the law leaves out that the tree's laws have, and what was not done

**Left out.**

- Every candidate that is valued against another: the swap of two whole particles and the whole exchange of one particle against a group (S8), the choosing among shares (S10), and the pass loop itself (S7). A pair makes at most one transfer of each class and one exchange of each two classes in a phase.
- The whole move past the optimum: the tree's move is taken while it descends, which is until the particle is twice the optimum; the flat law never moves more than the optimum. This is what leaves the pit 537 q over (4.1 b), and "near", which put it back, kept pools moving (4.2).
- S17 in full. The crossing with change is a narrower thing: only when no particle of the key stands in the other cell, only when the remainder is at least `SIZE_MIN_Q`, and the change goes to the smallest other particle of the key in the giver's own cell.
- S18's holder as the tree has it (the upper particle of a candidate that was valued). Here every taking-part particle of the denser class in the upper cell of a paced pair is a holder and gains the pair's rate. The rate, the due line, the pay and the cap are the tree's own functions. The sink set's passage counts came out equal to the record's all the same.
- The tree's asserts of 7.3 inside the stage, other than those in the gather, which is the tree's own code.

**Not done.**

- No GLSL and no device run: the brief's bound. Every time in section 5 that is not the twin's is arithmetic from the cost probe's 0.9 µs a step.
- No unit test of the flat stage, and the unit suite was not run on the worktree. With the switch off the worktree is the tree: arm R0 reproduced the record's end hash in all 82 scenes it ran (family, outside, heap, motion, pours, pours2, game).
- The cause of the later sorting (4.1 a) is narrowed to three candidates and not isolated.
- Of the record's sets, not run under F9: `deep`, and the box `width:vessel` (7 065 s in the record). All 20 other boxes of the width set ran. The set `pockets` of the risk probes (gas pockets; not a set of the record) was not run either. The sliver set ran, but by the probe's form it runs the tree's stage, so it says nothing of the flat law (section 3).
- The whole sets were run for F9 alone among the flat arms (and for F4 as far as the sink set); the arms between have the family, outside, heap, motion, order and pours sets, as section 8 lists.
- The new measures for the laws in the tree (arm R0) were taken on family, outside, heap, motion, pours, pours2 and game; for the other sets the record's rows stand beside F9's without them.
- "Still at" was read with one allowance. The probe ends a run 20 ticks after a held rest, not 100. A held rest is a fixed point (the state's hash stands and every substep is skipped), so nothing drawn can change after it, and the measure reads such a run as unchanged up to the scene's cap. Runs that never hold a rest (the sink set, some game scenes) have their figures over the run as it was, and their flicker counts the settling itself when the run ends within 50 ticks of it; the note under the table by set names them.
- The lists' rebuild before each phase is not in the step counts (the tree's stage has the same four).
- The order words are six words a particle in the twin; they were not sized or packed for a device.

## 8. Every command that ran Godot, and anything stopped or refused

All runs were headless, in the worktree `/private/tmp/claude-501/s/920716249564/scratchpad/spike5` (detached at `079f573`), with `< /dev/null`, under `timeout` (one exception, below), without `-d`, at most six Godot processes at once. `<tools>` is this folder's `tools/`; `<logs>` is the scratch directory `/private/tmp/claude-501/s/920716249564/scratchpad/s5logs`, copied here as `logs/`. The probe's `SETTLING_DIR` was `<logs>` in every run; nothing was written under either tree's `tests/perf/liquids/settling/logs/`.

**The probe, through its queue.** Each queue is

    SETTLING_DIR=<logs> SETTLING_TIMEOUT=5400 SETTLING_JOBS=<1 to 3> LIQ_SPIKE=<the arm's switches> \
      timeout 9000 tests/perf/liquids/settling/run_arm.sh <log directory> <jobs>

and each job of a queue is one process,

    timeout 5400 godot --path <worktree> --headless --script tests/perf/liquids/settling/settling_probe.gd -- --set=<set> [--scene=<scene>] < /dev/null

Every job, with its end time, exit status and seconds, is a line of `logs/<directory>/queue.txt`. The directories, their switches and their jobs:

| logs | `LIQ_SPIKE` | jobs |
| --- | --- | --- |
| `R0` | unset | family, outside, heap, motion, pours (2), pours2 (2), game |
| `F0` | `flat` on the first build, which had the loud-pair slip (the switch `loudlevel` is that slip kept; the pair `flat,loudlevel` was not run again) | family, outside, heap, motion, order, pours (2), pours2 (2) |
| `F1` | `flat` | family, outside, heap, motion, order, pours (2), pours2 (2) |
| `F3` | `flat,near` | family, outside, heap, order, pours (2), motion |
| `F2` | `flat,near,change` | family, outside, heap, order, motion, one family scene |
| `F4` | `flat,near,xchange` | family, outside, heap, motion, order, pours (2), pours2 (2), rows, game, sink (9) |
| `F5` | `flat,near,xchange,hold` | family, outside, heap, order, pours (2), motion, sink:1 |
| `F6` | `flat,near,xchange,both` | family, outside, heap, order, pours (2), motion, sink:1 |
| `F8` | `flat,change,both,paceup` | family, outside, heap, motion, order, pours (2), sink (6 of 9), game, pour2:wm, width:90:Water (stopped part way, see below) |
| `F9` | `flat,change,both,paceup,paydue` | family, outside, heap, motion, order, pours (2), pours2 (2), rows, game, sink (9), width (20 of 21, all but width:vessel), flips, eruption, trap, sliver, slack, odd |
| `F9r` | as F9 | family, pour:Water (the replay) |
| `F9shuf` | F9 and `shuf` | order |
| `F10` | F9 and `nodead` | pour:Water, pour:Mercury, six family scenes (a1, a8, a3:5, fill:11/16, gen:2:11:13:4, gen:1:3:8:4) |
| `Ta` to `Tg` | see `tools/variants.sh` | smoke runs of 5 to 11 scenes each |
| `smoke` | several | the first single-scene runs and the outputs of the tools below |

**The tools** (each `timeout <seconds> godot --path . --headless --script <tools>/<tool> -- <arguments> < /dev/null`, the arm in `LIQ_SPIKE` unless said):

- `spk_cost_scene.gd -- poured 57` and `-- fill 52` (the arm in `SPK_ARM`, `LIQ_SPIKE` unset): the scene under the tree's laws to the tick, then both stages once on copies of the state. Run for F4 and F9.
- `spk_crowd.gd -- 64 256 512 1200` and `-- scaled 64 128 256`: the crowd fixture. Run for F4 and F9.
- `spk_dump.gd -- <scene> [ticks]`, with `SPK_TRACE=1` for a line a tick, `SPK_THEN=<arm>` to carry the end state on under another arm: the dumps and traces named in section 4 (gen:1:3:8:4 under F1; gen:1:6:8:2 under F0, carried on under R0, F1, F3, F4; a3:5 at tick 45 and tick by tick under R0 and `flat,near,xchange,both,paceup`; gen:2:11:13:4 tick by tick under R0 and F9; a1 under F8).
- `spk_wash.gd`: the wash scene tick by tick under R0, F0 and F1.
- `chain_cost.sh`: the cost tools, the traces, `F9shuf` and `F10`, one process at a time (R0's game set, its last entry, was run directly instead: `SETTLING_TIMEOUT=3000 timeout 3200 tests/perf/liquids/settling/run_arm.sh R0 game`, `LIQ_SPIKE` unset).
- `gates.sh <worktree> <an arm's logs> <out>`: every gate of the probe over F9's logs, `timeout 300 godot --path . --headless --script tests/perf/liquids/settling/settling_probe.gd -- --gates=spk_gates/F9 < /dev/null`, the logs copied first into the untracked directory `spk_gates/F9` of the worktree.
- `after.sh <file> <text> <bound> <command>`: the one wait loop used. It waits for a line in a queue's output, at most `<bound>` seconds, prints "gave up" at the bound, and then runs the command.

**Parse checks**: `timeout 30 godot --headless --path . --check-only --script <file> < /dev/null` after each edit of a script.

**The first runs** (09:40 to 09:53): `fill:11/16` and `a1` under R0 and F1 through the probe (`--set=family --scene=...`), into `smoke/`.

**Slips of the run rules, and runs stopped.**

- One parse check (`godot --headless --path . --check-only --script src/liquids/twin/settle_flat.gd`, about 10:32) was started without `timeout`. It ended by itself in about a second.
- Between 09:59 and 10:03 an edit of mine left a parse error in the flat stage, and the flat runs started in that window printed a script error each substep (headless, no `-d`, so no engine abort). Their logs were invalid and are deleted; the runs were made again. A foreground command of that window ran to its scenes' caps, was moved to the background by the harness and ended by itself.
- Four queues and one chain script of mine were stopped, each by the pid it had when I started it, taken from `$!` of the command that started it and not from a listing: `kill 72663`, then `kill 72586 72626` (the three F8 queues, when F8 was superseded by F9), `kill 74775` (F9's width queue, to run the remaining boxes side by side), and `kill 76453` (`chain_cost.sh`, so that it would not start R0's game set late; the F10 queue it had started went on and finished by itself, and R0's game set was started directly). The signal ended the queue's `timeout` and its script but not the job each was running: those went on as orphans under their own `timeout 5400` and ended by themselves (F8's game, sink:sand_in_water, pour2:wm, order and width:90:Water; F9's width:half:90). Their logs are complete but keep the name `.log.part`. No process was signalled by a pattern or by a pid read from a listing; `ps` was read four times, only to see whether the orphans and the last queue were running and, at the end, that nothing of mine was left.
- One queue (`Tg`) was cut by its own `timeout 170` with four of ten jobs unrun.
- To skip two superseded jobs of a waiting queue (F3's pours2) I laid two placeholder logs in its directory; they are removed and F3 has no pours2 run.
- Four foreground shell commands ran past the harness's limit and were moved to the background by it: two `sleep`s and the report's assembling script, which ended by themselves, and one recursive `grep` over the worktree, which I stopped by its task id (TaskStop). None was a Godot run.
- **One command was refused by the hook** (`signal-guard`, about 12:03): a shell command that ran a short Python script to edit this section's draft. The script's text held the stop commands quoted in the item above, and the guard read that as Python running the signal. Nothing was signalled and nothing was meant to be; the command was not rephrased or sent again, and the same edit of the draft was made with the file-editing tool, which runs no shell.
- No write into this folder was refused.

**At the hand-back** (12:18): no queue, no job, no wait loop and no Godot process of this spike is running; every queue ran to its end or was stopped as listed above. The worktree is at `079f573` with nothing staged and nothing committed; it holds the spike's change and one untracked directory of copied logs, `spk_gates/`. The main repository was written only in this folder.
