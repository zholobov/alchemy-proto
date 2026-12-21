# Review of Task A8: stage 8's changed flag, judged over the whole solve

Reviewer's report, 2026-12-21. Reviewed: `review-A8-package.diff` (snapshots
S18 aee6ad3 .. S19 fe4f576, six files), the task's brief, the implementer's
report and logs, the defect note. No file of the repository was changed; no
commit; no subagent.

## Verdicts

- **Spec compliance: compliant.**
- **Quality: approved.**

Findings: Critical 0, Important 0, Minor 9. The law is sound: I found no
state, hash, save or reader that a skipped substep leaves other than a run
one would.

## Findings

### Critical

None.

### Important

None.

### Minor

M1. `tests/unit/test_liquid_surface.gd:388-390` (`changed_flag_fixed_point`,
the suite's own test of the flag's rule; not in the diff, and outside the
brief's grep, which named `src/` and the two test files). The comment still
gives the per-sweep rule as the law: "by the Jacobi's store of p when the
kept value differs from the current". The assertions stand: its three solves
are `LiqJacobi.run(j, 1)`, a count of 1, where the one sweep is the last of
an odd count and compares with what it read. Mend: state the rule in force
there (or point to LiqJacobi's header) and say that the three solves are of
one sweep each.

M2. `src/liquids/twin/liquid_twin_solver.gd:50-52` (not in the diff): "a
substep that stored none of the first two mapped the state to itself". Under
the rule a sleeping substep's solve may store p a value other than the one
read in every sweep and end where it began, so "stored none" no longer says
what the clear flag means. Lines 37-39 ("the stages set it where the
particles or p change ... LiqJacobi's store of p") are still true. Mend:
"that left neither changed" (the solve judged from its start to its end,
LiqJacobi's header).

M3. `docs/superpowers/specs/2026-11-02-liquids-design.md:163`, the last
sentence of 6.4's new paragraph: "a sweep's dispatch reads its own cell of
the buffer it overwrites, one more read and no new buffer". True, and short
of what the port needs: the dispatch must also tell a sweep whether it is
past the first and whether it is the last of an odd count, and today every
sweep's row is the same (`LiquidDispatchPlan.jacobi_rows`, part 0, the two
sets). See "The device" below. Mend: add the clause. Two figure nits in the
same hunks: "every other row is word for word as it was" drops the record's
"but for the time field" (`record_a_compare.txt`: "rows equal in every field
but the time: 157 of 161"); and in 6.3 "a decay of 0.07 of a quantum on a
swing of 5" is the note's figure, where the note's own script (`eig.py`,
rerun: -0.98718, decay 0.0128 a sweep) gives 0.064.

M4. `tests/perf/liquids/settling/REPORT.md:2453, 2494, 2503` (not in the
diff; the controller's document, and the implementer's concern 3): "A remedy
was tried on copies of the tree and is not in it", "**it is not in the
tree**", "Whether to adopt it is the owner's choice". The design's 6.3 and
6.4 now cite this report for the finding and for the four scenes' sleep. The
figures the design cites are there (the table at "Where the record shows
it", and "46, 46, 63 and 103" at line 2501); the status sentences are not
true of the tree A8 leaves. Mend: a dated line in the report, best in the
commit that carries A8.

M5. An observation on the rule, for the device task and for whoever meets a
surviving mutant. With the solve's inputs fixed, a sweep is a function S of
the field it reads, so p2 = p0 gives p3 = S(p2) = S(p0) = p1, p4 = p0 and so
on: once the second sweep's comparison finds nothing, no later comparison
with the overwritten buffer can find anything. The rule in force is
therefore the same verdict as two comparisons: the second sweep against the
buffer it overwrites (the start field), and on an odd count the last sweep
against what it read. Checked on 6000 solves (below): the two forms never
differed. Consequences: (a) the mutant `k == 1` in place of `k >= 1` is
equivalent and cannot be killed, which is no gap in the tests; (b) on an odd
count the rule's verdict is the per-sweep rule's (clear only when every
sweep reproduced the field), so the behaviour changed for even counts alone;
(c) a port could make the extra read in one dispatch of the forty. The rule
as written is right and the twin's extra comparisons cost nothing that
matters; nothing to mend in the twin.

M6. `tests/COVERAGE.md:497-501`. The five rows sit in Part B's section 6
(the cell world's reproducibility table), since the file has no rows for
stage 8 or the probe scenes (the implementer's concern 2): to be moved when
Task 22 lays out the liquids section. Row 500 gives "by substep 78" and
"seven particles displaced" beside the pinned figures; the test asserts
`displaced > 0` and the tracer's row at rest, not 78 and not 7
(`_scene_test`, `tests/unit/test_liquid_probes.gd:667-710`). The test's own
comment (848-874) is careful ("By replay: ...", then which figures are
pinned); the row is not. Mend: in the row, say which are pinned, or pin the
displaced count.

M7. `task-A8-logs/`: the five mutants are kept as logs and described in the
report, but not as diffs (Task A7a's logs kept `mutant_*.diff`), and the
copies are removed, so what each copy's line read cannot be checked again.
The logs agree with the descriptions (M1's copy prints the two
UNUSED_PARAMETER warnings an `if out != cur:` line gives; each failing set
is what the named change makes). Mend: keep the one-line diffs next time.

M8. `src/liquids/twin/stage_jacobi.gd:50-51`, "(an exact alternation a few
quanta wide, which the stopping rule's band does not end)": this is the
measured pool's width; the rule clears the flag on an alternation of any
width over the band (60 quanta in `jacobi_alternation_leaves_flag_clear`).
And lines 40-42, "the first sweep overwrites the scratch buffer p_next,
compares nothing with it and sets nothing": on a count of 1 that sweep does
set the flag, by the other comparison, which the header says only at line
56. Wording; the code and the two doc comments at `run` and `_sweep` are
exact.

M9. `src/liquids/liquid_constants.gd:170-181` (not in the diff): the sleep
of an alternating pool now rests on `JACOBI_ITERATIONS` being even (M5 (b):
with an odd count such a pool never sleeps). The design's 6.3 says so and
tests 1, 4 and 5 fail on an odd count (1 and 5 assert the 40; 4 finds no
rest), so a retune is caught. A line at the constant would tell the person
retuning it why.

## Spec compliance, item by item

- **The code is the three hunks and nothing else.** Redone:
  `diff <(strip src/liquids/twin/stage_jacobi.gd) <(strip g1/.../stage_jacobi.gd)`
  with comment lines and blank lines stripped is empty; the same strip
  against `task-A8-logs/stage_jacobi.before.gd.txt` gives the three hunks
  and no other line; g1's file against the before file, whole, differs in
  those three hunks alone, so the file as found was g1's base, comments
  included. No code line of either file carries a trailing comment, so the
  strip hides no code. What `code_equality.diff` compared: the working
  tree's file and g1's, both stripped of lines that begin with `#` and of
  blank lines; it is 0 bytes.
- **The record stands for this tree.** `diff -rq` of the working tree's
  `src`, `data` and `project.godot` against g1's: only
  `src/liquids/liquid_state.gd` (the comment hunk of this task, nothing
  else) and `stage_jacobi.gd` (comments) differ; under
  `tests/perf/liquids/settling` (logs and diagnosis aside) only REPORT.md.
- **The diff is the whole task.** The package is `git diff -U10 aee6ad3
  fe4f576` to the byte, and every one of the 2814 files of S19 under `src`,
  `tests`, `docs`, `data` and `project.godot` has its blob hash in the
  working tree (checked with `git hash-object`; read only). No shader, no
  other source code, no file under `tests/perf/`. `liquid_state.gd` is a
  second source file where the brief says one, comment lines only, asked
  for by the brief's own grep instruction (the implementer's concern 1): I
  count it compliant.
- **Comments.** The header's passage, `run`'s and `_sweep`'s doc comments
  state the rule in force; no history word in any added line of `src/` or
  `tests/` (scanned for before, used to, since, old, now, was, amendment);
  widest comment line 76 columns, as before. In `src/` nothing false is left
  about stage 8's flag by my own grep ("store of p", "differs from the
  current", "the value it read", "a sweep that writes", "kept value",
  "Jacobi" near flag or changed), M2's loose phrase aside; the shader's
  header is the old rule and is the shader's own, untouched by ruling.
  `liquid_constants.gd:129` and `test_liquid_pressure.gd:199` are the
  stopping rule, not the flag, rightly left.
- **The five tests** are the ones asked: names, files, the counts 1, 2, 3
  and `JACOBI_ITERATIONS` in test 1, the 2 and 40 with the second `run(s,
  2)` in test 2, every cell of `p_next` set in test 3, the three constants
  re-pinned and `TRACER_LIVE` kept in test 4, the two new pins in test 5.
  Each has its derivation, integer equalities only, a message that prints
  every observed value, and a Break line. Test 4's figures are the brief's
  word for word (rest 80, hash 3189890036079805101, displaced 7, amount
  44040192, live 336, above 0, row 10, counts [80, 12] and [92, 0]:
  `r3_green_first.log`).
- **The mutants**, read in `mut_m1.log` to `mut_m5.log`, each ending "no
  script error (Godot's exit status 1)":
  M1 fails `jacobi_alternation_leaves_flag_clear` (run(s, 2) and run(s, 40)
  flag 1), `twin_lone_tracer_pool_rests` (rest -1) and
  `twin_tracer_pool_solve_alternates_at_rest` (flags [1, 1, 1]);
  M2 fails `jacobi_change_in_first_sweep_sets_flag` alone (flag 0 after 2
  and after 40);
  M3 fails `jacobi_first_sweep_reads_no_scratch` (flag 1) and four more;
  M4 fails `jacobi_alternation_leaves_flag_clear` (run(s, 1) and run(s, 3)
  flag 0 on the swapped field), `jacobi_pressing_air_side` and test 5
  (flags [0, 0, 0]);
  M5 fails `jacobi_alternation_leaves_flag_clear` (even counts flag 1),
  test 4 and test 5. As the brief names, and more. See M7.
- **The gate**, read in the logs: import 0 lines of error or warning; unit
  1031 run, 1031 passed, 0 WARNING and 0 SCRIPT ERROR lines, "no script
  error (Godot's exit status 0)", 282 s; integration 11 run, 1 passed, 10
  skipped, no script error. I did not rerun the suite (the controller's).

## The law

**The proof, redone.** Buffers: p holds p0; sweep k (from 0) reads the
buffer that holds p(k) and writes p(k+1) over p(k-1), sweep 0 over scratch.
Sweeps of even index write p_next, of odd index p. The comparison is made
per cell before that cell's store, and each cell is stored once a sweep, so
`dst[c]` is p(k-1)[c] when it is read.
- Count 0: no sweep, no copy, the flag untouched, p untouched.
- Count 1: `against_over` false, `against_cur` true (0 == 0 and 1 % 2 == 1):
  clear only if p1 = p0; the copy then moves p1 into p.
- Count 2: sweep 0 compares nothing; sweep 1 has `against_over` true and
  `against_cur` false (2 % 2 == 0): clear only if p2 = p0, and p2 is in p.
- Even n: clear only if p(k+1) = p(k-1) for k = 1 .. n-1; the odd k give
  p(n) = p(n-2) = ... = p0, and p(n) is in p.
- Odd n of 3 or more: the odd k give p(n-1) = ... = p0; the last sweep (k =
  n-1, even, so it writes p_next) adds p(n) = p(n-1); so p(n) = p0, and the
  copy stores into p what p holds.
- The other way: if p(n) differs from p0 in a cell, then for an even n two
  neighbours of the chain p0, p2, ..., p(n) differ in that cell, which is a
  store by a sweep of odd index other than the value it overwrites; for an
  odd n either p(n) differs from p(n-1) there (the last sweep's comparison)
  or p(n-1) from p0 (the even chain, n-1 of 2 or more). The flag is set.
- The rule is stricter than "the result equals the start" only for a cycle
  longer than 2 whose length divides the count; it then errs awake, as the
  design says.
I agree with the header's and the brief's argument at every count.

**What the proof leaves out: p_next.** A solve whose flag is clear leaves p
as it was; it leaves in p_next the field of the sweep before the last, the
other field of an alternating pair. Readers and writers of `p_next` in
`src/` (grep, whole tree):
- `src/liquids/twin/stage_jacobi.gd`: `run` (127-136: `dst`, the copy after
  an odd count) and `_sweep` (215: `dst[c]` in the comparison, which is
  p_next for sweeps of even index from 2; 217: the store). Sweep 0 does not
  read it: `against_over` is false and `and` does not evaluate `dst[c]`.
- `src/liquids/liquid_state.gd:179, 356`: the declaration and the zeros.
- `src/liquids/twin/liquid_twin_solver.gd`: `save` (307-316) holds
  particles, live, p, spigot, tick and spawns_taken; `load` (319-350)
  restores p alone and marks the solver awake; `state_hash` (353-368) folds
  the particles, p and the spigot. None reads p_next. No other stage of the
  twin, `LiqMerge` and the readback included, names it.
- `src/cells/liquid_bridge.gd`, `src/liquids/bridge_readback.gd`,
  `liquid_readback_layout.gd`, `liquid_readback_hold.gd`: no mention.
- The device: `liquid_gpu_frame.gd:486` (the buffer), 
  `liquid_dispatch_plan.gd:228, 350-369` (the exchanged set, the rows),
  `src/shaders/liquids/liq_jacobi.glsl:74, 141, 158`. `LiquidGpuSolver`'s
  hash and save go through a twin over the downloaded state, so the same
  keys.
So neither the hash nor the save covers p_next, and nothing follows from
either. Beyond that, p_next is no hidden state at all: after a solve of n
sweeps (n of 1 or more) it holds p(n-1) for an even n and p(n) for an odd
one, a function of the solve's inputs alone, whatever it held before. A
substep skipped after a clear flag would have had the same inputs as the one
before it and would have left p_next word for word as it stands. Confirmed
by a run (below): the tracer scene driven 116 substeps with the skip on and
off ends equal in particles, p and p_next, with p_next other than p in 30
cells; and a save taken at rest, loaded into a fresh solver (p_next zeros),
runs one substep, sleeps, and holds the hash and the same p_next. The next
substep's stages read p and never p_next (`stage_gradient.gd` reads p).

**Stale reads.** Sweep 0 reads nothing of `dst` (above). Sweep 1 reads in
`dst`, which is p, the start field: state, not scratch. Sweeps from 2 read
in `dst` only what sweep k-2 of this solve wrote, every cell (a sweep
stores every cell). Test 3 sets every cell of p_next to 1000 + its index,
so a first sweep that compared would set the flag at every cell: M3's log
shows it ("run(s, 2) over p_next [1000, ...]: ... flag 1").

**The verdict is a function of the state.** It depends on p0, p1 and p2
(M5), never on p_next's old content, so skip-on and skip-off runs and a
loaded solver agree on the verdict as well as on the state. Test 3 holds
that.

## The derivations, redone by hand

Water's `inv_rho` is (2^20 << 16) / 2^20 = 65_536 (`stage_density.gd:193`,
`density_ppm` 1000000); the division is toward zero
(`LiquidMath.div_oriented_i64`); the band is `P_SETTLE_Q` = 1.

- **Test 1.** `_pair` on a 4x3 state: cells 5 = (1, 1) and 6 = (2, 1) FLUID,
  the ring WALL on the other three sides of each (cells 4, 1, 9 and 7, 2,
  10). Cell 5 gathers cell 6 alone, a FLUID side of its row at the mean
  (65_536 + 65_536) / 2 = 65_536: terms [1, 65_536, 65_536 * 40 =
  2_621_440], p_new = (2_621_440 - 0) / 65_536 = 40, delta -60, written.
  Cell 6: [1, 65_536, 6_553_600], p_new 100, delta +60, written. Ring cells
  write 0 over 0. Every sweep swaps. run(s, 1): the one sweep has
  `against_cur`, 40 stored where 100 was read, flag 1, the copy gives [40,
  100]. run(s, 2): sweep 1 stores [100, 40] into p over [100, 40], flag 0.
  run(s, 3): sweep 2 stores [40, 100] over p_next's [40, 100] and, last of
  an odd count, 40 where it read 100: flag 1, the copy gives [40, 100].
  run(s, 40): flag 0, the start. I agree with every figure.
- **Tests 2 and 3.** `_column` on a 3x5 state: cell 4 AIR, 7 and 10 FLUID
  water, div 0 at 7 and -3276 at 10 (v 7 and v 10 at 3276, v 13 at 0).
  Cell 7 gathers the AIR cell 4 (weight its own 65_536, p_air 0) and cell
  10 below (S24: the lower cell's inv_rho, 65_536): terms [2, 131_072,
  65_536 * p10], p_new = p10 / 2. Cell 10 gathers cell 7 above (its own
  inv_rho): [1, 65_536, 65_536 * p7], p_new = p7 + 3276. At [3274, 6550]:
  cell 7's p_new is 3275, delta 1, held at 3274 by the band; cell 10's is
  6550, delta 0. A fixed point, as `jacobi_settle_fixed_point` derives.
  Test 2: the AIR cell 4 holds 777; an AIR side contributes `p_air` (0),
  not its p word (`terms`, line 160), so the 777 feeds nothing; sweep 0
  writes [0, 3274, 6550] into p_next and compares nothing; sweep 1 writes
  the same into p, 0 over 777: flag 1; later sweeps store what stands. A
  second run(s, 2): flag 0. Test 3: sweep 0 writes the field over the 1000s
  without comparing, sweep 1 writes it over itself: flag 0 after 2 and
  after 40. I agree with every figure, and the Break lines are M2's and
  M3's logs.
- **Test 5** (pinned by replay). What it asserts: the scene is at its rest
  (substep 80, the hash); one sweep from the rest pressure changes 30 cells
  by up to 11 quanta and gives exactly the p_next the last substep's solve
  left; two sweeps and 40 give the rest pressure back; flags [1, 0, 0].
  That is enough: p1 differs from p0 (not converged), p2 = p0 (period 2),
  and the 40-sweep flag is the driver's own verdict. The inputs: after
  stage 7 no stage stores `div`, `inv_rho`, `type` or `p_air` (grep of
  every store in `src/liquids/twin/`: `stage_density.gd:194, 200, 202` and
  `stage_divergence.gd:48` alone), so the state holds them as substep 80's
  solve had them; and the assertion `one_p == passed` ties it by value,
  since substep 80's flag was clear, its p(39) is its p(1), the sweep of
  the rest pressure on that substep's inputs. The scene is driven with the
  skip on, and 80 substeps ran (test 4's counts [80, 12]). My run printed
  the same 30 cells and 11 quanta.

**Test 4's comment and Break line** agree with the replay
(`p1_printer.log`): the tracer in row 4 through substep 12, row 5 at 13,
one row every 13 substeps, row 10 at 78; seven displaced, the mercury and
the six waters of its sub-column each one row up; the last particle store
in substep 78; rest at 80. The Break line is M1's log: rest -1 within
`SCENE_LIMIT` on the same hash.

## The design's text

6.3's paragraph and 6.4's pointer and paragraph say what the code does. The
rule's sentences are the brief's. "A solve that came back to its first
field by a longer cycle would set it" is right (p2 differs from p0). The
test names exist (`jacobi_alternation_leaves_flag_clear`,
`twin_tracer_pool_solve_alternates_at_rest`). The cited files exist
(`tests/perf/liquids/settling/REPORT.md`,
`tests/perf/liquids/settling/diagnosis/a7/task-A7-sleep-defect.md`, the
latter byte for byte the ledger's note). Figures: 30 cells and 11 quanta
are the replay's and test 5's pins; six columns by seven rows and an eighth
of mercury are the scene's (columns 1 to 6, rows 4 to 10, one particle of
`SPAWN_AMOUNT_Q`); -0.987 is the note's and `eig.py`'s (rerun: -0.98718 for
6x7); 46, 46, 63 and 103, no end hash moved and the 157 rows are
`record_a_compare.txt`'s. "A region closed on every side by walls swaps two
fields for ever" holds beyond the two-cell test: the checkerboard mode of a
sealed region has factor -1, and in my random pools 35 of 250 ended in an
exact alternation. The nits are M3's.

## The device

`src/shaders/liquids/liq_jacobi.glsl` is unchanged and keeps the per-sweep
comparison (`if (kept_value != cur)`, line 138). Nothing that runs headless
asserts that the twin and the shader agree on the flag: the ten GPU tests
of the integration suite are skipped without a RenderingDevice
(`gate_integration.log`), and the unit suites that read the shaders
(`test_liquid_shaders.gd`, `test_liquid_dispatch_plan.gd`,
`test_liquid_gpu_frame.gd`) check text splicing, bindings, the early-out
and the rows, never the flag's rule. The shader was already behind the twin
before this task (it has no `p_air` and weighs a vertical face by the mean:
lines 84-108, against S22 and S24), so stage 8's windowed parity is the
device tasks' in any case. On a device today the old rule only errs awake.
The sandbox builds a `LiquidGpuSolver` (`src/cells/cells_sandbox.gd:161`),
so until the port a windowed pool of this kind does not sleep, as before.

What a port needs that the three hunks do not show:
1. **What the dispatch must tell a sweep.** Two facts, `against_over` and
   `against_cur`: four cases (first sweep of a longer solve: neither; a
   later sweep: the overwritten buffer; the last sweep of an odd count of 3
   or more: both; a count of 1: what it read alone). The push block has
   `part` and no sweep index or count, and `jacobi_rows` emits one row for
   every sweep, so this is new parts or a new field, and
   `plan_jacobi_rows`, the rows in `test_liquid_shaders.gd` (441, 949) and
   `LiquidGpuSolver.run_jacobi(n)` (any count) change with it.
2. **Which buffer it reads.** Its own cell of the buffer it writes: in the
   shader's names always `p_next[c]`, which is the buffer p under the
   exchanged set. The binding is already read and write. The header's
   order-free paragraph (28-33) must be restated: an invocation now reads
   its own cell of the written buffer before storing it, and no other
   invocation touches that cell.
3. **The first sweep must not compare.** On the device p_next persists: it
   holds the other field of an alternating pair, what the parity harness
   uploaded, or what stood before a load. A port that compared there would
   make the verdict depend on scratch. The parity test needs test 3's case
   (p_next set in every cell) and test 1's (counts 1, 2, 3, 40 on an
   alternating field), comparing the `changed` words.
4. The shader's header (6-7 "bit-equal", 17-18 the rule) and the design's
   last sentence (M3) are rewritten then. By M5 the device could make the
   read in the second sweep's dispatch alone with the same verdict; that is
   a choice for the device task, to be stated if taken.

## What I ran

All through `tests/godot_safe.sh`, one Godot process at a time, each under
`GODOT_SAFE_TIMEOUT`; every run ended "no script error". Scratch:
`/private/tmp/claude-501/s/920716249564/scratchpad/a8_review/` (my script
`check_law.gd`, a copy of the implementer's focused runner, four logs). No
broken copy of the tree was made, so there was none to remove; the scratch
files are left for the controller to keep or drop.

1. `check_law.gd` (11 s; `check_law3.log` is the final run). On 250 random
   walled states 3 to 7 cells a side (random inner walls, FLUID cells at
   one or five inverse densities, AIR cells with or without `p_air`, a
   divergence or none, stale p on any cell), each from its random p and
   from the p that 300 or 301 sweeps leave, at the counts 0 to 8, 39, 40
   and 41, each solve run twice over different random p_next: the fields
   f[k] are taken by single sweeps, and the checks are
   - p after `run(s, n)` is f[n];
   - the flag is 1 exactly when some k of 1 .. n-1 has f[k+1] other than
     f[k-1], or n is odd and f[n] is other than f[n-1];
   - the flag is the same as `(n >= 2 and f[2] != f[0]) or (n odd and f[n]
     != f[n-1])` (M5);
   - a clear flag has f[n] = f[0];
   - p_next after the solve is f[n-1] for an even n and f[n] for an odd
     one, and the same over either scratch.
   Output: "LAW: 6000 solves; flag clear on a converged solve 2315, clear
   on an alternating one 175 (of them on an odd count 0), set with the
   result other than the start 3510, set with the result equal to the start
   0; faults 0".
2. The same script, the tracer scene with the skip on and off, 116
   substeps: "TRACER: rest on 80 off 80; counts on [80, 36] off [116, 0];
   hash equal true; live equal true; particles equal true; p equal true;
   p_next equal true; at rest p_next differs from p in 30 cells by up to
   11". Then a save at rest loaded into a fresh solver and one tick: "LOAD:
   hash before the tick equals the saved solver's true; after a tick true;
   substeps run 1, skipped 11; p_next equals the saved solver's true".
3. The focused runner on `test_liquid_pressure.gd`,
   `test_liquid_probes.gd` and `test_liquid_surface.gd` on the tree as it
   stands (28 s): 41 run, 0 failed, no warning line.
4. Outside Godot: the strips and diffs above, `git hash-object` over S19's
   files, `eig.py` rerun.

No new entry in `~/Library/Logs/DiagnosticReports` (the newest is of
2026-12-16).

## What I did not verify

- The whole unit suite and the integration suite: read in the gate's logs,
  not rerun.
- The mutants' sources (M7), and no mutant of my own was run: the two I
  would have added are either equivalent (`k == 1`) or killed by test 1 on
  paper (a comparison with `s.p` or `s.p_next` in place of `dst`).
- The run of record on the remedy copy: I read `record_a_compare.txt` and
  checked that g1's source is this tree's but for comments; I did not read
  the 47 job logs.
- Anything on a device: no windowed run, no shader compiled.
- A cycle longer than 2: none arose in 6000 solves; the rule errs awake on
  one by the proof, not by an observed case.
- The settling REPORT's and the older liquids REPORT's other passages that
  cite the tracer's old figures (`tests/perf/liquids/REPORT.md` near 2775,
  the design's 6.4 history paragraph of 2026-11-09): history, the
  controller's.

## Processes stopped

None. Nothing was signalled; the other Godot processes on the machine were
left alone.
