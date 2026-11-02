# Gas pass redesign: pooled pressure, throttled piles, buoyant advection

**Date:** 2026-10-18. **Status:** implemented in float by `docs/superpowers/plans/2026-10-18-gas-pooling.md`, then rewritten in 64-bit integer quanta and column substeps by `docs/superpowers/plans/2026-10-20-exact-arithmetic-migration.md` (Tasks 7 to 11, 2026-10-20 to 2026-10-27); the rules as built, in quanta, the measured numbers and the anchors that moved are in section 9, the rules of record. **Amends:** `2026-10-11-coarse-grid-core-design.md` sections 5 (one substance property), 6.1 (the push-back sentence), 6.5 (replaced in full), 10.3 (gas budget wording), 14 (the gas files) and 16 (constants), rewritten from this document as built; this document stays as the record of why.

## 1. Intent and why

Plan 1 of the coarse-grid core shipped a gas pass that equalises pressure by explicit exchange between neighbouring cells, at most a quarter of the imbalance per pair per tick. That is diffusion, and pressure does not diffuse: it equalises at the speed of sound, about a millisecond across a cauldron, a hundredth of a tick. Measured consequences on the M5 Max (headless probes, 96x72 vessel):

- a thin layer of sand painted on the bowl floor left the open air at pressure 1.32 after 150 s (ambient 1.0), the active chunk count climbed from 30 to 101 of 108 as the disturbance spread, and the gas pass cost 80 to 125 ms per tick the whole time; the world never slept;
- steam rose at 0.97 cells per second, one minute to cross the pot, because buoyancy also moved a fraction per tick;
- in the sandbox, a small pour dropped the frame rate to 8 and a few steam strokes to 3.

Two patches on the same step (the quarter-equalising clamp and the pressure floor) made the scheme stable and let a tiny local disturbance die; they could not make a field-wide one die, because nothing in the scheme can. The third patch is the one that questions the architecture, so this design replaces the pressure step rather than tuning it, and fixes the gas transport speed at the same time.

The user's standing rules apply: behaviour comes from generic laws and substance data, never situation-specific rules; every feature of the simulation is unit tested; code simplicity outranks frame rate for now, and the metric is simulator tick milliseconds, not FPS. No worker thread is part of this design.

## 2. Goals, non-goals, anti-goals

Goals:
- Pressure is uniform within a connected body of free air at the end of every tick, and a disturbed field is quiet the same tick, so chunk sleeping works after a pour or a puff.
- Buoyant gas crosses the pot in about a second, close to reality: whole-cell steps per tick at a speed proportional to the density contrast, the law powder already uses for falling.
- Sand piles throttle gas: steam made under a pile seeps out through it over seconds, at a rate set by the powder's permeability, and a pocket under a pile holds real pressure for later rules to act on.
- Amount per substance and energy are conserved exactly up to float rounding, except through the open sky, which is the world's boundary.
- The pass is written as snapshot, fluxes, apply, with each cell's numbers computed once per tick, so a later compute-shader port of the flux kernels is a transcription.
- Performance on the M5 Max, measured headlessly: idle tick under 1 ms; the thin-pour probe (475 painted cells) under 8 ms per tick while it settles and asleep within 30 ticks of rest; a 1-unit steam puff under 8 ms per tick while it rises and the field asleep within 30 ticks of the puff leaving.

Non-goals:
- Pressure waves, sound, blast fronts. Pressure is instant within a body.
- Pressure lifting or scattering powder, bursting vessels. The pooled pressure gives those later rules a number to act on; the rules themselves are later plans.
- Throttled flow through narrow openings between two free bodies (a crack in a flask). Two free bodies joined by one free cell are one body. A later refinement can treat narrow throats like pile links.
- A worker thread, C++ or GPU execution. The user chose code simplicity; those remain the spec's fallbacks after measurement.

Anti-goals (what would make this a failure even if it works):
- Any rule that names a situation ("steam over sand", "the burner") instead of a property and a law.
- A pressure step that leaves a slow tail: if the thin-pour probe is not asleep within 30 ticks of rest, the design has failed its purpose.
- Matter or energy created or lost anywhere but the dust rule and the sky.
- Losing the headless, deterministic, seeded test discipline of plan 1.

## 3. Constraints

- Godot 4.6.2, GDScript, tabs, `class_name`, no `@warning_ignore`; unit tests headless under `-d`; the coverage matrix `tests/COVERAGE.md` extended with every new rule and no `GAP` row at the end of the plan.
- `CellWorld`'s arrays and `CellProps` stay the state model; the gas pass remains a pure function over them, called by `CellTick` in the existing order (heat, powder, gas). It may add packed arrays of its own as per-tick caches.
- Existing constants kept with their values: `R_MIN` 0.05, `T_ZERO` 273, `T_AMBIENT` 20, `DIFF_RATE` 0.2, `LIQ_MIN` 0.125, `POWDER_SOLID` 0.5, `MOVE_EPS` 1e-5 (relative), `EQUALISE_FRACTION` 0.25 and `PRESSURE_EPS` 0.005 (both now used by pile links only). Removed: `PRESSURE_RATE`, `BUOY_RATE`, `CAP`, `SKY_RATE`. New: `RISE_SPEED` 100 cells/s, `PORE_RATE` 2.5 per second, substance property `permeability` default 1.0.
- Determinism: no randomness in the gas pass; fixed sweep orders; region sums in cell order.
- The existing gas tests that pin removed behaviour (the fractional pressure flux, its cap, the floor on free pairs, the fractional buoyancy numbers, the sky relaxation rate) are replaced by tests of the new rules with the same discipline: hand-derived numbers, a stated break, measured values in messages. Tests of unchanged rules (diffusion, trapping, dust, pressure and density definitions, conservation) stay as they are.

## 4. The design (replaces main spec 6.5)

### 4.1 Cell classes and quantities

Per cell, computed once per tick into packed arrays before any flux:
- `kind`: **wall** (mask wall), **sky** (mask sky), **closed** (room 0 and liquid at or above `LIQ_MIN`), **pile** (not closed, powder plus body coverage at or above `POWDER_SOLID`), **free** (everything else, including a cell partly filled with liquid: its gas sits above the liquid surface).
- `tau = (T_AMBIENT + T_ZERO) / (T + T_ZERO)`; capacity `C = max(room, R_MIN) * tau`; gas quantity `Q` (sum of gas-owned, undissolved portions); pressure `P = Q / C`, so one unit of ambient air in an empty cell has pressure 1 and a hot cell holds less gas at the same pressure.
- density index `d = (sum Q_s * rho_s) / Q * tau`, unchanged.
- link permeability `perm`: 1 for a free cell; for a pile cell the amount-weighted mean of its powder portions' `permeability` (bodies count as permeability 0); a pair's permeability is the smaller of its two cells'. The pair permeability scales every transport across a pile face: the pile link (4.3), an advection exchange into or out of a pile cell (4.4) and the diffusion flux across the face; 0 blocks all three, so a sealed powder or a plate stops pressure, parcels and composition alike.

These per-cell numbers are persistent packed arrays, not per-tick buffers: `kind`, `C`, `Q`, `d` and `perm` are refreshed only for cells in active chunks and for cells whose temperature the heat pass changed (every pass already marks the cells it changes). A `kinds_changed` flag is raised whenever a refresh changes a cell's kind; body labels (4.2) are recomputed only then. A full-grid refresh happens once, at world creation or reset.

Dissolved portions, bodies and liquid are not gas and never move here; plan 2 decides how solutes ride with their solvent.

### 4.2 Bodies of free air and pooling

A body is a 4-connected set of free cells; sky cells are the boundary, not members. Bodies are persistent labels (`body_of` per cell, plus per body a `touches_sky` flag and a cell count) recomputed by an iterative flood fill in cell order only when `kinds_changed` is set; kinds change only where matter moved or liquid closed a cell, so most ticks reuse the labels. When no chunk is active the pass does nothing. Pooling itself runs every tick in which any chunk is active, over every cell of every body that holds at least one active cell, summing the cached `Q` and `C`: a body with a sleeping far end still levels as a whole, because the whole body is one pressure, and the sky flag lives on the body, so a pour on the floor sees the sky through the sleeping air above it. The sum over the full atmosphere is a flat loop over cached arrays and is the pass's fixed cost while anything moves; the redistribution loop skips every cell within the threshold.

For each body: `P_body = sum Q_i / sum C_i` over its cells, except that a body adjacent to at least one sky cell has `P_body = 1`. Target per cell `Q*_i = P_body * C_i`.

- A cell above target gives up `Q_i − Q*_i`, taken proportionally from each of its gas portions (its composition is unchanged) and carrying energy at the cell's temperature: the removed mass times heat capacity times temperature. The removed quantities per substance and the removed energy go into the body's pool.
- A cell below target receives `Q*_i − Q_i` from the pool in the pool's composition at the pool's temperature (pool energy over pool thermal mass), through `add_with_energy`. For a body without sky the pool exactly covers the deficits by construction; the builder scales the last deficits by whatever the pool still holds so float rounding never creates matter.
- For a body adjacent to sky: surplus pooled is discarded (it left the world) and deficits are filled with air at `T_AMBIENT` drawn from outside. Sky cells themselves are reset to one unit of air at `T_AMBIENT` after the pass; gas that advected into a sky cell has left the world. The pass keeps per-tick totals of what left and what entered through the sky, per substance and as energy, so the whole-tick conservation test can close its books.
- A deficit cell whose six slots are full and hold none of a pool substance cannot take that substance; the pass counts it in `overflow_count` and keeps the matter in the pool for the next cell rather than dropping it. The tick message reports the overflow as it does today.
- A cell whose change would be at most `MOVE_EPS * C_i` is left untouched and not marked; every other changed cell marks its chunk.

After pooling every cell of the body is within its band of its target in the frame the run read; the floors of the shares and the energies delivered can put a refreshed cell out of band again, so a levelling may take a few ticks before the band holds in the refreshed frame (corrected 2026-10-27, see 9.1 rule 2: the earlier claim that pooling has no tail overstated it). The pool's composition means surplus from one place lands spread across the body in the same tick; that is the design's one approximation, and it is the approximation a real pot makes in a millisecond.

### 4.3 Pile links (throttled flow through powder)

Pile cells belong to no body. Each tick, for each pile cell in an active chunk and each of its 4-neighbours that is free or pile (pairs visited once, right and down, plus pairs from sleeping neighbours, as the heat pass does), gas moves from the higher-pressure cell to the lower by the clamped exchange plan 1 already has:

`q = min(perm_pair * PORE_RATE * TICK_DT, EQUALISE_FRACTION) * q_eq`, with `q_eq = (P_a − P_b) / (1/C_a + 1/C_b)` the transfer that would equalise the pair; skipped when `|P_a − P_b| < PRESSURE_EPS`.

The moved quantity carries the source cell's composition and energy. `PORE_RATE` 2.5 per second makes a fully permeable pile pass the quarter per tick that the clamp allows at `TICK_DT`; `permeability` 0 seals a powder; values between throttle. A free cell beside a pile takes or gives what the link moves and the next tick's pooling levels it across the body. Pile-to-pile pairs keep the quarter clamp, so the scheme stays stable in full cells, and a settled pile goes quiet once its pore pressures match to within the floor.

Why a pile is not simply part of the body: real gas moves through packed sand slowly, a pocket under a pile should hold pressure, and the throttle is one data property away from sealed powders. Why the link is the old pair exchange: it is the stable, tested code from plan 1, now running on far fewer cells.

### 4.4 Buoyant advection (whole-cell steps)

Replaces the fractional buoyancy. For each cell in an active chunk, swept top-down (a parcel that rose is not revisited), and for each gas substance `s` in it with the cell above (`u`) non-wall and not closed:

- lift fraction `f = clamp((d_u − rho_s * tau_cell) / d_u, 0, 1)`; speed `v = RISE_SPEED * f` cells per second, `RISE_SPEED` 100; steps this tick `n = floor(v * TICK_DT + carry)` with the remainder kept in a per-(cell, substance) carry (keyed like `remainders`, `cell * 1024 + substance`), zeroed when the parcel stops for want of a target.
- Each step is an exchange: a quantity `q_step = min(q, Q_u) * perm_pair` of `s` moves up one cell, and the same quantity of the upper cell's mix (proportionally per substance, carrying its energy) moves down into the vacated place, so the pair's pressure is unchanged and no imbalance is created. When the upper cell holds less gas than the parcel (a hot cell at the same pressure holds `tau` units; a pile pore holds very little), the parcel splits: the part that fits exchanges, the rest stays in the cell with its carry for the next tick. Steam under air goes up and air comes down; a hot cell under a cold one exchanges upward, which is convection; steam under loose sand percolates into the pile pore by pore, one pore's worth per step.
- Re-check at every step; stop at a wall, a closed cell, a sky cell (the parcel leaves the world there, see 4.2), when `f` is 0, or when `q_step` is 0 (a sealed pile, or an upper cell with no gas), in which case the carry is zeroed.
- The mirror rule for a heavy gas sinking: `f_down = clamp((rho_s * tau_cell − d_l) / d_l, 0, 1)` against the cell below, swept bottom-up after the upward sweep. Both sweeps are deterministic.

Diffusion then blurs composition as before (`D = DIFF_RATE * (x_c − x_n) * TICK_DT * min(Q_c, Q_n) * perm_pair` per substance, snapshot, fluxes, apply; `perm_pair` is 1 between free cells), so a rising puff spreads into wisps rather than a plug and a sealed pile passes nothing.

### 4.5 Order within the gas pass

1. snapshot (4.1); 2. pile links (4.3); 3. buoyant advection up, then down (4.4); 4. diffusion; 5. trapping of closed cells into spawn requests (unchanged); 6. bodies and pooling (4.2); 7. sky reset. Pooling last means every tick ends levelled, and a tick with no transport leaves no pending imbalance behind.

### 4.6 Substance data

`SubstanceDef.permeability`, float, default 1.0, exported in the Powder group next to `support_strength`: how freely gas passes through a packed cell of this powder, 1 fully, 0 sealed. `CellProps` gains the matching packed array. Sand keeps the default.

### 4.7 Constants summary (for main spec 16)

| constant | value | section |
|---|---|---|
| `R_MIN` | 0.05 | 4.1 |
| `RISE_SPEED` | 100 cells/s | 4.4 |
| `PORE_RATE` | 2.5 per second | 4.3 |
| `EQUALISE_FRACTION` | 0.25 | 4.3 |
| `PRESSURE_EPS` | 0.005 | 4.3 |
| `DIFF_RATE` | 0.2 | 4.4 |
| `MOVE_EPS` | 1e-5 of the portion | 4.2, 4.4 |
| `T_AMBIENT`, `T_ZERO` | 20, 273 | 4.1 |
| removed | `PRESSURE_RATE`, `BUOY_RATE`, `CAP`, `SKY_RATE` | |

## 5. Interplay with the other passes and plans

- Heat: unchanged; temperature changes alter capacity, so warming a region's cells pushes gas out through pooling, and buoyant advection carries hot parcels up. The heat pass's `TEMP_MARK_EPS` marks keep convecting chunks awake, which is physical.
- Powder: unchanged; a grain entering a cell still pushes the displaced gas back to its source cell (6.1) and pooling levels the rest.
- Chunk sleeping: pooling touches only cells whose change exceeds the threshold; a levelled body marks nothing. Pile links and advection mark the cells they change, as before.
- Plan 2 (liquid bridge): closed cells still convert to gas spawn requests one per substance; the free-surface handoff still adds atmosphere gas, which pooling then levels; bubbles reaching the surface therefore breathe out through the sky in the same tick. The solver's obstacle mask is unaffected.
- Plan 3 (bodies): a body-covered cell counts toward "pile" through room, with permeability 0 for the covered part, so a plate seals and a pocket under it holds pressure.
- Sandbox: unchanged controls; the steam stroke now rises visibly and the field goes quiet after it leaves.

## 6. Testing (the every-feature rule)

Unit, headless, hand-derived numbers, one stated break per test, measured values in messages. New rules to pin, each a matrix row:
- cell classes: free / pile at exactly powder `0.5`, a half-liquid cell is free, closed, sky; link permeability weighted by amount and 0 for a body; a kind change raises `kinds_changed` and nothing else does;
- bodies: walls and closed cells split; a pile cell is not a member; two bodies joined by one free cell are one body; a body touching sky is pinned at 1 even when the sky-adjacent cells sleep and the active cell is at the far end; labels are reused across ticks without a kind change and rebuilt after one;
- pooling: two cells 2.0 / 0 become 1.0 / 1.0 in one tick; a hot cell holds less at the same pressure; surplus composition is proportional, deficit receives the pool mix at the pool temperature; per-substance amount and energy conserved in a sealed body; a sky body discards surplus and draws ambient air; no cell changes by less than the threshold; a levelled body marks nothing next tick;
- pile links: a quarter per tick at permeability 1, an eighth at 0.5, nothing at 0; a full cell beside air settles and sleeps; a sealed pocket under a pile keeps its pressure; steam under a 3-cell pile emerges on top within a stated number of ticks; a permeability-0 pile blocks links, advection and diffusion alike;
- advection: a unit of steam at the bottom of a 72-tall air column crosses 50 cells in 10 ticks; the exchange leaves pressure unchanged (air comes down); hot air under cold air convects; a parcel stops at a wall, a closed cell and a sealed pile; a parcel under a cell with less gas splits and the remainder continues next tick; a parcel enters a pile one pore's worth per step; carry gives one step then two for a speed of 1.5 cells per tick; a heavy gas sinks; the sweep order never revisits a risen parcel;
- diffusion, trapping, dust, definitions: existing tests kept;
- whole-tick: conservation with the sky's per-tick in/out totals counted (existing test extended; its sealed scenes set the former sky cells to open mask, since kind now comes from the mask), a six-slot deficit cell counted as overflow with no matter lost, the thin-pour probe asleep within 30 ticks of rest, the steam-puff probe asleep within 30 ticks of leaving, determinism over 100 ticks.

Performance gate (headless, M5 Max, recorded in the plan's last task): idle tick under 1 ms; thin pour under 8 ms per tick while settling; steam puff under 8 ms per tick while rising. Numbers above these are a failed plan, not a tuning note.

## 7. Left to the builder

The layout of the persistent per-cell arrays; the flood fill (iterative, no recursion); the exact pool bookkeeping and the float-remainder rule; whether the advection carry moves with the parcel (it should, like `fall_carry`); how the pile-link and diffusion fluxes are accumulated before applying (per-slot deltas or a move list) so the apply step is a transcription-ready kernel; pair generation (pile-free pairs from the pile cell in all four directions, pile-pile pairs right/down with the heat pass's cross-sleep rule); `d_u = 0` (no gas above) gives `f = 0`; which existing gas tests are replaced and the new expected numbers; the sandbox probe scripts that produce the performance numbers.

## 8. Calls made at the builder check

A fresh builder read this document and asked three questions; none needed the user, so they were settled here:

1. **Persistent caches and body labels, not a per-tick full-grid snapshot** (4.1, 4.2). A full-grid refresh plus flood fill every active tick would cost 10 to 30 ms in GDScript and fail the gate, while a fill limited to active chunks would not see the sky from a pour on the floor and would bring back the slow tail. Kinds and per-cell numbers refresh only where passes marked cells; bodies carry a `touches_sky` flag and are rebuilt only on a kind change; pooling sums the whole body from cached arrays.
2. **Advection steps are exchanges capped at what the upper cell holds** (4.4), scaled by the pair permeability. The earlier "spare capacity" wording contradicted the exchange rule (at pressure 1 no pore has spare capacity, so steam could never enter sand). Now a parcel splits when the cell above holds less, and enters a pile one pore's worth per step.
3. **Permeability gates all three transports across a pile face** (4.1, 4.3, 4.4): links, advection and diffusion, with 0 blocking each. Otherwise a "sealed" powder would hold pressure but leak composition.

Also accepted from the builder: a pile is powder plus body coverage at or above `POWDER_SOLID`, so a cell half full of liquid is free; the sealed scenes in the tick tests set their former sky cells to open mask; the pass exposes per-tick sky in/out totals; a six-slot deficit cell counts as overflow rather than losing matter.

## 9. As built

The float plan implemented sections 4 to 8 and amended its own decisions during execution; the exact arithmetic migration then rewrote the pass in 64-bit integer quanta with the rounding law of `2026-10-20-exact-arithmetic-design.md` (D1 to D4, R1 to R5) and the column substeps of its S1. The rules below are what runs, in quanta, where they differ from or sharpen sections 4 to 8; main spec 6.5 states them as the rules of record. Sections 1 to 8 above stay as written, with one correction in 4.2 (the tail). Scales: `FRAC_ONE` = 2^20 for quantities, room and ratios, `ENERGY_ONE` = 2^14, `POS_ONE` = 2^16 for the carries, `TEMP_ONE` = 2^16 for the derived temperature; rates per second divide by `TICK_HZ` = 10; `mul_div(a, b, c)` is `floor(a * b / c)` in 64 bits.

### 9.1 Rules of record

1. **Definitions in quanta (6.5.1).** `tau = mul_div(e_ambient(cap), FRAC_ONE, energy)`, the energy the cell's thermal mass would hold at ambient over the energy it holds (exact design 4.3; `FRAC_ONE` when either is 0): exactly `FRAC_ONE` for a cell created at ambient, `FRAC_ONE / 2` at twice its ambient energy, above `FRAC_ONE` for a cold cell. `C = (max(room, R_MIN_Q) * tau) >> 20` with `R_MIN_Q = FRAC_ONE / 20` = 52_428; `P = mul_div(Q, FRAC_ONE, C)`; `d = (mul_div(Σ mass_s, FRAC_ONE, Q) * tau) >> 20` with each portion's mass `(Q_s * density_q) >> 20` floored; `perm = mul_div(Σ (amount * permeability_q) >> 20, FRAC_ONE, powder + body)` for a pile, bodies counting 0. `PRESSURE_EPS_Q` = 5242, the floor of 0.005 * 2^20. The caches persist and refresh as 4.1 says; the refresh compacts nothing (no dust, R3) and never writes the world. `T_ZERO` and `T_AMBIENT` 20 are gone: temperatures are absolute and `T_AMBIENT_Q` = 293 `TEMP_ONE` lives on the world.
2. **Pooling trigger, floor-and-return, marks on every change (6.5.2).** A body is levelled only when some cell has `|Q_i - (p * C_i) >> 20| > (PRESSURE_EPS_Q * C_i) >> 20`, `p = mul_div(Σ Q, FRAC_ONE, Σ C)` or `FRAC_ONE` for a sky body; then every cell with a non-zero delta gives or takes (no `MOVE_EPS`). Shares are floored and the giver keeps the remainder (R1): a surplus cell gives `mul_div(amount_s, delta, Q)` per portion in slot order; a sealed body's deficit cell `i` takes `mul_div(deficit_i, moved, D)` of the pool mix (`D` the eligible deficits' sum; no cell takes the rest) and the pool's leftover, matter per substance and energy, returns to the lowest-index giver, a substance that giver has no slot for going to the next giver and then to the eligible deficit cells, so nothing is dropped; a sky body's deficit cell takes `min(deficit_i, pool left)` and the rest of its deficit, less what arrived, as ambient air at `ambient_energy_of`, booked as entered. A delivery gives `mul_div(give, held_s, pool left)` per substance; a share that floors to 0 stays in the pool until it reaches one, so a trace is never smeared, and a trace no cell's share reaches leaves a sky body with the pool's remainder, booked as left (sealed: it returns to the giver). Energy follows the fine thermal mass (R2, exact design 4.3): a surplus share carries `energy_share` of its cell, the pool's thermal mass is recomputed from its contents before each give, and a delivery carries `mul_div(pool_energy, s_given, pool_mass)`, the remainder staying in the pool; energy no matter could carry goes to the lowest-index giver (sealed) or is booked as energy left (sky). A sealed body moves nothing without a surplus cell or without an eligible deficit cell (no slot check in the first case, so a settled full body reports no overflow); a sky body continues whenever either side is there. **Marking: every cell whose quantity or energy changed is touched and marked, whatever its band** (ruling of 2026-10-27 during Task 10: a trace delivered into a sleeping chunk must wake it or sleeping is not exact, P5); the band stays the trigger only, so a levelled body marks nothing the tick after (`gas_marking`). The tail: after a run every cell is in band in the frame the run read, but the floors and the delivered energies move a refreshed cell's target, so a levelling can take a few runs (the sealed 4x4 of `pooling_sealed_conserves` triggers through run 5 and is quiet from run 6, its corner's temperature held within a degree over fifty-five further runs) and ends when the band holds in the refreshed frame; the float rule's "pooling has no tail" (4.2) was an overclaim and is corrected there.
3. **Sky surplus exits through the top layer.** The leftover `L` is deposited into the sky-adjacent cells in ascending order by `min(mul_div(L, C_e, C_exit) + carry, pool left)`, no cell taking the rest; each exit cell gives at most what it holds of its own mix to the sky (`mul_div(amount_s, out, Q)` per portion with its R2 share, booked as left) and takes its share, so a surplus larger than the top layer's content stays there at raised pressure and leaves over the following ticks; an exit cell without a slot for a pool substance counts an overflow and hands its share on (the carry); what no exit cell takes, the floors' remainder included, is booked as left with the pool's energy, substance by substance with the last taking what remains, and energy no matter could carry as energy left.
4. **Links and diffusion as integer flux lists (6.5.3, 6.5.5).** A link pair is oriented from the higher cached pressure (D1), skipped under `PRESSURE_EPS_Q` or at pair permeability 0, and lists `q = ((perm_pair >> PORE_SHIFT) * q_eq) >> 20` with `q_eq = mul_div(dp, mul_div(C_h, C_l, C_h + C_l), FRAC_ONE)` and `PORE_SHIFT` = 2 (the quarter; `EQUALISE_SHIFT` = 2 implied, `perm` being at most `FRAC_ONE`); applied as fractions of the live source quantity, `(amount_s * q) / Q_src` per portion (floor, the remainder staying), each with its R2 energy, so a cell feeding several links gives each its own flux. Diffusion lists, per substance from the side with the higher mole fraction `x = mul_div(Q_s, FRAC_ONE, Q)`, `d = (scale * (x_hi - x_lo)) >> 20` with `scale = ((min(Q_a, Q_b) * perm_pair) >> 20) / DIFF_DIVISOR`, `DIFF_DIVISOR` = 50, moved when at least one quantum (no `MOVE_EPS`; a trace spreads until the sides differ by under 51 quanta); pairs with a sky cell diffuse like any other; a pair of two cells each holding one portion of the same gas is skipped. No cap and no float-era constant: `CAP`, `PRESSURE_RATE`, `BUOY_RATE`, `SKY_RATE`, `DIFF_RATE`, `PORE_RATE`, `RISE_SPEED`, `EQUALISE_FRACTION`, `PRESSURE_EPS`, `MOVE_EPS`, `AMOUNT_EPS`, `R_MIN` and `T_ZERO` are gone (`gas_no_cap_at_tick_dt`).
5. **Advection as ten column substeps (6.5.4), replacing rules 1, 13 and 15 of the float build.** The parcel walk with its per-cell carry and its dust rules is gone. Each tick lists, in ascending order, the columns holding a gas portion with a positive lift in an origin cell of a walked chunk, one active this tick or marked this tick, the marks read live during the substeps, so that a parcel which crosses into a sleeping chunk mid-tick (the exchange marks it) is walked on from the next substep as an all-awake run walks it (final review, 2026-11-01: a chunk marked this tick is one a sleeping-off run would visit, so visiting it can only agree; before it the parcel stalled there for the rest of the tick, exact only while no parcel crossed two chunk boundaries in a tick; `advection_crosses_into_sleeping_chunk`, `advection_lists_marked_chunk`) (origins are free and pile cells; a parcel never leaves its column, so the list is exact and a uniform atmosphere lists nothing) and walks every listed column top-down `RISE_SUBSTEPS` = 10 times, one cell per substep at full lift (100 cells per second over `TICK_HZ`). The carry is the cell's (`rise_carry`, `rise_carry_sub`: world state by P6, in the hash by P7), grows once per substep by `(f * POS_ONE) >> 20` and is fed by the portion with the greatest lift, ties to the lowest slot (ruling of 2026-10-27 during Task 10: the first-slot rule starved steam behind warm air); it persists when the feeder changes. At `POS_ONE` the feeder exchanges one cell up: `up = (min(q, Q_u) * perm_pair) >> 20` goes up with its R2 share and the same `up` of the upper mix comes down, `(amount_m * up) / Q_u` per portion (floor, the remainder staying) with their R2 shares, every share from the pre-move state; `carry - POS_ONE` travels with the parcel, nothing into a sky cell, where its motion ends; the origin's carry is cleared. A parcel merging into a same-substance portion becomes part of it and the portion rises as a whole each substep: uniform buoyant motion replaces "a parcel follows its own amount" (the float rule 1 and plan rule R13), and the float's dust tests (R15) are dropped (ruling of 2026-10-27 during Task 9). Lift: `f = clamp(mul_div(d_u - w, FRAC_ONE, d_u), 0, FRAC_ONE)` with `w = (density_q * tau) >> 20`, formed only when `w < d_u`; 0 off the grid, toward a wall or closed cell, at pair permeability 0 (a parcel under or inside a sealed pile rests with carry 0 and its chunk may sleep; ruling during Task 9), with no gas above, or below `LIFT_EPS_Q = PRESSURE_EPS_Q` (ruling during Task 10: a one-quantum temperature difference rests and levelled bodies sleep; steam under ambient air lifts at 524_288, air seven energy quanta warmer at 5834). A refused exchange (a slot missing on either side, both checks before anything moves) or an `up` of 0 leaves the carry 0; a refusal every substep keeps its chunk awake, an accepted cost. Both cells of an exchange are compacted, refreshed and marked, and a carry write that changes the stored value marks (P5). One top-down walk per substep, no mirror walk: a heavy gas sinks because the lighter gas beneath it rises through it.
6. **No dust rules anywhere (R3).** A share that floors to 0 is no transfer; a portion at amount 0 is an empty slot compacted by the pass that emptied it; a single quantum of steam survives a tick with its slot (`gas_keeps_trace`, `gas_field_keeps_trace`, replacing the float `gas_dust_compacted` and `gas_field_compacts_dust`); the former trace-loss bound is an equality (`gas_trace_loss_bounded`: the steam total stays exactly `FRAC_ONE` over 300 ticks).
7. **Sky reset ledger in quanta (6.5.7).** Per gas portion the net is the amount minus (`FRAC_ONE` for air, 0 otherwise); positive nets leave with their R2 energy share, negative enter as ambient air with `ambient_energy_of`, a missing air portion counts `FRAC_ONE` entered; the cell ends at exactly `FRAC_ONE` of air at `ambient_energy_of(FRAC_ONE, air)` = 1378 and the residual `e_before - e_after - e_left + e_entered` is booked as energy left or entered, so that `energy_net() == e_before - e_after` exactly; a cell is marked when an amount or its energy changed.
8. **Displacement law in quanta** (outside the gas pass): `frac = FRAC_ONE - mul_div(C_after, FRAC_ONE, C_before)` with `C = max(room, R_MIN_Q)`, each gas portion moving `(amount * frac) >> 20` with its R2 energy, the remainder staying; a grain that fills a cell leaves `R_MIN_Q / C_before` of its gas in the pore (52_428 of a full cell of air). It applies to a grain entering a cell (`PowderPass._push_gas_back`) and to the tick's paint inputs (`CellTick._displace_blob_gas`: the blob's gas flows downhill in exit distance, floored shares per target, the remainder staying).
9. **Trapping (6.5.6)** hands each gas portion of a closed cell to the solver with its R2 energy share taken from the cell as it then is; the requests are sorted canonically with every other pass's (P3).
10. **The powder pass visits only the cells of active chunks**, as before, now in column substeps (main spec 6.1).
11. **Timing gates live in the perf probe** `tests/perf/gas_probe.gd` (PASS or FAIL per gate, exit 0), which also prints the exact design's G5 throughput gate; the unit tests pin the sleep windows and conservation to the quantum and print the gas microseconds as information. The probe judges the 8 ms gates on ticks beyond the build tick and prints the build tick separately.
12. **Conservation is exact.** `total(after) == total(before) - Σ ledger.net(sub)` per substance and `energy(after) == energy(before) - Σ energy_net()` over 100 ticks of the vessel with a steam puff (`gas_tick_conserves_quanta`), every quantum of the puff booked as left; the whole tick with inputs and the burner closes likewise (`tick_conserves_exactly`).

### 9.2 Measured (this machine, M5 Max, headless)

Float world (commit 0060673, 2026-10-18): idle gas 0.002 / 0.003 ms, whole tick 0.364 / 0.399 ms (PASS); thin pour rest tick 1, asleep tick 2, max gas beyond the build tick 9.246 ms at tick 1 with 30 active chunks (FAIL, 8 ms gate); steam puff leave tick 12, asleep tick 15, 13.374 ms at tick 1 with 43 (FAIL); about 0.25 ms per active chunk, the 8 ms gate holding to about 20 chunks; sky conservation within 1.8e-4 of the steam and 1.8e-3 of the energy; sealed drift 7.38e-4 (dust); the settled pile asleep 1 tick after rest. The user accepted the 8 ms gate as unmet on 2026-10-20 ("accepted as-is for now").

Integer world (commit e5245dc, 2026-10-27; re-run at the documents commit in parentheses):
- idle: gas 0.002 ms mean / 0.003 max; whole tick 0.560 mean / 0.612 max (0.530 / 0.571). PASS (1 ms gate).
- thin pour (57 3x3 blobs, 475 cells): rest tick 2, asleep tick 4 (2 after rest). PASS (30-tick window). Build tick 46.3 ms; tick-1 gas 13.989 ms (13.521) with 30 active chunks. **FAIL (8 ms gate), FAIL (G5: 1.2 x the float 9.2 ms = 11.04).**
- steam puff (steam `FRAC_ONE` at (48,50)): leave tick 12, asleep tick 15 (3 after leaving). PASS. Build tick 47.4 ms; tick-1 gas 44.506 ms (41.020) with 43 active chunks, of which advection about 28 ms over 94 listed columns: pooling spread the puff body-wide in tick 0, as the float did, and with every changed cell marked (rule 2, exact sleeping) every trace is a parcel to lift the next tick, where the float slept those cells because its marks stopped below the band, which was inexact. **FAIL (8 ms gate), FAIL (G5: 1.2 x 13.4 ms = 16.08).** The steady cost is about 0.4 ms per active chunk against the float's 0.25.
- settled pile (32x32 sealed, the unit suite): rest tick 8, asleep tick 26 (18 after rest; the float slept 1 after): exact heat sleeping has a longer tail than the half-degree cut, inside the 30-tick window.
- conservation: exact (rule 12); the sky ledger closes the books to the quantum, every quantum of the puff booked as left.

The G5 miss is recorded, not loosened in code (ruling of 2026-10-27: P5 is binding and the cost is the true cost of the spread steam's rise); it is surfaced to the user at the finish, with a bounded perf pass (per-column parcel lists so the walk visits parcels, not every cell) as the first remedy if one is wanted.

### 9.3 Anchors that moved from the migration plan's text

- The carries are at the `POS_ONE` scale, not `FRAC_ONE`: the powder's sand-over-ash increment is 52_428 per substep (`powder_sinking_pacing`: two, two and three cells in three ticks, carries 26_212, 52_424, 13_100 at the tick ends); advection's half-lift increment is 32_768 (five cells a tick, `advection_half_lift_five_cells`) and the near-full lift of a steam parcel under a heavy gas is `f` 1_048_051 (the ruling's figure 1_048_052 was corrected by the chain: 1_048_052 * 1_258_291 overshoots the product 1_318_754_189_312 that `mul_div(1_258_291 - 629, FRAC_ONE, 1_258_291)` floors) with increment 65_503, nine cells a tick and carry 65_206 at the end (`advection_near_full_lift_nine_cells`): full lift is unreachable for a parcel with mass.
- A full cell of air has fine thermal mass 309_165 (the ruling's 308_335 was corrected by the implementer) and the coarse 301; a full cell's ambient injection is exactly 1378 by `ambient_energy_of`, where the fine chain's own figure would be 1382.
- The sky reset's anchor: 2 `FRAC_ONE` of air at 2760 leaves `FRAC_ONE` with 1379 by the fine chain, the residual 3 is energy left, `energy_net` 1382 (`gas_sky_reset_exact`).
- `pooling_remainder_to_lowest_giver` needs two deficit cells (a single one takes `mul_div(c, moved, c) = moved` and leaves nothing); `pooling_orientation` one surplus and one deficit; `pooling_trigger_band_quanta` a three-eighths-sand cell (band 3276); `pooling_sky_trace_lands_in_last_exit_cell` became `pooling_sky_trace_leaves_in_remainder`, `gas_field_compacts_dust` `gas_field_keeps_trace` and `gas_dust_compacted` `gas_keeps_trace` (the law changed, so the ported-names rule yields).
- `advection_steam_crosses_fifty_cells` is replaced by `advection_half_lift_five_cells` over four ticks; `advection_carry_in_world` pins a tick-surviving carry (hot steam at `f` 613_475 ends the tick at row 6 with 55_740), the run having no single-substep entry.
- `gas_link_quanta` realises the plan's anchor (a pile at pressure 2 `FRAC_ONE` with capacity `FRAC_ONE`) with a cold pile at `tau` 2 `FRAC_ONE`, a pile at ambient having room at most `FRAC_ONE / 2`; the ambient case is `gas_link_rates`.

### 9.4 Coverage

`tests/COVERAGE.md` section 6.5 carries one row per rule above and per rule of section 4, each naming its tests, rewritten in quanta on 2026-10-27 by the migration's closing audit, which found no rule of this section without a test. The unit suite is 301 tests, all passing under `-d` (299 at the audit; the final review's fix wave of 2026-11-01 added `advection_lists_marked_chunk` and `pooling_take_all_without_mass_returns_energy`).
