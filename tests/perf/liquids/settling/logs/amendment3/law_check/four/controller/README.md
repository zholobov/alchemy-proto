# Four liquids in one bowl under the tree's law and under the flat law: the controller's runs (2026-12-26)

Task F4's fix round ran the first scene of four liquids anywhere (`w:four`: mercury, water, oil and acid poured into the vessel in turn, 30 ticks each, 600 ticks run; `../README.md`) and found that the flat law (the arm LZ) ends with `unsorted 8911` where the three-liquid scene ends with 0. The build and the spike's code agree on every call, so it is the law's. These runs answer two questions the owner would ask: **does the tree's present law do better, and is anything of it on screen?** All in the scratch copy `a3dev`, headless on the twin, one process, by spike 7's runner.

| | the tree's law (no switch) | the flat law (LZ) |
|---|---|---|
| asleep from tick (the pour stops at 120) | 268 | 379 |
| `unsorted` at the end (the worst column's heavier-over-lighter amount) | 0 | 8 911 q |
| live particles at the end | 1 099 | 1 199 |
| end hash | 7634472613984723916 | 9031443206576751185 |
| the drawn picture at the end | four layers, one row each | **the same picture, cell for cell** |

- **The picture at the end is the same under both laws** (`picture.txt`): the oil's row drawn pale (the surface row, a third full), then a row of water, a row of acid, the mercury below. No cell is drawn with another liquid.
- **The flat law's 8 911 q** is mercury in one cell of the water's row (column 32, row 67) with lighter liquid in the row below it: under one hundredth of a cell, under the probe's own "sorted" allowance (a 64th of a cell, 16 384 q), and not drawn (the cell shows water).
- **Small amounts in another layer's cells are left by both laws**, in different places (`picture.txt`, the last table of each part): the tree's law leaves more acid in the water's row (185 309 q in 14 cells for 30 666 q in 2) and some acid in the mercury's row; the flat law leaves more water and acid in the oil's row (77 151 and 87 388 q for 38 456 and 5 444 q) and more mercury in the water's row (35 340 q for 6 912 q). None is drawn.
- **The flat law sleeps 111 ticks later** on this scene (379 for 268), the same kind as the known limit "a deep pool after a pour" (amendment 3, section 11).

## Files

- `w_four_tree_law.txt`: the first run under the tree's law (`RUN96`, `LAYER`, `CRSR`, `RUN96END`, the arm's line).
- `w_four_LZcells.txt`, `w_four_R0cells.txt`: the two runs again with the end state's cells printed (`SPK_CELLS=1`: every cell's particles as letter and amount), their end lines equal to the runs before (the hashes above).
- `cells.py`, `picture.txt`: the tool and its output: the drawn picture by the layer's rule, the probe's unsorted amount by column, and by row each liquid's amount in cells where it is not the dominant one.
