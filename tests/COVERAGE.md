# Coverage matrix: spec rules to unit tests

One row per rule, formula, threshold or behaviour that
`docs/superpowers/specs/2026-10-11-coarse-grid-core-design.md` states in the
plan-1 sections (4.1 to 4.4, 5, 6.1, 6.4 item 1, 6.5, 6.7, 7.1 to 7.3, 10.2
synchronous, 11.1, 11.2, 13.3 at unit scale), as amended during execution (6.1 holds-liquid before
has-room, 6.5 one trap request per substance and the pressure exchange clamped
at a quarter of the equalising transfer and skipped under `PRESSURE_EPS`, 6.7
transport-active chunks visited
and a non-conducting pair not keeping a chunk heat-active, 7.3 burner cells
excluded from the boundary).

Columns: `spec` section, `behaviour`, `test(s)` naming the result names the
runner prints (`tests/unit/test_*.gd`, each `name` is produced by the
`_test_...` function of the suite listed in the section header), `status`.

Status values:
- `pinned`: the named tests assert the behaviour and fail when it is broken.
- an open row (no test asserts it yet) carries the brief's gap marker in this
  column; none remain, and plans 2 to 4 extend this file with their own rows.
- `deferred (plan N)`: the spec sentence sits in a plan-1 section but its
  implementing code belongs to a later plan (solver bridge, bodies, chemistry,
  worker thread), so plan 1 has nothing to pin; the plan named owns the row.
- `manual (13.4)`: GPU-only rendering behaviour with no headless assertion.

Run: `godot --headless --import --path . && godot --path . --headless -d --script tests/unit/run_unit_tests.gd`

## 4.1 Constants (`test_cell_world.gd`)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 4.1 | `W` 96, `H` 72, `CELL_PX` 8, `SLOTS` 6, `STAMP_SLOTS` 8, `CHUNK` 8, `TICK_DT` 0.1, `PARTICLES_PER_CELL` 8; a default world is 96x72 with 6912 cells | `world_constants`, `sleep_chunk_mapping` (12x9 chunks of a default world) | pinned |
| 4.1 / 4.2 | owner codes `OWNER_NONE` 0, `OWNER_POWDER` 1, `OWNER_GAS` 2, `OWNER_LIQUID` 3, `OWNER_BODY_BASE` 4; mask codes open 0, wall 1, sky 2; spawn kinds liquid 0, gas 1, sediment 2; `M_MIN` 1e-4, `T_AMBIENT` 20, `AMOUNT_EPS` 1e-6, `LIQ_MIN` 0.125 | `world_constants` | pinned |

## 4.2 Arrays (`test_cell_world.gd`, `test_chunk_sleep.gd`)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 4.2 | per-slot arrays `substance`, `amount`, `owner`, `solvent` sized `cell_count * SLOTS`, indexed `cell * SLOTS + slot` | `world_arrays_sized`, `world_array_sizes`, `world_add_merges_same_key` | pinned |
| 4.2 | per-cell arrays `count`, `temperature`, `mask`, `wall_substance`, `fall_carry`, `settled`, `stamp_count` sized `cell_count`; stamp arrays sized `cell_count * STAMP_SLOTS` | `world_arrays_sized`, `world_array_sizes` | pinned |
| 4.2 | defaults: `solvent` -1, `temperature` `T_AMBIENT`, `mask` open, `count` 0, `settled` 0, `fall_carry` 0, `wall_substance` 0, `overflow_count` 0, `spawn_requests` and `remainders` empty | `world_arrays_sized`, `world_array_sizes` | pinned |
| 4.2 | `substance` 0 is an empty slot: `compact` leaves vacated slots at substance 0, amount 0, owner none, solvent -1 | `world_compact_clears_vacated` | pinned |
| 4.2 | `solvent` holds the solvent's slot index for a dissolved portion, -1 otherwise; `compact` re-points surviving solutes | `world_room_and_queries`, `world_compact` | pinned |
| 4.2 | `idx` / `cell_x` / `cell_y` round-trip, row-major with x right and y down | `world_arrays_sized`, `world_in_bounds_edges` | pinned |
| 4.2 | `in_bounds` accepts the four corners and rejects x = -1, y = -1, x = width, y = height | `world_arrays_sized`, `world_in_bounds_edges` | pinned |
| 4.2 | per-chunk flags `changed`, `active`, `heat_active`, one entry per chunk | `sleep_chunk_mapping`, `sleep_starts_awake_and_mark_all` | pinned |
| 4.2 | `remainders` dictionary keyed `cell * 1024 + substance` for solver edit leftovers | `world_array_sizes` (exists and starts empty); the key rule is exercised by the plan-2 bridge (9.4) | deferred (plan 2) |

## 4.3 Portion kinds and amounts (`test_cell_world.gd`)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 4.3 | body-owned, powder and liquid-owned portions take room; atmosphere gas and dissolved portions take none; room = 1 - room-taking sum | `world_room_and_queries`, `world_room_rules` | pinned |
| 4.3 | room is clamped at 0; an overfilled cell keeps every amount (nothing deletes matter to fix overfill) | `world_room_rules` | pinned |
| 4.3 | wall cells have room 0 | `world_room_and_queries` | pinned |
| 4.3 | liquid, bubble gas and sediment amounts are particle count / 8 (`PARTICLES_PER_CELL`) | `world_constants` (the constant); the conversion is the plan-2 merge readback (9.2) | deferred (plan 2) |
| 4.3 | dissolved concentration = quantity / solvent amount | dissolution accounting is plan 2 (13.1) | deferred (plan 2) |
| 4.3 | same substance, owner and solvent merge into one portion; a different owner or a different solvent is a new slot | `world_add_merges_same_key`, `world_merge_key_includes_solvent` | pinned |
| 4.3 / 7.1 | energy is merged with the amounts: `add_with_energy` weights by raw thermal mass (mass x heat capacity, not amount); a refused add leaves the temperature untouched | `world_move_mixes`, `world_add_with_energy_mixes` | pinned |
| 4.3 | `add_portion` into a cell whose six slots are taken returns -1, counts one overflow, keeps the six amounts and leaves the refused substance absent | `world_overflow_counted`, `world_overflow_keeps_amounts` | pinned |
| 4.3 | the tick reports the overflows of the tick as a `portion overflows` message | `tick_reports_overflow` | pinned |
| 4.3 | a seventh portion at stamp-in first pushes atmosphere gas to the neighbour with most room, then logs an error; `SLOTS` is raised rather than matter dropped | stamp-in is the plan-2 merge and plan-3 body stamping (8.2, 9.2) | deferred (plan 2) |
| 4.3 | a reaction needing room the cell lacks is blocked and logged | chemistry pass is plan 2 | deferred (plan 2) |
| 4.3 | `compact` drops portions at or below `AMOUNT_EPS` (1e-6 dropped, 2e-6 kept), drops solutes whose solvent is dropped, re-points surviving solutes, clears vacated slots, is a no-op on a clean cell | `world_compact`, `world_compact_clears_vacated` | pinned |
| 4.3 | `move_amount` clamps to the stored amount and returns -1 for an empty source (repeat is side-effect free) | `world_move_never_overdraws` | pinned |
| 4.3 | `move_amount` carries energy at the source temperature; the destination recomputes its temperature | `world_move_carries_energy`, `world_move_mixes` | pinned |
| 4.3 | `move_amount` into a destination with no free slot returns -1, moves nothing, leaves the destination's amounts and temperature untouched and counts the overflow | `world_move_into_full_destination` | pinned |
| 4.3 | `begin_tick` clears `spawn_requests` and resets `overflow_count` (nothing else) | `world_overflow_counted`, `world_begin_tick_resets` | pinned |
| 4.3 / 9.4 | a spawn request carries `cell`, `substance`, `kind`, `amount`, `temperature` | `powder_liquid_handoff`, `gas_trapped` | pinned |

## 4.4 Walls and boundary (`test_vessel.gd`)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 4.4 | rows above the rim (`rim_y` = height / 6 = 12) are open; the grid edge above the rim is sky | `vessel_shape`, `vessel_sky_edge_burner` (118 sky cells) | pinned |
| 4.4 | below the rim: two-cell side walls, straight above the oval centre, ellipse below it; outside is wall with `wall_substance` iron, inside is open | `vessel_shape` | pinned |
| 4.4 | burner cells are the wall cells directly below the lowest open cell of each interior column: exactly one per column 2..93, none in columns 0, 1, 94, 95; 92 at 96x72 | `vessel_sky_edge_burner`, `vessel_one_burner_per_column` | pinned |
| 4.4 / 7.3 | edge walls exclude burner cells: 213 edge walls, 331 boundary cells = edge walls then sky, no duplicates, no burner cell | `vessel_burner_not_boundary`, `vessel_one_burner_per_column` | pinned |
| 4.4 | an 8x8 world builds with walls, open cells and burner cells | `vessel_small_world` | pinned |
| 4.4 | `build` writes only `mask` and `wall_substance` (portions, temperatures, carries untouched) and is idempotent | `vessel_build_writes_mask_only` | pinned |
| 4.4 | wall cells take part in the heat pass only: powder never enters a wall, gas never crosses or enters one, a wall conducts with its material at amount 1 | `powder_blocked`, `powder_blocked_carry_zero`, `gas_walls_block`, `heat_wall_conducts` | pinned |

## 5 Substances (`test_substance_data.gd`, `test_cell_props.gd`)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 5 | defaults `heat_capacity` 1, `latent_heat_fusion` 0, `latent_heat_vaporisation` 0, `support_strength` 10 on an old resource | `defaults_on_old_resource`, `substance_thermal_values` (oil `latent_heat_vaporisation` 0) | pinned |
| 5 | `air` gas density 0.0012 heat capacity 0.24, `sand` powder 2.5, `lead` solid 11.3 | `new_resources_load` | pinned |
| 5 | water `latent_heat_vaporisation` 540, `latent_heat_fusion` 80, heat capacity 1; steam heat capacity 0.5; iron 0.11; ice heat capacity 0.5 and fusion 80 (plan values) | `water_latent_heat`, `substance_thermal_values` | pinned |
| 5 | the three resources are appended to `SUBSTANCE_PATHS`: registry ids 17 Air, 18 Sand, 19 Lead, earlier ids unchanged | `substance_registry_ids` | pinned |
| 5 | `CellProps` ids are sequential from 1, `id_of` by name (0 when absent), `air_id` is the id named Air | `props_ids_and_lookup` | pinned |
| 5 | `CellProps.from_substances` mirrors registry indices and copies phase, density, heat capacity, conductivity, support, colour | `props_from_substances`, `substance_registry_ids` | pinned |
| 5 | `from_substances` tolerates a `null` past index 0 (an empty substance keeps the ids aligned); `air_id` is 0 without an Air entry; `add` defaults support 10 and colour white | `props_null_entry_and_no_air` | pinned |
| 5 | support_strength: liquids use 1 for the body support factor | body support is plan 3 (8.4) | deferred (plan 3) |
| 5 / 7.1 | mass = amount x density for every kind (gas quantity 1 is one cell of that gas at ambient); thermal mass = mass x heat capacity; walls count their material at amount 1 | `world_thermal_mass` | pinned |

## 6.1 Powder pass (`test_powder_pass.gd`)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 6.1 | `FALL_SPEED` 30 cells/s: a free grain falls three cells per 0.1 s tick; `POWDER_SOLID` and `BODY_SOLID` are 0.5, `LIQ_MIN` 0.125 | `powder_falls_three`, `powder_constants` | pinned |
| 6.1 | sweep rows bottom up so a portion is never visited twice in a tick; only the slots a cell held when its processing began are stepped, a portion swapped up into it waits for the next tick | `powder_falls_three` (exactly three cells, not six), `powder_swapped_up_waits_a_tick` | pinned |
| 6.1 | the x direction alternates each tick | `powder_scan_alternates` | pinned |
| 6.1 | each powder portion moves on its own (two portions of one cell both fall) | `powder_portions_independent` | pinned |
| 6.1 | active chunks only: a settled pile in a sleeping chunk is not visited | `powder_sleeps` | pinned |
| 6.1 | `f = clamp((rho_p - rho_t) / rho_p, 0, 1)` with `rho_t` the target's room-taking density; a step costs `1 / f`; into room or liquid `f` is 1 | `powder_slow_sink` (f 0.12), `powder_sinks_through_lighter` (f 0.8), `powder_partial_swap` (f 0.528) | pinned |
| 6.1 | `fall_carry` keeps the fraction of the next step (1.5 cells per tick gives one cell then two); a blocked grain and a handoff store 0 | `powder_carry`, `powder_slow_sink`, `powder_blocked_carry_zero`, `powder_handoff_at_liq_min` | pinned |
| 6.1 | up to `n` steps along the path, re-checked at each step (a wall after two steps stops a three-step fall) | `powder_edges_deterministic` (1x4 case) | pinned |
| 6.1 | target order: straight down, else a diagonal in random order; piles form at the diagonal | `powder_falls_three`, `powder_piles`, `tick_seed_sensitive` | pinned |
| 6.1 | holds liquid (at or above `LIQ_MIN`, exactly 0.125 included): the whole portion becomes a sediment spawn request with the grain's amount, substance and the source temperature, even when the cell has room (rule order) | `powder_liquid_handoff`, `powder_handoff_half_liquid`, `powder_handoff_at_liq_min` | pinned |
| 6.1 | liquid below `LIQ_MIN` does not hand off; the room rule takes `min(m, r)` | `powder_thin_liquid_takes_powder` | pinned |
| 6.1 | has room: gas quantity `Q_t * taken / r_before` moves back to the source so the target's gas density is unchanged (full and partial) | `powder_gas_back`, `powder_gas_back_partial` | pinned |
| 6.1 | gas that cannot return (source slots full) stays, the overflow is counted, nothing is lost | `powder_gas_back_overflow` | pinned |
| 6.1 | full of lighter powder: swap `min(m, a')`, the lighter portion moves to the source; both cells compacted | `powder_sinks_through_lighter`, `powder_partial_swap`, `powder_swap_compacts` | pinned |
| 6.1 / 7.1 | a swap is refused before anything moves when the target has no slot for the sinking substance or the source none for the lighter one: amounts, counts and temperatures unchanged, no overflow counted, energy unchanged | `powder_swap_full_target_no_leak` | pinned |
| 6.1 | blocked by a wall, by body coverage at or above `BODY_SOLID` (0.5 blocks, 0.4 leaves room), by denser or equal-density powder, or by no room and no liquid | `powder_blocked`, `powder_body_threshold`, `powder_edges_deterministic`, `powder_piles` | pinned |
| 6.1 | every move carries energy: temperature preserved, total energy conserved across falls and swaps | `powder_energy`, `powder_slow_sink`, `powder_swap_compacts` | pinned |
| 6.1 | `settled` is set for a grain that did not move and cleared for the source and destination of a move | `powder_blocked`, `powder_falls_three`, `powder_settled_clears_on_move` | pinned |
| 6.1 / 6.7 | both cells of a step are marked changed for chunk sleeping | `powder_marks_changed_chunks` | pinned |
| 6.1 | bottom row and edge columns: no out-of-range index, inward moves only, amount conserved; sky grains on the grid edge are bounds-checked | `powder_edges`, `powder_edges_deterministic` | pinned |
| 6.1 | amount conserved over many ticks of mixed powders, no negative amount | `powder_conserves` | pinned |
| 6.1 | the pass draws only from its seeded `rng`; the same seed gives the same result | `tick_deterministic`, `tick_seed_sensitive`, `tick_seeding_contract` | pinned |
| 6.1 / 6.6 | settled powder at or above `POWDER_SOLID` joins the solver's obstacle mask | obstacle mask is the plan-2 bridge | deferred (plan 2) |

## 6.4 Overfill and yielding (`test_gas_pass.gd`)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 6.4 | item 1, gas yields: the gas pass pushes quantity to neighbours (a squeezed cell pushes out; a full cell holding gas pushes it into the air beside it until the pressures match); in a cell with no room and a liquid portion the gas becomes solver particles | `gas_full_cell_beside_air_settles`, `gas_pressure_flux_and_cap`, `gas_trapped` | pinned |
| 6.4 | items 2 to 4: liquid yields (the solver pushes particles out of obstacle cells), powder yields (eviction, 6.2), bodies never yield | solver bridge and eviction are plan 2, bodies plan 3 | deferred (plan 2) |

## 6.5 Gas pass (`test_gas_pass.gd`)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 6.5 | one gas portion per substance (merge by key) | `world_add_merges_same_key`, `gas_sky` | pinned |
| 6.5 | `tau = (T_AMBIENT + T_ZERO) / (T + T_ZERO)`; `P = Q / r / tau`: one unit of ambient air in an empty cell has pressure 1, two at 313 degrees, two in half the room | `gas_pressure_definition` | pinned |
| 6.5 | `r = max(room, R_MIN)` with `R_MIN` 0.05 keeps pressure finite in a nearly full or full cell | `gas_r_min` | pinned |
| 6.5 | density index `d = sum(Q_s rho_s) / Q * tau`, 0 for a cell without gas | `gas_density_index` | pinned |
| 6.5 | pressure flux `F = PRESSURE_RATE * (P_c - P_n) * TICK_DT` with `PRESSURE_RATE` 2.0 (the dt 0.05 case, where the flux is the binding term: 1.8 / 0.2) | `gas_pressure_flux_and_cap` | pinned |
| 6.5 | a pressure exchange moves at most `EQUALISE_FRACTION` (0.25) of the equalising transfer `q_eq = (P_a - P_b) / (1 / (r_a tau_a) + 1 / (r_b tau_b))`: 1.75 / 0.25 from an open cell, 1.545455 / 0.454545 from room 0.1, 1.97619 / 0.02381 into room 0, 0.132987 of each portion from a hot mixture; a full cell beside air converges (pressure difference falling by 0.75 per tick, never overshooting) and its chunk sleeps | `gas_pressure_flux_and_cap`, `gas_closed_cell_takes_nothing`, `gas_pressure_carries_composition_and_energy`, `gas_cross_sleeping_pair`, `gas_full_cell_beside_air_settles` | pinned |
| 6.5 | no exchange gives more than a quarter (`CAP`) of the source quantity per tick: buoyancy and diffusion by `CAP` directly; the pressure exchange by the equalising quarter, which is below `CAP` of the source for every pair (`q_eq` is below the source quantity), so the `CAP` term never binds there | `gas_buoyancy_cap` (dt 1), `gas_diffusion_cap_and_min_q` (dt 10), `gas_pressure_flux_and_cap` (0.454545 where `CAP` would allow 0.5) | pinned |
| 6.5 | the flux carries the source composition (same fraction of every gas portion) and energy | `gas_pressure_carries_composition_and_energy` | pinned |
| 6.5 | an exchange is skipped when the pressure difference is below `PRESSURE_EPS` 0.005 (no move, no mark): 0.004 apart moves nothing and marks nothing, 0.006 apart moves `q_eq / 4` = 7.5e-4 and marks; the full-cell pair freezes at 0.75^19 = 4.228e-3 (Q 1.047418 / 0.052582) and its chunk sleeps at tick 20 | `gas_pressure_floor`, `gas_full_cell_beside_air_settles` | pinned |
| 6.5 | pressure exchange settles to within `PRESSURE_EPS` per pair and conserves quantity: a 4x4 puff of 2.0 ends with every pair under 0.005 apart, a spread at most six steps x 0.005 (measured 0.026 around 0.125) and no chunk marked by a further tick | `gas_pressure_flattens` | pinned |
| 6.5 | buoyancy per substance: up out of the lower cell by `BUOY_RATE * dt * Q * clamp((d_u - rho_s tau_l) / d_u, 0, 1)`, down out of the upper by `BUOY_RATE * dt * Q * clamp((rho_s tau_u - d_l) / d_l, 0, 1)`, `BUOY_RATE` 2.0 (one-tick numbers) | `gas_buoyancy_rate` | pinned |
| 6.5 | a light gas climbs through a heavy one against diffusion | `gas_light_rises` | pinned |
| 6.5 | a hot cell rises through a cold one of the same gas, carrying energy; energy conserved | `gas_convection`, `gas_buoyancy_rate` | pinned |
| 6.5 | a stratified column stops moving: a hot (lighter) cell above a cold one of the same gas at equal pressure moves nothing | `gas_buoyancy_rate` | pinned |
| 6.5 | diffusion `D = DIFF_RATE * (x_c - x_n) * dt * min(Q_c, Q_n)` per substance with `DIFF_RATE` 0.2, composition only, no net quantity; the `min(Q)` term (Q 1 beside Q 0.5 gives 0.01, not 0.02) | `gas_diffusion_rate`, `gas_diffusion_cap_and_min_q`, `gas_diffusion` | pinned |
| 6.5 | pairs are visited once; a pair whose other chunk sleeps is visited from the active cell, once | `gas_pressure_flux_and_cap` (1.6 / 0.4, not twice), `gas_cross_sleeping_pair` | pinned |
| 6.5 | active chunks only | `gas_sleeps` | pinned |
| 6.5 | no flux crosses a wall | `gas_walls_block` | pinned |
| 6.5 | no flux enters a closed cell (room 0 and liquid at or above `LIQ_MIN`) | `gas_closed_cell_takes_nothing` | pinned |
| 6.5 | a closed cell with gas converts it: one `KIND_GAS` request per substance with that substance's quantity and the cell temperature; the quantity is removed; dust at or below `AMOUNT_EPS` is left to compact | `gas_trapped`, `gas_trapped_mixture` | pinned |
| 6.5 | the spawn request carries the cell, substance, kind, amount and temperature | `gas_trapped` | pinned |
| 6.5 | free-surface handoff (solver gas particles become atmosphere quantity) | merge readback is plan 2 | deferred (plan 2) |
| 6.5 | a trapped pocket keeps its volume (solver incompressibility) | solver behaviour, plan 2 integration (13.2) | deferred (plan 2) |
| 6.5 | open sky: `Q_air` toward 1, other gases toward 0, temperature toward `T_AMBIENT`, each by `min(1, SKY_RATE * dt)`, `SKY_RATE` 5 (half way per 0.1 s tick) | `gas_sky` | pinned |
| 6.5 | the sky rate is clamped at 1: a 0.5 s tick relaxes fully without overshoot | `gas_sky_rate_clamps` | pinned |
| 6.5 | quantities at or below `AMOUNT_EPS` are compacted away | `gas_dust_compacted` | pinned |
| 6.5 | the churn threshold is relative to the moving portion: a 1e-4 trace still spreads | `gas_trace_diffuses` | pinned |
| 6.5 / 13.3 | a full cell of steam spreading through a 16x16 air field for 300 ticks: steam is never created, the dust-rule loss (measured 1.8e-3) stays within the eighth-cell tolerance, air is conserved, no amount negative | `gas_trace_loss_bounded` | pinned |
| 6.5 / 6.7 | a cell whose quantity or temperature changes is marked changed; a quiet gas field marks nothing | `gas_marking` | pinned |
| 6.5 / 6.7 | the gas pass has no RNG: the same inputs give the same arrays | `tick_deterministic` | pinned |

## 6.7 Chunk sleeping (`test_chunk_sleep.gd`, `test_heat_pass.gd`, `test_cell_tick.gd`)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 6.7 | chunks are 8x8 cells, 12x9 at 96x72; `chunk_of` is valid for every cell including partial chunks | `sleep_chunk_mapping`, `sleep_partial_chunks` | pinned |
| 6.7 | a portion move marks the chunk changed (powder, gas) | `powder_marks_changed_chunks`, `gas_marking` | pinned |
| 6.7 | a temperature change above `TEMP_MARK_EPS` (1e-4) marks the cell changed, a smaller one does not | `heat_marks_changed` | pinned |
| 6.7 | a mask change marks the chunk | nothing in a plan-1 tick changes the mask (bodies and the obstacle mask are plans 2 and 3) | deferred (plan 3) |
| 6.7 | at tick start a chunk is active when it or any of its 8 neighbours changed; `changed` is cleared; `heat_active` is left alone | `sleep_wake_neighbours`, `sleep_partial_chunks`, `sleep_starts_awake_and_mark_all` | pinned |
| 6.7 | a new tracker starts awake (all three flags set); `mark_all` sets all three | `sleep_starts_awake_and_mark_all` | pinned |
| 6.7 | chunks holding stamped bodies or solver-owned portions count as changed; chemistry, handoffs and eviction visit active chunks only | plans 2 and 3 | deferred (plan 2) |
| 6.7 | powder and gas visit active chunks only | `powder_sleeps`, `gas_sleeps` | pinned |
| 6.7 / 10.3 | a settled scene sleeps: a 4x4 sand block dropped in a sealed 32x32 air world comes to rest (tick 7) and every chunk is asleep within `SLEEP_WINDOW` 200 ticks of rest, staying asleep after (measured asleep at tick 76, 69 after rest: the air drawn into the pile's pores leaves a deficit the field flattens until every pair is under `PRESSURE_EPS`; without the floor it slept at tick 604, with the pre-fix pressure step never) | `tick_settled_pile_sleeps` | pinned |
| 6.7 | the heat pass visits chunks whose pair difference exceeds `HEAT_EPS` 0.5 (0.6 keeps awake, 0.4 lets sleep) | `heat_activity`, `heat_eps_threshold` | pinned |
| 6.7 | the heat pass visits chunks that hold a source: the burner keeps its chunk heat-active | `heat_burner_keeps_chunk_awake` | pinned |
| 6.7 | the heat pass also visits transport-active chunks (`active` set, `heat_active` clear) | `heat_visits_transport_active` | pinned |
| 6.7 | a pair that cannot conduct (conductivity 0 on either side) does not keep a chunk heat-active | `heat_nonconducting_pair_sleeps` | pinned |
| 6.7 | one RNG seeded per tick from the run seed and the tick index (`hash([run_seed, tick_index])`), held by the powder pass | `tick_seeding_contract`, `tick_seed_sensitive` | pinned |
| 6.7 / 13.1 | the same seed and inputs give identical arrays after 100 ticks | `tick_deterministic`, `tick_seed_sensitive` | pinned |

## 13.3 Scenario invariants at unit scale (`test_cell_tick.gd`)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 13.3 | amount per substance and total energy change only by sources and handoffs: over 300 ticks of a sealed 16x16 mixed scene (hot sand over ash, a gravel column, a half-water cell, a closed water cell holding steam, a hot steam puff) every substance's amount drifts at most 1e-3 once the spawn requests are credited back (measured 4.4e-4 of steam, the dust rule) and the energy at most 1e-5 of e0 (measured 1.6e-3 of 2836: float32 rounding of moved energies and the heat pass's `M_MIN` floor on nearly massless cells); with the burner on for 100 ticks the energy drift stays within 1e-5 of e0 plus the burner input (measured 1.7e-3 of 8836) | `tick_conserves_matter_and_energy` | pinned |
| 13.3 | the 96x72 scenarios (boiling pot, lead ball, plank, jet, poured sand, the perf gate) | `tests/gameplay`, plans 2 to 4 | deferred (plan 2) |

## 7.1 Energy accounting (`test_cell_world.gd`)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 7.1 | `M = sum(mass x heat_capacity)` plus the wall material at amount 1 | `world_thermal_mass` | pinned |
| 7.1 | `thermal_mass` floors at `M_MIN`; `thermal_mass_raw` does not (0 for an empty open cell) | `world_thermal_mass`, `world_thermal_mass_raw` | pinned |
| 7.1 | `E = M T`; exchanges move energy and temperature follows from `E / M` | `heat_conserves_energy`, `heat_clamp` | pinned |
| 7.1 | moving mass carries `mass x heat_capacity x T_source`; the destination recomputes `T` by thermal mass | `world_move_carries_energy`, `world_move_mixes`, `world_add_with_energy_mixes` | pinned |
| 7.1 | an empty open cell holds no energy; the first mass sets its temperature, also below `M_MIN`; a same-temperature arrival changes nothing | `world_move_carries_energy`, `world_subfloor_first_mass`, `world_subfloor_same_temperature` | pinned |
| 7.1 | stamp-in temperature `sum(M_i T_i) / sum(M_i)` over the carriers | stamp-in is plans 2 and 3 (8.2, 9.2) | deferred (plan 2) |

## 7.2 Conduction (`test_heat_pass.gd`)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 7.2 | each 4-neighbour pair is visited once (right and down): sand 100/20 gives 95.2/24.8 with energy conserved | `heat_conserves_energy` | pinned |
| 7.2 | `k = min(k_c, k_n)` over amount-weighted conductivities (sand 0.5 + air 1.0 gives 0.1133, not the plain mean 0.16), walls using their material | `world_thermal_mass`, `world_conductivity_amount_weighted`, `heat_wall_conducts` | pinned |
| 7.2 | `Q = min(k dt, M_c M_n / (4 (M_c + M_n))) (T_c - T_n)`: the clamp is a quarter of the equalising energy (iron 100/0 gives 87.5/12.5) | `heat_clamp` | pinned |
| 7.2 | no overshoot against near-massless air from one neighbour (264.8) and from four (689.7, still below every neighbour) | `heat_no_overshoot`, `heat_four_neighbours_no_overshoot` | pinned |
| 7.2 | a void neighbour (conductivity 0) conducts nothing and stays finite | `heat_void_neighbour` | pinned |
| 7.2 | `HEAT_SUBSTEPS` (default 1) repeats the pass within the tick: four substeps close more of the gap | `heat_substeps` | pinned |
| 7.2 / 6.7 | a pair across a sleeping chunk border is exchanged exactly once whichever side sleeps | `heat_cross_chunk_once` | pinned |

## 7.3 Sources and boundary (`test_heat_pass.gd`, `test_vessel.gd`)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 7.3 | the burner adds `burner_power * dt` (default 50 per second) to each burner cell while on and nothing while off | `heat_burner` | pinned |
| 7.3 | `burner_power` is a dial: half the power gives half the rise | `heat_burner_dial` | pinned |
| 7.3 | reactions pay `burned_mass x energy_density` | chemistry is plan 2 | deferred (plan 2) |
| 7.3 | boundary cells (edge walls except burner cells, and sky cells) relax toward `T_AMBIENT` by `min(1, BOUNDARY_RATE dt)`, `BOUNDARY_RATE` 1.0 (a tenth per tick) | `heat_boundary`, `vessel_burner_not_boundary` | pinned |
| 7.3 | the boundary rate is clamped at 1 (a 2 s tick lands exactly on ambient) | `heat_boundary_rate_clamps` | pinned |
| 7.3 | with the vessel's own lists a burner cell is a source, not a sink: it heats past 72 degrees and hotter than when forced into the boundary list | `heat_burner_not_relaxed` | pinned |

## 10.2 Worker tick order, synchronous (`test_cell_tick.gd`)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 10.2 | plan-1 order: `begin_tick`, RNG seed, sleep flags, heat, powder, gas; the manual sequence reproduces `run_tick`, another order does not | `tick_order` | pinned |
| 10.2 | `run_tick` is synchronous: one call moves matter and reports | `tick_runs` | pinned |
| 10.2 | `timings_ms` has `sleep`, `heat`, `powder`, `gas`, `total`, all non-negative, total at least the sum of the passes | `tick_runs`, `tick_timings_keys` | pinned |
| 10.2 | messages report spawn requests with no solver to take them | `tick_messages` | pinned |
| 10.2 | messages report portion overflows of the tick | `tick_reports_overflow` | pinned |
| 10.2 | `tick_index` increments once per tick | `tick_runs`, `tick_seeding_contract` | pinned |
| 10.2 | steps 1 build, 2 eviction, 4 chemistry, 7 handoffs, 9 edit buffer / spawn list / body writes / snapshot; edits apply one tick later | plans 2 to 4 | deferred (plan 2) |

## 11.1 Composition (`test_cell_renderer.gd`)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 11.1 | R is the largest powder portion at or above `RENDER_SOLID` 0.25 (0.2 draws empty, 0.25 draws), walls the wall material | `renderer_encode`, `renderer_encode_thresholds` | pinned |
| 11.1 | G bit 0 partial below `PARTIAL_BELOW` 0.75 (0.5 and 0.25 partial, 0.75 and 1.0 full); G bit 1 wall | `renderer_encode`, `renderer_encode_thresholds` | pinned |
| 11.1 | B is the dominant non-air gas id (air never, the larger of two non-air gases) | `renderer_encode`, `renderer_encode_thresholds` | pinned |
| 11.1 | A is that gas's quantity 0..2 mapped to 0..255, clamped | `renderer_encode` (1.0 gives 127), `renderer_encode_thresholds` (0 and 3.0) | pinned |
| 11.1 | palette 256x2 RGBA8 from the registry colours: row 0 full tone, row 1 darkened by `PARTIAL_DARKEN`, alpha forced to 1, id 0 transparent | `renderer_palette`, `renderer_palette_tone` | pinned |
| 11.1 | the renderer sizes to `W * CELL_PX` x `H * CELL_PX`, binds the composition shader with the layer textures, and `update_cells` re-encodes the layer each tick | `renderer_setup_and_overlay` | pinned |
| 11.1 | the temperature overlay is drawn when toggled: `heat_overlay` sets the shader uniform | `renderer_setup_and_overlay` | pinned |
| 11.1 | liquid layer (per frame) and body layer (coverage at least `BODY_SOLID`) | plans 2 and 3 | deferred (plan 2) |
| 11.1 | the shader draws per cell in order body, powder, liquid (partial below density 0.75), gas tint by quantity, else background, one flat colour per cell | GPU only, no rendering device in the headless runner | manual (13.4) |
| 11.1 / 15 | CPU image building in `src/rendering/` is removed | removals are section 15, plan 4 | deferred (plan 4) |

## 11.2 Inspector (`test_cell_inspector.gd`)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 11.2 | `describe` prints coordinates, mask name (open, wall, sky), chunk state (active, asleep) | `inspector_describe`, `inspector_wall_material_and_mask_names` | pinned |
| 11.2 | `describe` prints temperature, room and gas pressure (`P` from `GasPass.pressure`) | `inspector_describe`, `inspector_pressure_line` | pinned |
| 11.2 | a wall cell prints its material line `wall material Iron` | `inspector_wall_material_and_mask_names` | pinned |
| 11.2 | one line per portion with substance, amount and owner word; body portions name the body | `inspector_describe`, `inspector_owner_names` | pinned |
| 11.2 | a dissolved portion carries the `dissolved in slot N` suffix | `inspector_dissolved_suffix` | pinned |
| 11.2 | `pinned_cell` starts at -1, is kept across `show_cell` calls (the pinned cell stays on screen) and is cleared to -1 | `inspector_pinned_cell` | pinned |
| 11.2 | liquid velocity; body portions name the body cell; the panel reads the snapshot and refreshes at the tick; clicking pins | velocity readback is plan 2, body cells plan 3, the snapshot plan 4; the pin key is scene input (`cells_sandbox.gd`) | deferred (plan 2) |
