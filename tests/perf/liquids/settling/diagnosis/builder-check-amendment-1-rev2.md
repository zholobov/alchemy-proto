# Builder check: liquid settling, amendment 1, revision 2 (2026-12-14)

Read-only check of `docs/superpowers/specs/2026-12-14-liquid-settling-amendment-1-design.md` (revision 2; byte-identical to the workspace copy `diagnosis/amendment-1-revision-2.md`) against the working tree of `feature/liquids` (`stage_buoyancy.gd`, `stage_mass.gd`, `stage_density.gd`, `stage_normalise.gd`, `stage_p2g.gd`, `stage_jacobi.gd`, `stage_gradient.gd`, `stage_wall_zero.gd`, `liquid_constants.gd`, `data/substances/*.tres`), the scratch diffs `controller/scratch_tree2_all.diff` and `controller/candidate3q_mass_tree3.diff`, the probe (`settling_probe.gd`, `settling_measure.gd`, `settling_gates.gd`), the scene scripts `controller/mix_trace.gd`, `controller/film_trace.gd`, `controller/round7.sh`, `round8a.sh`, `round8b.sh`, and spot reads of `controller/notes.md`, `gates_c3p.log`, `arm_c3p/pours2__pour2_wm.log`, `mix_round7.out`. No file was changed but this one; no Godot run, no test, no git write. Arithmetic was recomputed with `python3` heredocs, integer operations only.

Constants used: G = `GRAVITY_SUBSTEP_Q` = 3 276; `INV_RHO_SHIFT` 16; `FLUID_FILL_Q` 524 288; `FRAC_ONE` 2^20; `REST_SPEED_Q` 655. Densities by `from_ppm` (floor of ppm * 2^20 / 10^6): water 1 048 576 (inv_rho 65 536), mercury 14 155 776 (4 854), oil 838 860 (81 920), acid 1 468 006, iron filings 8 252 293, sand 2 621 440, air 1 258, steam 629.

"Verified" below means recomputed or read in code; "read" means taken from the document or a log without an independent check.

---

## Part 1. Questions I would still need answered, ranked

1. **Which twin class forms `rho_liquid`: `LiqMass` (stage 3b, as the scratch's `_run_q` did) or `LiqDensity` (stage 3c, as section 7 puts it on the device)?**
   Why it changes the plan: the device's stage parity (`tests/integration/liquids/test_liquid_parity_stages.gd`, clause 11 and the per-stage rows of `liquid_dispatch_plan.gd`: `liq_mass` is `liq_p2g` part 1, `liq_density` is `liq_normalise` part 1) runs each stage alone and asks the device's buffers to equal the twin class's. Section 7 has 3b write a per-cell, per-substance slab bank and 3c walk the table and add `total * rho_liquid` to the mass words. If the twin law task builds it the scratch's way (everything in 3b), Task 16 has to move twin code and re-derive the stage-alone tests, and 8.9's "the mass words by hand" means a different buffer after 3b. It also decides whether `LiquidState` gains the slab bank now (cleared with stage 1, out of the hash like `fill_all`). Section 5.5's heading ("stages 3b and 3c") allows either; section 7 says "the twin is the reference" and "the formulation is the builder's". The author could settle it in one sentence (my reading: mirror section 7's split from the start).

2. **Is C22 in force for the plan, or still the owner's to grant?**
   Why: the status line and section 4, item 5 say the owner chose "this document's course, with C22" (section 12's way 1 is defined as "with C22"), but 8.8 still says C22 "stands only if the owner says so" and "is the owner's first question", and risk 32 says "C22 proposes". If C22 is in force, a law task (or Task 14) changes `settling_gates.gd`'s K8 (a new motion clause, the sleep clause reported only) and the run of record has no known red gate. If not, the run of record is planned with K8 expected to fail in `pour2:wm` and the plan has to say what happens then. The owner's to confirm; the author's to bring 8.8 and risk 32 into line.

Not asked, because the document leaves them to the builder or I could decide them: the slab bank's layout on the twin and the device; whether the scene scripts of the `rows` set go into `settling_scenes.gd` as a `FORM_TWIN` set; the depth of the creeping column; the test that drives N15 at the table's edge (see part 4, item 3 for what it must lay).

---

## Part 2. The worked figures and bounds, recomputed

### S25 (5.5, 5.7, 8.9)

| claim | recomputed | holds? |
| --- | --- | --- |
| Mercury under water by eighths (8.9): 1 253 376, 1 867 776, 2 891 776, 4 325 376, 6 168 576, 8 421 376, 11 083 776 | at a total of `FRAC_ONE`, amounts k * 2^17 of mercury under (8 - k) * 2^17 of water, the document's rounding: 1 253 376; 1 867 776; 2 891 776; 4 325 376; 6 168 576; 8 421 376; 11 083 776. The scratch's first rounding gives the same seven (every boundary's square is a multiple of 2^20 here) | yes, all seven |
| The weights of a cell sum to `FRAC_ONE` exactly in the document's rounding | the top slab's `ht` is (total << 20) / total = 2^20 exactly and the bottom's `hb` is 0, so the floored squares telescope to 2^20 for any total and any slab count | yes |
| ...and may fall short in the scratch's first rounding | floor((A - B) / 2^20) is floor(A / 2^20) - floor(B / 2^20) or one less, so each inner boundary can cost one quantum. 1 q each of mercury, water, oil: weights 116 508, 349 524, 582 543, sum 1 048 575 (one short); in the document's rounding 116 508, 349 524, 582 544, sum 1 048 576 | yes |
| One quantum each of the three reads 2 388 416 (document), 2 388 415 (floor of the difference) | 2 388 416 and 2 388 415 | yes |
| Three slabs, 2 / 3 / 3 eighths of mercury, water, oil: 1 739 980 | 1 739 980 (weights 65 536, 344 064, 638 976) | yes |
| 3 eighths 2 891 776 and 5 eighths 6 168 576 against 1 048 576 and 14 155 776 as built | as built the held minority loads as its cell's leader (3/8 cell water-led, 5/8 mercury-led), so the cells read water and mercury exactly | yes |
| They differ by 3 276 800, 3.125 cells of water, the difference of their true weights | 6 168 576 - 2 891 776 = 3 276 800 = 3.125 * 2^20; true means 5 963 776 and 9 240 576 differ by 3 276 800 (a^2 - (1 - a)^2 = 2a - 1) | yes |
| Section 1: a step of 12.5 cells of water | 14 155 776 - 1 048 576 = 13 107 200 = 12.5 * 2^20 | yes |
| Lone drop, a quarter: 1 048 576 + 13 107 200 / 16 = 1 867 776; an eighth 1 253 376 | 1 867 776 and 1 253 376, both at a full cell (the drop is a larger fraction of a cell under full: 1 000 q of water short reads 1 869 338, 20 000 q short 1 899 938; a unit test has to lay the cell full) | yes |
| Candidate 3's reading of the same cell: 4 325 376 | 1 048 576 + 13 107 200 / 4 = 4 325 376 | yes |
| "over-reads that layer's sideways push by 2 / a" (5.5) | against the true push of the layer (excess Δ g a^2 / 2 over the cell's height) the bottom pressure on the whole face gives Δ g a, a factor 2 / a. Against the solver's own convention, which S25 adopts (a cell of one liquid is also pressed with twice its mean head), the over-read is 1 / a (4 for a quarter, not 8) | holds as worded (against the physical push); the figure that drives a neighbour imbalance in the solver is 1 / a |
| Risk 33: 3 eighths weighs 5 963 776, reads 2 891 776; 1 and 3 eighths differ by half the true difference; 5 and 7 by half as much again | 1 638 400 against 3 276 800 (half); 4 915 200 against 3 276 800 (1.5 times) | yes |
| 8.9, cell E of `normalise_two_fills_bubble`: sand unheld reads 1 048 576 | cell (2, 1), three waters and one sand, cell D under it empty: the sand fits below, so it is not carried; it joins the water slab, one slab, `rho_liquid` = 1 048 576, mass 524 288, rho 1 048 576 (the test today expects 1 441 792) | yes |
| A cell of one substance reads its `density_q`, the law in force bit for bit (also over full) | one slab, weight 2^20, `rho_liquid` = d, `total * d` = the sum of the particles' products | yes |
| 3.6 and 5.4: in one liquid with no gas the two `inv_rho` of a vertical face are equal | a `FLUID` cell of one substance reads rho in d - 2 .. d; for every carried liquid and sediment of the registry 2^36 / (d - j), j = 0, 1, 2, is one value (water 65 536, mercury 4 854, oil 81 920, acid 46 811, hot water 68 985, iron filings 8 327, sand 26 214, salt 30 340, sulfur 31 659, charcoal 43 690) | yes for the registry (not a law for any table) |

### S24 and S22 with S24 (5.4, 5.7, 8.9)

| claim | recomputed | holds? |
| --- | --- | --- |
| Mercury under nothing: 214 695 936 / 4 854 = 44 230 | 44 230.3, floor 44 230 | yes |
| Under a quarter-cell water film: + 1 638 = 45 868 | `p_a` = ((262 144 * 3 276) << 16) / 2^19 / 65 536 = 1 638; one unknown, p = (4 854 * 1 638 + 3 276 * 65 536) / 4 854 = 45 868, reached in one sweep from any start | yes |
| Under a `FLUID` cell of water: + 3 276 = 47 506 | exact rational solution 3 276 and 47 506.3; with the integer sweep and the stopping rule (P_SETTLE_Q 1) (3 276, 47 506) is a fixed point, but a two-cell column (walls at the sides, floor below, `AIR` above) solved from p = 0 settles at (3 274, 47 504) inside the stopping band | holds as "a fixed point" (8.9's wording); a test that solves from 0 reads 47 504, so 8.9's test has to lay the pressure, or accept the band |
| As built 3 276 + 214 695 936 / 35 195 = 9 376 | (65 536 + 4 854) / 2 = 35 195; 6 100; 9 376 (the same cold two-cell solve gives 9 373) | yes |
| 5.4: mercury under a `FLUID` water cell read 6 100 for its own cell | 214 695 936 / 35 195 = 6 100.2 | yes |
| **5.7: "the mercury's pressure fell by 34 850 as the film over it passed half a cell"** | **34 854**: the bullet's own figures, 44 230 - 9 376. 34 850 is 44 226 (the read figure section 1 quotes) - 9 376; the first check noted the same slip in draft 1, and this bullet is new text | **no: 34 854** |
| 8.9: the face's weight 4 854 (water over mercury) and 65 536 (mercury over water), one value in stage 8 and 9 | the lower cell's `inv_rho` | yes |

### N14, N15 (6.2)

| claim | recomputed | holds? |
| --- | --- | --- |
| N14: a vertical face weighs one `FLUID` cell's `inv_rho`, at most 532 709 121; four at most 2 130 836 484 | 2^36 / 129 = 532 709 121 (remainder 127); 4 * 532 709 121 = 2 130 836 484 < 2^31 - 1 = 2 147 483 647 | yes |
| N14: a face over a cell of gas now weighs that cell's `inv_rho` whole, about twice the mean | the lower cell is the gas cell; the mean of a gas cell's large `inv_rho` and a liquid's small one is about half the former | yes |
| N15: `hb`, `ht` at most 2^20; `ht * ht` at most 2^40, one product in two words; `w` non-negative | `top <= total`, so (top << 20) / total <= 2^20; (top << 20) < 2^51 for a word total, a 64-by-32 division; `ht >= hb` | yes |
| N15: `density_q * w` under 2^26 * 2^20; the sum at most the densest slab's `density_q` * 2^20 | the table's edge (32 * `density_q` < 2^31) gives `density_q` < 2^26; the weights sum to 2^20 exactly in this rounding, so the sum is under 2^46, one two-word value | yes |
| N15: `rho_liquid` between the lightest and densest slab | the weights sum to 2^20, each non-negative, so the sum lies between min * 2^20 and max * 2^20 and the floor of the shift between min and max | yes (document's rounding only) |
| N15: `total * rho_liquid` is an amount by a density | a word (`fill_liquid`) by at most 2^26 - 1: one 32-by-32 product | yes |
| N15: stage 3c's bounds hold word for word: `rho` at least 129 in a `FLUID` cell, `inv_rho` at most 532 709 121, four weights inside a signed word | Checked against the derivation in `stage_density.gd`'s header: it needs (a) the sum at most the fill times the largest density of the cell's own substances, and (b) d, the amount-weighted mean of the densities loaded, at least the lightest. Under S25 the sum is `total * rho_liquid` plus gas products at R24's densities: (a) holds since `rho_liquid` <= the densest slab, a substance of the cell's particles; (b) holds since `rho_liquid` >= the lightest slab >= 131 and every gas density >= 131. Then rho >= floor(m * d / (m + 1)) >= d - 2 for a `FLUID` cell; searched over fills 2^19 to 2^21 at d = 131 the least rho is 129 (at fill 524 289), `inv_rho` 532 709 121 | yes. The header's premise sentence ("`rho_used` is a particle's own density or the cell's dominant substance's") no longer describes stage 3b and has to be restated; its bounds stand |
| N15: in the first rounding a 131 cell reads 130, stage 3c's floors take it to 128, `inv_rho` 2^29, four such weights pass the signed word by one | d = 130 in a `FLUID` cell: least rho 128 (at fill 528 353); 2^36 / 128 = 536 870 912 = 2^29; four are 2^31 = 2 147 483 648, one over 2^31 - 1 | the chain holds; the example as worded cannot occur (part 4, item 3): it needs two slabs of different densities at the edge, e.g. 1 q of a 132 substance under 524 288 q of a 131 substance reads 130 in the first rounding and 131 in the document's |
| N11, N13 | unchanged text; the first check verified them | not rechecked |

Count of figures that differ: **1** (5.7's 34 850, by arithmetic 34 854). Two figures hold only in a stated sense: 47 506 (a fixed point, not where a cold solve lands) and 2 / a (against the physical push, 1 / a against the solver's convention).

---

## Part 3. The laws against the scratch code, term for term

Scratch run named by the brief: `DIAG_VARIANT=256890` (digits 2, 5, 6, 8, 9, 0: S19, S20, S22's value, the borne clause, the resting amount, S24; digit 7, S23, off) with `DIAG_MASS=p` in tree3 (`candidate3q_mass_tree3.diff`, `_run_q` with the `p` branch).

### S24 against digit 0

- Stage 8 (`LiqJacobi.terms`, scratch): in the `TYPE_FLUID` neighbour branch, `if v0 and ny != y` (and `v0d` unset), `w = inv_rho[n] if ny > y else inv_c`: the lower cell's `inv_rho` (y grows downward), added to both `wsum` and `wp`. Horizontal faces keep the mean.
- Stage 9 (`LiqGradient._loss`, scratch): with both sides `FLUID` and `ty != hy`, `weight = inv_rho[there] if ty > hy else inv_rho[here]`: the lower cell. For a v face `there` is the upper cell, so this is `inv_rho[here]`.
- **Same as 5.4.** Gas cells are included in both (any two `FLUID` cells), as 5.4's last paragraph and risk 34 say.

### S22's last sentence against digits 6 without 7

- Scratch `air_face_weight(s, fluid, air)` returns `inv_rho[fluid]` whenever `v7` is off; stage 8's `AIR` branch adds that weight with `air_pressure` (`p_a`, or 0 for a cell that does not press); stage 9 uses it for either orientation. A face between two non-`FLUID` cells is never kept (`LiqWallZero.kept`), so no `AIR`|`AIR` face reads two `p_a`.
- **Same as 5.3.**

### S25 against `_run_q` with `p`

| clause of 5.5 | scratch | same? |
| --- | --- | --- |
| Step 1, which particles: live liquid and sediment | every particle with amount > 0 and kind not `KIND_GAS` | yes |
| Step 1, own slab where of the leading substance or held | `key = sub` unless `sub != dominant[c] and held(s, i) == 0` | yes (see the predicate below) |
| Step 1, the leader's slab where nothing holds it | `key = dominant[c]` | yes |
| Step 1, the slabs sum to `fill_liquid` | `total` summed over the slabs; `fill_liquid` is `cell_amount_liquid`, the same particles (`stage_p2g.gd`: amount > 0, kind not gas) | yes |
| Step 2, order | `sort_custom`: `density_q` descending, then id ascending; the first is the bottom (`below` starts at 0) | yes |
| Step 3, `hb`, `ht`, `w`, `rho_liquid` | `(below << 20) / total`, `(top << 20) / total`, `((ht * ht) >> 20) - ((hb * hb) >> 20)`, `acc >> 20` | yes |
| Step 4, liquid mass | `mul64(total, rho_eff)` added to the two words | yes |
| Step 4, gas | `r24 and rests_in_medium(s, i)`: the dominant's density, else its own, added to the words | yes |
| Cells with gas alone | no slab entry; gas loads as R24 | yes (5.5 is silent; "R24 for gas" covers it) |

**`held()` against `LiqBuoyancy.rests_in_medium`, clause for clause, for a liquid or sediment particle.** The scratch reaches `held()` only for a particle not of its cell's leader, so the `is_majority` half of `rests_in_medium` is the scratch's `sub == dominant[c]` test. For the rest, `held(s, i) != 0` against `supported(s, i)`:

1. Same density as the leader: `held` 0; `supported` false. Same.
2. Sinking (denser than the leader): `held` takes dest = the cell below; off the grid or obstacle gives 1; `supported` calls `carried_below`, which gives true on the same test. Then `fill_all[dest] <= FRAC_ONE - amount` gives 0 / false in both. Then `density_q[dominant[dest]] >= rho_self` gives 2 / true in both. Same.
3. Rising: dest = the cell above; `dest < 0` or obstacle gives 1 / true in both (`held` also tests `dest >= cell_count`, unreachable upward). The afloat clause: `held` tests `not sinks and fill_all[dest] < FLUID_FILL_Q`; `supported` tests `kind != GAS and fill_all[dest] < FLUID_FILL_Q`; `held` is only called for non-gas, so the same. The fit test and `density_q[dominant[dest]] <= rho_self`: the same.
4. Both read `dominant` (S19's, in both) and `fill_all` of this substep and the mask; neither reads `type`.

**The same predicate.** The document's paraphrase in step 1 ("on a packed layer...", "afloat under an `AIR` cell") is the tree's predicate as long as "packed" means "the particle does not fit" and "`AIR`" means `fill_all < FLUID_FILL_Q` and no obstacle, as `supported` reads it; "as in force" covers both.

**What the scratch does for gas:** a gas particle never enters a slab or `total`; it adds `amount * density_q[dominant[c]]` where `rests_in_medium` holds (under S19 the leader is the liquid wherever the cell holds any, so a held bubble loads as the leading liquid, not at `rho_liquid`), else `amount * density_q[own]`. As 5.5 step 4 says.

### Differences between law and scratch

Behavioural: **none** found for S24, S25 or S22's last sentence under 256890 with `p`.

In form (listed because the brief asks for every one):

1. **Where `rho_liquid` is formed.** The scratch forms it and adds `total * rho_eff` inside stage 3b (`LiqMass._run_q`); section 7 has the device's 3b fill a slab bank and 3c walk the table. Same integers in either place; the twin's placement is unstated (part 1, question 1). Partly owned (section 7: "the formulation is the builder's").
2. **Membership through the scratch's own copy of the support rule (`held`) rather than `rests_in_medium`.** Equivalent clause for clause (above); not owned, but not a difference in behaviour. The built law should call `rests_in_medium`, which keeps C21's "one predicate".
3. **`p_a`, the switches and S24's flag in statics** (`LiqJacobi.air_p`, `v0`, set in `prepare_air` at the start of stage 8 and read by stage 9). Owned in section 7 (`guard_liquids_hold_no_static_state` forbids it).

(S21's place in stage 2 against the scratch's stage 8, and `min(resting, fill_liquid)`, were settled by the first check and are owned in 12, item 4.)

---

## Part 4. What the code or the records contradict, or do not support

1. **8.8 and risk 32 against the status line and section 4, item 5** on C22: the former still put C22 as the owner's open question; the latter record the owner's choice of way 1, "with C22" (part 1, question 2).
2. **5.7, 34 850**: the bullet's own figures give 34 854 (part 2).
3. **N15's example, "a cell of the table's lightest density, 131, then reads 130"** (also `notes.md`, "read a cell of density 131 as 130"): a cell of one substance reads its `density_q` exactly in both roundings (one slab, weight 2^20), and S25's own membership never makes two slabs of one density: a minority as dense as its leader is never supported (`supported` returns false on equal densities), so it joins the leader's slab. The first rounding does fall under the lightest slab with two slabs of nearby densities (1 q of a 132 substance under 524 288 q of a 131 one: 130 against 131), so C19's reason stands; the example should name such a pair. The test 8.9 asks for at the density edge has to lay that pair, not "a 131 cell".
4. **8.9, S25, "two substances of one density (the lower id lower)"**: by item 3 a cell can never hold two slabs of one density through stage 3b, and in the document's rounding the order of two equal-density neighbours cannot change `rho_liquid` (their weights telescope to floor(t^2) - floor(b^2) whatever the boundary between them). The tie rule is therefore unobservable; the test can only drive the slab arithmetic directly and will pass with either order. (The registry has one equal pair, iron filings and iron ingot, 7 870 000 ppm; the ingot is a solid.)
5. **Section 13: "none of that text has changed but S22's last sentence"**: draft 1's 5.5 bullet "Over a denser liquid" (9 991, 20 312, 764, the S23 films), which the first check read, is replaced in 5.7 by "Mercury under water, the film growing", and N12 is gone. The figures of the new bullet are checked in part 2.
6. **8.9's S24 test, "a fixed point with the mercury cell at 47 506"**: true as a fixed point (part 2), but the solve from 0 stops at 47 504 inside the stopping band; the test's derivation comment has to say the pressure is laid, or the expected value moves.
7. **`stage_density.gd`'s header** describes stage 3b's loading as per-particle `rho_used`; under S25 the premise must be restated (the bounds hold; part 2). Not a contradiction of the law, a text the law task must change.
8. Supported by the records, spot-checked: K8 in `gates_c3p.log` ("pour2:wm sorted +24 asleep +110"); the last moving tick 177 with the stop at 147 and the spread 275 352 q at tick 178 (`arm_c3p/pours2__pour2_wm.log`, both the `moving` and the `nonzero` counts reach 0 at tick 178); every hand-built row of 3.5's S25 column and K10's scratch line in `mix_round7.out` (3|5 halves 18, alternate 8, 1|7 23, 0|8 31, the three 3|5 variants 18, mercury under oil 48, iron filings 71, films 18, 6, 1, 9, 23, drops 1, 4, 8, an eighth 1, the quarter drop's largest face 359, 3|5's spread 27 888). Not checked: the vessel and `deep:Water` figures, the game-size interface figures, the unit-suite counts.

---

## Part 5. The acceptance, as something to code

### The `rows` set (C20, 8.7)

The scenes can be coded from `controller/mix_trace.gd` and `film_trace.gd` with their defaults (7 rows, 2 full rows of the lower liquid under the interface row, 2 full rows of the upper over it, the box 16 wide in a wall ring; films: 2 full mercury rows, the film in the row above; drops: pattern `one`, `MIX_BEAD_Q` 262 144, `MIX_BASE=0` for the floor) and `controller/round7.sh`, which lists the exact arguments. Two readings remain:

1. **"mercury under water at 3|5 halves, 3|5 alternate, 1|7 and 0|8"**: the lead-in allows "in the two halves or in alternate columns", and 1|7 and 0|8 are not given a pattern. The scratch ran both in halves (`mix_1_7_half`, `mix_0_8_half`). The same holds of "mercury under oil at 3|5" and "iron filings at 3|5" (halves in the scratch).

### K10

2. **"asleep within 100 ticks of its lay"**: the probe's "at rest" (`SettlingMeasure.rest_tick`: the first tick from which every tick is wholly skipped, held 20 ticks; `_run_tick` stops the run there) or the scratch's measure (`mix_trace.gd`: the first tick of the last run of wholly skipped ticks in a fixed run of 150 ticks). A scene that sleeps at 60 and wakes at 90 passes one and not the other; the run's length is not stated (it must be at least 120 for the first reading).
3. **"its interface row"** is not defined. For the mixed rows it is the laid row holding both liquids; for the films the top row of the lower liquid (the film lies in the row above it); for a drop on a layer, either the drop's own row (then K10 asks the drop to stay in its row) or the layer's top row (then the drop is already above it and K10 fails by construction). One definition that fits every scene: the highest row laid with any of the lower liquid. ("none" itself reads as 0 q, with no 64th's tolerance; the scratch measured 0 in each.)
4. **"H1 to H5 over the set"** against "as records, with no verdict": whether the two records (acid under water, water under oil at 0|8) are judged by H1 to H5 or only printed. In the probe H3 to H5 are read only on rows at rest (`_h3`, `_h5`), so including them is harmless today (they rest at 31 and 36), but the gate line's coverage differs.

### C22 (K8's clauses, 8.8)

5. **"no particle with a velocity from 50 ticks after the stop"**: the probe keeps two counts a tick (`settling_measure.gd`): `moving` (a speed above `REST_SPEED_Q` on an axis) and `nonzero` (any velocity word not 0). They differ during flow (tick 176 of `pour2:wm`: 26 against 27) and could differ after it (a particle at exactly 655, or one a later stage gave a velocity). "With a velocity" reads as `nonzero` at each tick's end, but the text should say so; the scratch's "last tick with a moving particle" is the same tick under both counts in the one log I read.
6. **Whether the pour must still come to rest by its run's end.** Today's K8 code requires a rest tick (`waited >= 0`), and H3 to H5 are vacuous on a row that never rests. C22 keeps "asleep within 100 ticks" as "read and reported" and says "a pour over it with no particle moving is risk 2's measure and not a stop", but does not say whether a pour that is still sharing when its run ends (the run allows at most `POURS2_AFTER` = 200 ticks after the second start) passes K8. One engineer keeps `waited >= 0` (asleep at some tick, any tick), another drops it; "nothing unsorted at the end" then reads at rest or at the cap.

The rest of C22 has one reading: "sorted within 30 ticks of the stop" is today's `sorted_tick <= stop + 30`; the stop is the second pour's (`_stop`); "from 50 ticks after the stop" is every tick from stop + 50 to the run's end.

Count of places with two readings: **6** (the `rows` set 1, K10 3, C22 2).
