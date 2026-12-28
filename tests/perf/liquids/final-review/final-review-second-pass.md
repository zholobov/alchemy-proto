# Final review of the liquids plan: the second pass

2026-12-27. The same reviewer as `final-review.md`, which stands as written and
is not changed by this pass. Everything here was read from the scratch copy of
`c50c3cf` (`git archive`), not from the checkout, which a fix dispatch was
writing. No Godot run was made in this pass: it is a reading pass, and no
question of it needed a run. Nothing in the checkout was changed but this file.

Scope, as bounded by the coordinator: (1) the stages the brief's point 4 named
by risk that the first report lists as not read, each read whole beside its
twin for: a product, sum or shift that passes a word where the twin's does not;
a signed shift of a negative; a division whose rounding differs; an order of
invocations that matters where the twin has an order and the device has none; a
value read from a buffer and reused behind a store to its word, against
`tests/perf/exact_arith/STAGES_REREAD.md`'s verdict for the stage; (2) the
header of `src/liquids/liquid_gpu_frame.gd`, lines 1 to 317, statement by
statement against the code below it.

## Result

| | count |
|---|---|
| Critical | 0 |
| Important | 0 |
| Minor | 5 (all in the frame's header: comments of a `.gd` file) |

Every file of item 1 equals its twin within the documented ranges. No stage
text needs a change, so nothing of this pass owes a windowed run on either
driver. The four triage rows: A8 fixed, B5 fixed, B6 fixed, B8 gone (overtaken
by the seal's rulings; safe as built).

## 1. The stages, file by file

Paths are under `src/shaders/liquids/` for the device and `src/liquids/` for
the twin.

### `liquid_math.glslinc` (368 lines, whole) against `liquid_math.gd` (488, whole) and `src/cells/fixed_math.gd` (`hash32` and its constants)

**Equal within the documented ranges**, routine by routine:

| routine (include's lines) | twin | note |
|---|---|---|
| `udivmod64_32` :77-90 | `LiquidMath.udivmod64_32` | the same 32 rounds and the same carry test |
| `mul_div_u`, `div_oriented`, `mul_div_oriented` | the same names | quotients toward zero by sign and magnitude, as the twin's |
| `div_oriented64` :151-161 | `div_oriented_i64` on the joined words | the same quotient while the caller's high word is under the divisor, which every caller read in this pass shows (`sample_lattice`, `mean_of`, the spigot's spread) |
| `add64`, `carry_of`, `sub64`, `less64`, `mul64` | the same | two-word arithmetic with the carry formed from unsigned compares; no signed shift of a negative |
| `mul64_32` :230-246 | the same | the include takes the wrapping product where the twin asserts the high word 0: a difference outside the documented range alone (the device wraps in silence where the twin stops) |
| `shr64` :254, `mul_shr` | the same | shift counts 1 to 31, which the twin asserts; the high word is shifted as a signed word by design (an arithmetic shift is what the twin's `>>` does) |
| `umul64_low`, `hash_fold` :291-307, `hash32` | `FixedMath.hash32` | the three constants (`_GOLDEN_GAMMA`, `_MIX_1`, `_MIX_2`) as two words each equal FixedMath's; the result is the low 32 bits, as the twin's `& 0xFFFFFFFF` |
| `thermal_mass_fine` :334-342, `ambient_energy_of` :357-368 | the twin's fine mass and `FixedMath.mul_div` of the ambient energy | equal |

The include reads no buffer (STAGES_REREAD: clear; so read). Its lines 20-23
and 196-198 still name `less64` "the settle stage's compare": already on the
carried list (W1), not counted again.

### `liq_g2p.glsl` (253, whole) against `twin/stage_g2p.gd` (165, whole) and the code of `twin/stage_buoyancy.gd` (part 1's twin)

**Equal within the documented ranges.** `sample_lattice` :126-150 (the sum by
`mul64` and `add64`, the quotient by `div_oriented64`; the sum's magnitude is at
most the weight sum times 2^31, so the high word is under the divisor); `blend`
:154-158 (`mul_div_oriented(delta, flip_num, flip_den)` is the twin's
`div_oriented_i64(delta * FLIP_NUM, FLIP_DEN)`; the twin asserts that the
differences and the sum fit a word); the rest rule compared from both ends
(equal to `absi(x) < REST_SPEED_Q` for every word); the cap; `quantum`
:209-214; buoyancy's clamp before the sum :232-236 (equal to the twin's
`clampi(vy + term)` for every word).
Order: an invocation writes its own particle's velocity words and reads the
lattices, which no invocation of it writes. Re-read: the record's table says
clear, and the text agrees (the position is used before the stores at
:203-204; `vy` is the operand of its own store).

### `liq_merge_split.glsl` (785, whole) against `twin/stage_merge_split.gd` (436; all code and the size rule's header)

**Equal.** What I checked myself and did not take from the header:

- `join` :489-507 is `_join`: the five means (two position words, two velocity
  words, the sink credit) through `mean_of` :466-477 before the stores of the
  amounts, then the four sums into `i` and 0 into `j`, in the twin's order.
- `mend_run` :537-576 is `_mend` with `_sliver_pair`. The device finds a
  sliver's partner by two scans where the twin asks for the list's lowest
  pair; they agree because a join grows one particle, kills another and
  changes no key, and no particle before the walk's place is grown: a sliver
  before the walk's place has no partner and gains none, so the first scan's
  first partner before `i` is the list's lowest, and the second scan's
  partners behind `i` come in the twin's order.
- `merge_run` :584-611 is `_merge` with `_lowest_pair`: partners only behind;
  the bound `least` only passes over particles that can have no partner (a
  join grows an amount or kills its particle: the record's "held by a law");
  the count falls by one a join and the walk stops at `merge_above`.
- `divides_at` :626, `lone_divides` :637-652, `splits_due` :665-676 are
  `_split`'s clauses, `_lone` and the flight test asked last. Part 0's count
  of the splits due does not depend on the pool, and no clause for a later
  particle depends on an earlier particle's halving: a halved original stays
  live with its key and its place, and its half lands outside the run.
- `split_run` :694-724: the cell's t-th split is number `before + t`, is made
  while `before + made` is under the free slots, and lands in slot
  `SL_FIRST + before + t`, which is the index the twin's append gives it, the
  cells in index order (R91's tie-break, P3). The half is a copy of every word
  (:711-713), the four sums halved by `div_oriented(whole, 2)`, the twin's
  `whole / 2` for a negative as well; the offset forward inside the cell,
  else backward (R91); the axis by `hash32(run seed, tick, cell,
  SPLIT_AXIS_SALT) & 1`.
- `sum_splits` :728-740 runs in the first invocation alone (:779): the running
  sums, `SL_FIRST`, `SL_FREE`, and `sc.live` stored last.

Order: part 0 and part 2 are one invocation a cell, which writes its own
cell's particles and, in part 2, the slots the serial part 1 reserved for it;
the wake is an atomic. Re-read: the record's rows for `join`, `mend_run`,
`merge_run`, `lone_divides` and the rest were held against the text line by
line; each verdict stands.

### `liq_spawn.glsl` (145, whole) against `twin/stage_spawn.gd` (241, whole)

**Equal.** `open_spawns` :99-110: `taken = min(count, capacity - first)` is the
twin's taking while a slot is free; the header's words, the readback's count
word, the changed flag when any was taken, `sc.live` stored last (the record:
a place at the base, mended; `first` and `taken` are used before that store).
`spawn_entry` :113-128 writes every word of its slot (:119-121: zeros, then
the position from the low and high 16 bits of `hash32(run seed, tick, cell,
rank)`, the substance, kind, amount and energy). Part 1 is one invocation an
entry on its own slot.

### `liq_spigot.glsl` (180, whole) against `twin/stage_spigot.gd` (189, whole)

**Equal within the documented ranges.** The total, the share and the carry
(unsigned), the full particles, the rest and the count; the spread
`hash32(seed, tick, substep, n) % (2 * spread + 1) - spread`; `mul64(aim_y,
-f)` for the twin's `-aim_y * f` and `div_oriented64` by `FRAC_ONE`; the cap;
the nozzle's position; the energy by `ambient_energy_of`; the two sums. One
invocation by local size 1, so the walk's order is the twin's.
Two differences, both by design and neither a change of a law-abiding result:
the twin stores the carry first and the device last; the twin asserts
`fits_pool` against the pool's free slots where the device refuses against the
CPU's cover (`k.live`) and leaves `MARK_REFUSED` (:163-166), which the solver
reads (first pass). Re-read: `first` is held by order (its last use is the
store of `sc.live`, :178), as the record says.

### `liq_merge_compact.glsl` (166, whole) against `LiqMerge._compact` (`twin/stage_merge.gd` :186-222)

**Equal.** `compact` :131-157 walks the substance ids from 0 and the three
kinds, and takes a slot for `sub != 0 && merge_count[at] != 0`, which is the
twin's walk from id 1 skipping a count of 0, in the same id-then-kind order;
the slot's words are the twin's (`put_slot` :105-115: the amount widened by
its sign, the energy's two words); the two solute sums are ranked by the same
test (`second != 0 && (first == 0 || second < first)` for the twin's
`id_b != 0 and (id_a == 0 or id_b < id_a)`); the slots a cell does not use are
cleared (:154-156), where the twin's fresh readback is 0.
A fifth or later key goes to the overflow list (`log_key` :84-101) with the
key `k.capacity + at`; `at` is `(cell * sub_cap + substance) * 3 + kind`
(`liquid_readback.glslinc:136`), so the sort by key on the CPU
(`LiquidReadbackLayout._overflow`, :253-275) puts the fifth keys behind the
particles' entries and among themselves in cell, id, kind order: the twin's
order of appending. The entry's solute words are 0 and the CPU reads them only
for a key under the capacity, so a fifth key's entry has the twin's five
fields. A list past its room (`list_room`, a cell an entry) is counted and
not stored (:86-88), and the count past the room sends the readback down the
slow road (`liq_merge_escaped.glsl:136`, seen at the line; the solver's road
read in the first pass), exact by construction.
Order: one invocation a cell writes its own cell's slots and its own cell's
scratch words; the overflow entry is reserved by an atomic add and ordered by
its key on the CPU: the order-free claim holds. Re-read: `first` :136 and
`second` :137 are used at :137-145, and the two stores at :150-151 are each
the store of the local's own word, `second`'s first; the record's verdict (a
place at the base, mended) matches the text.

### `liq_compact_scan.glsl` (119, whole) and `liq_compact_scatter.glsl` (115, whole) against `LiqCompact.run` (`twin/stage_compact.gd`, 34, whole)

**Equal.** The twin walks the slots under `live` in index order and puts each
survivor (amount not 0) at the count of the survivors before it. The device
forms that count in two steps: the survivors of the blocks before (scan part 1
by atomic adds, `:111-113`, ranged by `min(sc.live, k.capacity)`; part 2's
running sum, `:88-98`, in the first invocation alone, `:115`) and the
survivors of its own block before it (scatter `move_out` :75-91, at most 63
reads, all of slots under the particle's own index and so under the old
count). The sum of the two is the survivor's rank, one index a survivor, so
part 0's stores into `moved` meet no other's; part 1 copies the slots under
the new count from `moved` (:109-113). `sc.live` becomes the count (:97).
With nothing dead both scatter parts return (:101-103) and the particles
stand, as the twin's `n == i`.
The twin shortens its array; the device leaves the slots past the count as
they were. That is the stale-slot shape, and both stages hold their ranges to
it: scan part 1 by the device's own live count, scatter part 0 by `CO_OLD`
(the count the scan read, :99, :105), part 1 by `CO_NEW` (:100, :109). The
dispatch must cover the device's live count for the scan to see every
survivor: that is the CPU's cover, read in the first pass.
`block_count()` is `ceil(capacity / 64)` (`liquid_apply.glslinc:114-116`):
1728 at 96x72, as the scan's header says.
Order: part 0 of the scan writes a word a block; part 1's only stores are
atomic adds; part 2 is one invocation; the scatter's parts are as above. The
order-free claims hold. Re-read: `sum_blocks` adds a block's count in the
statement that reads it, before the store to its word (:92-93), and reads
`sc.live` once (:95) before its store (:97): the record's "mended" and "held
by order" match; the scatter stores `moved` in part 0 and `particles` in part
1, neither a buffer the locals in use were formed from: clear.

## 2. Findings

All five are stale or loose sentences of `src/liquids/liquid_gpu_frame.gd`'s
header. Each fix is a change of comments in a `.gd` file: none owes a windowed
run; the unit suite under `-d` is the check (the static guards read the file).

**S1 (Minor). `liquid_gpu_frame.gd:103-104`: "Ten buffers beside the
state's."** `non_state_rows` (:572-582) makes twelve: `u_src`, `v_src`,
`driver`, `readback`, `settle_orders`, `layer_merge`, `layer`, and the five of
`LiquidApplyLayout.rows` (`liquid_apply_layout.gd:202-208`). The paragraph
counts ten and the layer's two are told in a later paragraph (:169-181), added
at Task 23b. Shown by: `LiquidGpuFrame.non_state_rows(3, 2).size()` is 12.
Smallest fix: "Twelve buffers", with the layer's two named in the list or
pointed to.

**S2 (Minor). `liquid_gpu_frame.gd:98-99`: "Both are the parity harness's
and the hash's; neither runs per tick".** Of `write_state` this is not so: its
one caller in `src` is the slow readback (`liquid_gpu_solver.gd:1484`, inside
a tick whose readback is not whole); an upload goes through
`write_state_over` (:607). `read_state` is also the save's, the load's and
the slow readback's (`_download`, `liquid_gpu_solver.gd:637, 676, 696, 728,
1478`). The sentence that follows ("A readback or a save walks the state's
rows") already says half of it. Smallest fix: name the callers as they are
(the download, the hash, the save, the load, and the slow readback, which
alone runs within a tick and alone calls `write_state`).

**S3 (Minor). `liquid_gpu_frame.gd:204-205` (and by it the bare "REPORT.md" of `:279`):
"REPORT.md beside it".** No `REPORT.md` stands in
`tests/perf/liquids/device_stall/` at `c50c3cf` (its files: `stall_probe.gd`,
`call_timing.gd`, `settle_timing.gd`). The record is
`tests/perf/liquids/REPORT.md` (the stall at its line 4688, "Part 4: a write
that waits" at 4861), as the probe's own header says
(`stall_probe.gd:8`). The same words stand in
`tests/integration/liquids/test_liquid_lost_read.gd:16`. Smallest fix: the
record's path in both.

**S4 (Minor). `liquid_gpu_frame.gd:263-264`: "The readback's stamp is the
first store of the build's last dispatch".** In `liq_merge_escaped.glsl` the
store of `RB_NONCE` is line 114, the eighth store of `head` (:107-114, behind
`RB_LIVE`, `RB_CHANGED`, the spigot's three, `RB_ESCAPED_COUNT` and
`RB_WHOLE`), in the row-0 invocation of the last dispatch, whose other rows
run beside it. What the sentence is there to say holds (the stamp is not the
dispatch's last act, so it does not prove a dispatch that ended midway).
Smallest fix: "among the first stores of the build's last dispatch (the
header's, in the invocation of row 0)". I saw the stage at these lines only:
it is not read.

**S5 (Minor). The header's count of doors and of uniform sets.** (a) `:13`
and `:185` say three doors (a write, a read, a dispatch recorded), and `:28`
names four under the same word: "The doors (write, read, record, submit)";
`submit` (:922-928) takes no wait and is no door of the gate. (b) `:139-141`
says a stage has "one uniform set, or two for a file whose dispatches
exchange two of its buffers", and `:173` puts the layer's runs "on a third
uniform set of each" of the two merge files; in `_make_stages` (:1250-1315)
each of those two files has two sets, the declared one and the layer's (they
are not in `EXCHANGED`), and `liq_seal` has a set a buffer besides
(`_make_seal_sets`, :1318-1331). Smallest fix: `:28` "the doors, and submit";
`:139-141` name the three kinds of second set; `:173` "a second uniform set
of each (the plan's third kind, SET_LAYER)".

## 3. The four triage rows

| row | the item | now | why |
|---|---|---|---|
| A8 | merge and split one serial walk a cell; R91, R78; the device's appended indices equal the twin's | **fixed** | read in full above: the walk a cell, the join's bound, the half in its particle's cell, and the slot `SL_FIRST + before + t` equal to the twin's append index. R79's `expand` is the CPU's (`stage_spawn.gd`), read with `liq_spawn` |
| B5 | I1's stale-slot shape: every particle dispatch of the boundary ranged; a tick-level parity with a falling live count and a rest, the verdict compared | **fixed** | the stages of this pass: `liq_spawn` and `liq_spigot` write every word of a slot (`liq_spawn.glsl:119-121`, `liq_spigot.glsl:133-135`); `liq_merge_split` reaches particles through the cell lists alone and writes a half's slot whole (:711-713); the compaction's two stages are ranged by the device's count, `CO_OLD` and `CO_NEW` (above). The apply parity runs every case over stale slots (`LiquidParity.stale_fill`). The tick-level case is the tick parity's clause 11 (`tests/integration/liquids/test_liquid_parity_tick.gd:192-209`, `compare_width_box` :902): the width box replayed boundary by boundary to its sleep after tick 69, the state and the live count compared after every apply and the verdict after every tick's substeps; in it the live count falls (190 after tick 6, 186 before tick 20: `tests/unit/test_liquid_apply_pack.gd:1343-1344`). Outside this pass and not read: `liq_cell_lists.glsl` and the edits' stage |
| B6 | R113: every serial walk one invocation, by local size 1 or under the text guard | **fixed** | every one-group row of the plan (`liquid_dispatch_plan.gd:321, 360-374, 409`) is a file of local size 1 (`liq_spigot`, `liq_turn`, `liq_seal`) or a part whose first line is the first-invocation test (`liq_cell_lists.glsl:88`, `liq_compact_scan.glsl:115`, `liq_spawn.glsl:136`, `liq_merge_split.glsl:779`), held by `_serial_part_fault` (`tests/unit/test_liquid_shaders.gd:733`, walked over the plan at :1104, its own mutants at :1136-1138) |
| B8 | the push block is full; the boundary's own figures ride as header words; no push word takes a second meaning | **gone** | the first half holds (`SL_FIRST`, `SL_FREE`, `SP_COUNT`, `SP_FIRST`, `SP_TAKEN`, `CO_OLD`, `CO_NEW`, the readback's count words). The second half was overtaken by the seal (R140, R154): `PUSH_NONCE_WORD` is the substep's word and `PUSH_SEAL_AT_WORD` the slots' word (`liquid_gpu_frame.gd:352-360`, told also in `liquid_grid.glslinc:63` and `liquid_readback.glslinc:149-155`). It is safe as built, by a search over every stage's text: `k.substep` is read in its first meaning by `liq_spigot.glsl:122` alone, which no readback's build and no stamp runs; in the second by `build_nonce` (`liq_merge_escaped.glsl:114`) and `liq_seal.glsl:41`; and `k.live` carries the seal's place in `liq_seal` alone, which reads it as nothing else. The carried sentence should be reworded when the list is next kept: "no push word takes a second meaning in a dispatch that reads it in its first" |

## 4. The frame's header, lines 1 to 317

Checked against the code below it (the members :394-471; `buffer_rows`,
`non_state_rows`, `used_words`, `scalar_words`, `push_words`, `nonce_after`,
`seal_fault`; `setup`, `write_state`, `write_state_over`, `_put_state`,
`read_state`; `settle`, `submit`, `submit_recorded`, `write`, `write_over`,
`proved`, `waits_on`, `read`, `read_bytes`; `readback_blocks`, `record`,
`blocks_of`; the counters; `cleanup`, `_notification`, `_release`;
`_make_stages`, `_make_seal_sets`, `_make_buffer`; `_word_for`, `_stamp`,
`_fetch`, `_waited`, `_prove`, `_stage`).

**Statements that do not hold:** the five of section 2 (S1 the count of
buffers; S2 whose `write_state` and `read_state` are; S3 where the record
stands; S4 "the first store"; S5 the doors' and the sets' counts). Nothing
else.

**Statements that hold, by paragraph:**

- The device (:23-29): `setup` forms the rows and the push block before it
  asks for the device (:736-738), so the shape and the block are the frame's
  without one; `available()` is the device's presence.
- The buffers (:31-57): one list read by `setup`, `_put_state` and
  `read_state`; `particles` and `cell_particles` sized by the capacity
  (`buffer_rows`), a state filling `live * PARTICLE_WORDS` and the lists'
  length (`used_words`); the capacity is a cell at `MERGE_ABOVE`
  (`LiquidState.capacity_of`, `POOL_SLOTS_PER_CELL := MERGE_ABOVE`); the
  scalars are 16 words, the four, then the spigot's eight in order with `on`
  as 0 or 1, then the lists' length, the rest 0 (`scalar_words`), which is the
  GLSL block's order as the stages of this pass declare it.
- The constants (:59-86): 32 words; the first 26 as listed, word 12 a 0
  (`push_words`); the last six set per dispatch (`blocks_of`); the names equal
  the block of `liquid_grid.glslinc`.
- The state up and back (:88-101), but for S2: the scalars first, a state
  whose counts lie outside the capacity refused (:881-884), a failed read no
  state at all (`null` at :868, :891).
- The buffers that are no state (:103-135), but for S1: the driver's eight
  words (`LiquidSubstepDriver.WORDS`, :131-139 of its file); `settle_orders`
  is `SETTLE_ORDER_WORDS` (6) a slot, left out of `buffer_rows`, and no file
  of `src` writes or reads it from the CPU.
- The stages (:137-154), but for S5: the bindings from the stage's own text,
  a name that is no buffer failing setup (:1272-1275); a compute list a
  dispatch (`record`, `_stamp`).
- The pressure's two buffers (:156-167): the exchanged set in the sweeps of
  odd index and the copy after an odd count (`jacobi_rows`, plan :468-471).
- The layer's two buffers (:169-181), but for S5's "third": the layer's rows
  run the two merge files on `SET_LAYER` and `liq_layer` on its declared set
  (`layer_rows`); the layer set binds `layer_merge` where `readback` is
  declared (`layer_names`), so a layer stores nothing in the readback buffer.
- The gate (:183-198): `write` (through `proved`), `write_over`, `_fetch`
  (every read's) and `record` each call `settle` first; the five counters are
  as said, the stamp's and the proof's counted apart (`_stamp` adds to
  `_stamps` alone; `_prove` reads through `_fetch` and adds to `_proof_reads`,
  not `_reads`).
- The seal (:200-272), but for S3 and S4: one read of the device (`_fetch`),
  checked by size and by its word before a byte is handed on (`seal_fault`);
  the row is the minimal standard generator's (48 271 modulo 2^31 - 1, from
  399 268 537), shared by the frames of a process (`static var _nonce`);
  every buffer but the readback's is a word longer and sealed at that word,
  the readback at `RB_NONCE` (`_make_buffer`); no stage's text uses a
  buffer's length (a search for `.length()` over the stages finds none); a
  read is from word 0 through the seal's word whatever was asked
  (:1417-1418) and is cut to the words asked (:1440-1441); a plain read's
  stamp is a dispatch with the word and its place in the push block and
  stages nothing (`_stamp`); a build's word is awaited until a read of the
  readback brings it or a state goes up (`_fetch` :1438-1439, `_put_state`
  :848).
- No write behind a wait that gave up (:274-302): `DOUBT_USEC` is 500 000
  (:373); a wait of that or more, a submit's or a read's own, sets the doubt
  (`_waited`), a shorter one with no doubt standing clears what was staged;
  `write` and `write_state` prove first and stage nothing on a failed proof;
  `write_over` and `write_state_over` take the wait and no proof; the proof
  reads the driver's seal, the scalars', then that of every buffer staged to
  (`_prove`). "Every submit of the solver's holds a stage that binds one of
  the two" I checked on the newest, the layer's: `liq_merge_scatter` declares
  `Scalars`.
- A test's alone (:304-313): the four members are set by no other file of
  `src` (a search finds none) and reset by `setup`; the guard names them
  (`tests/unit/test_static_guards.gd:1317-1386`).
- `cleanup` (:315-317): `_release` frees the seal sets, the three kinds of
  uniform set, the pipelines, the shaders, the buffers and the device, behind
  a wait when a submit is out; `_notification` does the same at the frame's
  deletion.

**Statements of the header that are about another file or the engine, not
checked against that file in this pass:** what the stall probe's record shows
(I checked that the record exists and has the part 4 the header cites, not
its figures); that the device takes nothing between a submit and its wait and
that the engine hands a read's bytes on when its wait returns (the engine's);
`LiquidShaders.bindings_of`; `LiquidGpuSolver.upload_state`'s list of the
buffers an upload rewrites (read in the first pass); that behind a settle
phase's apply every order word of the slots in use is 0 (the settle stages).

## 5. What this pass did not finish

Nothing of its scope is left unread. Limits of what was done:

- No run was made. The equalities above are by reading; the windowed parities
  on both drivers at `c50c3cf` are the record's, not mine.
- `liq_merge_escaped.glsl` was seen at lines 106-175 only (for S4 and for the
  slow road's condition) and `liq_seal.glsl` at its eight lines of code;
  `liq_cell_lists.glsl` and `liq_velocity_field.glsl` only through searches.
  They and the other stages the coordinator named (gradient, divergence,
  viscosity, extrapolate, wall_zero, gravity, save_vel, clear, cell_sort,
  surface, layer) and the bodies of the grid and apply includes stay "not
  read" in the record.
- `twin/stage_merge_split.gd` lines 1-87 (its header before the size rule)
  were not read; all of its code was.
