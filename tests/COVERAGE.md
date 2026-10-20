# Coverage matrix: spec rules to unit tests

One row per rule, formula, threshold or behaviour that
`docs/superpowers/specs/2026-10-11-coarse-grid-core-design.md` states in the
plan-1 sections (4.1 to 4.4, 5, 6.1, 6.4 item 1, 6.5, 6.7, 7.1 to 7.3, 10.2
synchronous, 11.1, 11.2, 13.3 at unit scale), as amended during execution (6.1 holds-liquid before
has-room and the displacement law for the gas a grain pushes out, 6.5 as
rewritten by the gas pass redesign `2026-10-18-gas-pooling-design.md`, whose
section 9 records what was built, 6.7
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
- `probe (perf)`: a timing gate judged by `tests/perf/gas_probe.gd`, which prints
  one PASS or FAIL line per gate; milliseconds are not deterministic across
  machines, so no unit test asserts them and the row carries the last measured
  verdict.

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
| 4.3 / 6.5 | `can_take(cell, subs, own, n)`: true when every listed substance (the first `n`, or all) is already held under that owner or fits one of the free slots, checked before a move of several substances so a refused move has nothing to roll back | `world_can_take` (the whole list), `pooling_full_cell_overflow`, `pooling_full_exit_cell_overflows`, `pooling_sealed_no_eligible_deficit_keeps_surplus` (the first `n` of the pool's substance list) | pinned |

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
| 5 / 6.5 | `permeability` 1.0 by default on `SubstanceDef` (how freely gas passes a packed cell of the powder: 1 fully, 0 sealed): `sand.tres` and `air.tres` read 1, a value set reads back; `CellProps.permeability` seals id 0 and a `null` entry, `add` defaults it to 1 and takes an explicit value, `from_substances` copies it | `substance_permeability_default`, `props_permeability` | pinned |

## 6.1 Powder pass (`test_powder_pass.gd`)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 6.1 | `FALL_SPEED` 30 cells/s: a free grain falls three cells per 0.1 s tick; `POWDER_SOLID` and `BODY_SOLID` are 0.5, `LIQ_MIN` 0.125 | `powder_falls_three`, `powder_constants` | pinned |
| 6.1 | sweep rows bottom up so a portion is never visited twice in a tick; only the slots a cell held when its processing began are stepped, a portion swapped up into it waits for the next tick | `powder_falls_three` (exactly three cells, not six), `powder_swapped_up_waits_a_tick` | pinned |
| 6.1 | the x direction alternates each tick | `powder_scan_alternates` | pinned |
| 6.1 | each powder portion moves on its own (two portions of one cell both fall) | `powder_portions_independent` | pinned |
| 6.1 | active chunks only: the sweep skips a sleeping chunk's cells whole (eight at a time, the order kept), so a settled pile in a sleeping chunk is not visited (the quiet tick's milliseconds are the perf probe's idle gate, the 13.3 / 10.3 row) | `powder_sleeps`, `tick_settled_pile_sleeps` | pinned |
| 6.1 | `f = clamp((rho_p - rho_t) / rho_p, 0, 1)` with `rho_t` the target's room-taking density; a step costs `1 / f`; into room or liquid `f` is 1 | `powder_slow_sink` (f 0.12), `powder_sinks_through_lighter` (f 0.8), `powder_partial_swap` (f 0.528) | pinned |
| 6.1 | `fall_carry` keeps the fraction of the next step (1.5 cells per tick gives one cell then two); a blocked grain and a handoff store 0 | `powder_carry`, `powder_slow_sink`, `powder_blocked_carry_zero`, `powder_handoff_at_liq_min` | pinned |
| 6.1 | up to `n` steps along the path, re-checked at each step (a wall after two steps stops a three-step fall) | `powder_edges_deterministic` (1x4 case) | pinned |
| 6.1 | target order: straight down, else a diagonal in random order; piles form at the diagonal | `powder_falls_three`, `powder_piles`, `tick_seed_sensitive` | pinned |
| 6.1 | holds liquid (at or above `LIQ_MIN`, exactly 0.125 included): the whole portion becomes a sediment spawn request with the grain's amount, substance and the source temperature, even when the cell has room (rule order) | `powder_liquid_handoff`, `powder_handoff_half_liquid`, `powder_handoff_at_liq_min` | pinned |
| 6.1 | liquid below `LIQ_MIN` does not hand off; the room rule takes `min(m, r)` | `powder_thin_liquid_takes_powder` | pinned |
| 6.1 / 6.5 | has room: the target's gas moves back to the source in proportion to the capacity it loses, `1 - C_after / C_before` with `C = max(room, R_MIN)`, so its pressure is unchanged: `taken / r_before` while the room left is at least `R_MIN` (a quarter grain into a half-full cell sends back 0.5), and a grain that fills the cell leaves `R_MIN * tau` worth of its mix in the pore (0.05 of air 1.0 kept, 0.95 back, pressure 1 before and after) | `powder_gas_back`, `powder_gas_back_partial`, `powder_fill_keeps_pore_gas` | pinned |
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
| 6.4 | item 1, gas yields: the gas pass pushes quantity to neighbours (a full cell holding gas pushes it into the air beside it through a pile link until the pressures match within `PRESSURE_EPS`; a squeezed free cell pools with its body); in a cell with no room and a liquid portion the gas becomes solver particles | `gas_full_cell_beside_air_settles`, `gas_link_rates`, `gas_pooling_levels_in_one_tick`, `gas_trapped` | pinned |
| 6.4 | items 2 to 4: liquid yields (the solver pushes particles out of obstacle cells), powder yields (eviction, 6.2), bodies never yield | solver bridge and eviction are plan 2, bodies plan 3 | deferred (plan 2) |

## 6.5 Gas pass (`test_gas_field.gd`, `test_gas_pooling.gd`, `test_gas_advection.gd`, `test_gas_pass.gd`, `test_cell_tick.gd`)

The spec column names the paragraph of 6.5: 6.5.1 cell classes and quantities,
6.5.2 bodies and pooling, 6.5.3 pile links, 6.5.4 buoyant advection, 6.5.5
diffusion, 6.5.6 trapping, 6.5.7 open sky, 6.5.8 order and marking.

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 6.5.1 | kind precedence: wall and sky by mask, closed when the room is gone and liquid reaches `LIQ_MIN`, pile when powder plus body coverage reach `POWDER_SOLID` (0.5 exactly), free otherwise, a half-liquid cell included; codes free 0, pile 1, closed 2, wall 3, sky 4 | `gas_field_kinds`, `gas_closed_cell_takes_nothing` (room 0 with liquid under `LIQ_MIN` is a pile), `gas_diffusion_min_q` | pinned |
| 6.5.1 | `tau = (T_AMBIENT + T_ZERO) / (T + T_ZERO)`, `C = max(room, R_MIN) * tau`, `P = Q / C`: one unit of ambient air in an empty cell has pressure 1, two at 313 degrees, two in half the room; `R_MIN` 0.05 keeps pressure finite in a nearly full or full cell (capacity 0.05) | `gas_pressure_definition`, `gas_r_min`, `gas_field_numbers` | pinned |
| 6.5.1 | density index `d = sum(Q_s rho_s) / Q * tau`, 0 for a cell without gas | `gas_density_index`, `gas_field_numbers` | pinned |
| 6.5.1 | only gas-owned portions count toward `Q` and move; powder, liquid and bodies stay | `gas_field_numbers` (sand not in `Q`), `gas_trapped_mixture` (the water stays, only the gas becomes requests), `pooling_full_cell_overflow` (the six body portions stay) | pinned |
| 6.5.1 | a dissolved portion is not gas and never moves here | no dissolved portion exists before plan 2 | deferred (plan 2) |
| 6.5.1 | link permeability: 1 for a free or sky cell, 0 for a wall or closed cell, for a pile the amount-weighted mean of its powder portions' `permeability` over powder plus body coverage with bodies at 0; a pair's permeability is the smaller of its two cells' | `gas_field_perm`, `gas_link_rates`, `advection_pile_pore_per_step` | pinned |
| 6.5.1 | permeability 0 blocks the link, the advection step and diffusion alike: a sealed pile holds its pressure, a parcel stops at it, no composition crosses | `gas_sealed_pile_blocks_all_three_transports`, `gas_sealed_pile_holds_pressure`, `advection_stops_at_wall_closed_and_sealed_pile`, `gas_steam_emerges_through_pile` (sealed column) | pinned |
| 6.5.1 | the pair permeability scales each transport: a link an eighth of `q_eq` at 0.5, an advection step half a pore's worth, a diffusion flux halved | `gas_link_rates`, `advection_pile_pore_per_step`, `gas_diffusion_scales_with_permeability` | pinned |
| 6.5.1 | the caches persist: the snapshot refreshes every cell of a chunk that is active or that an earlier pass of the tick changed (a temperature set in a sleeping chunk reaches pooling the same tick); the whole grid is refreshed at the first run on a world, a world told apart by identity and not by size, with the advection and pooling built afresh | `gas_snapshot_refreshes_changed_chunk`, `gas_field_numbers`, `gas_new_world_rebuilds_state` | pinned |
| 6.5.1 | every cell a step changes is touched and the run ends with the touched cells refreshed, so the field is exact at the end of the tick, in sleeping chunks too; `touch` lists a cell once per refresh, `refresh_touched` refreshes in touch order, empties the list and lets a cell be touched again in the tick | `gas_field_exact_at_tick_end`, `gas_field_touch_refresh` | pinned |
| 6.5.1 | `kinds_changed` is raised only by a refresh that changes a kind; body labels are rebuilt only then and reused otherwise | `gas_field_kinds_changed`, `gas_bodies_rebuilt_on_kind_change` | pinned |
| 6.5.1 | the refresh compacts dust: a portion at or below `AMOUNT_EPS` never survives a snapshot | `gas_field_compacts_dust`, `gas_dust_compacted` | pinned |
| 6.5.2 | bodies are 4-connected sets of free cells: walls, closed cells and piles split them, one free cell joins two, labels and CSR segments ascend, a corner-only contact is two bodies | `gas_field_bodies` | pinned |
| 6.5.2 | sky cells are the boundary, not members; a free cell with a sky 4-neighbour is sky-adjacent and flags its body as touching the sky | `gas_field_touches_sky` | pinned |
| 6.5.2 | nothing happens while no chunk is active; a body with any cell in an active chunk is levelled whole, sleeping cells included, and sees the sky through them; a body with no active cell is untouched | `gas_sleeps`, `gas_link_cross_sleeping_pair` (neither chunk active), `pooling_sky_pinned_through_sleeping_cells`, `pooling_inactive_body_untouched` | pinned |
| 6.5.2 | `P = sum Q / sum C` (sealed) or 1 (sky), target `P * C`: air 2.0 beside nothing becomes 1 / 1 in one run; a hot cell (C 0.4) takes 0.4 at pressure 1; a puff of 2.0 in an empty sealed 4x4 is 0.125 everywhere after one tick with every pair under `PRESSURE_EPS` | `pooling_levels_two_cells`, `pooling_hot_cell_holds_less`, `gas_pooling_levels_in_one_tick` | pinned |
| 6.5.2 | trigger: a body is levelled only when a cell is more than `PRESSURE_EPS * C` from its target either way (1.0 / 1.004 moves nothing, 1.0 / 1.012 levels to 1.006; a deficit cell 7 percent under triggers by itself); then every cell beyond `MOVE_EPS * C` takes part (fifteen deficits of 0.00125 each) | `pooling_floor_and_marks`, `pooling_sealed_conserves` | pinned |
| 6.5.2 | a cell is marked only when it gave or received more than `PRESSURE_EPS * C`, so a puff marks its own chunk only and a levelled body marks nothing next tick; every changed cell is touched | `pooling_floor_and_marks`, `gas_marking`, `pooling_levels_two_cells`, `gas_field_exact_at_tick_end` | pinned |
| 6.5.2 | a surplus cell gives the same fraction of every gas portion with the energy at its temperature (composition and temperature kept); a deficit cell receives the pool mix at the pool temperature | `pooling_composition_and_pool_temperature` | pinned |
| 6.5.2 | sealed: the deficits take the pool in proportion and the last deficit cell the remainder, so amount per substance and energy are conserved and the body is level in its refreshed frame within three runs | `pooling_sealed_conserves`, `pooling_full_cell_overflow` | pinned |
| 6.5.2 | sealed: nothing moves without a surplus cell or without an eligible deficit cell: the surplus stays, the overflow is counted once per ineligible deficit cell per run, nothing is marked | `pooling_sealed_no_eligible_deficit_keeps_surplus` | pinned |
| 6.5.2 | a deficit cell with no slot for every pool substance is skipped and counted as one overflow; the matter reaches the other deficit cells, nothing is lost; the tick reports the overflow | `pooling_full_cell_overflow`, `tick_reports_overflow` | pinned |
| 6.5.2 | sky: a deficit cell takes the pool first and the rest of its deficit as ambient air at `T_AMBIENT`, booked as entered with its energy; an empty cell gains one air portion | `pooling_sky_deficit_takes_pool_first`, `pooling_sky_deficit_draws_ambient` | pinned |
| 6.5.2 | sky: the leftover pool is pushed into the sky-adjacent cells by `C_e / C_exit`, the last taking the remainder; each exit cell gives at most what it holds of its own mix to the sky (left, at its temperature) and takes its full share, so a surplus larger than the top layer stays at raised pressure (3.0 over exits of C 1 and 0.75: both at 1.714286) and leaves over the following ticks (1.25 the next) | `pooling_sky_surplus_exits_through_top`, `pooling_sky_exits_split_by_capacity`, `pooling_sky_pinned_through_sleeping_cells` | pinned |
| 6.5.2 | sky: an exit cell with no slot for a pool substance counts an overflow and hands its share to the next; what no exit cell takes is booked as left at the pool temperature | `pooling_full_exit_cell_overflows` | pinned |
| 6.5.2 | no per-substance share at or below `AMOUNT_EPS` is delivered: a trace rides in the pool to the last deficit cell (sealed: steam 1e-5 reaching cells 12 to 15) or the last exit cell (sky) | `pooling_trace_is_not_smeared_to_dust`, `pooling_sky_trace_lands_in_last_exit_cell` | pinned |
| 6.5.2 | the ledger: `left` and `entered` per substance with `energy_left` and `energy_entered`, cleared every run; `net` and `energy_net` are left minus entered; `GasPass.ledger` is what the tick reads | `pooling_sky_surplus_exits_through_top`, `pooling_sky_deficit_draws_ambient`, `gas_sky_reset_and_ledger`, `tick_conserves_through_sky` | pinned |
| 6.5.3 | `q = min(perm * PORE_RATE * dt, EQUALISE_FRACTION) * q_eq`, `q_eq = dp / (1 / C_a + 1 / C_b)`: a quarter of `q_eq` = 1 / 21 at permeability 1 (0.088095 / 1.011905), an eighth at 0.5, nothing at 0, the quarter again at dt 1; `PORE_RATE` 2.5, `EQUALISE_FRACTION` 0.25 | `gas_link_rates`, `gas_closed_cell_takes_nothing` (`q_eq` into capacity `R_MIN`) | pinned |
| 6.5.3 | the link moves the source's whole mix with its energy | `gas_link_carries_composition_and_energy` | pinned |
| 6.5.3 | a link under `PRESSURE_EPS` 0.005 moves nothing and marks nothing; 0.006 apart moves `q_eq / 4` and marks | `gas_link_floor` | pinned |
| 6.5.3 | pairs once: a pile with a free neighbour always, with a pile neighbour right or down or in a sleeping chunk, a free cell with a pile only when the pile's chunk sleeps; a pair across a chunk border moves once whichever side sleeps, pile-free and pile-pile alike; free-free pairs are pooling's | `gas_link_cross_sleeping_pair`, `gas_link_pile_pair_cross_sleeping`, `gas_sealed_pile_holds_pressure`, `gas_pooling_levels_in_one_tick` | pinned |
| 6.5.3 | fluxes are listed from the snapshot and applied as fractions of the live source quantity, each moving its own quantity (a middle pile feeding two links gives 0.01875 to each) | `gas_sealed_pile_holds_pressure` | pinned |
| 6.5.3 | a full cell beside air settles: the difference falls by 0.75 per tick without overshoot to under `PRESSURE_EPS` (Q 1.047418 / 0.052582) and the chunk sleeps at tick 20 | `gas_full_cell_beside_air_settles` | pinned |
| 6.5.3 / 6.5.4 | steam under a three-cell pile emerges on top in the first tick, every pore holds under 0.1 steam, at least 0.8 leaves through the sky in 30 ticks and the source's pressure falls every tick | `gas_steam_emerges_through_pile` | pinned |
| 6.5.4 | one sweep, rows top-down and x ascending, over the free and pile cells of active chunks; a risen parcel is not revisited; no downward sweep: a heavy gas sinks as the lighter gas beneath it rises through it, and alone over an empty cell it stays | `advection_sweeps_top_down`, `advection_steam_crosses_fifty_cells`, `advection_heavy_gas_sinks` | pinned |
| 6.5.4 | lift `f = clamp((d_u - rho_s tau) / d_u, 0, 1)`, 0 with no gas above; `RISE_SPEED` 100: steam under air (f 0.5) climbs five cells a tick, 50 cells in 10 ticks; a budget spent exactly stores no carry | `advection_steam_crosses_fifty_cells`, `advection_carry_erased_when_substance_gone` (no lift under an empty cell) | pinned |
| 6.5.4 | a step exchanges `q_step = min(q, Q_u) * perm_pair` up at the parcel's temperature against the same quantity of the upper mix down with its energy: the pair's pressures are kept (1.204778 / 1 / 1) and energy conserved | `advection_exchange_keeps_pressure_and_energy` | pinned |
| 6.5.4 | hot air under cold air convects (f 0.214477, the units swap); equal temperatures move nothing and mark nothing | `advection_hot_air_convects`, `gas_convection` | pinned |
| 6.5.4 | a parcel larger than the gas above it splits: 0.785523 goes up, 0.214477 stays with no carry, the mix comes down whole at its temperature | `advection_splits_at_a_cell_with_less_gas` | pinned |
| 6.5.4 | a parcel enters a pile one pore's worth per step (0.05 at `R_MIN`), every later run another, half at permeability 0.5 | `advection_pile_pore_per_step` | pinned |
| 6.5.4 | the parcel follows its own amount: after a step it is what the step moved, and gas already in a cell it enters moves on that cell's own visit | `advection_parcel_keeps_its_own_amount`, `advection_pile_pore_per_step` | pinned |
| 6.5.4 | one carry per cell, stored where a parcel stops for budget (0.25, 0.5, 0.75 of a step accumulate to a double step), taken when its substance is next walked from there, erased on a visit without it, zero on every other stop | `advection_carry_accumulates`, `advection_carry_erased_when_substance_gone`, `advection_parcel_keeps_its_own_amount`, `advection_stops_at_wall_closed_and_sealed_pile` | pinned |
| 6.5.4 | stops: a wall, a closed cell, a sealed pile (`q_step` 0), a lift of 0, no target on row 0, and a sky cell, which the parcel enters and leaves the world in | `advection_stops_at_wall_closed_and_sealed_pile`, `advection_enters_sky_and_stops`, `advection_steam_crosses_fifty_cells` | pinned |
| 6.5.4 | a step is refused before anything moves when the upper cell has no slot for the parcel or the lower none for the mix: amounts unchanged, no carry, no mark | `advection_refused_by_full_cell` | pinned |
| 6.5.4 | a target in a sleeping chunk is exchanged with and marked, so the chunk wakes | `advection_crosses_into_sleeping_chunk` | pinned |
| 6.5.4 | dust rules: a remainder at or below `AMOUNT_EPS` goes up with the parcel, a mix share at or below it stays above, the cap and fraction come from the exact sum of the upper portions, so no residue is left for the refresh | `advection_split_leaves_no_dust_remainder`, `advection_trace_in_mix_is_not_smeared`, `advection_whole_mix_leaves_no_residue` | pinned |
| 6.5.4 | both cells of an exchange are refreshed and marked; a light gas ends above a heavy one against diffusion | `advection_hot_air_convects`, `advection_exchange_keeps_pressure_and_energy` (refreshed pressures), `gas_light_rises` | pinned |
| 6.5.5 | `D = DIFF_RATE (x_a - x_b) dt min(Q_a, Q_b) perm_pair` per substance, `DIFF_RATE` 0.2, composition only: 0.02 each way between pure air and pure steam, 0.01 beside a half-full pile (`min(Q)`), 0.005 at permeability 0.5; side by side gases end half and half | `gas_diffusion_rate`, `gas_diffusion_min_q`, `gas_diffusion_scales_with_permeability`, `gas_diffusion` | pinned |
| 6.5.5 | no cap: `CAP`, `PRESSURE_RATE`, `BUOY_RATE` and `SKY_RATE` are gone and `DIFF_RATE`, `PORE_RATE`, `RISE_SPEED`, `EQUALISE_FRACTION` kept | `gas_no_cap_at_tick_dt` | pinned |
| 6.5.5 | pairs once: right and down from an active cell, left and up when that neighbour's chunk sleeps; a pair across a chunk border diffuses once whichever side sleeps; a sky cell diffuses like any other | `gas_diffusion_cross_sleeping_pair`, `gas_sky_takes_parcel` | pinned |
| 6.5.5 | the churn threshold is relative to the moving portion: a 1e-4 trace still spreads | `gas_trace_diffuses` | pinned |
| 6.5.5 / 13.3 | a full cell of steam spreading through a 16x16 air field for 300 ticks: steam is never created, the dust-rule loss stays within the eighth-cell tolerance, air is conserved, no amount negative | `gas_trace_loss_bounded` | pinned |
| 6.5.6 | no flux enters a closed cell; a closed cell converts its gas into one `KIND_GAS` request per substance with that substance's quantity and the cell temperature, the quantity removed, dust left to the refresh; a closed cell without gas raises no request | `gas_trapped`, `gas_trapped_mixture`, `gas_closed_cell_takes_nothing`, `advection_stops_at_wall_closed_and_sealed_pile` | pinned |
| 6.5.6 | the request carries the cell, substance, kind, amount and temperature | `gas_trapped` | pinned |
| 6.5.6 | free-surface handoff (solver gas particles become atmosphere quantity) | merge readback is plan 2 | deferred (plan 2) |
| 6.5.6 | a trapped pocket keeps its volume (solver incompressibility) | solver behaviour, plan 2 integration (13.2) | deferred (plan 2) |
| 6.5.7 | the sky reset rewrites a listed cell to air 1.0 at `T_AMBIENT` and books the difference per portion: a positive net left with its energy at the cell's temperature, a negative net entered as ambient air, a missing air portion 1.0 entered; a quiet cell books nothing and marks nothing | `gas_sky_reset_and_ledger`, `gas_sky_takes_parcel` (air 0.02 present: 0.98 entered) | pinned |
| 6.5.7 | the retained matter's change to ambient is booked as energy alone (cooling left, warming entered), `energy_net` equals the cell's energy before minus after, and a temperature change beyond `MOVE_EPS` marks the cell | `gas_sky_reset_books_cooling` | pinned |
| 6.5.7 | a parcel reaching a sky cell on the top row leaves: the exchange into the sky happens, the walk ends, the reset books it, no index goes out of range | `gas_sky_takes_parcel`, `advection_enters_sky_and_stops` | pinned |
| 6.5.8 | order: snapshot, links, advection, diffusion, trapping, refresh, pooling, sky reset, refresh (tick 1 of the pile column and the sky parcel's 0.98 follow from it) | `gas_steam_emerges_through_pile`, `gas_sky_takes_parcel` | pinned |
| 6.5.8 | no flux crosses a wall | `gas_walls_block` | pinned |
| 6.5.8 | marks: a quiet field marks nothing; links, advection and diffusion mark both cells of a move; a move under the floors marks nothing | `gas_marking`, `gas_link_floor`, `advection_hot_air_convects`, `advection_crosses_into_sleeping_chunk`, `gas_sealed_pile_holds_pressure` | pinned |
| 6.5.8 | one gas portion per substance (merge by key) | `world_add_merges_same_key`, `gas_sky_reset_and_ledger` (count 1) | pinned |
| 6.5.8 / 6.7 | the gas pass has no RNG: the same inputs give the same arrays | `tick_deterministic` | pinned |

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
| 6.7 / 10.3 | a settled scene sleeps: a 4x4 sand block dropped in a sealed 32x32 air world comes to rest (tick 7) and every chunk is asleep within `SLEEP_WINDOW` 30 ticks of rest, staying asleep after (measured asleep at tick 8, 1 after rest: each grain leaves `R_MIN` worth of pore gas at pressure 1 in the cell it fills, and pooling levels the vacated cells' deficit across the sealed body in the tick after rest, marking only the cells that received more than `PRESSURE_EPS` of their capacity; 69 after rest with the empty pores plan 1's push-back left, and asleep at tick 604, 597 after rest, with those pores and without the links' floor) | `tick_settled_pile_sleeps` | pinned |
| 6.7 | the heat pass visits chunks whose pair difference exceeds `HEAT_EPS` 0.5 (0.6 keeps awake, 0.4 lets sleep) | `heat_activity`, `heat_eps_threshold` | pinned |
| 6.7 | the heat pass visits chunks that hold a source: the burner keeps its chunk heat-active | `heat_burner_keeps_chunk_awake` | pinned |
| 6.7 | the heat pass also visits transport-active chunks (`active` set, `heat_active` clear) | `heat_visits_transport_active` | pinned |
| 6.7 | a pair that cannot conduct (conductivity 0 on either side) does not keep a chunk heat-active | `heat_nonconducting_pair_sleeps` | pinned |
| 6.7 | one RNG seeded per tick from the run seed and the tick index (`hash([run_seed, tick_index])`), held by the powder pass | `tick_seeding_contract`, `tick_seed_sensitive` | pinned |
| 6.7 / 13.1 | the same seed and inputs give identical arrays after 100 ticks | `tick_deterministic`, `tick_seed_sensitive` | pinned |

## 13.3 Scenario invariants at unit scale (`test_cell_tick.gd`)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 13.3 | amount per substance and total energy change only by sources and handoffs: over 300 ticks of a sealed 16x16 mixed scene (its former sky cells opened so the air is one sealed body; hot sand over ash, a gravel column, a half-water cell, a closed water cell holding steam, a hot steam puff) every substance's amount drifts at most 1e-3 once the spawn requests are credited back (measured 7.38e-4 of steam with the burner off and 4.72e-4 on: the dust rule, diffusion's front dust 6.8e-4 being the remainder) and the energy at most 1e-5 of e0 (measured 1.6e-3 of 2836 on plan 1: float32 rounding of moved energies and the heat pass's `M_MIN` floor on nearly massless cells); with the burner on for 100 ticks the energy drift stays within 1e-5 of e0 plus the burner input (measured 1.7e-3 of 8836 on plan 1) | `tick_conserves_matter_and_energy` | pinned |
| 13.3 / 6.5.7 | with the sky open, what the world loses is what the ledger books: the vessel full of air with a steam puff of 1.0 at 150 degrees at (48, 50), the boundary list emptied, 100 ticks: the air and steam drifts (total now plus net left minus the start) at most 1e-3 (measured 1.1e-6 and 1.8e-4), the energy within 1e-5 of e0 (measured 1.8e-3 of 17192), at least 0.9 of the steam booked as left (measured 0.99982) | `tick_conserves_through_sky` | pinned |
| 13.3 / 6.5 | the thin-pour gate: 475 cells of sand painted as 57 3x3 blobs (centres x in 20, 23, ..., 74 by y in 60, 63, 66) over the vessel floor, each filled cell keeping its pore gas; the slab is at rest from the first tick with no powder change (measured tick 1) and every chunk is asleep within `SLEEP_WINDOW` 30 ticks of rest (measured 1 after), staying asleep to rest + 80, the sand unchanged; the gas milliseconds are printed, not asserted | `tick_thin_pour_sleeps` | pinned |
| 13.3 / 6.5 | the steam-puff gate: steam 1.0 at (48, 50) of the vessel full of air rises and leaves through the sky before tick 60 (measured 12) and every chunk is asleep within `SLEEP_WINDOW` 30 ticks of leaving (measured 3 after), staying asleep to leave + 80 | `tick_steam_puff_sleeps` | pinned |
| 13.3 / 6.1 | the displacement law at scene scale: a 4x4 block dropped in a sealed 32x32 air world is asleep 1 tick after rest, each filled cell keeping `R_MIN * tau` of pore gas at pressure 1 (69 ticks after rest with vacuum pores) | `tick_settled_pile_sleeps`, `powder_fill_keeps_pore_gas` | pinned |
| 13.3 / 10.3 | the gas timing gates (gas design section 6): idle under 1 ms per tick, the thin pour and the steam puff under 8 ms of gas pass per tick beyond the build tick; last measured at commit 0060673: idle PASS (whole tick max 0.399 ms), pour FAIL (9.246 ms at tick 1 with 30 active chunks), puff FAIL (13.374 ms at tick 1 with 43), the 8 ms gate holding to about 20 active chunks (8.29 and 8.12 ms at 19 to 20 on the puff's ticks 5 and 7) | `tests/perf/gas_probe.gd` (one PASS or FAIL line per gate; not a unit test) | probe (perf) |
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
