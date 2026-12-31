# The painted sand block that stays awake: why, and what each remedy would do

A measuring seat's record, 2026-12-30. Item 4 of the work before the playtest (`../README.md`): a remedy for the painted sand block on paper. Nothing here is built in the repository. Every variant ran in a scratch copy of the merged code, and the choice is the owner's after the playtest of 2027-01-03. The design draft this record feeds is `docs/superpowers/specs/2026-12-30-painted-sand-block-design.md`.

The fact it starts from (`../../2026-12-28-pass-speed-round-2/sand-block/README.md`, and checklist item 33): a 12-row block of sand laid with the brush keeps the world awake 1,553 ticks after the last stroke (about two and a half minutes), though no grain moves.

## Round 1 (15:03 to 16:35): why it takes so long, and eight variants

The seat (Opus, high effort) ended DONE_WITH_CONCERNS. Its report is `report.md`, verbatim; its brief `brief.md`; its hand-back `handback.md`.

### Why

The pile link's rate sets the pace. A link closes a quarter of its pair's pressure gap a tick (gas design 4.3, `PORE_SHIFT` 2), so pressure spreads through sand as a diffusion of 1/8 cell² a tick, and the time grows with the block's depth squared, times the logarithm of how far the paint over-filled the pores. The band (`PRESSURE_EPS_Q`) decides only where the decay ends. Pooling and the sky never hold the air back.

A column model of the integer link law alone (`scripts/column_model.py.txt`), taking nothing from the probe, gives 1,391 and 7,020 ticks for the record's two bare depths against the measured 1,254 and 6,478, and 10,321 against 9,213 for the 30-row stroke: 8 to 12 percent slow everywhere, in the same direction.

A pore must end the painting within about 3 percent of its share for the block to sleep within a few dozen ticks. The stroke ends it at 6.5 times the share.

### The variants

Ticks awake after the last paint. "Pore" is the gas in a sand cell when the stroke's painting ends; the share is 52,428.

| | What changes | stroke 12 | events 12 | pour | stroke 30 | pore | unit tests failing | hashes changed |
|---|---|---|---|---|---|---|---|---|
| start | the merged code | 1,553 | 1,502 | 41 | 9,213 | 343,704 | 0 | 0 |
| A | the paint's exits take no powder cell | 885 | 1,502 | 71 | 4,697 | 77,269 | 0 | 0 |
| B | the paint's shares by exit capacity | 1,551 | 1,502 | 39 | | 321,240 | 3 | 0 |
| C | a painted cell keeps the pore share of ambient air (R23 reversed) | 1,557 | 151 | 40 | | 342,625 | 1 | 0 |
| D | B and C | 1,560 | 151 | 40 | | 320,011 | 3 | 0 |
| E | `PORE_SHIFT` 1 (a link moves a half) | 781 | 776 | 40 | 4,322 | 297,040 | 15 | 0 |
| F | `PRESSURE_EPS_Q` doubled | 1,390 | 1,298 | 39 | | 343,702 | 31 | 4 |
| G | A and C (the seat's) | 754 | 151 | 40 | 4,392 | 69,534 | 1 | 0 |
| H | A, C and E (the seat's) | 371 | 141 | 39 | 2,016 | 67,094 | 16 | 0 |

- Air is conserved in every one of the 44 probe runs, with no portion overflow.
- No variant changes a line of the gas probe.
- No variant is clean. Under G and H the pores still end the painting 28 to 33 percent over the share, by a third route: in each paint tick the pile links carry displaced air from the over-pressured free cells beside the blob into the sand, before pooling levels those cells.
- E halves every slow case and puts the link on the edge of stability in two dimensions (a checkerboard of equal pores would keep its size); gas design 4.3's "pile-to-pile pairs keep the quarter clamp, so the scheme stays stable in full cells" would no longer hold as written.
- F is weak and moves pooling's band and the lift threshold with it, since the three share the constant.
- The cost of one awake tick barely moves (about 12 to 15 ms at 12 rows); the variants change how many awake ticks there are.

### The controller's checks of round 1 (16:35 to 16:41)

All passed.

- **Ticks, pore figures, air:** the seat's table (`logs/table.txt` in the archive) read line by line against the report's table; the `RESULT` lines of the start's, G's and H's stroke logs read raw; all 44 probe logs end `status 0`, none holds a script or parse error; every `AIR` line reads "conserved" with zero overflows.
- **Unit suite:** nine logs read. The start and A: `Total: 1150  Passed: 1150  Failed: 0`. B 1147, C 1149, D 1147, E 1135, F 1119, G 1149, H 1134 passed, each with as many `[FAIL]` lines as failures. Every log: 0 `SCRIPT ERROR`, 0 `WARNING`, no `PARTIAL RUN`, and the wrapper's "no script error".
- **Hashes:** my own `cmp` of the nine hash files with `tests/perf/passes/spike-1/hashes/h_base.txt`: sixteen lines each; all equal except F's, which differs in 4.
- **Gas probe:** each variant's normalised gas log against the start's: 0 differing lines of 30.
- **Trees against diffs:** `diff -ru start/src var-X/src` carries the same changed lines as `diffs/variant-X.diff` for all eight; each tree's `tests` and `data` equal the start's; no `@warning_ignore`; the start's `src` equals `ps-ctl/tree-merge/src` and the merged head `95a7d50`.
- **Processes:** the five shell scripts read: every Godot run is under `timeout` or the wrapper's limit, one at a time, and nothing signals a process.
- **The machine:** the checkout holds only the owner's `project.godot` change at `6bbcbee`; the owner's worktree is clean at `95a7d50`; two crash reports, the old ones.

Not checked: the instruments of the analysing run (`sv_sleep.gd`, `sv_heat.gd`, `sv_powder.gd`, `sv_gas.gd`) line by line; the column model's arithmetic beyond its agreement with the measured ticks; the seat's reading of which design sentences each variant would change.

### The controller's reading of round 1

- The paint is the one place where matter appears from nothing, so where the air it pushes out goes is the paint's own rule (core design 6.1 and 6.4, ruling R23), not a law of the world's physics. A poured heap rests at ambient pressure and sleeps in 41 ticks; a painted block could do the same if the paint left the pores at their share.
- Three routes over-fill the pores, and each needs its own stop: the paint pushes air straight into the sand beside it (A stops it); a cell painted later in the same tick keeps the compression earlier events put into it (C stops it); and the links read the over-pressured exits before pooling levels them (unmeasured in round 1).
- The link's rate (E) is a different lever. It changes how fast gas goes through sand everywhere, fails 15 tests and sits on the stability edge. It shortens what over-filling remains; it does not stop the over-filling.
- The seat's "untested risk under A" (a blob with no free exit keeps all its air) may be no worse in kind than the start, where the same air goes into the neighbouring pores; round 2 measures it.

## Round 2 (begun about 16:41): the third route

The same seat, resumed with `brief-2.md`: the levelling (a tick whose inputs displaced gas levels its bodies of free gas before the pile links read them), alone and with A and C; a scene with no free exit; a sealed vessel. Its report will stand beside this file as `report-2.md`.

## Files

- `report.md`, `brief.md`, `handback.md`: round 1, verbatim.
- `brief-2.md`: round 2's brief.
- `diffs/variant-A.diff` to `variant-H.diff`: one diff a variant, against the start tree.
- `scripts/`: the seat's probe (`sv_probe.gd.txt`), its instruments, its shell scripts and its summary scripts, each with `.txt` added so that nothing here is a script entry point.
- `logs-round-1.tar.xz`: the 116 logs of round 1 (the probe runs `<tree>-<mode>.log`, the checks `check-<tree>-{bridge,idle,gas,unit}.log`, `table.txt`, `part1-table.md`, `column-model.log`, `fails-<tree>.txt`, `h_<tree>.txt`).
