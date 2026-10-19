# Gas pass redesign: pooled pressure, throttled piles, buoyant advection

**Date:** 2026-10-18. **Status:** design for review. **Amends:** `2026-10-11-coarse-grid-core-design.md` sections 5 (one substance property), 6.5 (replaced in full by section 4 of this document), 10.3 (gas budget wording) and 16 (constants). Once the plan for this design executes, those sections of the main spec are rewritten from this document and this document stays as the record of why.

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

After pooling no two cells of a body differ in pressure, so a body with nothing else happening stays quiet next tick: pooling has no tail. The pool's composition means surplus from one place lands spread across the body in the same tick; that is the design's one approximation, and it is the approximation a real pot makes in a millisecond.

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
