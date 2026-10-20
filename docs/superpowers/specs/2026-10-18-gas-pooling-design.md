# Gas pass redesign: pooled pressure, throttled piles, buoyant advection

**Date:** 2026-10-18. **Status:** implemented by `docs/superpowers/plans/2026-10-18-gas-pooling.md`; the rules as built, the measured numbers and the test numbers that moved are in section 9. **Amends:** `2026-10-11-coarse-grid-core-design.md` sections 5 (one substance property), 6.1 (the push-back sentence), 6.5 (replaced in full), 10.3 (gas budget wording), 14 (the gas files) and 16 (constants), rewritten from this document as built; this document stays as the record of why.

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

## 9. As built

The plan implemented sections 4 to 8 and amended its own decisions during execution. The rules below are what runs, where they differ from or sharpen sections 4 to 8; main spec 6.5 states them as the rules of record. Sections 1 to 8 above stay as written.

### 9.1 Rules as built

1. **One top-down advection sweep**, no mirror sweep: a heavy gas sinks because the lighter gas beneath it rises through it. A parcel follows its own amount: after an exchange the parcel is what moved (`q_step`), and gas already in a cell the parcel enters moves only on that cell's own visit, never dragged along by a merging parcel. The carry is stored per cell (`carry_sub`, `carry_left`): one carry per cell, taken when its parcel is next walked from that cell, erased when the cell is visited without that substance, stored only when the fraction left is above zero, zeroed on any stop but budget. A dust-sized parcel remainder (at or below `AMOUNT_EPS`) goes up with the parcel; a dust-sized share of the upper cell's mix stays in the upper cell; `q_step`'s cap and the exchange fraction come from the exact (float64) sum of the upper cell's gas portions.
2. **Pooling trigger** in place of a surplus floor: a body is levelled only when some cell has `|Q_i - P * C_i| > PRESSURE_EPS * C_i`; when levelled, every cell beyond `MOVE_EPS * C_i` gives or takes. A sealed body moves nothing when it has no surplus cell, or when S == 0 or D == 0 after the eligibility check; a sky body continues whenever S > 0 or D > 0. A cell is marked only when the quantity it gave or received exceeds `PRESSURE_EPS * C_i`; every changed cell is touched. No per-substance share at or below `AMOUNT_EPS` is delivered: the trace stays in the pool and lands with the last deficit cell (sealed) or the last exit cell (sky).
3. **Sky surplus exits through the top layer**: the surplus pool is deposited into the body's sky-adjacent cells by `C_e / C_exit`; each exit cell gives at most what it holds (`min(share, Q_e)`) of its own mix to the sky and receives its full share, so a surplus larger than the top layer's content stays there at raised pressure and leaves over the following ticks. An exit cell without a slot for a pool substance counts an overflow and hands its share on; what no exit cell takes is booked as left at the pool's temperature. Deficits draw ambient air at `T_AMBIENT` after the pool.
4. **Diffusion** keeps plan 1's formula times `perm_pair`, with no cap; pairs with a sky cell diffuse like any other. Links and diffusion are flux lists of quantities computed from the snapshot and applied as fractions of the live source quantity (capped at 1), so the moved quantity equals the listed flux.
5. **The snapshot compacts dust**; `refresh_touched` resets the touch stamps of the cells it refreshes, so a cell changed by two steps of one tick is refreshed before each consumer; the run ends every tick with `refresh_touched`, so the field is exact at the end of the tick, in sleeping chunks too. The snapshot refreshes the cells of every chunk that is active or that an earlier pass of the tick changed.
6. **Sky reset ledger**: per portion the net is amount minus (1 for air, 0 otherwise); positive nets are booked as left with their energy at the cell's temperature, negative as entered at ambient (a missing air portion counts 1.0 entered); the retained mass's cooling to ambient is booked as energy left (warming as energy entered); `energy_net()` equals the before-minus-after energy of the cell.
7. **Displacement law** (new, generic, outside the gas pass): gas is pushed out of a cell in proportion to the capacity it loses, `C = max(room, R_MIN)`, so its pressure is unchanged: a filled cell keeps the fraction `R_MIN / C_before` of each gas portion, `R_MIN * tau * P` of quantity at its pressure `P` (`R_MIN * tau` of its mix at pressure 1, pore air at ambient). It applies to a grain entering a cell (`PowderPass._push_gas_back`, identical to plan 1 whenever `room_after >= R_MIN`) and to the sandbox paint (`_displace_blob_gas`). Without it a poured cell is a vacuum pore that the atmosphere refills through the pile for about 1000 ticks.
8. **The powder pass visits only the cells of active chunks** (the same order, a sleeping chunk's cells skipped eight at a time), so a quiet tick costs well under 1 ms.
9. **Timing gates live in the perf probe** `tests/perf/gas_probe.gd` (PASS or FAIL per gate, exit 0); the unit tests pin the sleep windows and conservation and print the max gas ms as information. The probe judges the 8 ms gates on ticks beyond the build tick (every chunk awake after a reset) and prints the build tick separately.

### 9.2 Measured (this machine, M5 Max, headless, commit 0060673)

- idle: gas 0.002 / 0.003 ms; whole tick mean 0.364 / max 0.399 ms. PASS (1 ms gate).
- thin pour (57 3x3 blobs across the vessel, 19 columns by 3 rows, 475 cells): rest tick 1, asleep tick 2 (1 after rest). PASS (30-tick window). Build tick 37.4 ms; max gas ms beyond it 9.246 at tick 1 with 30 active chunks. **FAIL (8 ms gate).**
- steam puff (steam 1.0 at (48,50)): leave tick 12, asleep tick 15 (3 after leaving). PASS (30-tick window). Build tick 37.9 ms; max gas ms beyond it 13.374 at tick 1 with 43 active chunks (the one-unit puff's surplus marks every exit cell once: each share 0.0077 exceeds `PRESSURE_EPS`). **FAIL (8 ms gate).**
- per step at tick 1, pour / puff: snapshot 1.5 / 2.2, links 1.5 / 2.0, advection 1.7 / 3.2, diffusion 3.0 / 5.5, trap 0.07 / 0.11, pooling 1.3 / 0.5, sky reset 0.12 / 0.13 ms. About 0.25 ms of GDScript call overhead per active chunk; the 8 ms gate holds up to about 20 active chunks: the final review's run of the probe on this code measured 8.29 and 8.12 ms on the puff's ticks 5 and 7 with 19 to 20 chunks active.
- sky conservation (96x72 vessel, steam at 150 degrees, 100 ticks): air drift 1.1e-6, steam 1.8e-4, energy 1.8e-3 against 0.172; 0.99982 of the steam left through the sky.
- sealed conservation (16x16, 300 ticks): steam drift 7.38e-4 burner off, 4.72e-4 burner on, inside the 1e-3 bound; diffusion's front dust (6.8e-4) is the remainder.
- plan 3's bound on diffusion's front dust: the loss grows with the cells a front crosses, about 2e-6 per cell crossed, so a sealed 96x72 pot loses on the order of 1e-2 of a unit puff to dust over a long run.
- kept settled pile: rest tick 7, asleep 1 tick after rest (was 69 with vacuum pores).

Two of section 6's three performance gates fail as measured: the thin pour and the steam puff both exceed 8 ms of gas pass at the first tick after the disturbance, with 30 and 43 chunks active, and section 6 calls numbers above the gates a failed plan, not a tuning note. The idle gate, the sleep windows and the conservation bounds hold. The cost that exceeds the gates is per active chunk and spread over the snapshot, links, advection and diffusion, not the pooling reduction (1.3 / 0.5 ms of it); the gates stay unmet at this commit and hold only while fewer than about 20 chunks are active.

### 9.3 Test numbers that moved from the plan's text

- `advection_pile_pore_per_step` after ten runs: (0,0) steam 0.465987 (plan: 0.5); (0,4) steam 0.500031 + air 0.499968. Each parcel entering (0,0) sends a proportional slice of (0,0)'s mix, steam included, back into the first pore, and kept trace shares sit in the pores.
- `gas_sky_takes_parcel`: ledger left air 0.98 and entered air 0.98 (plan: 1.0). Diffusion between the sky cell and (0,1) moves 0.02 each way before pooling and the reset; left steam 1.0 unchanged.
- `pooling_sealed_conserves`: the corner cell cools to 55.27 degrees from the cold air it takes and sits 7 percent under the body pressure after run 1; the trigger rule levels it by run 3 (refreshed offsets 0.068917, 0.006833, 0.000638); the air total is held to one part in 1e6 relative.
- `tick_reports_overflow` expects 1 (one count per ineligible deficit cell per run; plan 1's 4 were pair pushes). `tick_seed_sensitive` uses four two-grain columns on a 32x16 vessel. `powder_gas_back`: a grain filling a cell leaves 0.05 and pushes back 0.95 (plan 1: 0 and 1.0).
- Kept test `gas_marking` keeps its original assertion. `tick_settled_pile_sleeps`, `tick_thin_pour_sleeps` and `tick_steam_puff_sleeps` share one `SLEEP_WINDOW` of 30 ticks: the settled pile kept its plan-1 window of 200 while its pores were empty (69 ticks after rest) and tightened to the design's 30 once the displacement law let it sleep 1 tick after rest (measured 1, 1 and 3 ticks after rest or leaving; a bound tightens, never loosens).

### 9.4 Coverage

`tests/COVERAGE.md` section 6.5 carries one row per rule above and per rule of section 4, each naming its tests. The closing audit found eleven rules without a test and added one each: `gas_snapshot_refreshes_changed_chunk`, `gas_field_exact_at_tick_end`, `gas_diffusion_scales_with_permeability`, `gas_diffusion_cross_sleeping_pair`, `gas_link_pile_pair_cross_sleeping`, `gas_sky_reset_books_cooling`, `pooling_sky_exits_split_by_capacity`, `pooling_sealed_no_eligible_deficit_keeps_surplus`, `pooling_sky_trace_lands_in_last_exit_cell`, `pooling_sky_deficit_takes_pool_first` and `pooling_full_exit_cell_overflows`. The final review added `gas_new_world_rebuilds_state`: the pass tells a new world apart by identity, not by size, and builds its field, advection and pooling afresh. The unit suite is 201 tests, all passing under `-d`.
