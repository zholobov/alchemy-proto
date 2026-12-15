# Builder check: liquid settling, amendment 1 (2026-12-14)

Read-only check of `docs/superpowers/specs/2026-12-14-liquid-settling-amendment-1-design.md` against the code on `feature/liquids` (working tree, Task 14's uncommitted changes), `src/liquids/liquid_constants.gd`, `data/substances/*.tres`, the plan `docs/superpowers/plans/2026-11-23-liquid-settling.md`, and the round's records (`tests/perf/liquids/settling/diagnosis/controller/variants_all.diff`, `notes.md`, `report-to-owner.md`). No file in the repository was changed, and no Godot run or test was made. The arithmetic below was done by hand and checked in a throwaway Python script (integer floors; "oriented" means truncation toward zero, as `LiquidMath.div_oriented_i64` does).

Constants used: G = `GRAVITY_SUBSTEP_Q` = 3276; `INV_RHO_SHIFT` = 16; `FLUID_FILL_Q` (FFQ) = 524 288 = 2^19; `FRAC_ONE` = 2^20; `REST_SPEED_Q` = 655; `QUIET_SPEED_Q` = 16 384; `FLIP_NUM/FLIP_DEN` = 19/20. Densities from `from_ppm`: water 1 048 576 (inv_rho 65 536), mercury 14 155 776 (inv_rho 2^36 / 14 155 776 = 4 854), air 1 258 (inv_rho 54 625 975), steam 629 (the registry's lightest; flammable gas 1 048). G << 16 = 214 695 936.

---

## Part 1. Questions I would need answered before planning, ranked

1. **Which way did the owner answer section 12's one question: accept the stepped interface (C12), or design and measure risk 27's law (a share that founds its receiver) before the GPU port?**
   Why it changes the plan: under C12 the plan is three law tasks (S19, S20, S21 to S23), then Task 14's resumption with the re-worded H8. Under risk 27 the plan gains a new settle-stage law that is "not designed, not run" (a particle made inside the pair thread, with its own device slot rule). That needs a design text, its own measuring round and a new GPU task, all before Task 14 can pin. C12's acceptance text (8.1), H8's judges and the run of record's expected figures also change. The two branches give different plans, not variants of one.

2. **Is the amendment approved with section 12's six author's choices as written, in particular choice 1 (the new `AIR_WEIGHT_MAX_Q` and the `min` in S23) and choice 3 (S20's condition taken jointly over the four samples)?**
   Why: each choice the owner corrects changes a task's content. If the density edge is raised to about 258 instead of adding the `min`, the work moves into `LiquidTableRange` (`DENSITY_MIN_Q` 131 goes to about 259), its tests, the bound comments in stages 3c, 8 and 9 and in `liquid_constants.gd`, and the 8.8 row "the `min` at a table on the density edge" goes away. A per-axis S20 is a different law: it would need a new scratch measurement, because the figures in 3.1 are for the joint form. The status line says nothing is built before approval, so the plan can be drafted, but its law tasks cannot be fixed until this is answered.

3. **What is the run of record checked against, and does a difference stop the task?**
   Why: the plan's Task 14 Step 7 requires the record run to "equal the chosen arm's line for line; a difference is a switch's leftover". Under the amendment there is no chosen arm on the new laws: M1 is on the old laws, and the full package was run only on a scratch copy under `/private/tmp`, with env-var digit switches, without `width`, and with some sets run under a single form. Risk 29 says to trace each difference beside the scratch figures, but not whether a difference blocks the pin or the commit. By reading, the built laws equal the scratch form, so every set the scratch ran should reproduce hash for hash: the `min` never acts on the registry, and the sum in stage 2 equals the scratch's sum taken in stage 8. The plan has to say whether that equality is a hard check (any difference means stop, like a switch leftover) or a recorded comparison. It also has to say whether an intermediate arm with the switches still in is run first.

4. **Do risks 20 to 31 gate Task 14's commit, and in which task do they run?**
   Why: section 11 says "all are run at the run of record or beside it", which puts them before the pins in Task 14. The plan's own risk probes are Task 15, "on the committed tree", and risk 25's R152 fixtures are already Task 15's `pockets` set. Several of the new probes have no pass criterion: risk 22's uneven-film trace, risk 24's gas-in-a-pressing-cell scene, risk 25's 1 q scenes, risk 27's playtest and risk 31's sort time. The plan's rule ("a risk probe that fails what its risk says must hold: the task stops") cannot apply until each probe has a stated pass criterion. If they run after the commit, a failure lands on pinned, committed laws.

5. **C12's clause and C13's 160-tick run: do they change the shared table and judges in `tests/integration/liquids/test_liquid_scenarios_gpu.gd`, or only the probe's reading of H8?**
   Why: the probe takes the game scenes' lengths and judges from `TestLiquidScenariosGpu.SCENES` (`["poured", 90, ...]`) and the `judge_poured` and `judge_laid_scaled` judges. The same table drives the windowed device test and its pins. The plan's window rule says the windowed runner differs from the twin "by [the laws] and by nothing else" until Task 20. Lengthening `poured` to 160 there, or re-wording its judges, adds a second kind of difference and a re-pin on the device. The alternative is a probe-only override until Task 20.

Not asked, because the document leaves them to the plan or builder, or because I can decide them myself: whether the law tasks are their own commits; where `p_a` and the S23 weights live on the twin (the scratch's `static var`s are forbidden by `guard_liquids_hold_no_static_state`, so they go in `LiquidState` or are formed inside the sweeps); restating S20 in `tests/perf/liquids/probe_twin_solver.gd` (its `_g2p` copies stage 13's blend, and its first GATE compares it bit for bit with the base solver, so it must take S20 too); the gate the law tasks hold while Task 14's switches and failing replay pins stand; the depth of the "creeping" column.

---

## Part 2. The worked figures and bounds, recomputed

### Section 5.5

| claim | recomputed | holds? |
| --- | --- | --- |
| A top `FLUID` cell at rest with `AIR` above reads (G << 16) / inv_rho | v face with weight inv_rho[here] (stage 9 default): p * inv / 2^16 = G, so p = 214 695 936 / inv; water 3 276 | yes |
| At `rest_liquid = FFQ`, S22 gives exactly that | ((2^19 * G) << 16) / 2^19 = G << 16, then / inv | yes (the formula's limit; an `AIR` cell reaches at most FFQ - 1, which gives (1 717 564 212 >> 3) / 65 536 = 214 695 526 / 65 536 = 3 275 for water, 44 230 for mercury (equal to the `FLUID` value): within a quantum, as the text says) |
| S23 at `FFQ` gives the mean of the two inv_rho | inv_f + trunc((inv_a - inv_f) * 2^19 / 2^20) = inv_f + trunc((inv_a - inv_f) / 2) | to a quantum: equal to floor((inv_f + inv_a) / 2) unless inv_a < inv_f and the difference is odd; then one more (inv_f 65 537, inv_a 4 854: 35 196 against 35 195) |
| Head at the bottom: n under 1/2 and n + 1 from 1/2 as built; n + 2f under S22 | top `FLUID` cell under the film: p_1 - p_a = G (water on water weighs 65 536), p_a = (f * 2^20 * G) / 2^19 / 1 = 2fG | yes |
| 0.49 against 0.51: 3 276 as built (5 x 655) | (n + 1)G - nG = 3 276; 3 276 / 655 = 5.0 | yes |
| under S22 "0.02 of that, 65 q" | rest = 513 802 (0.49 * 2^20); p_a = (513 802 * 3 276 >> 3) / 65 536 = 210 401 919 / 65 536 = 3 210; 3 276 - 3 210 = **66** (65.5 before the floors) | holds to a quantum |
| 9 376 (mercury under a `FLUID` water cell) | face weight (65 536 + 4 854) / 2 = 35 195; 214 695 936 / 35 195 = 6 100.18, floor 6 100; 3 276 + 6 100 = 9 376 | yes |
| 44 230 (mercury under an empty `AIR` cell) | 214 695 936 / 4 854 = 44 230.3, floor 44 230 | yes (the step 34 850 uses the read 44 226; by arithmetic it is 34 854) |
| 0.4 film: 2 620 + 214 695 936 / 29 126 = 9 991 | rest 419 430; p_a = (419 430 * 3 276 >> 3) / 65 536 = 171 756 585 / 65 536 = 2 620; weight 4 854 + trunc(60 682 * 419 430 / 1 048 576) = 4 854 + 24 272 = 29 126; 214 695 936 / 29 126 = 7 371; 2 620 + 7 371 = 9 991 | yes |
| 0.1 film: 655 + 214 695 936 / 10 922 = 20 312 | rest 104 857; p_a = 42 938 941 / 65 536 = 655; weight 4 854 + 6 068 = 10 922; 214 695 936 / 10 922 = 19 657; 655 + 19 657 = 20 312 | yes |
| 764 q toward the thicker film | (20 312 - 9 991) * 4 854 / 65 536 = 10 321 * 4 854 / 65 536 = 764.4, so 764; the higher pressure is under the 0.1 film, so the flow is toward the 0.4 film | yes |
| **The still column: creeping speed "about 19 * 67 = 1 273"** | **Does not hold as derived.** The blend is v' = v + 19(pic - old)/20 + (pic - v)/20. In the still column the slack is in the new field (notes: "after the projection every v face reads +67 to +205"), so pic = old + s, not 0. The fixed point is 19s/20 + (old + s - v)/20 = 0, so v = 20s + old, at least **20 * 67 = 1 340** (integer iteration 1 327). The 19s figure comes from taking pic = 0 in the PIC term (integer iteration of that model: 1 260). notes.md itself says "near 20 times the slack", and 8.8's "about fourteen rows" is 655 / 20 = 33 q, the 20x model. 5.2's sentence "creeping at about 19 times the slack (where the FLIP share's 19/20 of the slack equals the PIC share's 1/20 of the speed)" has the same slip. | no (20x, about 1 340) |
| **"under S20 a particle at 1 350 q is under 655 after fifteen substeps"** | Under S20, v' = v + trunc((pic - v) / 20). With pic = 0 the iteration gives 15 substeps (632). With pic equal to the slack this same bullet assumes: pic = 67 gives **16** (638), pic = 205 gives **19** (642). | only for pic = 0; 16 to 19 substeps with the slack in the field (still well within two ticks; no law depends on it) |
| The eruption's cell: air ties water, air named as built and water under S19 | air is the lowest id (notes: dominant water 4, mercury 8, air lowest); strict ">" keeps the lower id on a tie; under S19 the gas is out of the ranking where `fill_liquid > 0` | yes (also: 2^36 / 1 258 = 54 625 975, as section 1 says) |

### Section 6.2

| claim | recomputed | holds? |
| --- | --- | --- |
| N10: `rest_liquid <= fill_liquid`, under FFQ in an `AIR` cell | rest ≤ fill_liquid ≤ fill_all < 2^19 in an `AIR` cell | yes |
| N11: 524 287 * 3 276 = 1 717 564 212, a positive word | 524 288 * 3 276 = 1 717 567 488; minus 3 276 = 1 717 564 212 < 2^31 = 2 147 483 648 | yes |
| (x << 16) / 2^19 = x >> 3, at most 214 695 526 | floor(1 717 564 212 / 8) = 214 695 526 | yes |
| inv_rho ≥ 1 024 (densest 67 108 863) | 2^36 / (2^26 - 1) = 1 024.00002, floor 1 024; the table edge is 32 * density_q < 2^31, so density_q ≤ 2^26 - 1 | yes |
| p_a ≤ 209 663 < 2^18, under one cell's head | 214 695 526 / 1 024 = 209 663; 2^18 = 262 144; rest < FFQ, so p_a ≤ (G << 16) / inv | yes |
| `AIR_WEIGHT_MAX_Q` = 2^36 / 129 = 532 709 121 | 129 * 532 709 121 = 68 719 476 609, remainder 127 | yes |
| N12: `min(...) - inv_f` under 2^29; rest under 2^19; product under 2^48 | 532 709 121 < 2^29 = 536 870 912; both terms in [0, MAX] | yes |
| The weight lies between inv_f and the mean, a positive word ≤ MAX | the factor rest / 2^20 < 1/2 and the quotient is oriented, so it stays between; inv_f ≥ 1 024 > 0 | yes |
| Four weights ≤ 2 130 836 484 | 4 * 532 709 121 = 2 130 836 484 < 2^31 | yes |
| Without the `min`: inv_rho up to 1 057 222 719 at rho 65; the mean 794 965 920; two such faces and two `FLUID` faces pass 2^31 | 2^36 / 65 = 1 057 222 719; (1 057 222 719 + 532 709 121) / 2 = 794 965 920; 2 * 794 965 920 + 2 * 532 709 121 = 2 655 350 082 > 2 147 483 648 (the S23 weight approaches the mean only as rest goes to FFQ, but stays above 2^31 for rest near FFQ) | yes |
| The `min` never acts on today's registry (an `AIR` cell's inv_rho ≤ 218 851 836, steam's) | `AIR` rho ≥ floor(m * d / (m + 1)) ≥ floor(d / 2) for m ≥ 1; the lightest density loaded is steam's 629 (under S19 no liquid is loaded as a gas), so rho ≥ 314 and inv_rho ≤ 2^36 / 314 = 218 851 836 < MAX | yes |
| It acts only below a density of about 258 | the `min` acts when rho_a ≤ 128, which needs floor(d / 2) ≤ 128, so d ≤ 257 | yes |
| N13: weight under 2^29 times p_a under 2^18, inside the 2^62 chain | < 2^47 | yes |
| N13: stage 9's difference p - p_a is covered by B4 | p_a ∈ [0, 2^18); the only new term is a non-negative word under 2^18, asserted where formed | yes as worded (B4 open, as the text says) |

### Section 8.8's test values

| value | recomputed | holds? |
| --- | --- | --- |
| Blend as in force: 1 012 | 1 000 + trunc(60 * 19 / 20) + trunc((100 - 1 000) / 20) = 1 000 + 57 - 45 = 1 012 | yes |
| Under S20: 955 | 1 000 + 0 - 45 = 955 (40, 100 < 655, so S20 applies if the other axis's two samples are under 655 too; the test has to set those) | yes |
| S22 water at a quarter cell: 1 638 | rest 262 144, inv 65 536 (rho exactly 2^20: m = fill, rho = m * 2^20 / fill); (262 144 * 3 276) >> 3 = 107 347 968; / 65 536 = 1 638 | yes |
| at FFQ - 1: 3 275 | 214 695 526 / 65 536 = 3 275.99, floor 3 275 | yes |
| Fixed point of a `FLUID` water cell under a quarter cell at rest: 4 914 | top face kept and given G (stage 6), bottom face a wall (not given G), div = -3 276; one contributing neighbour, so p = (65 536 * 1 638 + 3 276 * 65 536) / 65 536 = 1 638 + 3 276 = 4 914, exact from any start | yes (with walls left, right and below; with a `FLUID` neighbour beside it the value depends on that cell) |
| S23 water on water: 65 536 at any share | inv_a = inv_f = 65 536, so the second term is 0 | yes |
| The pair across the threshold drives under the rest speed | 3 276 - 3 275 = 1, times weight 65 536 / 2^16 = 1 q | yes |

---

## Part 3. The worded laws (S19 to S23) against the scratch code (digits 2, 5, 6, 7, 8, 9)

Compared clause by clause:

- **S19 against digit 2** (`stage_normalise.gd`): the ranking is over non-gas, live particles' per-substance sums where `cell_amount_liquid[c] > 0` (equal to `fill_liquid[c]`), the lower id on a tie by strict ">". Otherwise `cell_sub_amount` is used, and it is left unchanged. **Same.**
- **S20 against digit 5** (`stage_g2p.gd`): all four of |pic_x|, |pic_y|, |old_x|, |old_y| strictly under 655 sets old = pic, so the FLIP term trunc(0 * 19 / 20) = 0. The PIC term, the rest rule and the cap follow as before. **Same.**
- **S21 against digit 9** (`stage_jacobi.gd`, `prepare_air`): non-gas, amount ≠ 0 particles with |vx| and |vy| strictly under 16 384, summed by `cell_of_particle`. Between stage 2 and stage 8 the twin's substep runs LiqNormalise, LiqMass, LiqDensity, LiqWallZero, LiqSaveVel, LiqGravity and LiqDivergence, and none of them writes a particle word, so the sums are equal. The `min` with `fill_liquid` is a no-op. **The difference is the one section 12 item 2 lists.**
- **S22 against digits 6 and 8**: the condition is type `AIR`, `fill_liquid > 0` (implied by rest > 0), `inv_rho > 0` and rest > 0. Borne means `below >= cell_count` or `type[below] != AIR`; `WALL` exactly when the obstacle mask is 1. The value is `rest * G * 2^16 / FFQ / inv_rho`, left to right with floors, equal to the worded form. It is read in stage 8's `terms` and in stage 9's `_loss`. **Same.**
- **S23 against digits 7 and 8**: `inv_f + (inv_a - inv_f) * share / (2 * FFQ)`. GDScript's integer "/" truncates toward zero, which is the oriented quotient. It is used in stage 8's weight sum and weighted sum, and in stage 9 for either orientation of the face (`there` `FLUID` or `here` `FLUID`). **The only difference is the `min`, which section 12 item 1 lists.**

Differences beyond section 12's items 1 and 2:

1. **Section 5.1's third consequence is stronger than the code (scratch and tree alike).** It says "a gas particle in a cell with liquid always has the liquid as its medium and takes its buoyant push, also where the gas is most of the cell". In `LiqBuoyancy.run` the push is applied only when the cell is `TYPE_FLUID` (stage 13b skips gas in an `AIR` cell) and only when `rests_in_medium` is false. A bubble under an obstacle, off the grid at the top, or under a layer it does not fit whose majority is not heavier than it is supported, and gets no push. So "always" holds only for an unsupported gas particle in a `FLUID` cell. This is a statement of consequence, not a law, but 8.8's S19 test ("a gas particle in a cell of mostly gas with liquid takes stage 13b's push") has to be laid in a `FLUID` cell with room above it, or it fails for reasons unrelated to S19.

No other difference: the borne test, the strict comparisons, the floors, the oriented quotient, the sets of faces and stages read, and the "every other `AIR` cell reads 0" fallback all agree.

Implementation notes the scratch does not settle (not differences of law):

- The scratch keeps `air_p`, `air_on`, `air_quiet` and `air_share` as `static var`s on `LiqJacobi`, filled at the start of each `LiqJacobi.run` and read by `LiqGradient`. The built form cannot do this: `guard_liquids_hold_no_static_state` forbids it.
- `TwinProbeSolver._g2p` (`tests/perf/liquids/probe_twin_solver.gd`) restates stage 13's blend. The scratch did not change it, and its bit-for-bit GATE against the base will fail until it takes S20.
