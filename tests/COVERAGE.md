# Coverage matrix: spec rules to unit tests

One row per rule, formula, threshold or behaviour that the three design
documents state for the integer cell world, as built by the exact arithmetic
migration (branch `feature/exact-arithmetic`, 2026-10-20 to 2026-10-27):

- `docs/superpowers/specs/2026-10-11-coarse-grid-core-design.md`, the plan-1
  sections (4.1 to 4.4, 5, 6.1, 6.4 item 1, 6.5, 6.7, 7.1 to 7.3, 10.2, 11.1,
  11.2, 13.3 at unit scale) as amended 2026-10-27 in integer terms (part A);
- `docs/superpowers/specs/2026-10-18-gas-pooling-design.md` section 9, the gas
  rules of record in quanta (its rules are cited as `gas 9.1 rule N` inside
  the 6.5 section of part A);
- `docs/superpowers/specs/2026-10-20-exact-arithmetic-design.md`, the binding
  design: sections 4.1 to 4.5, 5.1 to 5.3, 6 (P1 to P8), 7 (T1 to T8) and 8
  (S1 to S6) (part B).

Every expected value in the named tests is an integer quantum derived in the
test's comment, and every assertion an exact equality; a multi-tick value is
labelled "pinned by replay" in its test (exact design T1).

Columns: `spec` section, `behaviour`, `test(s)` naming the result names the
runner prints (`tests/unit/test_*.gd`, each `name` is produced by the
`_test_...` function of the suite listed in the section header), `status`.

Status values:
- `pinned`: the named tests assert the behaviour and fail when it is broken.
- `deferred (plan N)` or `deferred (<design>)`: the spec sentence sits in a
  section of this matrix but its implementing code belongs to a later plan or
  design (solver bridge, bodies, chemistry, the GPU port), so nothing pins it
  yet; the plan or design named owns the row.
- `manual (13.4)`: GPU-only rendering behaviour with no headless assertion.
- `probe (perf)`: a timing gate judged by `tests/perf/gas_probe.gd` (one PASS
  or FAIL line per gate) or by the GPU exactness probe; milliseconds are not
  deterministic across machines, so no unit test asserts them and the row
  carries the last measured verdict.

The audit rule (exact design T6, plan Task 12): a rule without a passing test
is a plan defect fixed in the audit, not a gap. There is no gap row. The
closing audit of 2026-10-27 added `fixed_math_hash32_golden`,
`field_tau_range`, `guard_integer_division_off_no_warning_ignore`,
`tick_scratch_sized_once` and `powder_swap_lowest_slot_on_tie`, and the
mercury and iron filings pins inside `substance_integer_fields`.

Run: `godot --headless --import --path . && godot --path . --headless -d --script tests/unit/run_unit_tests.gd` (306 tests, all passing).

# Part A: the core design as amended

## 4.1 Constants (`test_cell_world.gd`, `test_fixed_math.gd`)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 4.1 | `W` 96, `H` 72, `CELL_PX` 8, `SLOTS` 6, `STAMP_SLOTS` 8, `CHUNK` 8, `PARTICLES_PER_CELL` 8; a default world is 96x72 with 6912 cells | `world_constants`, `sleep_chunk_mapping` (12x9 chunks of a default world) | pinned |
| 4.1 | `TICK_HZ` 10, `FRAC_ONE` 2^20, `ENERGY_ONE` 2^14, `TEMP_ONE` 2^16, `POS_ONE` 2^16, `TURN_ONE` 2^16 on `FixedMath`; no `TICK_DT` | `fixed_math_scales`, `gas_no_cap_at_tick_dt` (no float-era constant on the pass) | pinned |
| 4.1 / 4.2 | owner codes `OWNER_NONE` 0, `OWNER_POWDER` 1, `OWNER_GAS` 2, `OWNER_LIQUID` 3, `OWNER_BODY_BASE` 4; mask codes open 0, wall 1, sky 2; spawn kinds liquid 0, gas 1, sediment 2; `T_AMBIENT_Q` 293 * 65_536 = 19_202_048, `LIQ_MIN_Q` 131_072, `R_MIN_Q` 52_428 (the floor of 52_428.8); no `M_MIN`, `AMOUNT_EPS` or `T_ZERO` | `world_constants`, `world_thermal_mass_raw` (no floored pair), `world_compact_drops_zero_only` | pinned |

## 4.2 Arrays (`test_cell_world.gd`, `test_chunk_sleep.gd`)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 4.2 | per-slot arrays `substance` Int32, `amount` Int64, `owner` Int32, `solvent` Int32 sized `cell_count * SLOTS`, indexed `cell * SLOTS + slot` | `world_arrays_sized`, `world_array_sizes`, `world_add_merges_same_key` | pinned |
| 4.2 | per-cell arrays `count`, `energy` Int64, `mask`, `wall_substance`, `fall_carry` Int64, `rise_carry_sub` Int32, `rise_carry` Int64, `settled`, `stamp_count` sized `cell_count`; stamp arrays sized `cell_count * STAMP_SLOTS` with `stamp_cov` Int64; no temperature array | `world_arrays_sized`, `world_array_sizes` | pinned |
| 4.2 | defaults: `solvent` -1, `energy` 0, `mask` open, `count` 0, `settled` 0, both carries 0, `rise_carry_sub` -1, `wall_substance` 0, `overflow_count` 0, `spawn_requests` empty; no remainders dictionary | `world_arrays_sized`, `world_array_sizes` | pinned |
| 4.2 | `substance` 0 is an empty slot: `compact` leaves vacated slots at substance 0, amount 0, owner none, solvent -1 | `world_compact_clears_vacated` | pinned |
| 4.2 | `solvent` holds the solvent's slot index for a dissolved portion, -1 otherwise; `compact` re-points surviving solutes | `world_room_and_queries`, `world_compact` | pinned |
| 4.2 | `idx` / `cell_x` / `cell_y` round-trip, row-major with x right and y down | `world_arrays_sized`, `world_in_bounds_edges` | pinned |
| 4.2 | `in_bounds` accepts the four corners and rejects x = -1, y = -1, x = width, y = height | `world_arrays_sized`, `world_in_bounds_edges` | pinned |
| 4.2 | per-chunk flags `changed`, `active`, `heat_active`, one entry per chunk | `sleep_chunk_mapping`, `sleep_starts_awake_and_mark_all` | pinned |
| 4.2 | the carries are state: they survive `begin_tick`, enter the hash and are copied by `copy_from` | `world_begin_tick_resets`, `world_state_hash_all_arrays`, `advection_carry_in_world`, `tick_save_load_mid_run` | pinned |
| 4.2 | `spawn_requests` entries carry `cell`, `substance`, `kind`, `amount`, `energy` and are sorted by that key at the end of a pass's run | `powder_spawn_requests_canonical`, `gas_trapped_mixture`, `powder_liquid_handoff`, `gas_trapped` | pinned |

## 4.3 Portion kinds and amounts (`test_cell_world.gd`)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 4.3 | body-owned, powder and liquid-owned portions take room; atmosphere gas and dissolved portions take none; room = `FRAC_ONE` - room-taking sum | `world_room_and_queries`, `world_room_rules` | pinned |
| 4.3 | room is clamped at 0; an overfilled cell keeps every amount (nothing deletes matter to fix overfill) | `world_room_rules` | pinned |
| 4.3 | wall cells have room 0 | `world_room_and_queries` | pinned |
| 4.3 | liquid, bubble gas and sediment amounts are particles times `FRAC_ONE / 8` (`PARTICLES_PER_CELL`) | `world_constants` (the constant); the conversion is the plan-2 merge readback (9.2) | deferred (plan 2) |
| 4.3 | dissolved concentration = quantity / solvent amount | dissolution accounting is plan 2 (13.1) | deferred (plan 2) |
| 4.3 | same substance, owner and solvent merge into one portion; a different owner or a different solvent is a new slot | `world_add_merges_same_key`, `world_merge_key_includes_solvent` | pinned |
| 4.3 / 7.1 | energy is merged with the amounts: `add_with_energy` adds the arriving energy as a quantity and the temperature is derived over the thermal masses, never the amounts; a refused add leaves energy and amounts | `world_add_with_energy_mixes`, `world_add_with_energy_sums`, `world_move_mixes` | pinned |
| 4.3 | `add_portion` into a cell whose six slots are taken returns -1, counts one overflow, keeps the six amounts and leaves the refused substance absent | `world_overflow_counted`, `world_overflow_keeps_amounts` | pinned |
| 4.3 | the tick reports the overflows of the tick as a `portion overflows` message | `tick_reports_overflow` | pinned |
| 4.3 | a seventh portion at stamp-in first pushes atmosphere gas to the neighbour with most room, then logs an error; `SLOTS` is raised rather than matter dropped | stamp-in is the plan-2 merge and the body design's stamping (8.2, 9.2) | deferred (plan 2) |
| 4.3 | a reaction needing room the cell lacks is blocked and logged | chemistry pass is plan 2 | deferred (plan 2) |
| 4.3 / R3 | `compact` drops only slots at amount 0 (one quantum survives), drops solutes whose solvent is dropped, re-points surviving solutes, clears vacated slots, is a no-op on a clean cell | `world_compact`, `world_compact_clears_vacated`, `world_compact_drops_zero_only` | pinned |
| 4.3 | `move_amount` clamps to the stored amount and returns -1 for an empty source (repeat is side-effect free) | `world_move_never_overdraws` | pinned |
| 4.3 / R2 | `move_amount` carries the energy share of the moved amount by the fine thermal mass, the destination's temperature following from its energy over its thermal mass | `world_move_carries_energy`, `world_move_mixes`, `world_move_carries_energy_share` | pinned |
| 4.3 | `move_amount` into a destination with no free slot returns -1, moves nothing, leaves the destination's amounts and energy untouched and counts the overflow | `world_move_into_full_destination` | pinned |
| 4.3 | `begin_tick` clears `spawn_requests` and resets `overflow_count` (nothing else: portions, energy, carries and settled survive) | `world_overflow_counted`, `world_begin_tick_resets` | pinned |
| 4.3 / 6.5 | `can_take(cell, subs, own, n)`: true when every listed substance (the first `n`, or all) is already held under that owner or fits one of the free slots, checked before a move of several substances so a refused move has nothing to roll back | `world_can_take` (the whole list), `pooling_full_cell_overflow`, `pooling_full_exit_cell_overflows`, `pooling_sealed_no_eligible_deficit_keeps_surplus` (the first `n` of the pool's substance list), `advection_refused_by_full_cell` | pinned |

## 4.4 Walls and boundary (`test_vessel.gd`)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 4.4 | rows above the rim (`rim_y` = height / 6 = 12, an integer division) are open; the grid edge above the rim is sky | `vessel_shape`, `vessel_sky_edge_burner` (118 sky cells) | pinned |
| 4.4 | below the rim: two-cell side walls, straight above the oval centre, the ellipse below it tested by cross-multiplication (`dx^2 ry^2 + dy^2 rx^2 <= rx^2 ry^2`, exact where a float could land a hair off one); outside is wall with `wall_substance` iron, inside is open | `vessel_shape`, `vessel_small_world` | pinned |
| 4.4 | burner cells are the wall cells directly below the lowest open cell of each interior column: exactly one per column 2..93, none in columns 0, 1, 94, 95; 92 at 96x72 | `vessel_sky_edge_burner`, `vessel_one_burner_per_column` | pinned |
| 4.4 / 7.3 | edge walls exclude burner cells: 213 edge walls, 331 boundary cells = edge walls then sky, no duplicates, no burner cell | `vessel_burner_not_boundary`, `vessel_one_burner_per_column` | pinned |
| 4.4 | an 8x8 world builds with walls, open cells and burner cells | `vessel_small_world` | pinned |
| 4.4 | `build` writes only `mask` and `wall_substance` (portions, energy, carries, settled untouched) and is idempotent | `vessel_build_writes_mask_only` | pinned |
| 4.4 | wall cells take part in the heat pass only: powder never enters a wall, gas never crosses or enters one, a wall conducts with its material at amount 1 | `powder_blocked`, `powder_blocked_carry_zero`, `gas_walls_block`, `heat_wall_conducts` | pinned |

## 5 Substances (`test_substance_data.gd`, `test_cell_props.gd`)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 5 / exact 4.5 | every simulated property is an integer export in a declared unit: `density_ppm` 1200, `heat_capacity_ppm` 240_000, `conductivity_thermal_ppm` 20_000 on air; `melting_point_mk` -1 (air's -300 C, below absolute zero, is "no threshold"), `boiling_point_mk` 73_000, `flash_point_mk` -1; water `latent_heat_vaporisation_milli` 540_000, `latent_heat_fusion_milli` 80_000, `boiling_point_mk` 373_000; mercury `heat_capacity_ppm` 33_000 and iron filings 110_000 (the data rulings of Task 2) | `substance_integer_fields` | pinned |
| 5 / exact 4.5 | a fresh def carries the old defaults in the new units: density and heat capacity 1_000_000 ppm, support strength 10_000_000, permeability 1_000_000, flash point -1, acidity 7000 | `substance_defaults_integer`, `defaults_on_old_resource` | pinned |
| 5 / exact 4.5 | the legacy float names are read-only getters over the integer fields for the legacy simulation (ppm over a million, millidegrees over a thousand less 273 or -1.0 when negative, milli over a thousand); the only test that compares floats | `substance_legacy_getters` | pinned |
| 5 | `air` gas density 0.0012 heat capacity 0.24, `sand` powder 2.5, `lead` solid 11.3; water `latent_heat_vaporisation` 540, `latent_heat_fusion` 80; steam heat capacity 0.5; iron 0.11; ice 0.5 and fusion 80, through the getters | `new_resources_load`, `water_latent_heat`, `substance_thermal_values` | pinned |
| 5 | the three resources are appended to `SUBSTANCE_PATHS`: registry ids 17 Air, 18 Sand, 19 Lead, earlier ids unchanged | `substance_registry_ids` | pinned |
| 5 | `CellProps` ids are sequential from 1, `id_of` by name (0 when absent), `air_id` is the id named Air; the quanta columns read sand density 2_621_440, iron heat capacity 115_343, water support `FRAC_ONE` | `props_ids_and_lookup` | pinned |
| 5 / exact 4.5 | `add_ppm` fills every column at the `FRAC` scale by `from_ppm` (floor of ppm * 2^20 / 10^6): air 1258 / 251_658 / 20_971 / 0 / 1_048_576, the empty id 0 in every column, every column the size of `names`; there is no float column | `props_quanta_arrays`, `fixed_math_from_ppm`, `guard_no_floats_in_update_path` (`cell_props.gd` scanned) | pinned |
| 5 | `CellProps.from_substances` mirrors registry indices and reads the integer fields: air's id 17 at 1258 / 251_658, sand's support 10_485_760 and permeability 1_048_576, water's conductivity 629_145, the colour copied; every column the size of the list | `props_from_substances`, `props_from_substances_quanta`, `substance_registry_ids` | pinned |
| 5 | `from_substances` tolerates a `null` past index 0 (an empty substance, every quantum 0, keeps the ids aligned); `air_id` is 0 without an Air entry; `add_ppm` appends with every value given | `props_null_entry_and_no_air` | pinned |
| 5 | support_strength: liquids use 1 for the body support factor | body support is the body design (8.4) | deferred (plan 3) |
| 5 / 7.1 | mass = `(amount * density_q) >> 20` for every kind (gas quantity `FRAC_ONE` is one cell of that gas at ambient); thermal mass = `(mass * heat_capacity_q) >> 20` per portion, summed; walls count their material at amount 1 | `world_thermal_mass`, `world_wall_thermal_mass` | pinned |
| 5 / 6.5 | `permeability_ppm` 1_000_000 by default on `SubstanceDef` (how freely gas passes a packed cell of the powder: 1 fully, 0 sealed): `sand.tres` and `air.tres` read 1, a value set reads back; `CellProps.permeability_q` seals id 0 and a `null` entry, `add_ppm` takes it last, `from_substances` copies it (250_000 ppm is 262_144) | `substance_permeability_default`, `props_permeability` | pinned |
| 5 / exact 4.5 | the energy ceiling rule over the whole registry: `density * (heat_capacity * 10_000 + latent heats)` fits 131_072 energy units at 10,000 degrees; a synthetic substance that fits (diamond's high estimate) and one that does not | `substance_energy_ceiling` | pinned |

## 6.1 Powder pass (`test_powder_pass.gd`)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 6.1 | `FALL_SUBSTEPS` 3 (30 cells per second over `TICK_HZ`): a free grain falls three cells per tick, one per substep, six after two ticks; `POWDER_SOLID_Q` and `BODY_SOLID_Q` `FRAC_ONE / 2`, `HANDED_OFF` -2, `LIQ_MIN_Q` 131_072, `R_MIN_Q` 52_428 | `powder_single_grain_three_cells`, `powder_constants` | pinned |
| 6.1 / S1 | the vertical phase walks each column bottom-up: a column of five grains over a hole falls together with no gap and every carry 0; a slot added during a phase (gas pushed back, powder swapped up) waits for the next phase; a fed cell is skipped by the diagonal phase | `powder_column_falls_together`, `powder_swapped_up_waits_a_tick` | pinned |
| 6.1 / S1 | the diagonal phase pairs columns by the global substep parity `g % 2` ((x, x+1) for even x at 0, odd x at 1): a grain on a peak rolls right at parity 0 and left at parity 1; an edge column unpaired at its parity stays put that substep with its carry kept, at either edge | `powder_diagonal_parity`, `powder_edge_column_unpaired`, `powder_right_edge_unpaired` | pinned |
| 6.1 / S1 | the units share no writes: the mixed pour run with reverse unit order gives equal hashes and equal, canonically ordered request lists | `powder_unit_order_independent`, `powder_spawn_requests_canonical` | pinned |
| 6.1 | `f = clamp(mul_div(rho_p - rho_t, FRAC_ONE, rho_p), 0, FRAC_ONE)` with `rho_t` the target's room-taking density, formed only when `rho_t < rho_p`; `FRAC_ONE` into room or liquid; the increment `(f * POS_ONE) >> 20` per substep: sand over ash f 838_860, increment 52_428 (two, two and three cells in three ticks, carries 26_212, 52_424, 13_100); sand over gravel f 125_829, increment 7864 (the swap at tick 3's last substep); a mixed target f 553_648 | `powder_sinking_pacing`, `powder_slow_sink`, `powder_partial_swap`, `powder_sinks_through_lighter` | pinned |
| 6.1 | the carry is the cell's and grows once per substep, fed by the first powder portion in slot order with a positive factor; cell-mates wait; a portion moves at most one cell per substep and three per tick; the diagonal phase spends but never adds to a fed cell; the destination inherits `carry - POS_ONE` | `powder_mixed_cell_one_increment`, `powder_one_cell_per_substep`, `powder_portions_independent`, `powder_piles` | pinned |
| 6.1 / S1 | the diagonal phase as amended 2026-11-02: a cell the vertical phase found blocked takes its straight-down step in the diagonal phase when a roll earlier in the pair's walk has vacated the cell below it or left lighter powder there by a swap (the pair's own column, so the unit still writes only its two columns and a portion still moves one cell per substep); a landed 3x8 block compacts as its lowest free grain rolls off, one grain per paired side per substep, no cell left empty under a grain, where the pass-over rule dilated it into a lattice of one-row holes, and the same two ticks with `reverse_units` give the same powder vector and state hash (the mixed pour of `powder_unit_order_independent` never meets this branch); a grain whose support swapped away under it onto ash takes its sinking increment in the same phase (carry 13_108 + 52_428 = 65_536 for the roll, then 52_428 for the freed grain, 104_856 and the swap at the next substep, the remainder 39_320 dropped at rest); a column of three on the floor becomes a row of three within one tick | `powder_landed_column_stays_packed`, `powder_swap_below_frees_grain_same_phase`, `powder_piles` | pinned |
| 6.1 / R5 | rest: the carry resets to 0 at a substep's end only when no portion has an exit below, down-left or down-right, whatever the parity; a short carry with an exit is kept across substeps and ticks; a slow diagonal accumulates and moves; a grain on a wall row carries nothing | `powder_rest_carry_zero`, `powder_slow_diagonal_accumulates`, `powder_blocked_carry_zero`, `powder_slow_sink` | pinned |
| 6.1 | holds liquid (at or above `LIQ_MIN_Q`, exactly 131_072 included): the whole portion becomes a sediment spawn request with its amount, substance and R2 energy share, even when the cell has room (rule order); liquid below `LIQ_MIN_Q` does not hand off and the room rule takes `min(m, r)` | `powder_liquid_handoff`, `powder_handoff_half_liquid`, `powder_handoff_at_liq_min`, `powder_thin_liquid_takes_powder`, `powder_sediment_handoff_energy` | pinned |
| 6.1 / 6.5 / gas 9.1 rule 8 | has room: the displacement law in quanta, `frac = FRAC_ONE - mul_div(C_after, FRAC_ONE, C_before)` with `C = max(room, R_MIN_Q)`, `(amount * frac) >> 20` of each gas portion back with its R2 energy (a full grain into a full cell of air sends 996_148 back and leaves 52_428 in the pore; a quarter grain into a half-full cell sends half; pressure unchanged by cross-multiplication) | `powder_gas_back_quanta`, `powder_gas_back_partial`, `powder_fill_keeps_pore_gas` | pinned |
| 6.1 | gas that cannot return (source slots full) stays, the overflow is counted, nothing is lost | `powder_gas_back_overflow` | pinned |
| 6.1 / P3 | full of lighter powder: swap `min(m, a')` with the lightest lighter portion, the lowest slot among equals; the lighter portion moves to the source; both cells compacted; both energy shares from the pre-swap state | `powder_sinks_through_lighter`, `powder_partial_swap`, `powder_swap_compacts`, `powder_swap_lowest_slot_on_tie` | pinned |
| 6.1 / 7.1 | a swap is refused before anything moves when the target has no slot for the sinking substance or the source none for the lighter one: amounts, counts and energies unchanged, no overflow counted | `powder_swap_full_target_no_leak` | pinned |
| 6.1 | blocked by a wall, by body coverage at or above `BODY_SOLID_Q` (524_288 blocks, 419_430 leaves room), by denser or equal-density powder, or by no room and no liquid | `powder_blocked`, `powder_body_threshold`, `powder_edges_deterministic`, `powder_piles` | pinned |
| 6.1 / R2 | every move carries energy by the fine chain: a lone grain carries all of it; energy conserved across falls, swaps, push-backs and hand-offs | `powder_energy`, `powder_slow_sink`, `powder_swap_compacts`, `powder_conserves_quanta` | pinned |
| 6.1 | `settled` is set for a grain that did not move and cleared for the source and destination of a move | `powder_blocked`, `powder_settled_clears_on_move` | pinned |
| 6.1 / 6.7 / P5 | both cells of a step are marked changed; a cell whose carry changed without a move is marked, so a slow sink keeps its chunk awake | `powder_marks_changed_chunks`, `powder_slow_sink_stays_awake` | pinned |
| 6.1 | active chunks only: a cell of a sleeping chunk is never an origin; a settled pile sleeps | `powder_sleeps`, `tick_settled_pile_sleeps` | pinned |
| 6.1 | bottom row and edge columns: no out-of-range index, inward moves only, amount conserved; off-grid diagonals rejected | `powder_edges`, `powder_edges_deterministic` | pinned |
| 6.1 / T2 | amount conserved over many ticks of mixed powders, no negative amount; the pour's sand and energy equal the painted totals once the hand-offs are credited | `powder_conserves`, `powder_conserves_quanta` | pinned |
| 6.1 / S1 | no randomness: seeds 5 and 6 give equal hashes; nothing holds a `RandomNumberGenerator` | `tick_seed_inert`, `tick_run_seed_kept` | pinned |
| 6.1 / P5 | sleeping is exact for the pass: the mixed pour with sleeping on and off hashes equal, the sleeping run partly asleep while still changing (the vacuity guard in the tick suite's form) and some chunk asleep at the end | `powder_sleeping_exact` | pinned |
| 6.1 / 6.6 | settled powder at or above `POWDER_SOLID_Q` joins the solver's obstacle mask | obstacle mask is the plan-2 bridge | deferred (plan 2) |

## 6.4 Overfill and yielding (`test_gas_pass.gd`)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 6.4 | item 1, gas yields: a full cell holding gas pushes it into the air beside it through a pile link until the pressures match within `PRESSURE_EPS_Q`; a squeezed free cell pools with its body; in a cell with no room and a liquid portion the gas becomes solver particles | `gas_full_cell_beside_air_settles`, `gas_link_rates`, `gas_pooling_levels_in_one_tick`, `gas_trapped` | pinned |
| 6.4 | items 2 to 4: liquid yields (the solver pushes particles out of obstacle cells), powder yields (eviction, 6.2), bodies never yield | solver bridge and eviction are plan 2, bodies the body design | deferred (plan 2) |

## 6.5 Gas pass (`test_gas_field.gd`, `test_gas_pooling.gd`, `test_gas_advection.gd`, `test_gas_pass.gd`, `test_cell_tick.gd`)

The spec column names the paragraph of 6.5 and, where the gas design's
section 9 is the rule of record, its rule: 6.5.1 cell classes and
quantities, 6.5.2 bodies and pooling, 6.5.3 pile links, 6.5.4 buoyant
advection, 6.5.5 diffusion, 6.5.6 trapping, 6.5.7 open sky, 6.5.8 order and
marking.

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 6.5.1 / gas 9.1 rule 1 | kind precedence: wall and sky by mask, closed when the room is gone and liquid reaches `LIQ_MIN_Q`, pile when powder plus body coverage reach `POWDER_SOLID_Q` (524_288 exactly; 524_287 is free), free otherwise, a half-liquid cell included; codes free 0, pile 1, closed 2, wall 3, sky 4 | `gas_field_kinds`, `gas_closed_cell_takes_nothing` (room 0 with liquid one quantum under `LIQ_MIN_Q` is a pile), `gas_diffusion_min_q` | pinned |
| 6.5.1 / gas 9.1 rule 1 | `tau = mul_div(e_ambient(cap), FRAC_ONE, energy)`: exactly `FRAC_ONE` for a cell created at ambient (a temperature ratio would read 1_048_587), 524_288 at twice the ambient energy, 349_525 at three times; `C = (max(room, R_MIN_Q) * tau) >> 20`; `P = mul_div(Q, FRAC_ONE, C)`: `FRAC_ONE` of ambient air in an empty cell reads `FRAC_ONE`, 2 `FRAC_ONE` at twice the energy and in half the room; `R_MIN_Q` keeps the capacity positive in a full cell (52_428, pressure 20 for one quantum) | `field_tau_ambient_exact`, `field_tau_hot`, `field_capacity_floor`, `gas_pressure_definition`, `gas_r_min`, `gas_field_numbers`, `inspector_pressure_line` | pinned |
| 6.5.1 / exact 4.4 | the tau row of the range table: a cell of water at one energy quantum has tau 5_033_701_670_912 without wrap and its capacity and density products stay under 2^63 | `field_tau_range` | pinned |
| 6.5.1 / gas 9.1 rule 1 | density index `d = (mul_div(Σ mass_s, FRAC_ONE, Q) * tau) >> 20` with each portion's mass floored (half air half steam 943; 1005 where one shift over the sum would give 1006), 0 for a cell without gas, halved at tau `FRAC_ONE / 2` | `field_density_index`, `gas_density_index`, `gas_field_numbers` | pinned |
| 6.5.1 | only gas-owned portions count toward `Q` and move; powder, liquid and bodies stay | `gas_field_numbers` (sand not in `Q`), `gas_trapped_mixture` (the water stays), `pooling_full_cell_overflow` (the six body portions stay) | pinned |
| 6.5.1 | a dissolved portion is not gas and never moves here | no dissolved portion exists before plan 2 | deferred (plan 2) |
| 6.5.1 / gas 9.1 rule 1 | link permeability: `FRAC_ONE` for a free or sky cell, 0 for a wall or closed cell, for a pile `mul_div(Σ (amount * permeability_q) >> 20, FRAC_ONE, powder + body)` with bodies at 0 (sand at `FRAC_ONE / 2` with ash gives 786_432; sand with an equal body portion 262_144); a pair's permeability is the smaller of its two cells' | `gas_field_perm`, `gas_link_rates`, `advection_pile_pore_per_step` | pinned |
| 6.5.1 | permeability 0 blocks the link, the advection exchange and diffusion alike: a sealed pile holds its pressure, a parcel under or inside it rests with carry 0 (lift 0), no composition crosses | `gas_sealed_pile_blocks_all_three_transports`, `gas_sealed_pile_holds_pressure`, `advection_stops_at_wall_closed_and_sealed_pile`, `advection_sealed_pair_rests`, `gas_steam_emerges_through_pile` (sealed column) | pinned |
| 6.5.1 | the pair permeability scales each transport: a link an eighth of `q_eq` at `FRAC_ONE / 2`, an advection exchange half a pore's worth, a diffusion flux halved (5242 of 10_485) | `gas_link_rates`, `advection_pile_pore_per_step`, `gas_diffusion_scales_with_permeability` | pinned |
| 6.5.1 | the caches persist: the snapshot refreshes every cell of a chunk that is active or that an earlier pass of the tick changed (an energy set in a sleeping chunk reaches pooling the same tick); the whole grid is refreshed at the first run on a world, a world told apart by identity and not by size, with the advection and pooling built afresh | `gas_snapshot_refreshes_changed_chunk`, `gas_field_numbers`, `gas_new_world_rebuilds_state` | pinned |
| 6.5.1 | every cell a step changes is touched and the run ends with the touched cells refreshed, so the field is exact at the end of the tick, in sleeping chunks too; `touch` lists a cell once per refresh, `refresh_touched` refreshes in touch order, empties the list and lets a cell be touched again in the tick | `gas_field_exact_at_tick_end`, `gas_field_touch_refresh` | pinned |
| 6.5.1 | `kinds_changed` is raised only by a refresh that changes a kind; body labels are rebuilt only then and reused otherwise | `gas_field_kinds_changed`, `gas_bodies_rebuilt_on_kind_change` | pinned |
| 6.5.1 / gas 9.1 rule 6 / R3 | the refresh compacts nothing and never writes the world: a single quantum of steam keeps its slot, a zero-amount slot is the business of the pass that emptied it; a lone quantum survives a whole tick | `gas_field_keeps_trace`, `gas_keeps_trace` | pinned |
| 6.5.2 | bodies are 4-connected sets of free cells: walls, closed cells and piles split them, one free cell joins two, labels and CSR segments ascend (flood fill in cell order, P3), a corner-only contact is two bodies | `gas_field_bodies` | pinned |
| 6.5.2 | sky cells are the boundary, not members; a free cell with a sky 4-neighbour is sky-adjacent and flags its body as touching the sky | `gas_field_touches_sky` | pinned |
| 6.5.2 | nothing happens while no chunk is active; a body with any cell in an active chunk is levelled whole, sleeping cells included, and sees the sky through them; a body with no active cell is untouched | `gas_sleeps`, `gas_link_cross_sleeping_pair` (neither chunk active), `pooling_sky_pinned_through_sleeping_cells`, `pooling_inactive_body_untouched` | pinned |
| 6.5.2 / gas 9.1 rule 2 | `p = mul_div(Σ Q, FRAC_ONE, Σ C)` (sealed) or `FRAC_ONE` (sky), target `(p * C) >> 20`: air 2 `FRAC_ONE` beside nothing becomes `FRAC_ONE` / `FRAC_ONE` in one run; a hot cell (C 419_430) takes 419_430 at pressure `FRAC_ONE`; a puff of 2 `FRAC_ONE` in an empty sealed 4x4 is 131_072 everywhere after one tick with every pair under `PRESSURE_EPS_Q` | `pooling_levels_two_cells`, `pooling_hot_cell_holds_less`, `gas_pooling_levels_in_one_tick` | pinned |
| 6.5.2 / gas 9.1 rule 2 | trigger: a body is levelled only when a cell's `abs(delta)` exceeds `(PRESSURE_EPS_Q * C) >> 20` (deltas of 4000 move nothing, 6000 level; a band of exactly 3276 is not triggered, one quantum more is); then every cell with a non-zero delta takes part, inside its band or not (fifteen deficits of 1311) | `pooling_floor_and_marks`, `pooling_trigger_band_quanta`, `pooling_sealed_conserves` | pinned |
| 6.5.2 / gas 9.1 rule 2 / P5 | every cell whose quantity or energy pooling changed is marked and touched, whatever its band (a puff marks every chunk it delivers into, a 1311 delivery under the band marks); the band stays the trigger: a levelled body marks nothing the tick after and its chunks sleep | `pooling_floor_and_marks`, `gas_marking`, `gas_field_exact_at_tick_end`, `pooling_levels_two_cells`, `gas_tick_conserves_quanta` (traces in sleeping chunks woken and lifted out) | pinned |
| 6.5.2 / R1 / R2 | a surplus cell gives `mul_div(amount_s, delta, Q)` of every gas portion (composition kept, the floor's remainder stays) with each share's energy by the fine thermal mass; a deficit cell receives the pool mix with the pool's energy share by thermal mass, the pool's mass recomputed before each give (deliveries of 1, 2, 3 quanta of energy by order, where quantity would give 1 everywhere) | `pooling_composition_and_pool_temperature`, `pooling_energy_follows_mass`, `pooling_floor_and_marks` | pinned |
| 6.5.2 / gas 9.1 rule 2 / R1 | sealed: deficit cell `i` takes `mul_div(deficit_i, moved, D)` (no cell takes the rest) and the pool's leftover, matter and energy, returns to the lowest-index giver: 7_000_001 quanta before and after with the giver at 1_400_001; two givers and two deficits leave the quantum in cell 3, not cell 9 or 12; a take-all delivery that finds the pool's fine thermal mass 0 (3 quanta of air) carries no energy and the quantum left returns to the lowest-index giver (energies 1382, 1377, 1378, total conserved) | `pooling_sealed_conserves_exactly`, `pooling_remainder_to_lowest_giver`, `pooling_take_all_without_mass_returns_energy`, `pooling_sealed_conserves` | pinned |
| 6.5.2 / R1 | the return's fallback chain: a substance the lowest-index giver has no slot for goes to the next giver, then to the eligible deficit cells; the pool ends empty of matter and energy, nothing dropped | `pooling_return_fallback_chain` | pinned |
| 6.5.2 | sealed: repeated levelling converges without creating or losing a quantum (air 16 `FRAC_ONE`, steam 524_288, energy 22_917 over sixty runs); the refreshed frame can trigger a few more runs (the corner cell out of band through run 5, quiet from run 6, its temperature held within a degree by the fine chain) | `pooling_sealed_conserves` | pinned |
| 6.5.2 | sealed: nothing moves without a surplus cell or without an eligible deficit cell: the surplus stays, the overflow is counted once per ineligible deficit cell per run, nothing is marked | `pooling_sealed_no_eligible_deficit_keeps_surplus` | pinned |
| 6.5.2 | a deficit cell with no slot for every pool substance is skipped and counted as one overflow; the matter reaches the other deficit cells, nothing is lost; the tick reports the overflow | `pooling_full_cell_overflow`, `tick_reports_overflow` | pinned |
| 6.5.2 / gas 9.1 rule 2 | sky: a deficit cell takes the pool first and the rest of its deficit, less what arrived (so the floors of a mixed delivery leave it on its target), as ambient air with `ambient_energy_of`, booked as entered; an empty cell gains one air portion of `FRAC_ONE` at exactly 1378 | `pooling_sky_deficit_takes_pool_first`, `pooling_sky_rest_after_floors`, `pooling_sky_deficit_draws_ambient`, `pooling_sky_entered_energy` | pinned |
| 6.5.2 / gas 9.1 rule 3 | sky: the leftover pool is pushed into the sky-adjacent cells by `mul_div(L, C_e, C_exit)` plus a refused predecessor's carry, no cell taking the rest; each exit cell gives at most what it holds of its own mix to the sky (left, by R2) and takes its share, so a surplus larger than the top layer stays at raised pressure (3 `FRAC_ONE` over exits of C `FRAC_ONE` and 786_432: 1_797_558 and 1_348_169) and leaves over the following ticks | `pooling_sky_surplus_exits_through_top`, `pooling_sky_exits_split_by_capacity`, `pooling_sky_pinned_through_sleeping_cells` | pinned |
| 6.5.2 / gas 9.1 rule 3 | sky: an exit cell with no slot for a pool substance counts an overflow and hands its share to the next; what no exit cell takes is booked as left with the pool's energy by thermal mass, in either order of the exits | `pooling_full_exit_cell_overflows` | pinned |
| 6.5.2 / gas 9.1 rule 2 / R3 | no dust: a share that floors to 0 stays in the pool and lands where it reaches one (ten quanta of steam reach cells 13 to 15 one each, total 10); a trace no exit cell's share reaches leaves a sky body with the pool's remainder, booked as left (steam 1 left, 2 kept) | `pooling_trace_is_not_smeared_to_dust`, `pooling_sky_trace_leaves_in_remainder` | pinned |
| 6.5.2 / D1 | a body with one surplus and one deficit swapped in index order gives the mirrored energies and marks | `pooling_orientation` | pinned |
| 6.5.2 | the ledger: `left` and `entered` per substance with `energy_left` and `energy_entered`, every value an int, cleared every run; `net` and `energy_net` are left minus entered; `GasPass.ledger` is what the tick reads | `ledger_integers`, `pooling_sky_surplus_exits_through_top`, `pooling_sky_deficit_draws_ambient`, `gas_sky_reset_and_ledger`, `tick_conserves_through_sky` | pinned |
| 6.5.3 / gas 9.1 rule 4 | `q_eq = mul_div(dp, mul_div(C_h, C_l, C_h + C_l), FRAC_ONE)`, `q = ((perm_pair >> PORE_SHIFT) * q_eq) >> 20`, `PORE_SHIFT` 2: a quarter of `q_eq` at `FRAC_ONE` (12_482 of 49_931 between a full cell at 2 `FRAC_ONE` and air; 131_072 of 524_288 at the plan's anchor), an eighth at `FRAC_ONE / 2`, nothing at 0; `EQUALISE_SHIFT` 2 implied | `gas_link_rates`, `gas_link_quanta`, `gas_closed_cell_takes_nothing` (`q_eq` into capacity `R_MIN_Q`) | pinned |
| 6.5.3 / R2 | the link moves the source's whole mix, each portion `(amount_s * q) / Q_src`, with its energy by the fine chain | `gas_link_carries_composition_and_energy` | pinned |
| 6.5.3 / R5 | a link under `PRESSURE_EPS_Q` 5242 moves nothing and marks nothing (`FRAC_ONE` + 5240 apart); at `FRAC_ONE` + 5260 the quarter moves and marks | `gas_link_floor` | pinned |
| 6.5.3 / D1 | the pair is oriented from the higher pressure: swapping the pressures gives the mirrored flux | `gas_orientation_link` | pinned |
| 6.5.3 | pairs once: a pile with a free neighbour always, with a pile neighbour right or down or in a sleeping chunk, a free cell with a pile only when the pile's chunk sleeps; a pair across a chunk border moves once whichever side sleeps, pile-free and pile-pile alike; free-free pairs are pooling's | `gas_link_cross_sleeping_pair`, `gas_link_pile_pair_cross_sleeping`, `gas_sealed_pile_holds_pressure`, `gas_pooling_levels_in_one_tick` | pinned |
| 6.5.3 / gas 9.1 rule 4 | fluxes are listed from the snapshot and applied as fractions of the live source quantity, each moving its own quantity (a middle pile feeding two links gives 19_660 to each, the energies 25 and 25 from a live source) | `gas_sealed_pile_holds_pressure` | pinned |
| 6.5.3 | a full cell beside air settles: the difference falls by about three quarters a tick without overshoot to under `PRESSURE_EPS_Q` (4020 after tick 19) and the chunk sleeps from tick 21 | `gas_full_cell_beside_air_settles` | pinned |
| 6.5.3 / 6.5.4 | steam under a three-cell pile reaches the sky through the pores: every quantum of `FRAC_ONE` leaves in 30 ticks, the pores never hold more than 82_650, the books close exactly; the sealed column moves nothing | `gas_steam_emerges_through_pile` | pinned |
| 6.5.4 / gas 9.1 rule 5 / S1 | `RISE_SUBSTEPS` 10 (100 cells per second over `TICK_HZ`); the column list is exact: a uniform atmosphere lists nothing, the hash unchanged; every listed column is walked top-down each substep, so a risen parcel is not processed again and a parcel below sees what came down; the units share no writes (reverse order gives equal hashes) | `advection_constants`, `advection_skips_columns_without_lift`, `advection_sweeps_top_down`, `advection_half_lift_five_cells`, `advection_unit_order_independent` | pinned |
| 6.5.4 / gas 9.1 rule 5 | lift `f = clamp(mul_div(d_u - w, FRAC_ONE, d_u), 0, FRAC_ONE)` with `w = (density_q * tau) >> 20`: steam under ambient air 524_288 (five cells a tick, carry 32_768 per substep), near-full lift 1_048_051 (nine cells a tick, carry 65_206 at the end, full lift unreachable), hot air under cold 225_052, hot steam 613_475; 0 with no gas above; no downward walk: a heavy gas sinks as the lighter gas beneath it rises through it and alone over an empty cell stays | `advection_half_lift_five_cells`, `advection_near_full_lift_nine_cells`, `advection_hot_air_convects`, `advection_carry_in_world`, `advection_heavy_gas_sinks`, `advection_carry_erased_when_substance_gone` | pinned |
| 6.5.4 / gas 9.1 rule 5 / R5 | a lift under `LIFT_EPS_Q` = `PRESSURE_EPS_Q` is 0: air one and six energy quanta warmer than its neighbour (raw lifts 833 and 5001) rests with no column listed; seven quanta (5834) lifts; the levelled 4x4 body's one-quantum differences stay asleep | `advection_lift_floor`, `gas_pooling_levels_in_one_tick` | pinned |
| 6.5.4 / gas 9.1 rule 5 / P3 | the carry is the cell's, fed once per substep by the portion with the greatest lift, ties to the lowest slot (steam does not wait behind warm air); it persists when the feeder changes and is cleared where no portion rises (a column off the list holds no carry) | `advection_greatest_lift_feeds`, `advection_carry_erased_when_substance_gone`, `gas_steam_emerges_through_pile` | pinned |
| 6.5.4 / R1 / R2 | an exchange moves `up = (min(q, Q_u) * perm_pair) >> 20` up with its energy share and the same `up` of the upper mix down by floored shares with their energy shares, every share from the pre-move state; the pair's quantities are unchanged (300_000 up, 300_000 of air down) and a one-quantum portion of the mix stays above | `advection_exchange_quanta`, `advection_remainder_stays`, `advection_exchange_keeps_pressure_and_energy` | pinned |
| 6.5.4 | hot air under cold air convects (the cells exchange whole at substep 5 and the hot air rests at row 0); equal temperatures move nothing and mark nothing | `advection_hot_air_convects`, `gas_convection` | pinned |
| 6.5.4 | a parcel larger than the gas above it splits: 786_432 goes up, 262_144 stays; the mix comes down whole with its energy | `advection_splits_at_a_cell_with_less_gas` | pinned |
| 6.5.4 | a parcel enters a pile one pore's worth per exchange (52_428 at `R_MIN_Q`), half at permeability `FRAC_ONE / 2`; the totals hold over ten ticks | `advection_pile_pore_per_step` | pinned |
| 6.5.4 / P6 | the carry accumulates across ticks (an eighth lift: rows 4, 3, 2, 0 after ticks 1 to 4 with carries 16_384, 32_768, 49_152) and `carry - POS_ONE` travels with the parcel; a tick-surviving carry is world state and enters the hash | `advection_carry_accumulates`, `advection_carry_in_world` | pinned |
| 6.5.4 | stops: a wall, a closed cell, a sealed pile (lift 0), no target on row 0 (the parcel rests with carry 0), and a sky cell, which the parcel enters and leaves the world in, no carry written there | `advection_stops_at_wall_closed_and_sealed_pile`, `advection_sealed_pair_rests`, `advection_enters_sky_and_stops`, `advection_half_lift_five_cells` | pinned |
| 6.5.4 / P5 | an exchange is refused before anything moves when the upper cell has no slot for the parcel or the lower none for the mix: amounts unchanged, carry 0, the chunk marked by the carry's change | `advection_refused_by_full_cell` | pinned |
| 6.5.4 / P5 | a target in a sleeping chunk is exchanged with and marked, and the walk reads the marks live, so the parcel is carried on within the tick as an all-awake run carries it (row 4 after one tick, not a stall at row 7); the column list is taken from the same chunks, active or marked this tick (a marked, inactive chunk's steam is listed and rises) | `advection_crosses_into_sleeping_chunk`, `advection_lists_marked_chunk` | pinned |
| 6.5.4 / P5 | an exchange also marks the cell below its origin, so the air front sinking ten rows a tick through a pure steam column (1x40, four rows of air over steam) cannot enter a chunk the walk would skip: sleeping and all-awake runs hash equal after each of six ticks with the vacuity guard met (the gap parked by the final review of 2026-11-01, closed the same day) | `advection_sinking_front_sleeping_exact` | pinned |
| 6.5.4 / T2 | conservation over 30 ticks of a steam column rising through air: air, steam and energy totals unchanged, the steam at the top | `advection_conserves_quanta` | pinned |
| 6.5.4 / P5 | sleeping is exact for the pass: the puffs with sleeping on and off hash equal after every tick, the sleeping run partly asleep while still changing (the vacuity guard in the tick suite's form) and some chunk asleep at the end | `advection_sleeping_exact` | pinned |
| 6.5.4 | both cells of an exchange are refreshed and marked; a light gas ends above a heavy one against diffusion | `advection_hot_air_convects`, `advection_exchange_keeps_pressure_and_energy` (refreshed pressures), `gas_light_rises` | pinned |
| 6.5.5 / gas 9.1 rule 4 | `scale = ((min(Q_a, Q_b) * perm_pair) >> 20) / DIFF_DIVISOR`, `DIFF_DIVISOR` 50, `d = (scale * (x_hi - x_lo)) >> 20` per substance, composition only: 20_971 each way between pure air and pure steam (41_943 at 2 `FRAC_ONE`), 10_485 beside a half-full pile (`min(Q)`), 5242 at permeability `FRAC_ONE / 2`; side by side gases end near halves | `gas_diffusion_quanta`, `gas_diffusion_rate`, `gas_diffusion_min_q`, `gas_diffusion_scales_with_permeability`, `gas_diffusion` | pinned |
| 6.5.5 / gas 9.1 rule 4 | no cap and no float-era constant: the pass holds exactly `DIFF_DIVISOR`, `PORE_SHIFT`, `EQUALISE_SHIFT` | `gas_no_cap_at_tick_dt` | pinned |
| 6.5.5 | pairs once: right and down from an active cell, left and up when that neighbour's chunk sleeps; a pair across a chunk border diffuses once whichever side sleeps; a sky cell diffuses like any other | `gas_diffusion_cross_sleeping_pair`, `gas_sky_takes_parcel` | pinned |
| 6.5.5 / R3 | no churn threshold: a trace of 105 quanta spreads two quanta at a time until the sides differ by under 51 quanta (78 / 27) | `gas_trace_diffuses` | pinned |
| 6.5.5 / 13.3 / gas 9.1 rule 6 | a full cell of steam spreading through a 16x16 air field for 300 ticks: the steam total stays exactly `FRAC_ONE`, air exactly 256 `FRAC_ONE`, the energy exactly its initial value, no amount negative | `gas_trace_loss_bounded` | pinned |
| 6.5.6 / gas 9.1 rule 9 | no flux enters a closed cell; a closed cell converts its gas into one `KIND_GAS` request per portion with that portion's quantity and its R2 energy share from the cell as it then is, the quantity removed and the cell compacted; a closed cell without gas raises no request; the requests are in canonical order | `gas_trapped`, `gas_trapped_mixture`, `gas_closed_cell_takes_nothing`, `advection_stops_at_wall_closed_and_sealed_pile` | pinned |
| 6.5.6 | the request carries the cell, substance, kind, amount and energy | `gas_trapped`, `gas_trapped_mixture` | pinned |
| 6.5.6 | free-surface handoff (solver gas particles become atmosphere quantity) | merge readback is plan 2 | deferred (plan 2) |
| 6.5.6 | a trapped pocket keeps its volume (solver incompressibility) | solver behaviour, plan 2 integration (13.2) | deferred (plan 2) |
| 6.5.7 / gas 9.1 rule 7 | the sky reset rewrites a listed cell to air `FRAC_ONE` at exactly 1378 and books the difference per portion: a positive net left with its R2 energy share, a negative net entered with `ambient_energy_of`, a missing air portion `FRAC_ONE` entered; a quiet cell books nothing and marks nothing | `gas_sky_reset_and_ledger`, `gas_sky_takes_parcel` (air 1_026_860 left, 1_027_605 entered) | pinned |
| 6.5.7 / gas 9.1 rule 7 | the residual `e_before - e_after - e_left + e_entered` is booked as energy left or entered, so `energy_net()` equals the cell's energy before minus after (2 `FRAC_ONE` of air at 2760: 1379 by the fine chain plus a residual 3; a cold surplus separates the share from the residual); an energy-only change marks the cell | `gas_sky_reset_exact`, `gas_sky_reset_books_cooling` | pinned |
| 6.5.7 | a parcel reaching a sky cell on the top row leaves: the exchange into the sky happens, the walk ends, the reset books it, no index goes out of range | `gas_sky_takes_parcel`, `advection_enters_sky_and_stops` | pinned |
| 6.5.7 / liquids 7.4 step 3 (ruling R76) | the sky is the world's boundary for the liquid solver's matter too: a merge slot or overflow entry of a sky cell (liquid, a bubble, sediment) enters nothing, is booked in the bridge ledger's `sky_out` and `sky_energy_out` and removed from the solver at the tick's apply, a key the merge reports in two or in three places (a slot and one or two overflow entries) leaving whole, each remove with the key's whole amount in the cell as its total; the cell's escaped gas is credited as in any cell and the sky reset books it; a sky cell joins no displacement blob and stays an exit; liquid thrown into the sky row is gone from the world and the solver at the next hash point, and the identity closes with the bridge's sky term at every tick; a spigot left on for 72 ticks sends nothing to the sky under ruling R78's merge, which its test pins (the term is 0 at each of its ticks) | `bridge_build_sky_slot_leaves_the_world`, `bridge_build_sky_cell_every_kind_leaves`, `bridge_build_sky_key_in_several_places_leaves_whole`, `bridge_build_sky_cell_is_not_displaced`, `tick_liquid_thrown_into_sky_leaves`, `inputs_spigot_held_on_in_the_cauldron` (`test_liquid_bridge.gd`, `test_liquid_inputs.gd`) | pinned |
| 6.5.7 / liquids 7.4 step 3 (ruling R76) | a sky cell's fifth key that the merge reports in two overflow entries and in no slot leaves whole: both removes carry the entries' sum as their total, 393_216 for entries of 131_072 and 262_144, and no particle is left | `bridge_build_sky_fifth_key_in_two_entries_leaves_whole` (`test_liquid_bridge.gd`) | pinned |
| 6.5.7 / liquids 7.3 and 7.4 step 3 (ruling R82) | liquid painted into a sky cell stays an input and the sky's law takes it a tick later: water of a cell painted on the sky cell (1, 0), over the wall's top, at tick 0 is logged with the amount entered and booked as paint and as handed, its request spawns at the apply (one particle at the hashed place, halved by the boundary's split) and stands in the solver in that cell through the tick's substeps, the cell itself unchanged; tick 1's build books all of it out by the sky, amount and energy, and the apply sends its remove, after which the world and the solver hold no water; the books hold at the three hash points | `inputs_liquid_paint_into_sky_cell_leaves` (`test_liquid_inputs.gd`) | pinned |
| 6.5.8 | order: snapshot, links, advection, diffusion, trapping, refresh, pooling, sky reset, refresh, the canonical sort (tick 1 of the pile column and the sky parcel's bookings follow from it) | `gas_steam_emerges_through_pile`, `gas_sky_takes_parcel`, `gas_trapped_mixture` | pinned |
| 6.5.8 | no flux crosses a wall | `gas_walls_block` | pinned |
| 6.5.8 / P5 | marks: a quiet field marks nothing; links, advection and diffusion mark both cells of a move; pooling and the sky reset mark every change; a move under the link floor marks nothing | `gas_marking`, `gas_link_floor`, `advection_hot_air_convects`, `advection_crosses_into_sleeping_chunk`, `gas_sealed_pile_holds_pressure`, `gas_sky_reset_books_cooling` | pinned |
| 6.5.8 | one gas portion per substance (merge by key) | `world_add_merges_same_key`, `gas_sky_reset_and_ledger` (count 1) | pinned |
| 6.5.8 / 6.7 | the gas pass has no RNG: the same inputs give the same arrays | `tick_deterministic`, `tick_hash_repeats` | pinned |
| 6.5 / gas 9.1 rule 12 / T2 | conservation to the quantum over 100 ticks of the vessel with a steam puff: `total(after) == total(before) - Σ net(sub)` per substance and likewise for energy; every quantum of the puff booked as left | `gas_tick_conserves_quanta`, `tick_conserves_through_sky` | pinned |

## 6.7 Chunk sleeping (`test_chunk_sleep.gd`, `test_heat_pass.gd`, `test_cell_tick.gd`)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 6.7 | chunks are 8x8 cells, 12x9 at 96x72, by integer division; `chunk_of` is valid for every cell including partial chunks | `sleep_chunk_mapping`, `sleep_partial_chunks` | pinned |
| 6.7 / P5 | a portion move marks the chunk changed (powder, gas); so does a carry change | `powder_marks_changed_chunks`, `gas_marking`, `powder_slow_sink_stays_awake`, `advection_refused_by_full_cell` | pinned |
| 6.7 / R5 | an energy change of any size marks the cell changed (no `TEMP_MARK_EPS`); a flux that floors to 0 does not | `heat_marks_changed` | pinned |
| 6.7 | a mask change marks the chunk | nothing in a plan-1 tick changes the mask (bodies and the obstacle mask are plans 2 and 3) | deferred (plan 3) |
| 6.7 | at tick start a chunk is active when it or any of its 8 neighbours changed; `changed` is cleared; `heat_active` is left alone | `sleep_wake_neighbours`, `sleep_partial_chunks`, `sleep_starts_awake_and_mark_all` | pinned |
| 6.7 | a new tracker starts awake (all three flags set); `mark_all` sets all three | `sleep_starts_awake_and_mark_all` | pinned |
| 6.7 | chunks holding stamped bodies or solver-owned portions count as changed; chemistry, handoffs and eviction visit active chunks only | plans 2 and 3 | deferred (plan 2) |
| 6.7 | powder and gas visit active chunks only | `powder_sleeps`, `gas_sleeps` | pinned |
| 6.7 / 10.3 | a settled scene sleeps: a 4x4 sand block dropped in a sealed 32x32 air world comes to rest (tick 8) and every chunk is asleep within `SLEEP_WINDOW` 30 ticks of rest (measured 18 after: the heat tail of exact sleeping, where the float slept 1 after), staying asleep after, the sand 16 `FRAC_ONE` exactly | `tick_settled_pile_sleeps` | pinned |
| 6.7 / R5 | there is no `HEAT_EPS`: a chunk is heat-active for the next tick exactly when a pair in it moved a quantum (16 energy quanta apart sleeps, 17 keeps awake) | `heat_activity`, `heat_eps_threshold`, `heat_air_pair_below_floor`, `heat_air_pair_above_floor` | pinned |
| 6.7 | the heat pass visits chunks that hold a changing burner cell: the burner keeps its chunk heat-active exactly while it changes the cell's energy | `heat_burner_keeps_chunk_awake` | pinned |
| 6.7 | the heat pass also visits transport-active chunks (`active` set, `heat_active` clear) | `heat_visits_transport_active` | pinned |
| 6.7 | a pair that cannot conduct (conductivity 0 on either side) does not keep a chunk heat-active | `heat_nonconducting_pair_sleeps` | pinned |
| 6.7 / P5 | exact heat sleeping: once the pair's flux floors to 0 both chunks sleep, and a tick with every chunk forced awake changes nothing either | `heat_exact_sleeping` | pinned |
| 6.7 / P2 | no `RandomNumberGenerator`; `run_seed` is carried unread for `FixedMath.hash32` and seeds give equal hashes | `tick_seed_inert`, `tick_run_seed_kept`, `guard_no_floats_in_update_path` | pinned |
| 6.7 / 13.1 | the same state and inputs give identical arrays and hashes after 100 ticks | `tick_deterministic`, `tick_hash_repeats` | pinned |
| 6.7 / liquids 7.4 step 2 | an escaped portion the bridge's build credits to a cell marks the cell's chunk by the credit itself, whatever its energy: five quanta of steam at energy 0 in a cell with no liquid change neither figure the build's comparison reads, and the chunk is marked | `bridge_build_marks_escaped_gas_of_no_energy` (`test_liquid_bridge.gd`) | pinned |

## 13.3 Scenario invariants at unit scale (`test_cell_tick.gd`)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 13.3 / T2 | amount per substance and total energy change only by booked sources and sinks, exactly: over 300 ticks of a sealed 16x16 mixed scene every substance's amount and the energy equal their start plus the spawn requests credited back, and with the burner on for 100 ticks plus the heat ledger (the `_books_hold` identities; the run's energy totals, 419_187_751 and 866_770_426 quanta at e5245dc, are measured, not asserted) | `tick_conserves_matter_and_energy` | pinned |
| 13.3 / 6.5.7 / T2 | with the sky open, what the world loses is what the ledger books, to the quantum: the vessel full of air with a steam puff at 423 K, 100 ticks, every substance and the energy; at least nine tenths of the steam left (measured all of it) | `tick_conserves_through_sky` | pinned |
| 13.3 / T2 / P1 | the full tick with inputs: 100 ticks of pour plus puff with the burner on, `total(after) == total(before) + Σ inputs - Σ gas.ledger.net(sub) - Σ spawned` per substance and the energy likewise with the inputs' energies, the heat ledgers and the gas ledger | `tick_conserves_exactly` | pinned |
| 13.3 / 6.5 | the thin-pour gate: 475 cells of sand painted as 57 3x3 blobs over the vessel floor, each filled cell keeping its pore gas; the slab is at rest from the first tick with no powder change (measured tick 2) and every chunk is asleep within `SLEEP_WINDOW` 30 ticks of rest (measured 2 after), staying asleep to rest + 80, the sand unchanged; the gas microseconds are printed, not asserted | `tick_thin_pour_sleeps` | pinned |
| 13.3 / 6.5 | the steam-puff gate: steam `FRAC_ONE` queued as a gas event for tick 0 at (48, 50) of the vessel full of air rises and leaves through the sky before tick 60 (measured 12) and every chunk is asleep within `SLEEP_WINDOW` 30 ticks of leaving (measured 3 after), staying asleep to leave + 80 | `tick_steam_puff_sleeps` | pinned |
| 13.3 / 6.1 | the displacement law at scene scale: a 4x4 block dropped in a sealed 32x32 air world sleeps within the window, each filled cell keeping `R_MIN_Q` of pore gas at its pressure | `tick_settled_pile_sleeps`, `powder_fill_keeps_pore_gas` | pinned |
| 13.3 / 10.3 | the gas timing gates (gas design section 6) and the exact design's G5 throughput gate: idle under 1 ms per tick, the thin pour and the steam puff under 8 ms of gas pass per tick beyond the build tick, tick-1 gas within 1.2 times the float baselines 9.2 and 13.4 ms; last measured 2026-10-27: idle PASS (whole tick max 0.571 ms), pour FAIL (13.521 ms at tick 1 with 30 active chunks; throughput FAIL against 11.04), puff FAIL (41.020 ms at tick 1 with 43; throughput FAIL against 16.08); the 8 ms gate accepted as-is by the user on 2026-10-20 and the G5 miss on 2026-11-02 (exact design section 10); both lines stay FAIL as the record | `tests/perf/gas_probe.gd` (one PASS or FAIL line per gate; not a unit test) | probe (perf) |
| 13.3 | the 96x72 scenarios (boiling pot, lead ball, plank, jet, poured sand, the perf gate) | `tests/gameplay`, plans 2 to 4 | deferred (plan 2) |
| liquids 9 scenario 2 (rulings R89 and R93) | water laid unevenly on mercury settles and rests layered: a layer of 6 eighths of row 8 laid as whole cells from the left moves (a particle has a velocity at 26 hash points, 58 at the most) and is asleep from tick 38, with no column holding water under mercury, no cell holding both, the interface between rows 8 and 9 in each of the seven columns, the books and the mirror law at each of 60 ticks, no particle in a wall cell, the hash pinned by replay; a level laid row stays at rest with no particle ever moving, asleep from tick 13; the scenario as poured is unmet, and unevenly laid layers of 2 and 4 eighths do not rest (`tests/perf/liquids/poured_pools/`) | `scenario_2_water_laid_on_mercury`, `layered_pool_at_rest_stays_at_rest` (`test_liquid_scenarios.gd`) | pinned |

## 7.1 Energy accounting (`test_cell_world.gd`)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 7.1 / exact 4.3 | `C = Σ (mass * heat_capacity_q) >> 20` per portion plus the wall material at amount 1: sand `FRAC_ONE` 524_287, air 301, a mixed cell 524_588, an iron wall 907_749; no minimum: an empty open cell and a trace that floors to nothing read 0 | `world_thermal_mass`, `world_thermal_mass_raw`, `world_wall_thermal_mass` | pinned |
| 7.1 / exact 4.3 | energy is the state; temperature `(E << 22) / C` is derived: air at ambient 1378 reads 19_201_830 (292.9967 degrees), water 4_800_512 reads exactly 19_202_048; an empty cell has no temperature and `reset_energy_ambient` writes it 0 | `world_ambient_air`, `world_ambient_water`, `world_empty_cell_no_temperature`, `heat_void_neighbour` | pinned |
| 7.1 / exact 4.3 | the fine chain `(amt * density_q * heat_capacity_q) >> 30`: water `FRAC_ONE` 2^30, air 309_165 (coarse 301), sand 536_870_400, an iron wall 929_535_382; summed per portion; a cell of air at 1378 moving half carries 688 | `world_thermal_mass_fine` | pinned |
| 7.1 / R2 | moving mass carries `mul_div(E, s, C_fine)` with the fine thermal masses, everything when `s` covers the cell, the remainder staying with the source; a swap takes both shares from the pre-swap state | `world_move_carries_energy_share`, `world_move_all_carries_all`, `world_move_remainder_stays`, `world_move_carries_energy`, `powder_swap_compacts` | pinned |
| 7.1 / exact 4.3 | `energy_share` on a cell whose fine thermal mass is 0 returns 0; a trace whose coarse chain floors to 0 still has a fine thermal mass and carries energy by the floor over it | `world_energy_share_zero_mass`, `world_subfloor_first_mass` | pinned |
| 7.1 / exact 4.3 | `ambient_energy_of(amt, sub)` is the fine proportion of a full cell's creation figure: a full cell of air exactly 1378 (not the fine chain's 1382), 100_000 quanta 131 (not the coarse 128), a full cell of water 4_800_512, the empty id 0 | `world_ambient_energy_of`, `pooling_sky_entered_energy`, `pooling_sky_deficit_draws_ambient`, `tick_powder_input_law`, `tick_gas_input_law` | pinned |
| 7.1 | an empty open cell holds no energy; the first mass brings its energy; a same-temperature arrival sums energies exactly and the derived temperature is the chain's floor | `world_move_carries_energy`, `world_subfloor_first_mass`, `world_subfloor_same_temperature` | pinned |
| 7.1 | amount-weighted conductivity: sand `FRAC_ONE / 2` with air `FRAC_ONE` gives 118_838, not the plain mean | `world_conductivity_amount_weighted`, `world_thermal_mass` | pinned |
| 7.1 | stamp-in energy from the carriers | stamp-in is plan 2 and the body design (8.2, 9.2) | deferred (plan 2) |

## 7.2 Conduction (`test_heat_pass.gd`)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 7.2 / exact 5.3 | the chain from the snapshot with the hotter cell first: sand 373 / 293 moves `q = (31_457 * 5_242_882) >> 22 = 39_321`, the sum unchanged; water 303 / 293 moves 9830 | `heat_conserves_energy`, `heat_water_pair_one_tick` | pinned |
| 7.2 | `k = min(k_c, k_n) / TICK_HZ` over amount-weighted conductivities, walls using their material (an iron wall beside sand conducts at sand's 31_457, not iron's) | `heat_wall_conducts`, `world_conductivity_amount_weighted` | pinned |
| 7.2 / exact 5.3 | the clamp `mul_div(cap_h, cap_c, 4 * (cap_h + cap_c))` is a quarter of the equalising rate: iron 373 / 273 moves 177_293 with `4 * q` at most the equalising 709_178 | `heat_clamp` | pinned |
| 7.2 / exact 5.3 | no overshoot against near-massless air from one neighbour (the air at 537 degrees stays below the sand) and from four listed from one snapshot (1269 K, below every neighbour); the integer inequality for the extreme masses, an iron wall at 1000 degrees beside air | `heat_no_overshoot`, `heat_four_neighbours_no_overshoot`, `heat_clamp_never_overshoots` | pinned |
| 7.2 / exact 4.3 | a cell with thermal mass 0 takes part in no exchange: the void stays at 0 energy, its hot neighbour keeps every quantum, nothing is booked | `heat_void_neighbour`, `heat_zero_mass_pair` | pinned |
| 7.2 / D1 | the pair is oriented from the hotter cell whichever index it has: the mirrored fixture gives the mirrored energies | `heat_orientation_mirrored` | pinned |
| 7.2 / R1 | the floor: an air pair about a degree apart moves nothing (q floors to 0), two degrees apart one quantum | `heat_air_pair_below_floor`, `heat_air_pair_above_floor`, `heat_eps_threshold` | pinned |
| 7.2 | `substeps` (default 1) divides the tick's time: the rate is `min(cond) / (TICK_HZ * substeps)` with the clamp per cycle; water 303 / 293 at two substeps moves 4915 then 4620 (9535, below the single-substep 9830), a clamp-limited air pair moves at least as much; four substeps of iron close more of the gap | `heat_substeps_two`, `heat_substeps` | pinned |
| 7.2 / 6.7 | a pair across a sleeping chunk border is exchanged exactly once whichever side sleeps; both asleep, nothing | `heat_cross_chunk_once` | pinned |
| 7.2 / exact 4.4 / T3 | the energy range: an iron wall at the 10,000-degree ceiling holds 141_835_781 quanta (under the cell ceiling of 2^31) and conducts beside ambient air without wrap | `heat_range_iron_ceiling` | pinned |

## 7.3 Sources and boundary (`test_heat_pass.gd`, `test_vessel.gd`, `test_cell_tick.gd`)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 7.3 / exact 4.5 | the burner is a temperature source: while on, each burner cell is set to `energy_at(cap, burner_temperature_q)` after conduction (an iron wall to 11_346_862, 7_191_074 booked in), a second tick books 0, off leaves the energy | `heat_burner_source`, `heat_burner` | pinned |
| 7.3 | `burner_temperature_q` is the dial: 400 degrees sets 5_673_431, 800 degrees 11_346_862 | `heat_burner_dial` | pinned |
| 7.3 / exact 4.5 | the burner is bounded: over 200 ticks no cell's temperature exceeds the burner's, and the ledger equality holds every tick | `heat_burner_bounded` | pinned |
| 7.3 / P1 | the burner switch is a tick input event: a burner event for tick 3 changes nothing before it, from tick 3 the ledger books and the log holds the event | `tick_burner_input_law` | pinned |
| 7.3 | reactions pay `burned_mass * energy_density` | chemistry is plan 2 | deferred (plan 2) |
| 7.3 | boundary cells (edge walls except burner cells, and sky cells) relax toward `e_ambient(cap)` by a floored tenth of the difference (`BOUNDARY_DIVISOR` 10): iron at 373 loses 113_468; the difference is formed from the larger side (a cell 10 quanta above loses 1, 10 below gains 1, 5 above moves 0, at ambient nothing) and never crosses ambient | `heat_boundary`, `heat_boundary_rate_clamps`, `vessel_burner_not_boundary` | pinned |
| 7.3 / T2 | the boundary books what it moves: 16_384 out of a water cell at 303, 16_384 into one at 283; the total ledger equality `after == before + burner in - out + boundary in - out` holds every tick of a 16x16 scene with the burner on | `heat_boundary_ledger`, `heat_total_ledger_equality` | pinned |
| 7.3 | with the vessel's own lists a burner cell is a source, not a sink: it holds 11_346_862 after 40 ticks, where forced into the boundary list it is relaxed by 719_107 every tick | `heat_burner_not_relaxed` | pinned |

## 10.2 Worker tick order, synchronous (`test_cell_tick.gd`)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 10.2 / P1 | plan-1 order: `begin_tick`, this tick's input events, sleep flags, heat, powder, gas; the manual sequence reproduces `run_tick`, another order does not | `tick_order`, `tick_inputs_at_boundary` | pinned |
| 10.2 / P4 | `run_tick` is synchronous: one call moves matter and reports | `tick_runs` | pinned |
| 10.2 | `timings_us` has `sleep`, `heat`, `powder`, `gas`, `total` as integer microseconds, none negative, total at least the sum of the passes | `tick_runs`, `tick_timings_keys` | pinned |
| 10.2 | messages report spawn requests with no solver to take them | `tick_messages` | pinned |
| 10.2 | messages report portion overflows of the tick | `tick_reports_overflow` | pinned |
| 10.2 | `tick_index` increments once per tick | `tick_runs`, `tick_run_seed_kept` | pinned |
| 10.2 | steps 1 build, 2 eviction, 4 chemistry, 7 handoffs, 9 edit buffer / spawn list / body writes / snapshot; edits apply one tick later | plans 2 to 4 | deferred (plan 2) |

## 11.1 Composition (`test_cell_renderer.gd`)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 11.1 | R is the largest powder portion at or above `RENDER_SOLID_Q` = `FRAC_ONE / 4` (262_143 draws empty, 262_144 draws), walls the wall material | `renderer_encode`, `renderer_encode_thresholds` | pinned |
| 11.1 | G bit 0 partial below `PARTIAL_BELOW_Q` = 3 `FRAC_ONE / 4` (`FRAC_ONE / 2` and `/ 4` partial, 3 `/ 4` and `FRAC_ONE` full); G bit 1 wall | `renderer_encode`, `renderer_encode_thresholds` | pinned |
| 11.1 | B is the dominant non-air gas id (air never, the larger of two non-air gases) | `renderer_encode`, `renderer_encode_thresholds` | pinned |
| 11.1 | A is that gas's quantity over two cells as a byte, `min(255, q * 255 / (2 * FRAC_ONE))` (`FRAC_ONE` gives 127, 838_860 gives 101, 3 `FRAC_ONE` clamps to 255) | `renderer_encode`, `renderer_encode_thresholds` | pinned |
| 11.1 | palette 256x2 RGBA8 from the registry colours: row 0 full tone, row 1 darkened by `PARTIAL_DARKEN`, alpha forced to 1, id 0 transparent; compared as the stored bytes | `renderer_palette`, `renderer_palette_tone` | pinned |
| 11.1 | the renderer sizes to `W * CELL_PX` x `H * CELL_PX`, binds the composition shader with the layer textures, and `update_cells` re-encodes the layer each tick and writes the temperature texture from `temperature_q` as float32 degrees less 273 (the display boundary) | `renderer_setup_and_overlay` | pinned |
| 11.1 | the temperature overlay is drawn when toggled: `heat_overlay` sets the shader uniform | `renderer_setup_and_overlay` | pinned |
| 11.1 | liquid layer (per frame) and body layer (coverage at least `BODY_SOLID_Q`) | plans 2 and 3 | deferred (plan 2) |
| 11.1 | the shader draws per cell in order body, powder, liquid (partial below density 0.75), gas tint by quantity, else background, one flat colour per cell | GPU only, no rendering device in the headless runner | manual (13.4) |
| 11.1 / 15 | CPU image building in `src/rendering/` is removed | removals are section 15, plan 4 | deferred (plan 4) |

## 11.2 Inspector (`test_cell_inspector.gd`)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 11.2 | `describe` prints coordinates, mask name (open, wall, sky), chunk state (active, asleep) | `inspector_describe`, `inspector_wall_material_and_mask_names` | pinned |
| 11.2 | `describe` prints temperature (`temperature_q` over `TEMP_ONE`, absolute), room and gas pressure (`P` from the field's chain, quantity over `capacity_of`), converting to float for display only | `inspector_describe`, `inspector_pressure_line` | pinned |
| 11.2 | a wall cell prints its material line `wall material Iron` | `inspector_wall_material_and_mask_names` | pinned |
| 11.2 | one line per portion with substance, amount (quanta over `FRAC_ONE`) and owner word; body portions name the body | `inspector_describe`, `inspector_owner_names` | pinned |
| 11.2 | a dissolved portion carries the `dissolved in slot N` suffix | `inspector_dissolved_suffix` | pinned |
| 11.2 | `pinned_cell` starts at -1, is kept across `show_cell` calls (the pinned cell stays on screen) and is cleared to -1 | `inspector_pinned_cell` | pinned |
| 11.2 | liquid velocity; body portions name the body cell; the panel reads the snapshot and refreshes at the tick; clicking pins | velocity readback is plan 2, body cells the body design, the snapshot plan 4; the pin key is scene input (`cells_sandbox.gd`) | deferred (plan 2) |

# Part B: the exact arithmetic design

## 4.1 Scales (`test_fixed_math.gd`, `test_cell_world.gd`)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 4.1 | `FRAC_ONE` 2^20, `ENERGY_ONE` 2^14, `TEMP_ONE` 2^16, `POS_ONE` 2^16, `TURN_ONE` 2^16, `TICK_HZ` 10; a ratio in parts per million converts by `floor(ppm * FRAC_ONE / 10^6)` | `fixed_math_scales`, `fixed_math_from_ppm` | pinned |
| 4.1 | every state quantity is an integer count of quanta in a `PackedInt64Array` (amounts, energy, carries, coverage); no temperature array | `world_arrays_sized`, `world_array_sizes`, `guard_no_floats_in_update_path` (no `PackedFloat32Array` in the update path) | pinned |
| 4.1 | mass, thermal mass and temperature are derived, never state, by the chains of 4.3; a pass computes them once into scratch from the snapshot | `world_thermal_mass`, `world_ambient_air`, `heat_four_neighbours_no_overshoot` (four pairs from one snapshot), `tick_scratch_sized_once` | pinned |
| 4.1 | the amount scale: a millionth of a cell is a quantum; a single quantum of gas survives and moves | `gas_keeps_trace`, `pooling_trace_is_not_smeared_to_dust`, `world_compact_drops_zero_only` | pinned |
| 4.1 | the energy scale's small side: one energy quantum is a fifth of a degree for a full cell of air and air-to-air conduction floors to nothing below about two degrees | `heat_air_pair_below_floor`, `heat_air_pair_above_floor`, `gas_pooling_levels_in_one_tick` (one quantum is 1.7 degrees at thermal mass 37) | pinned |
| 4.1 | the carries accumulate speed at the `POS_ONE` scale: `(f * POS_ONE) >> 20` per substep | `powder_sinking_pacing`, `advection_half_lift_five_cells`, `advection_near_full_lift_nine_cells` | pinned |

## 4.2 Absolute temperature (`test_cell_world.gd`, `test_substance_data.gd`)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 4.2 | `T_AMBIENT_Q` = 293 degrees absolute; no `T_ZERO` anywhere; every state quantity non-negative so no division sees a negative operand | `world_constants`, `gas_no_cap_at_tick_dt`, `heat_range_iron_ceiling` (energies stay non-negative), `heat_orientation_mirrored` | pinned |
| 4.2 | substance thresholds in data are millidegrees absolute, a negative value meaning no threshold | `substance_integer_fields`, `substance_defaults_integer` | pinned |
| 4.2 | the gas law's relative temperature is `tau`, the ambient energy ratio of 4.3 | `field_tau_ambient_exact`, `field_tau_hot` | pinned |
| 4.2 | the display converts to Celsius at its boundary (the renderer's texture, the inspector's absolute degrees) | `renderer_setup_and_overlay`, `inspector_pressure_line` | pinned |

## 4.3 Derived chains (`test_cell_world.gd`, `test_gas_field.gd`, `test_heat_pass.gd`)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 4.3 | the coarse chain: `mass = (amount * density_q) >> 20`, `cap = Σ (mass * heat_capacity_q) >> 20` per portion plus the wall term, `temp = (energy << 22) / cap`; air at ambient 1258 / 301 / 1378 / 19_201_830; water 1_048_576 / 4_800_512 / 19_202_048; an iron wall 907_749 / 4_155_788 | `world_ambient_air`, `world_ambient_water`, `world_wall_thermal_mass`, `world_thermal_mass` | pinned |
| 4.3 | the floor is per portion, so a cell's thermal mass is the sum of its portions' and the density index floors per portion too | `world_thermal_mass_raw`, `field_density_index` | pinned |
| 4.3 | `energy_at(cap, t) = (cap * t) >> 22` and `e_ambient(cap) = (cap * T_AMBIENT_Q) >> 22`; `set_ambient` writes the creation figure | `world_ambient_air`, `heat_burner_source`, `world_move_carries_energy` | pinned |
| 4.3 | the fine chain `(amt * density_q * heat_capacity_q) >> 30` and `energy_share` over it; `ambient_energy_of` as the fine proportion of the creation figure | `world_thermal_mass_fine`, `world_move_carries_energy_share`, `world_ambient_energy_of`, `pooling_energy_follows_mass` | pinned |
| 4.3 | the fine chain's triple product stays in 64 bits on two data bounds: `density_ppm * heat_capacity_ppm` below 3_906_250_000 for a gas (2048 cells, 2^31 quanta, against a product under 2^32) and below 4_000_000_000_000 for room-taking matter (two cells against 2^42); the registry inside (highest 1_000_000_000 and 2_650_000_000_000) and a fits-and-rejects pair on each bound (62_499 by 62_500 against 62_500 by 62_500 ppm; 1_999_999 by 2_000_000 against 2_000_000 by 2_000_000) | `substance_energy_ceiling` | pinned |
| 4.3 | a cell with thermal mass 0 holds no energy and has no temperature; no exchange involves it; the first matter brings its energy | `world_empty_cell_no_temperature`, `world_energy_share_zero_mass`, `heat_zero_mass_pair`, `heat_void_neighbour`, `world_subfloor_first_mass` | pinned |
| 4.3 | `tau` is ambient energy over actual: exactly `FRAC_ONE` for a cell created at ambient, `FRAC_ONE / 2` at twice its energy, `FRAC_ONE` when the thermal mass or energy is 0; capacity, pressure and the density index derive from it | `field_tau_ambient_exact`, `field_tau_hot`, `field_capacity_floor`, `gas_field_numbers`, `gas_pressure_definition` | pinned |
| 4.3 | every law's chain is written in the code comment and the test derives its quanta from it (the chain wins over a plan anchor) | every law test above; `powder_sinking_pacing` and `advection_near_full_lift_nine_cells` record corrected anchors | pinned |

## 4.4 Range table (`test_cell_world.gd`, `test_heat_pass.gd`, `test_substance_data.gd`, `test_gas_field.gd`)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 4.4 / T3 | room-taking amount and atmosphere gas: 2048 cells of gas in one cell sum without wrap and its thermal mass follows the chain's order (618_331, not 2048 * 301) | `world_range_amount` | pinned |
| 4.4 / T3 | energy and temperature: an iron wall at the 10,000-degree ceiling (141_835_781 quanta) conducts without wrap; the data rule keeps every substance under the cell ceiling and rejects one that is not | `heat_range_iron_ceiling`, `substance_energy_ceiling` | pinned |
| 4.4 / T3 | thermal mass: the densest cell's thermal mass stays far inside the range (2048 cells of air 618_331, an iron wall 907_749) and `e_ambient` of it inside the energy range | `world_range_amount`, `world_wall_thermal_mass` | pinned |
| 4.4 / T3 | `tau`: a cell of water at one energy quantum has tau 5_033_701_670_912 without wrap and its capacity and density products stay under 2^63 (the bound 2^43 is reached only below 3.5e-5 degrees) | `field_tau_range` | pinned |
| 4.4 / T3 | position: the carries stay within two `POS_ONE` (a carry below `POS_ONE` plus one increment) and the remainders are pinned | `powder_sinking_pacing`, `advection_near_full_lift_nine_cells`, `advection_carry_accumulates` | pinned |
| 4.4 / T3 | world totals: 64-bit sums over the 96x72 vessel close to the quantum | `tick_conserves_exactly`, `gas_tick_conserves_quanta` | pinned |
| 4.4 | the 64-bit products inside the chains stay under 2^63 at the maxima (the links' `dp` times the harmonic capacity, the pool's `deficit * moved`, the shares' `amount * q`) | `gas_link_quanta`, `pooling_sealed_conserves_exactly`, `field_tau_range`; the bounds are stated in each function's comment | pinned |
| 4.4 / liquids 4 and 5 (rulings R75 and R78) | a particle's amount stays in its range, 1 to `FRAC_ONE` with 0 dead (a particle never holds more than a cell): `LiquidState` asserts the range where an amount is stored, `set_particle` and `append_particle`. The tick boundary's merge mends particles up to the spawn amount: it takes only a pair whose summed amount does not exceed `SPAWN_AMOUNT_Q` = `FRAC_ONE / 8`, the lowest index that has such a partner with its lowest-index such partner, exactly `SPAWN_AMOUNT_Q` merging and `SPAWN_AMOUNT_Q + 1` not, an index too large for any partner passed over, and a cell with no such pair stays as it is (seventeen of 65_537; seventeen of 65_536 merge once). The consequence: a cell holding at most a cell of one key ends the boundary with at most 16 particles (32 of 32_768 end as five of 131_072, one of 65_536 and ten of 32_768, every word derived; seventeen summing to a cell merge once), the least matter of one key that keeps seventeen is 1_114_128, above a cell, and a cell of three keys may keep seventeen within a cell; no half arrives from a neighbour, a split's half staying in its particle's cell (ruling R91: 8192 forward on the drawn axis where that is inside the cell and 8192 back where it is not, at 57_343 and 57_344 of the cell; beside a full neighbour a cell of 510_000 quanta whose merge left 16 ends the stage with 16 and 510_000). A spigot left on holds no particle above `FRAC_ONE` at any hash point | `merge_mends_up_to_spawn_amount`, `merge_no_pair_within_spawn_amount_changes_nothing`, `merge_cell_of_a_cell_ends_with_sixteen`, `merge_count_a_neighbours_half_stays_in_its_cell`, `split_half_stays_in_its_cell`, `merge_above_merges_lowest_pair`, `particle_amount_range_guard`, `inputs_spigot_held_on_in_the_cauldron` (`test_liquid_boundary.gd`, `test_liquid_inputs.gd`) | pinned |
| 4.4 / liquids 4 and 7.3 (ruling R79) | a spawn request above a cell enters as particles within a cell: a request of amount A is n = `(A + FRAC_ONE - 1) / FRAC_ONE` particles, its amount and its energy each divided in n equal parts with the odd quanta one each to the lowest ranks (1_048_577 at 1382 as 524_289 and 524_288 at 691; 2_097_152 at 2764 as two of 1_048_576 at 1382; 2_097_154 at 2765 as 699_052, 699_051, 699_051 at 922, 922, 921), each part at the next rank of its cell for its hashed position, a later request of the cell after the parts, exactly `FRAC_ONE` one particle as before, the parts summing to the request; the expansion `LiqSpawn.expand` is a pure function of the request list (the list unchanged, one entry per particle with its rank; 2^31 - 1 quanta as 2048 entries); through the tick the gas pass's trap of 1_048_577 and of 2_097_152 of air raises nothing, spawns the parts and the books hold at the three hash points | `spawn_request_above_cell_enters_as_parts`, `spawn_expand_parts_law`, `bridge_apply_request_above_cell_enters_as_parts`, `spawn_positions_hashed` (`test_liquid_boundary.gd`, `test_liquid_bridge.gd`) | pinned |
| 4.4 | position, angle and the particle and body ranges | the particle and body designs (9.2, 9.3) | deferred (body design) |

## 4.5 Substance data (`test_substance_data.gd`, `test_cell_props.gd`)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 4.5 | every field the simulator reads is an integer export in a declared unit (ppm, millidegrees absolute, thousandths); the converted data reads back; the defaults are the old ones in the new units | `substance_integer_fields`, `substance_defaults_integer` | pinned |
| 4.5 | load conversion `floor(ppm * FRAC_ONE / 10^6)` into `CellProps`, integer arithmetic only, every column one entry per id | `fixed_math_from_ppm`, `props_quanta_arrays`, `props_from_substances_quanta`, `props_from_substances` | pinned |
| 4.5 | the ceiling rule over the registry, enforced on data: fits and rejects; mercury and iron filings at the values the rule required; the fine chain's product bounds of 4.3 as a second clause of the same test, every listed resource loading | `substance_energy_ceiling`, `substance_integer_fields` | pinned |
| 4.5 | the legacy simulation reads the float getters and keeps working; the threshold sentinel is equivalent (air's -300 C is "no threshold") | `substance_legacy_getters`, `substance_integer_fields` | pinned |
| 4.5 | visual fields stay float and the renderer owns them | `renderer_palette`, `renderer_palette_tone` | pinned |
| 4.5 | `burn_products[].ratio` stays float until the chemistry design makes the integer world read it | no integer pass reads burn products | deferred (chemistry design) |

## 5.1 Division (`test_fixed_math.gd` and the orientation tests)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| D1 | every division has non-negative operands: pairs are oriented from the richer cell before the difference is formed, in the heat pass, the links and pooling; a powder or lift factor is formed only when the difference is positive | `heat_orientation_mirrored`, `gas_orientation_link`, `pooling_orientation`, `powder_partial_swap`, `advection_lift_floor` | pinned |
| D2 | `div_floor` floors for any sign of the dividend (-7 / 2 is -4); no `%` on a possibly negative value in a pass | `fixed_math_div_floor`, `guard_no_floats_in_update_path` | pinned |
| D3 | ratios are compared by cross-multiplication: the vessel's ellipse test, the displacement law's pressure equality | `vessel_shape`, `powder_gas_back_partial` | pinned |
| D4 | `mul_div` keeps the product in 64 bits before dividing (2^40 + 1 survives where a float path would not) | `fixed_math_mul_div` | pinned |
| D5 | the `INTEGER_DIVISION` warning is off project-wide and `@warning_ignore` appears nowhere in the cell world or its suites | `guard_integer_division_off_no_warning_ignore` | pinned |
| D4 / 9.3 | `isqrt` is the floor square root by integer Newton steps, exact at 2^62 - 1 where a float square root rounds up; the body engine's square roots come from it | `fixed_math_isqrt` | pinned |

## 5.2 Remainders

| spec | behaviour | test(s) | status |
|---|---|---|---|
| R1 | the giver keeps the remainder of a floored share: a move of one quantum of three carries 2 of 7; the links' and exchanges' shares floor; a one-quantum portion of a mix stays; the paint's displaced cell keeps the remainder with its pore gas; the one exception is a giver that ceases to hold what it gives (the next row) | `world_move_remainder_stays`, `advection_remainder_stays`, `gas_link_carries_composition_and_energy`, `powder_gas_back_quanta`, `displacement_keep_zero_leaves_no_remainder` | pinned |
| R1 exception / liquids 7.4 step 2 (ruling R69) | a cell the build closes gives all of its gas: the remainder of its share goes with the first downhill target, in the order up, down, left, right, through two, three and four exits, for a portion of under a quantum a target and through the blob; the build leaves no gas under the liquid and the gas pass raises no request; a bed of ash under a pool makes no gas request of under ten quanta, only pockets | `displacement_keep_zero_leaves_no_remainder`, `bridge_build_closing_cell_leaves_no_gas`, `tick_light_bed_under_pool_comes_to_rest` | pinned |
| R1 | the pool rule: receivers take floored shares and the pool's remainder returns to the lowest-index giver, with the fallback chain on a slot refusal, the energy no matter could carry included; a sky body's remainder is booked as left | `pooling_sealed_conserves_exactly`, `pooling_remainder_to_lowest_giver`, `pooling_take_all_without_mass_returns_energy`, `pooling_return_fallback_chain`, `pooling_sky_trace_leaves_in_remainder`, `pooling_full_exit_cell_overflows` | pinned |
| R2 | energy follows matter in proportion to the fine thermal mass; moving everything carries everything; a swap and an exchange take their shares from the pre-move state; a pool delivery by thermal mass | `world_move_carries_energy_share`, `world_move_all_carries_all`, `powder_swap_compacts`, `advection_exchange_quanta`, `pooling_energy_follows_mass`, `gas_trapped`, `gas_sky_reset_exact` | pinned |
| R3 | nothing is deleted: no dust threshold, no `AMOUNT_EPS` or `MOVE_EPS`; a zero amount is an empty slot compacted away; a trace survives and moves in whole quanta | `world_compact_drops_zero_only`, `world_compact_clears_vacated`, `gas_field_keeps_trace`, `gas_keeps_trace`, `pooling_trace_is_not_smeared_to_dust`, `gas_trace_diffuses`, `gas_trace_loss_bounded` | pinned |
| R3 | `CellWorld.compact` drops an orphaned solute's amount with its solvent slot, the one deletion by construction: unreachable until dissolution exists; the dissolution design precipitates before compaction or keeps the solute as a room-taking portion | dissolution is plan 2 | deferred (plan 2) |
| R4 | rate constants are integer rationals divided by `TICK_HZ` or shifts: `BOUNDARY_DIVISOR` 10, `DIFF_DIVISOR` 50, `PORE_SHIFT` 2, `k / TICK_HZ`, `R_MIN_Q` a floored quantum count; no float constant | `heat_boundary`, `gas_diffusion_rate`, `gas_link_rates`, `heat_conserves_energy`, `world_constants`, `gas_no_cap_at_tick_dt` | pinned |
| R5 | `PRESSURE_EPS_Q` 5242 stays as the link floor, pooling's band and the lift floor; `HEAT_EPS` is gone and heat sleeping is exact; the powder rest rule is the other sleeping rule kept | `gas_link_floor`, `pooling_trigger_band_quanta`, `advection_lift_floor`, `heat_eps_threshold`, `heat_exact_sleeping`, `powder_rest_carry_zero` | pinned |
| R6 | a trace carries energy but reads hot; rules act in energy and scale by amount: the conduction clamp bounds what a trace can do to a neighbour | `world_subfloor_first_mass`, `heat_no_overshoot`, `heat_clamp_never_overshoots` | pinned |
| R6 | phase change and reaction rules compute their excess in energy and consume amount in proportion | chemistry is plan 2 | deferred (plan 2) |

## 5.3 Conduction (`test_heat_pass.gd`)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| 5.3 | the worked chain: `diff`, `k = min(cond) / (TICK_HZ * substeps)`, the quarter clamp, `q = (rate * diff) >> 22`, the same `q` leaving one cell and entering the other | `heat_water_pair_one_tick`, `heat_conserves_energy`, `heat_substeps_two` | pinned |
| 5.3 | the hotter cell keeps the sliver below one quantum (R1); the clamp keeps the hot cell above the cold one for the extreme masses, an integer inequality | `heat_air_pair_below_floor`, `heat_clamp_never_overshoots`, `heat_four_neighbours_no_overshoot`, `heat_clamp` | pinned |

## 6 Reproducibility (`test_cell_tick.gd`, `test_fixed_math.gd`, `test_static_guards.gd`)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| P1 | the tick is a pure function of the state and its tick-stamped inputs: an event for tick 3 changes nothing before it; a late event is dropped with a message | `tick_inputs_at_boundary` | pinned |
| P1 | the paint laws: powder fills the room after the displacement law pushes the blob's gas out (249_037 to each neighbour), gas adds its quantity, both at `ambient_energy_of`; every applied event logged with the amount and the energy that entered, 0 included, and its `applied_for` figure, the `_paint_applies` figure at the event's turn: the first positive figure on a cell decided the blob's membership, a later event on the same cell logs its figure against the room the earlier add left (a refused add logs 0 entered beside the figure that shaped the blob: amount 0, energy 0, `applied_for` 786_432 on a six-slot cell; a replay by `applied_for` hashes as the run, a replay of the entered amount elsewhere), and the log replays to the same hash | `tick_powder_input_law`, `tick_gas_input_law`, `tick_input_log_complete`, `tick_input_log_refused_add` | pinned |
| P1 | the burner is a tick input event | `tick_burner_input_law` | pinned |
| P1 / P8 | no clock, frame rate, mouse state or engine random source is read in a pass: two fresh runs hash equal | `tick_hash_repeats`, `tick_deterministic`, `guard_no_floats_in_update_path` | pinned |
| P2 | the stateless hash `hash32(a, b, c, d)`: stable, order-sensitive, 32-bit non-negative, never zero on zeros; golden values pin the published algorithm | `fixed_math_hash32`, `fixed_math_hash32_golden` | pinned |
| P2 | nothing in the migrated passes draws from it yet: `run_seed` is carried unread and seeds give equal hashes | `tick_seed_inert`, `tick_run_seed_kept` | pinned |
| P3 | iteration in index order with documented tie-breaks: spawn requests sorted canonically, the lowest slot among equal lifts and equal densities, bodies in cell order, deficits served ascending | `powder_spawn_requests_canonical`, `gas_trapped_mixture`, `advection_greatest_lift_feeds`, `powder_swap_lowest_slot_on_tie`, `gas_field_bodies`, `pooling_inactive_body_untouched` | pinned |
| P3 | no pass iterates a dictionary whose order could matter: the ledger's dictionaries are read by key only (`net(sub)`, `energy_net()`; a structural fact of `GasLedger`, whose accessors `ledger_integers` pins); the paint blob is walked in distance order, farthest cells first and cells ascending within a distance, its distances read by key (a structural fact of `CellTick._displace_blob_gas`; the resulting law is pinned by `tick_powder_input_law` and a replay of the log by `tick_input_log_complete`); the request list is sorted by `sort_spawn_requests` (`powder_spawn_requests_canonical`, `gas_trapped_mixture`) | `ledger_integers`, `tick_powder_input_law`, `tick_input_log_complete`, `powder_spawn_requests_canonical`, `gas_trapped_mixture` | pinned |
| P4 | one thread: the tick runs synchronously at the boundary | `tick_runs`, `tick_order` | pinned |
| P5 | exact no-ops at tick scale: the wide pour and a burner-on pair with sleeping on and off hash equal, with a vacuity guard | `tick_sleep_exact` | pinned |
| P5 | exact no-ops per pass: powder, advection and heat with sleeping on and off; the marks that make it exact (every move, carry change, energy change and pooling delivery); the advection walk reads the marks live and lists from the marked chunks too, so a parcel entering a sleeping chunk mid-tick is carried on | `advection_crosses_into_sleeping_chunk`, `advection_lists_marked_chunk`, `powder_sleeping_exact`, `advection_sleeping_exact`, `heat_exact_sleeping`, `powder_slow_sink_stays_awake`, `advection_refused_by_full_cell`, `pooling_floor_and_marks`, `gas_field_exact_at_tick_end`, `heat_marks_changed` | pinned |
| P5 / R5 | the sleeping rules let quiet scenes sleep: a levelled body, a resting pile, a settled pour, a puff that left | `gas_pooling_levels_in_one_tick`, `advection_lift_floor`, `powder_rest_carry_zero`, `tick_settled_pile_sleeps`, `tick_thin_pour_sleeps`, `tick_steam_puff_sleeps` | pinned |
| P6 | integer save: `copy_from` duplicates every state array and hashes equal; a save is the arrays plus `tick_index`, `run_seed` and the heat pass's `burner_on`, `burner_temperature_q` and `substeps`: a save and load at tick 2 of the pour, with the burner off and with a burner event at tick 0, and at tick 3 of the puff (carries and gas in flight) reaches the uninterrupted run's hash, the burner save continued with the burner left off ends elsewhere, and the 32x16 burner pour at substeps 2 continued with substeps left at 1 ends elsewhere | `world_state_hash`, `tick_save_load_mid_run`, `tick_save_load_substeps`, `advection_carry_in_world` | pinned |
| P7 | `state_hash` is FNV-1a 64 over the sixteen state arrays in a fixed order then width and height; every array enters it; one quantum changes it; shape changes it | `world_state_hash`, `world_state_hash_all_arrays`, `fixed_math_fnv1a64`, `fixed_math_hash32_golden` | pinned |
| P7 / T4 | golden hashes of the pour (100 ticks) and the puff (60 ticks) on the 32x16 vessel, pinned by replay | `tick_golden_pour`, `tick_golden_puff` | pinned |
| P8 | engine independence: no float cast, float literal, float helper, random source or engine hash in any update-path file; integer vessel and chunk arithmetic; integer timings | `guard_no_floats_in_update_path`, `vessel_shape`, `sleep_chunk_mapping`, `tick_timings_keys` | pinned |
| P6 (ruling R46) | the liquid bridge's save and load are taken at a hash point, asserted: each holds one line asserting that no build stands without its apply, and the flag reads clear, set after a build and clear after the apply | `bridge_save_load_assert_the_hash_point` (`test_liquid_bridge.gd`) | pinned |

## 7 Testing (`test_static_guards.gd` and the suites)

| spec | behaviour | test(s) | status |
|---|---|---|---|
| T1 | every cell-world assertion is an integer equality; no `is_equal_approx`, `near(` or `absf(` in a cell-world suite (the substance suite's one legacy-getter test excepted) | `guard_no_tolerances_in_cell_tests` | pinned |
| T1 | multi-tick values are pinned by replay and labelled so (the goldens, the later runs of the pooling and pass scenes) | `tick_golden_pour`, `tick_golden_puff`, `pooling_sealed_conserves`, `gas_light_rises`, `gas_full_cell_beside_air_settles` | pinned |
| T2 | conservation ledgers: every scenario sums amounts and energy and closes with the booked sources and sinks, to the quantum | `heat_total_ledger_equality`, `tick_conserves_matter_and_energy`, `tick_conserves_through_sky`, `tick_conserves_exactly`, `gas_tick_conserves_quanta`, `powder_conserves_quanta`, `advection_conserves_quanta`, `pooling_sealed_conserves` | pinned |
| T3 | range tests, one per row of the range table | the rows of section 4.4 above | pinned |
| T4 | determinism: a repeated run, sleeping on and off, a save and load mid-run, the golden hashes | `tick_hash_repeats`, `tick_deterministic`, `tick_sleep_exact`, `tick_save_load_mid_run`, `tick_golden_pour`, `tick_golden_puff` | pinned |
| T5 | the float-free guard over `src/cells/*.gd` outside the three display files, proving itself on fixtures; the shader walk waits for shader sources in the update path | `guard_no_floats_in_update_path` | pinned |
| T6 | this matrix: a row per rule, each naming its tests, no gap | this file (audited 2026-10-27) | pinned |
| T7 | the probes: the gas probe prints the idle, pour, puff and G5 gates (last verdicts in the 13.3 row above); the GPU exactness probe runs windowed by hand (`tests/perf/exact_arith/REPORT.md`: Metal and Vulkan bit-exact on every operation but signed modulo, which the rounding law never uses) | `tests/perf/gas_probe.gd`, `tests/perf/exact_arith/gpu_integer.gd` | probe (perf) |
| T8 | parity at port time: a ported pass matches the CPU over the golden scenarios | the GPU port | deferred (GPU port) |
| T2 / liquids 7.4 | the mirror law after the apply of every tick of the golden scene: the solver's particles are the world's liquid-owned portions plus the tick's spawn requests, cell for cell and substance for substance, and their energies sum per cell to the liquid's share plus the requests' energies, at each of the 20 hash points; the golden scene raises no request, and the law's request half is read at every tick of the scenes that do (the paints of scenario 2, the trap of scenario 4, the erosions and the hand-off of scenario 5) | `liquids_golden_mirror_every_tick`, `scenario_2_water_laid_on_mercury`, `scenario_4_bubble_to_atmosphere`, `scenario_5_stream_washes_sand` (`test_liquid_scenarios.gd`) | pinned |

## 8 Shader-readiness

| spec | behaviour | test(s) | status |
|---|---|---|---|
| S1 | the heat pass, links, diffusion and pooling list from a snapshot and apply; four pairs from one snapshot; fluxes as fractions of the live source | `heat_four_neighbours_no_overshoot`, `heat_substeps`, `gas_sealed_pile_holds_pressure`, `pooling_sealed_conserves_exactly` | pinned |
| S1 | the powder pass in three column substeps of a vertical phase and a parity-paired diagonal phase; one carry increment per substep per cell; reverse unit order changes nothing | `powder_column_falls_together`, `powder_single_grain_three_cells`, `powder_diagonal_parity`, `powder_one_cell_per_substep`, `powder_mixed_cell_one_increment`, `powder_unit_order_independent` | pinned |
| S1 | gas advection in ten column substeps walked top-down, the greatest lift feeding the cell's carry; reverse unit order changes nothing | `advection_half_lift_five_cells`, `advection_sweeps_top_down`, `advection_greatest_lift_feeds`, `advection_unit_order_independent` | pinned |
| S1 | no randomness remains in the migrated passes | `tick_seed_inert`, `tick_run_seed_kept`, `powder_diagonal_parity` | pinned |
| S2 | fixed iteration counts: `FALL_SUBSTEPS` 3, `RISE_SUBSTEPS` 10, the heat pass's `substeps`, pooling in one step per body; nothing runs "until converged" | `powder_constants`, `advection_constants`, `heat_substeps_two`, `gas_pooling_levels_in_one_tick` | pinned |
| S3 | per-cell state fits 32 bits at the range table's maxima and intermediates are 64-bit products of them | the rows of section 4.4 above; `fixed_math_mul_div` | pinned |
| S4 | reductions are integer and order-independent: body sums in cell order, the hash in a fixed order, totals as integer sums; the mirrored fixture gives the mirrored result | `pooling_orientation`, `pooling_sealed_conserves_exactly`, `world_state_hash_all_arrays`, `tick_conserves_exactly` | pinned |
| S5 | no per-cell allocation: the scratch of every pass is sized once to the world and keeps its size across ticks | `tick_scratch_sized_once` | pinned |
| S6 | the CPU implementation is the reference; the GPU port is checked against it by T8 | the GPU port | deferred (GPU port) |
