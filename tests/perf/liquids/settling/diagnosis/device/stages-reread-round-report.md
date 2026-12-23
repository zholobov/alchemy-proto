# Stages re-read round (2026-12-23): report

One text round on `tests/perf/exact_arith/STAGES_REREAD.md`. Text read: the tree at 4becf8c (no shader changed after it). No Godot run, no test, no shader edit. No FINDING.

## Per file: functions read, rows written

| file | functions read (line) | rows written | verdicts that are not "clear" |
|---|---|---|---|
| `liquid_grid.glslinc` (15 functions) | `kept` 133, `stencil` 142, `side_type` 169, `u_kept` 178, `v_kept` 184, `cell_of_particle` 193, `dominant_of` 213, `is_majority` 218, `carried_below` 230, `supported` 247, `rests_in_medium` 271, `flag_word` 284, `sleeps` 296, `idle` 307, `set_particle` 322 | 6 (one covers ten functions) | `set_particle`: held by order (as before; the store L325, then `word` L326 and `flag_word()` L327) |
| `liq_divergence.glsl` (1) | `main` 51 (`at_free_surface` and `correction` gone) | 1 | none (`d` carried, clear) |
| `liq_g2p.glsl` (9) | `face_word` 110, `sample_lattice` 126, `blend` 154, `blends` 163, `field_at_rest` 172 (new), `g2p` 179, `quantum` 209, `buoyancy` 217, `main` 240 | 15 | `buoyancy` `c`, `term`: held by order (the store L237 behind every use). `vx`, `vy`, `old_x`, `old_y`, `vy` of `buoyancy` are carried |
| `liq_clear.glsl` (1) | `main` 66 | paragraph, no row | none |
| `liq_p2g.glsl` (3) | `p2g` 115, `mass_of` 180, `main` 200 | 8 | none |
| `liq_normalise.glsl` (8) | `face_velocity` 110, `normalise` 119, `type_of` 154 (new), `slabs_density` 184 (new), `rest_weight` 229 (new), `air_pressure` 244 (new), `density` 260, `main` 326 | 19 | `density` `with_hi`, `with_lo`: held by order. `density` `mass_hi`, `mass_lo`: carried, **held by a law** (see below) |

Every line number written was checked against the file with `sed -n` (a scripted comparison of about 280 anchors, no mismatch).

## The one verdict that is new: `density`'s `mass_hi` and `mass_lo` (liq_normalise.glsl L269-L281, L294)

They are read once at L269-L270, assigned again at L278-L279 (so carried, outside R165's subject by F16), and stored to their own words at L280-L281; L294 uses them behind those stores. By the reading's first wording that is a use behind a store to the word the value was formed from. The value L294 holds is the value stored (the sum is assigned and then stored, in the same block), and the other path stores nothing. I recorded it as the record records `advect`'s carries: carried, held by a law, nothing mended, the header's L57-L60 sentence ("reads the cell's two mass words once, before it stores them, and forms ... from the values it holds") naming it. It is not a "place" in the record's sense (the subject is assigned once), so I raised no FINDING. The reviewer's item 18 calls every verdict clear and says "used behind the stores at L294 as the stored values, never re-read": the same facts under another label. The controller may prefer plain "carried, clear"; if so, the "What the table holds" count below goes back to four.

`m`, `r`, `inv`, `t` are recorded as clear: formed behind the stores from the held values (or from `type_of`, which reads `obstacle` and `fill_all`, neither stored by part 1), and stored to other words.

## Function totals

Before: 156 over 32 files (54 in the includes, 102 in the 28 stages). After: 159 over 32 files (54 and 105). Checked by counting definitions in the files at e6d1eae and at HEAD (102 and 54 then; 105 and 54 now). Changes: `liq_divergence` 3 to 1 (-2), `liq_g2p` 8 to 9 (+1, `field_at_rest`), `liq_normalise` 4 to 8 (+4, `type_of`, `slabs_density`, `rest_weight`, `air_pressure`). The grid include still has 15.

## Changes to the record outside the six tables

Header: one new dated bullet (2026-12-23) behind the historical ones: which tables, the text at 4becf8c, the two tasks and their commits, the line-number statement, the new totals and what changed them, and that the reading was made once by a text round and spot-checked by the controller, not read twice mechanically by buffer. The bullet says "its rows were spot-checked by the plan's controller" as the brief asked; that check is the controller's to make.

"What the table holds", two changes, both made false by the new rows:
1. "Four values held by a law" became "Six values held by a law" (added `density`'s `mass_hi` and `mass_lo`); "all four" became "all six"; "the carries are assigned on several paths" became "the carries and the two mass words are assigned on several paths (F16)".
2. "of the 36 atomics, 35 in the stages and one in the grid's include" became "of the 39 atomics, 38 in the stages and one in the grid's include". Counted by `atomic*(` calls outside comments: 36 at e6d1eae, 39 now; `liq_p2g` 16 to 19 (the condensed sum, `rest_liquid`, the slab bank). None stands between a read of its word and a use of what was read (p2g reads no buffer it adds to).

Left as they were: the twelve places, the count of ten put in order, the claim that no stage holds a form the path gets wrong, "How the table stands under R165" (still true: none of the values of its subject is used behind a store to its word but the sort's two), and the dated source-reviewer confirmation (a historical sentence about 156 functions).

## `liq_advect.glsl`

Untouched. Its rows say nothing of `carried_below` (the name appears nowhere in its table), and its statements and line numbers are unchanged by 71c518d (the include-hash line alone changed). Its one call, L125 `type[cy * w + cx] == TYPE_AIR && !carried_below(i)`, stores nothing, and `carried_below` now reads W_AMOUNT of the particle in the call; advect stores no W_AMOUNT (its stores are the six motion words at L182-187, among which no amount), so the rows `cx`, `cy` ("carried; before the first store") stay true.

## Helpful inputs against the shader text

- review-16b-report item 18: every line number matched the text. One difference of label only: it calls `mass_hi`/`mass_lo` clear, this record calls them carried and held by a law (above).
- task-16-report, self-review: "in `g2p`, `blends` runs before the two stores; in `buoyancy`, `rests_in_medium` before the store; no stage stores the amount": true (`blends` L181 before L203-204; `rests_in_medium` L223 before L237; `g2p` and `buoyancy` store velocity words alone). Nothing contradicted. (Its statement about `advect` is true as well.)
- Stage header comments: `liq_g2p` says part 0 asks `blends` before its two stores and part 1 `rests_in_medium` before its one: true.
