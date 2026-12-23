Spec compliance: ✅
Task quality: Approved

# Review of Task 16b (base e3671ca, head 4becf8c, one commit)

Reviewer: one task-scoped review (2026-12-23, report written at 00:14 PST by `date`). I read the brief, the context file, both global-constraint files, the implementer's report, the diff file `review-16b.source.diff` once, the committed run logs (by grep and cut), and these twin classes at 4becf8c: `stage_clear.gd`, `stage_p2g.gd` (lines 60 to 140), `stage_mass.gd`, `stage_normalise.gd`, `stage_density.gd` (code lines). I made one focused check outside the diff for each named risk below. I read the three stage files' changed functions in full at 4becf8c, with their line numbers (allowed by the brief). I ran no Godot, opened no window, stopped no process, and changed nothing in the tree, the index or HEAD. My scratch files are under /private/tmp/claude-501/s/920716249564/scratchpad/t16b-review.

## Findings

### Critical

None.

### Important

None.

### Minor

**M1. The gas-tie tally does not check what its docstrings say it counts.** `tests/integration/liquids/test_liquid_parity_stages.gd:410-430` (`_gas_lead`), with its docstring at lines 413-414 and `seen_in`'s docstring at lines 268-269.
- Both docstrings say the tie counted under "a cell of liquid where a gas ties its largest sum over every kind" is one "which a ranking over every kind would have led with" (the gas).
- The code counts any tie at the top of `cell_sub_amount` between a gas-only entry and a condensed entry. It does not check that the gas's id is the lower one.
- A gas whose id is above the condensed substance's ties too, and R23's ranking would then also lead with the condensed substance. So the name can be met by a cell that does not drive R23 and S19 apart.
- The hand state that meets it today, (10, 3) in edge_16 (air id 1 under water id 4), does drive them apart, and the parity does see it. So nothing is untested now. The risk is to a later change of the states.
- Fix: count the tie only when some gas-only entry at the top has a lower id than every condensed entry at the top. Or reword both docstrings to what the code counts.

**M2. One docstring line is wrapped unlike the rest of its paragraph.** `tests/unit/test_liquid_pressure.gd:746`: "part 1 forms it in two words from the push block's constants). At r = 1: 3276, / 8 = 409 (409.5); at r =" runs to about 110 columns, against the paragraph's 72.
- This is a comment-only edit (I checked: no code line changed in the file).
- Fix: re-wrap the paragraph.

## Part 1: spec compliance

I went through the brief's Interfaces one statement at a time:

1. **liq_clear (22 bindings).** It zeroes `rest_liquid[c]` beside the per-cell sums. Its loop over `sub` zeroes `cell_sub_amount`, `cell_sub_condensed` and `cell_slab_amount`, as the twin's `LiqClear.run` clears the same three. The bindings are 0 to 21. Met.
2. **liq_p2g part 0.** Where `kind != KIND_GAS` it adds the amount to `cell_sub_condensed[at]`, and to `rest_liquid[c]` under four two-sided comparisons with no `abs`. `const int QUIET_SPEED_Q = 16384;` sits after the includes beside `HALF`, and `_constant_faults` in `test_liquid_shaders.gd` holds every `const int` line to `LiquidConstants` by name and value automatically (`shaders_stage_texts_agree` PASS in unit_task16b.log). Met.
3. **liq_p2g part 1 (27 bindings, 0 to 26).** It follows `LiqMass.run` word for word, with `dominant_of` for both the density index and the bank key. Met.
4. **liq_normalise part 0.** It ranks `cell_sub_condensed` where `cell_amount_liquid[c] > 0` and `cell_sub_amount` otherwise, with a strict `>` over ascending ids. Met.
5. **liq_normalise part 1 (29 bindings, 0 to 28).** `cell_mass_lo` and `cell_mass_hi` are now writable.
   - The slabs are gathered in `slab_order`, and `total` is formed from the kept amounts.
   - `hb` and `ht` come from `udiv64_32`, `w` from `mul_shr`, the sum from `mul64` and `add64`, and the shift from `shr64`.
   - `total > 0` is tested before the division, and a comment says what the device does there.
   - Then mass, rho, inv_rho and the type are formed from the held words, then `p_air`, in part 1's own invocation. `type_of` is the one function that forms a type, for both the cell's own type and the cell below's.
   - `rest_weight` takes the twin's road in two words, with every constant from the push block.
   - Met.
6. **`LiquidStateRange.fault`.** The new row sits after the flag and before the particles, with the brief's wording and a range check only. The header list gains it. Met.
7. **`pattern_state`.** It gives `slab_order` as `sub_cap - 1 - r`. Met.
8. **`SCRATCH`.** It gains the four names. Met.
9. **`MUST_SEE`.** It gains 15 names, met by extending `edge_16`. The report says this was the builder's choice, and R296 accepts it. Met.
10. **Clause 11.** Already met by the harness; see risk 4. Met.

Steps:
- **Step 1/2.** The red unit run failed exactly the two named tests (unit_task16b_red.log: 1036 run, 1034 passed, `godot_safe: no script error`). The windowed red run on Vulkan shows the five keys and "not met" `[]`.
- **Context's "lay the list before the states".** Shown by seen_task16b_red.log: five names not met, and the other ten already met by the existing scenes.
- **Step 3.** No include was edited and no hash line moved.
- **Step 4.** Checked on both drivers; see risk 14.
- **Step 5.** The commit message matches the brief and carries both trailer lines. The commit holds the three named records plus the other logs, and `project.godot` is not in it.

Nothing is missing. There are two extras, both accepted by R296, and I checked that both are comment-only: in `git diff e3671ca 4becf8c` of `src/liquids/twin/stage_density.gd` and `tests/unit/test_liquid_pressure.gd`, every `+` and `-` line is a `##` line. Nothing is misunderstood.

## Part 2: code quality

The GLSL matches the twin line by line for the five laws (risks 2, 3, 5, 6 and 8). I found no signedness or overflow defect at any two-word step (risk 6). The re-read rule holds (risk 18's rows). The dispatches are order-free:
- Part 0 of p2g and part 1 (`mass_of`) write only by atomic adds.
- `normalise` reads only sums that this dispatch does not write.
- `density` reads another cell only through `obstacle[below]` and `fill_all[below]`, which part 1 never stores.
- `density` reads and stores its own cell's mass words with no other invocation touching them.

On the tests: the six new range cases and the permutation clause would each fail on the production change they guard (risks 10 and 11). The windowed parity is red on the five keys before the shader change and clean after it, so the parity tests the port (risk 14). The hand states are derived in their docstrings, and I re-derived two (risk 12).

On structure: the file responsibilities are unchanged. `liq_normalise.glsl` grows by about 180 lines (its four new functions belong to stage 3c alone, as the brief directs). `liquid_parity_scenes.gd` grows by about 100 lines with `edge_slabs()`. Neither growth is a concern.

## Named risks

**1. Stage 1 and its bindings.**
- Clears: `rest_liquid[c] = 0` sits in the per-cell block. `cell_sub_condensed` and `cell_slab_amount` are cleared in the `sub` loop that clears `cell_sub_amount` (liq_clear.glsl L98-L103 at 4becf8c). The twin's `LiqClear.run` fills the same three with 0, and no other new array is scratch for it.
- Bindings: `LiquidGpuFrame`'s header (lines 125-134) says what a stage binds is read from its own text (`LiquidShaders.bindings_of`, regexes `BINDING_ARRAY` and `BINDING_SCALARS` in liquid_shaders.gd:99-100). The buffer at binding b is named by the array it declares. So renumbering `Driver` from 18 to 21 needs no GDScript table, and none changed (the diff touches no `.gd` under src/liquids but liquid_state_range.gd).

**2. Stage 3 part 0 (S21).**
- The twin tests `absi(vx) < Q and absi(vy) < Q` (stage_p2g.gd:116). The device tests `vx > -Q && vx < Q && vy > -Q && vy < Q` (L161). For any word v, `-Q < v < Q` is the same as `|v| < Q`.
- The low end is -2^31. The twin reads the particle words from a PackedInt32Array into 64-bit ints, so its `absi` gives 2^31, which is not under Q. The device's `vx > -Q` is false. Both reject it.
- `kind != KIND_GAS` matches. The order of the sums matches the twin's: `cell_amount_all`, then `cell_sub_amount` for every kind, then for a non-gas `cell_amount_liquid`, `cell_sub_condensed`, and `rest_liquid` under the test. They are atomic adds, so their order does not matter on the device anyway.
- A dead particle returns at L127, as the twin's `continue` does.

**3. Stage 3b (S25) and index safety.**
- `mass_of` (L180-L198) follows `LiqMass.run` (lines 58-72): `held = rests_in_medium(i)`.
  - A gas particle adds `mul64(amount, substance_density[held ? dominant_of(c) : own])` to the two words, with carry, and returns.
  - Anything else adds `amount` to `cell_slab_amount[c * sub_cap + (held ? own : dominant_of(c))]`.
  - The twin indexes `s.dominant[c]` raw. On a state that stage 3 wrote, the word is already 0 to sub_cap - 1, so the clamp is the identity there.
- What bounds each index:
  - `dominant_of(c) = clamp(dominant[c], 0, k.sub_cap - 1)` (liquid_grid.glslinc:213-215).
  - The particle's own id is range-checked at every upload by `LiquidStateRange.fault`: for every slot under `live`, dead ones too, `sub < 0 or sub >= s.sub_cap` is a fault (liquid_state_range.gd, the particle loop), and the solver refuses every stage while a fault is held.
  - `c` comes from a position the same check holds inside the grid.
- So `c * sub_cap + key` stays in cell c's row of `cell_slab_amount`, and both density indices stay in the table. No stray atomic add.

**4. Clause 11.** `compare_dominant` (test_liquid_parity_stages.gd:912-944) runs every stage of `DOMINANT_STAGES = [MASS, G2P, BUOYANCY, ADVECT]` on the twin over `LiquidParticleStates.dominant_held(raw, 0, raw.sub_cap - 1)`. That is `clampi` of every `dominant` word to the table, the device's `dominant_of`. It then puts the raw words back before the compare.
- So the twin's side already holds the words to the table for `liq_mass`. The brief's sentence is **met** by the harness as Task 20's fix round 1 left it, not moot: the twin's `LiqMass` would stop on an index error without the hold.
- `step_of` folds "the dominant state, stage liq_mass: ..." into the key `stage liq_mass`. The final tallies on both drivers hold no such key, so clause 11 is equal for `liq_mass` on both.

**5. The ranking (S19).** `ranked` is `cell_sub_condensed` where `cell_amount_liquid[c] > 0`, else `cell_sub_amount` (stage_normalise.gd:47). The device reads `liquid = cell_amount_liquid[c]` and selects per entry, the same test. Both start at `best = 0, best_amount = 0` and use a strict `>` over ascending ids, so the lower id wins a tie, and an all-zero cell gets 0.

**6. Stage 3c's slabs.**
- **The walks.** Both walk `slab_order` (the device to `k.sub_cap`, and `slab_order` is `sub_cap` words by its buffer row, liquid_gpu_frame.gd:497) and skip an amount of 0 or less. `total` is the sum of the kept amounts. The second walk keeps the same order, with `below` starting at 0.
- **Preconditions, one per routine:**
  - **`udiv64_32` (hi < d).** The high word of `below << 20` is `below >> 12`. Since `0 <= below < total` and `0 < top <= total`, both `below >> 12` and `top >> 12` are under `total` for every positive `total` under 2^31, not only for an amount of at most a cell. The quotient is at most 2^20.
  - **`mul_shr(ht, ht, 20)`.** The product is at most 2^40. The `shr64` precondition (hi < 2^s) holds with hi at most 2^8, and the result is at most 2^20.
  - **`w`.** `w = mul_shr(ht,ht) - mul_shr(hb,hb)` is non-negative, since `ht >= hb` and the floored square is monotone. `int(w)` is at most 2^20.
  - **`mul64(substance_density[id], int(w))`.** Both operands are non-negative, and the product is under 2^26 * 2^20 = 2^46.
  - **`add64`.** The sum is at most `densest << 20`, under 2^46, so its high word is under 2^14.
  - **`shr64(uint(sum_hi), sum_lo, 20)`.** It needs hi under 2^20, and hi is under 2^14. The result, `rho_liquid`, is at most the densest density, under 2^26.
- **Thrust.** `mul64(liquid, int(rho_liquid))` is under 2^31 * 2^26 = 2^57, and is added to the two mass words by `add64` with its carry, as the twin's `LiquidMath.add64` does.
- **Signedness.** Every conversion is of a non-negative value: `uint(below)`, `uint(top)`, `uint(total)`, `uint(sum_hi)`, `int(w)` and `int(slabs_density(c))`.
- **Re-read rule.** `cell_mass_hi[c]` and `cell_mass_lo[c]` are read at L269-L270, before the stores at L280-L281. Everything after is formed from the locals.
- **The one-slab case.** I checked it by hand: hb = 0, ht = 2^20, w = 2^20, and `rho_liquid` equals the density exactly.

**7. The `total <= 0` guard.** In the parity, stage 3c is only ever run in the substep's order from stage 1: `LiqDensity.run` appears only in `twin_stages()` (liquid_parity_scenes.gd:221), and no parity test runs `liq_density` alone. `DOMINANT_STAGES` does not hold it.
- After stages 1, 2, 3 and 3b, the bank's entries are sums of positive amounts of the very particles whose sum is `fill_liquid`. So `total == fill_liquid > 0` wherever `fill_liquid > 0`.
- The pattern states (hash draws) never reach a stage: the range check names a particle's fault, which `state_range_pattern_state_out_of_range` holds (PASS).
- In production the substep always runs stage 1 first, and a solver set up fresh uploads `set_substance_table`'s state, so `slab_order` is a real order (liquid_gpu_solver.gd:452-453).
- The logs agree: the twin's assert `total == fill_liquid` never stopped a run. All five headless and windowed logs end `godot_safe: no script error`, and the twin's full edge_16 tick ran in liquid_parity_tick.
- I found no reachable state. The guard is unreachable and correctly commented.

**8. `p_air`.**
- **Order of tests.** It is the twin's (stage_density.gd:316-328): not AIR gives 0; then it reads `rest`; then `rest <= 0 or inv <= 0` gives 0; then on the grid and not an obstacle and not FLUID gives 0; else `rest_weight(rest) / inv`.
- **`type_of`.** `obstacle[c] == 1` gives WALL, else `fill_all[c] >= k.fluid_fill_q` gives FLUID, else AIR. That is exactly the twin's forming of a type (lines 198-202) and the device's former inline code, now used for the cell's own type too.
  - The cell below's `fill_all` was written in part 0, an earlier dispatch. Its `obstacle` is read-only. The twin reads `type[below]` after every type is written, and that type was formed from those same two words.
  - The bottom row: `below < k.width * k.height`, the twin's `below < s.cell_count`.
- **`rest_weight`.** It takes `mul64(rest, G)` (under 2^31, since `rest < 2^19` in an AIR cell and G = 3276). The shift by `inv_rho_shift` = 16 across the two words is right for 0 < shift < 32. The result is under 2^47, so the high word is under 2^15, below `fluid_fill_q` = 2^19, which is the precondition of `udiv64_32`.
  - This is the twin's `((rest * G) << 16) / FLUID_FILL_Q` floored on non-negative values.
- **The final division.** `rest_weight(rest) / uint(inv)` with `inv > 0`, the same floor as the twin's.

**9. Writes of the scratch names.** `density()` writes `p_air[c]` unconditionally for every cell (L323), and the twin writes 0 for every cell that fails a condition. The other three new `SCRATCH` names are cleared by stage 1 (risk 1).

**10. The `slab_order` row.** It sits after the flag and before the particle loop, with the wording `"slab_order[%d] is %d, no id of the table's %d"` and a range check only. Each of the six new cases fails on a named break:
- `-1` at place 0 reads "" if the check is dropped.
- `9` at place 8 reads "" under `> sub_cap`.
- `0` at place 0 and `8` at place 8 read a fault under an over-strict bound such as `<= 0` or `>= sub_cap - 1`, or under a uniqueness check (both hold a repeated id).
- Flag 2 with `-1` names the order if the order is checked before the flag.
- `9` with particle 0 outside the grid names the particle if the order is checked after the particles.

**11. `pattern_state`.** `values[i] = ... if array_name != SLAB_ORDER else sub_cap - 1 - i`. `parity_pattern_state_distinct` holds it a permutation by sorting and comparing to `0 .. sub_cap - 1`, and pins `[1, 0]` and `[8, ..., 0]`. `state_range_pattern_state_out_of_range` PASSes: "a particle's fault in the range check".

**12. The fifteen `MUST_SEE` names.**
- **What they count.** Each counts what its name says, on the twin's state after stages 1 to 7. Those stages write no particle word, so the velocities are the input's.
  - `_quiet_bound` counts |v| = Q - 1 or Q on one axis while the other axis is inside Q. It is called for liquid and sediment, on each axis.
  - `_slabs` counts the bank entries above 0.
  - The held and unheld minority names use `LiqBuoyancy.supported` after majority particles have `continue`d. That equals `rests_in_medium` for a minority (stage_buoyancy.gd:304, `is_majority or supported`).
  - The gas name needs two slabs or more.
  - The S22 names read `p_air > 0` and split on the bottom row, then the obstacle, then `type[below] == FLUID`. The not-borne name is `p_air == 0` over an AIR cell.
  - The gas lead and tie: see M1.
- **Scene coverage.** The names cover the brief's list. The three-slab cell (2, 8) holds held minorities (mercury, sand), an unheld one (ash) and a gas particle (air) in one cell. The two-slab cell (3, 8) holds a held minority and a gas particle.
- **My arithmetic, the three-slab cell (2, 8)**, with e = 131 072:
  - The cell holds water 4e = 524 288, mercury e = 131 072, sand e = 131 072, ash e/2 = 65 536 and air e/2 = 65 536. So `fill_liquid` = 851 968 and `fill_all` = 917 504, which is at or above 524 288, so the cell is FLUID, led by water.
  - The cell below, (2, 9), holds 8e = 2^20. The fit test reads 2^20 > 2^20 - 131 072 = 917 504, so neither mercury nor sand fits. Mercury, the leader below, is not lighter than either, so both are carried and lie in their own slabs: mercury 131 072 and sand 131 072.
  - Ash (524 288 against water's 1 048 576) rises. The cell above, (2, 7), holds 5e = 655 360, which is FLUID by fill, so R61 does not apply, and 655 360 <= 2^20 - 65 536 = 983 040, so the ash fits. Nothing holds it, so it goes to the leader's slab: water 524 288 + 65 536 = 589 824.
  - Three slabs, 131 072 / 131 072 / 589 824, as the docstring says, summing to 851 968 = `fill_liquid`.
- **My arithmetic, the S22 cell (8, 9)**:
  - The cell holds water 2e = 262 144 at rest, so `fill_all` = 262 144 < 2^19 and the cell is AIR.
  - One slab of water, so `rho_liquid` = 1 048 576 and the thrust is 2^18 * 2^20 = 2^38. Then m = 2^18, rho = 2^18 * 2^20 / 2^18 = 2^20 and inv_rho = 2^36 / 2^20 = 65 536.
  - `rest_weight(262 144)` = 858 783 744 * 2^16 / 2^19 = 107 347 968, and `p_air` = 107 347 968 / 65 536 = 1 638 exactly, above 0.
  - The cell below, (8, 10), holds 8e = 2^20 and is FLUID. So the cell is "pressing on a FLUID cell", as the docstring says.
- **Placement.** The particle placement stays inside each cell: no cell lays more than 8 particles, so n / 4 <= 1.
- **The tally logs.** seen_task16b_red.log: "not met" names the gas tie and the four quiet-speed names, the other ten are already counted, and the run ends `godot_safe: no script error`. seen_task16b_laid.log: "not met: []", "particle branches not met: []" and "scene gaps: []".

**13. `edge_16`'s new obstacle and particles.** I grepped tests/, src/ and tools/ for `edge_state`, `edge_16` and the `LiquidParityScenes` members.
- `edge_state` is used only through `LiquidParityScenes.scenes()`, by the windowed tests parity_stages, parity_tick and parity_readback. All three failed at the base and still fail.
- The unit users of `LiquidParityScenes` are `test_liquid_readback.gd` (`crowded_state` and `gas_pocket_state` only) and `test_liquid_table_range.gd` (`edge_scenes`, a different laying from `EDGE_ROWS`).
- `faults()`'s `wanted` for `edge_16` is `[]`, a minimum.
- No count, hash or "no obstacle" expectation leans on the old state. The new particles are appended after the old ones, so the old indices are unchanged.

**14. The windowed claims.**
- **The tallies.** On both drivers the `by step:` tally is exactly `stage liq_jacobi = 9; stage liq_gradient = 9; the solve at 1, 2, 3, 39, 41 sweeps, twice = 3 each; substep = 1; 37 of 60 kept, two substeps = 1`. It holds none of the five keys and none of Task 16's removed keys, and every key in it is already in the base's tally (windowed_vulkan_task16.log). The red log holds the five keys: liq_clear 13, liq_p2g 12, liq_mass 13, liq_density 13 and liq_normalise 2.
- **"Not met".** It is `[]` in all three.
- **The three tests that must pass** (rb_obstacle_mask_blocks_liquid, liquid_gpu_smoke, liquid_table_refused) pass on both drivers. Totals: 11 run, 3 passed, 8 failed, `godot_safe: no script error`.
- **The two drivers.** I extracted the eleven result lines of each log and masked `[0-9]+(\.[0-9]+)? ?us` to `N us` and `\(load [0-9. ]+\)` to `(load X)`. The two files then compare byte-identical (`cmp`). Unmasked, only the tick, readback and apply lines differ, by load averages and timings.
- **First differences.** I grepped every `name[index]: twin a, gpu b` in the failing lines. The arrays named are `cell_start` (11), `particles` (9), `p` (7), `slot_count` (1) and `v` (1, stage liq_gradient). None is an array of stages 1 to 3c.
- **Metal.** Its one `WARNING: Never signaled fence.` is the engine's own, as at the base.

**15. Comment truth.**
- The three stage headers say what each stage does now, and in which order: liq_clear the clears; liq_p2g every write an atomic add; liq_normalise part 1's order (thrust and store, then mass, rho, inv_rho, type, then p_air), the one read of another cell, and R165.
- Both carried comments are fixed: `crowded` reads "a cell it fits, a cell it does not fit", and `gas_pocket`'s (4, 6) reads "which the density correction pulled on until the settling plan's Task 16".
- I grepped the changed files for `rho_used`, `R24`, `p_air`, "pulled on" and "not full". Every R24 mention is historical or limited to gas, and every `p_air` mention describes it as written.
- The twin's diff is comments only (Part 1).

**16. The includes.** `git diff --stat` shows `liquid_grid.glslinc`, `liquid_math.glslinc` and `tests/unit/shader_fixtures` unchanged, and no added or removed line carries `include-hash`. The three stages' hash lines are context lines (`419d95e...` and `ed4ae319...`).

**17. Forbidden things.** The diff adds no `@warning_ignore`, and the guard passes in both unit logs. No `.tres`, C# or C++ is in the diff, and every unit log reads 0 for `WARNING` and `SCRIPT ERROR`.

**18. Functions changed or added at 4becf8c (for STAGES_REREAD.md).** Each entry gives the locals formed from a buffer read and the stores that follow them. Every verdict is clear.

- **liq_clear.glsl, `main` L66.** Stores constants only, among them the new `rest_liquid[c]` (L98) and, in the loop, `cell_sub_condensed` and `cell_slab_amount` (L100-L102). `flag_word()` is read in its statement. No row.
- **liq_p2g.glsl, `p2g` L115.**
  - Locals from `particles` (read-only): `px`, `py`, `vx`, `vy`, `sub`, `kind`, `amount`, `energy` (L119-L126).
  - `c` (L154) comes from `cell_of_particle` over `particles`. `at` (L156) is formed from `c` and `sub`. They are used at L132-L173, and `vx`/`vy` again at L161 for the quiet test.
  - Stores: atomic adds only, to the accumulators, `cell_amount_all`, `cell_sub_amount` (L157), `cell_amount_liquid`, `cell_sub_condensed` (L160), `rest_liquid` (L162), the energy words and the viscosity words. `was`, `energy_was` and `visc_was` are the atomics' own results.
- **liq_p2g.glsl, `mass_of` L180.**
  - Locals: `amount` (L182), `c` (L186) and `own` (L187) from `particles`. `held` (L188) from `rests_in_medium`, which reads `particles`, `dominant`, `fill_all` and `obstacle`, all read-only here. The kind is read inline at L189, and `dominant_of(c)` inline at L192 and L197.
  - Stores: atomic adds to `cell_mass_lo` and `cell_mass_hi` (L193-L194, `was` the atomic's result) and to `cell_slab_amount` (L197).
- **liq_normalise.glsl, `normalise` L119.**
  - `liquid` (L132) comes from `cell_amount_liquid` (read-only) and is stored to `fill_liquid` (L133), a word it was not formed from. `a` (L139) comes from `cell_sub_condensed` or `cell_sub_amount` (read-only). `best` and `best_amount` are carried.
  - Stores: `u` (L124), `v` (L128), `fill_liquid` (L133), `fill_all` (L134) and `dominant` (L145). Their operands come from buffers the part does not store.
- **liq_normalise.glsl, `type_of` L154 (new).** No local. It reads `obstacle[c]` and `fill_all[c]` inline, and part 1 stores neither. It is called at L253 for the cell below and at L321 for the cell itself. No store.
- **liq_normalise.glsl, `slabs_density` L184 (new).** `total` (L185) is carried through L186-L191. `amount` (L187, L201) comes from `cell_slab_amount` and `id` (L200) from `slab_order`, both read-only. `substance_density[id]` is read inline at L211. No store.
- **liq_normalise.glsl, `rest_weight` L229 (new).** No buffer read: a parameter and push constants. No store.
- **liq_normalise.glsl, `air_pressure` L244 (new).** `rest` (L248) comes from `rest_liquid` (read-only). It reads `obstacle[below]` at L253, and `fill_all[below]` through `type_of`. No store: it returns a value.
- **liq_normalise.glsl, `density` L260.**
  - `all_fill` (L265) comes from `fill_all[c]` and `liquid` (L266) from `fill_liquid[c]`. Part 1 stores neither. `all_fill` is used at L297-L298 and `liquid` at L271 and L274.
  - `mass_hi` (L269) and `mass_lo` (L270) come from `cell_mass_hi[c]` and `cell_mass_lo[c]`, read before their stores at L280-L281. They are re-assigned at L278-L279 to the values stored, and used behind the stores at L294 as the stored values, never re-read.
  - Further stores: `mass` (L295), `rho` (L300), `inv_rho` (L320), `type` (L322) and `p_air` (L323). `m` (L294), `r` (L296), `inv` (L313) and `t` (L321) are formed from locals or `type_of`, not from the words they are stored to.
- **Unchanged:** liq_p2g `main` (L200), and liq_normalise `face_velocity` (L110) and `main` (L326).

## ⚠️ Items not verifiable from the diff and the logs

- The implementer's claim of no new crash report in `~/Library/Logs/DiagnosticReports/` before and after their runs. I did not list the folder; only the controller's own check after the wave would show it.
- The red windowed log's tree (tests and states laid, shaders unchanged). This is consistent with its tally (the five keys present, "not met" `[]`), but no snapshot of that tree is committed.
- task16b.md's sentence "58 of them on the scenes' first inputs as well". No log line I searched states that figure, and I did not re-derive it.
- The run times in the report's table are the implementer's. Each log carries no timestamps of its own beyond the order of the runs.

## Godot runs and processes

- Commands that ran Godot: none.
- Processes stopped: none.
