## 3. Proposals

**Everything in this section is a proposal. Nothing here is built in the repository.** Each trial below was run on the scratch copy only (`/private/tmp/claude-501/s/920716249564/scratchpad/diag2/tree/`), behind a switch read from the environment (`scratch_switches.py`, the copy's diff in `logs/scratch_switches.diff`); with no switch set the patched copy gives the repository's `a1` to the hash (`logs/sw_control_a1.log`, -448086488805750379). A trial is a handful of scenes under my tracer, never an arm: no gate of the probe was re-measured under any proposal, and no proposal was tried against the eruption, the sealed box, the still column, the sinks, the vessel or the GPU.

### P1. The face law: a face reads the matter on both of its sides (for C1) — RUN

**The law.** A face between a FLUID cell and an AIR cell that holds matter weighs the mean of the two cells' `inv_rho`, as a face between two FLUID cells already does; only a face onto an empty AIR cell weighs the FLUID side's alone. Two places: stage 9's `_loss` (`stage_gradient.gd:82-86`) and stage 8's `terms` (`stage_jacobi.gd:98-102`). It is keyed to nothing: no substance, row or scene; integers only.

**What it does to the figures.** Under an AIR cap of water the mercury cell reads 2g / (1 + 1/13.5) = 6100, and under a FLUID cap 9376: the step falls from 34850 to 3276, the one-liquid step, with the one-liquid sign. In one liquid both sides hold the same `inv_rho` but for the floor in stage 3c's rho (none for water, whose density is a whole cell; at most a unit of rho for mercury), so the mean is the side's own: a one-liquid pool of water is the same state to the bit.

**Its effect (scratch, `DIAG_FACE=1`).**

| scene | the law in force | under P1 | log |
| --- | --- | --- | --- |
| X7, the flat interface under split caps | step 34600 in the mercury row; 385284 q of mercury lifted by tick 4 | step about 3200 (`9325 ... 6099`); nothing lifted in ticks 0..4; then 40..65 k q once the water has levelled to the threshold itself (the scene's mean is half a cell) | `logs/p1_face_x7.log` |
| `a1` (failing: no interface row) | asleep at 37; 139815 q of mercury in row 8, 4 cells at a 64th or more; no row | asleep at 37; 37821 q, no cell at a 64th; **interface row 8** | `logs/p1_face_a1.log` |
| `lay:4:m` (failing: awake at 300) | 59 moving at 300 | **asleep at 107**; no interface row (180298 q in 2 cells) | `logs/p1_face_lay4m.log` |
| `game:poured` (failing: not at rest at 90, 240) | 55..276 moving over ticks 63..149 | **no particle moving from tick 85**, asleep at 105; residue 389716 q in 12 cells, no interface row | `logs/p1_face_game_poured.log` |
| `game:laid_scaled` (failing: layering) | asleep at 94, layering unmet | asleep at 92; residue 252404 q in 7 cells of row 68, 97365 q of water in row 69: **layering still unmet** | `logs/p1_face_game_laid_scaled.log` |
| `wl:6:w`, one liquid, passing | asleep at 24, hash -4724373754082223814 | the same hash | `logs/base_wl6w.log`, `logs/p1_face_wl6w.log` |
| `wl:8:w`, one liquid at the threshold | awake at 300, hash -1279606487758873630 | the same hash | `logs/e2_wl8w_m1.log`, `logs/p1_face_wl8w.log` |

So P1 ends C1's two-liquid churn and takes most of `a1`'s residue with it; it does not touch C2 (the residue that is left stays) and does nothing for one liquid at the threshold (risk 4 stands as accepted).

**What it risks.**

- Gas. An AIR cell that holds a gas particle has a very large `inv_rho`; the mean with it makes the face nearly weightless. The trial's scenes hold no gas. The law may have to read liquid matter only, or the eruption, the trap and the sealed box must be measured under it.
- The word bound of stage 8. `stage_density.gd`'s header bounds a FLUID cell's `inv_rho` by 532709121 "which is what stage 8's weight sum asks"; an AIR cell's may reach 1057222719, and four faces' means can then pass a signed word. The bound has to be re-derived or the AIR side's term held to the FLUID bound.
- The GPU. The pressure and gradient shaders carry the same two rules; parity tests pin them.
- `lay:4:m` rests at 107, not within 50; K4's and K3's figures for it were not read.
- Not measured: every gate of the probe; the pours (`pour2:*`: about 15 minutes a run, not spent).

### P2. Moving `FLUID_FILL_Q` — RUN, and not a remedy

E3 is the trial: at 3/8 `lay:4:m` rests and `wl:6:m` (level 3/8) no longer does; at 5/8 `lay:4:m`, `a1` and `game:poured` rest and a level of 5/8 would not. Any constant has its level. Named here so that it is not tried again as a fix.

### P3. The lone split: a particle alone of its key in its cell divides at the boundary (for C2) — RUN, mixed

**The law.** In the sized walk of the boundary, a particle that is the only one of its key in its cell and holds at least q also halves (beside the division above `SIZE_MAX_Q`). Two halves in one cell are no longer the mirror state: one crosses (X2), and a bead thins until its parts are under q.

**Its effect (scratch, `DIAG_LONE_SPLIT=q`).**

| q | scene | the law in force | under P3 | log |
| --- | --- | --- | --- | --- |
| 16384 | X1, the lone bead | asleep at 1, bead 40000 q in place, no row | bead and pocket each become 4 x 10000 q over four cells, asleep at 3, interface row | `logs/p3_lone_x1.log` |
| 16384 | `a1` | asleep at 37, no row | **never asleep in 200 ticks** (no particle moving, but a boundary reshapes every tick: halves under a 64th are slivers, the mend joins them, the split halves them again); no row (73093 q in 2 cells) | `logs/p3_lone_a1.log` |
| 16384 | `wl:6:w`, one liquid, passing | asleep at 24, 87 particles | asleep at 23, 89 particles, another hash | `logs/p3_lone_wl6w.log` |
| 32768 | `a1` | asleep at 37, no row | asleep at **69**; 48955 q in row 8, no cell at a 64th; **interface row 8** | `logs/p3_lone32_a1.log` |

q = 16384 is refuted as it stands: it fights the mend. q = 32768 (halves are not slivers) meets the clause in `a1` at the price of 32 ticks, and by its own arithmetic leaves beads of up to 32767 q, so it cannot meet a clause of 16384 q in general; `a1` passed because its beads happened to end smaller.

**What it risks.** It changes one-liquid states (C6's lone drop on a ledge becomes a film; `wl:6:w` differs); it adds particles and boundary work; "no boundary after a first sleep moves a live count" (REPORT.md) held under the law in force and was not checked; the sliver set's gates and K1's counts were not measured. I do not recommend it on this evidence.
