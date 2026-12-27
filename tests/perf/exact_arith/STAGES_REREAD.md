# The liquid stages read against the rule of a value formed from a buffer read

A record, not a test: every function of every file of `src/shaders/liquids/` (the 28 stages and the 4 includes; 29 and 5 since the settling plan's Task 19) read against the stages' rule, for the liquids plan's safety item, part 3. It is one of the things that hold the rule now that no text guard does (`tests/unit/test_static_guards.gd`'s header lists them); beside it stands the forms probe, `gpu_reread_forms.gd`, with its record in `REPORT.md` (probe 5), which says what a driver path makes of each form of such a use.

- **Read at** commit `e6d1eae` (2026-11-15; its base was `cd57344`) by the item's implementer, and **read again** at that commit by the item's source reviewer: 156 functions over 32 files (54 in the four includes, 102 in the 28 stages), by function and a second time mechanically by buffer; no row missing, no verdict wrong, no place.
- **Line numbers** (`L`) are the tree's at the commit that last changed this file, the item's fix round 1b of 2026-11-16. Since the reading the stages have changed in comments alone (`git diff e6d1eae <that commit> -- src/shaders/liquids` holds no statement). A line of the tree before the reading's ten reorders is written `cd57344:file:line`.
- **It is a snapshot.** A stage whose statements change wants the changed function read again and its rows here replaced. What fails for a wrong form is the windowed runner on Vulkan, never run with `--generate-spirv-debug-info`; no headless test can see one.
- **Read again (2026-12-23)**: six tables, `liquid_grid.glslinc` under the includes and `liq_divergence.glsl`, `liq_g2p.glsl`, `liq_clear.glsl`, `liq_p2g.glsl` and `liq_normalise.glsl` under the stages, replaced whole, each function of the file as it stands read against the rule, at commit `4becf8c` for the text (the record's own commit is the one that follows it, and changes no shader). Statements of those files had changed since the first reading, by the settling plan's Task 16 (commit `71c518d`: `liq_divergence` is the outflow alone, `correction` and `at_free_surface` gone; `liq_g2p` part 0 takes the still-field test, `field_at_rest`, and part 1 returns early for every particle that is not gas; the include's `carried_below` and `supported` read the fit test, and the include's push-block comment grew, which moved its lines) and by Task 16b (commit `4becf8c`: `liq_clear` clears three more buffers, `liq_p2g` adds to three more, and `liq_normalise` gains `type_of`, `slabs_density`, `rest_weight` and `air_pressure` and stores the cell's two mass words and `p_air`). The line numbers of those six tables are the tree's at `4becf8c`; the line numbers of every other table are as the bullet above says. The functions now number 159 over 32 files: 54 in the four includes (the grid's include still has 15) and 105 in the 28 stages, from 102 by `liq_divergence` 3 to 1, `liq_g2p` 8 to 9 (`field_at_rest`) and `liq_normalise` 4 to 8. This reading was made once, by function, by a text round, and its rows were spot-checked by the plan's controller; it was not read a second time mechanically by buffer, as the first reading was.
- **Read again (2026-12-23, the settling plan's Task 16c)**: two tables, `liq_gradient.glsl` and `liq_jacobi.glsl` under the stages, replaced whole, each function of the file as it stands read against the rule, at the text of the task's own commit (it changes both shaders and this record together). Statements of both files had changed: `liq_gradient`'s `loss` reads `p_air` for a side that is not FLUID and weighs a v face between two FLUID cells by the lower cell's inv_rho (S22, S24); in `liq_jacobi`, `gather` reads `p_air` for an AIR side and weighs a FLUID side in the cell's column by the lower cell's inv_rho, `sweep` in part 2 reads its own cell of the buffer it writes (`over`) and takes the flag by an atomic before its store, part 0 compares nothing, and the copy after an odd count, now the function `copy_back`, reads both words, takes the flag where they differ and then stores (remedy A: the flag over the whole solve). The line numbers of those two tables are the tree's at that commit; every other table's are as the bullets above say. The functions now number 160 over 32 files: 54 in the four includes and 106 in the 28 stages, from 105 by `liq_jacobi` 3 to 4 (`copy_back`); the atomics 40, 39 in the stages, from 38 by `liq_jacobi` 1 to 2 ("What the table holds"). The two new reads that a store to their own word follows, `over` and `before`, are each an operand of one comparison whose truth value takes the flag by an atomic on another buffer, all before the store: held by order. This reading was made once, by function, by the task's implementer; it was not read a second time mechanically by buffer.
- **Read again (2026-12-23, the settling plan's Task 17)**: one table, `liq_merge_split.glsl` under the stages, replaced whole, each function of the file as it stands read against the rule, at the text of the task's own commit (it changes the shader and this record together). The stage took the size rule: part 0 mends the cell's slivers (`mend_run`), counts (`count_pass`, out parameters), merges above MERGE_ABOVE and counts again, and stores the splits due (`splits_due`, by `divides_at`, the two clauses); part 1's `sum_splits` holds a cell's count to SPLITS_PER_CELL; part 2 counts and splits by the two clauses, at most SPLITS_PER_CELL a cell; `join` takes the sink credit's mean; the wake is one atomic OR at the end of `reshape_cell` where it was two. The new reads that a store to their own word follows are `mend_run`'s amounts, each read in the step that weighs it and named by no statement behind the step's join (merge_run's form): held by order. The line numbers of that table are the tree's at that commit; every other table's are as the bullets above say. `liquid_grid.glslinc` gained the constant `W_SINK_CREDIT` and a re-wrapped comment, its lines from 95 on unmoved, so its table's line numbers stand (they are all past L95; checked against the file). The functions now number 164 over 32 files: 54 in the four includes and 110 in the 28 stages, from 106 by `liq_merge_split` 9 to 13 (`count_pass`, `mend_run`, `divides_at`, `splits_due`); the atomics 39, 38 in the stages, from 39 by `liq_merge_split` 2 to 1 ("What the table holds"). This reading was made once, by function, by the task's implementer; it was not read a second time mechanically by buffer.
- **Read again (2026-12-23, the settling plan's Task 19; ruling R293)**: one table new, `liq_settle.glsl` under the stages, each of its 70 functions read against the rule at the text of the task's own commit (it adds the stage and this record together); and four tables touched. The settle stage stores `particles` through the grid include's `set_particle` alone, and its own scratch `settle_work` directly; its valuing functions store nothing but the scratch, and the values its applying functions use behind a store are operands of the store to their own word (`pass_word`'s `whole`, `pass_amount`'s `held`) or are read in the statement that stores (`cross_over`, `pay`, `finish_pair`): held by order or clear. The best candidate's fields, globals assigned on several paths, are outside the rule by its subject (F16). No place, no value held by a law, no exception, no atomic of the stage's own text. `same_key` moved from `liq_merge_split.glsl` to the readback include (its section LIQUID_READBACK_KEY): its row is the include's now (L241), and `liq_merge_split`'s rows from L443 on are 5 lines less (the define and its comment went above the include, the function and its comment out). `liquid_math.glslinc` gained `less64`, `sub64` and `mul64_32`, which name no buffer (clear, as every one of its functions). The readback include's rows moved by its header's new lines and the new section, and the apply include's by its header's: their line numbers are the tree's at that commit, read from the files; no statement of either changed but the readback include's new section. The functions now number 237 over 34 files: 58 in the five includes (the math include 17 to 20, the readback include 15 to 16, the settle include `liquid_settle.glslinc` none, constants alone) and 179 in the 29 stages, from 110 by `liq_merge_split` 13 to 12 and `liq_settle` 70; the atomics stay 39, 38 in the stages and one in the grid's include ("What the table holds"). This reading was made once, by function, by the task's implementer; it was not read a second time mechanically by buffer.
- **Read again (2026-12-23, the settling plan's Task 20b)**: one table touched, `liq_settle.glsl` under the stages, five rows read against the rule at the text of the task's own commit (it changes the stage and this record together): `begin_pass`, which sets the memo's two counts to 0; `slopes_walk` and `next_class_walk`, the bodies of Task 19's `slopes` and `next_class` under new names, unchanged statement for statement; and `slopes` and `next_class`, which keep a pass's slopes of a class (at most `CLASS_MEMO` = 8 classes) and its next class under a key (at most `UNDER_MEMO` = 9 askings) in arrays that are globals, and read them again at every later asking of the class or key in the pass. A kept value is formed from particle words and used later in the same pass; nothing either walk reads is stored between `begin_pass` and `apply_best` (the valuing functions store `settle_work` alone, through `due`, which neither walk reads; `particles` is stored by `apply_best`'s callees and `finish_pair` alone), and `begin_pass` ends the value's life before the next pass asks: clear, no place, no exception, no atomic. The five rows' line numbers are the tree's at that commit; the stage's other rows keep Task 19's numbers (the header and the memo's globals grew above them, so they are not this tree's). The functions now number 239 over 34 files: 58 in the five includes (`liquid_settle.glslinc` still none, its two new constants `CLASS_MEMO` and `UNDER_MEMO` aside) and 181 in the 29 stages, from 179 by `liq_settle` 70 to 72 (`slopes_walk`, `next_class_walk`); the atomics stay 39 ("What the table holds" names no function count, and none of its bullets moves). This reading was made once, by function, by the task's implementer; it was not read a second time mechanically by buffer.
- **Read again (2026-12-27, settling amendment 3's Task F8)**: two tables new, `liq_settle_plan.glsl` and `liq_settle_apply.glsl` under the stages (the flat law's plan and apply, each function read against the rule at the text of the task's own commit, which adds the stages and this record together); one table touched, `liq_merge_split.glsl`: two rows new (`lone_divides`, `split_clause`, S33's lone particle) and the rows of `splits_due` and `split_run` read again where their test now calls `split_clause` for `divides_at`; and two includes grown, from the guard that no function is defined by two files (`guard_liquids_shared_functions_one_text`): S4's flight test `in_flight`, which `liq_merge_split`, the plan and the first law's stage each need, is the grid include's (its section LIQUID_GRID_FLIGHT), and twelve functions the plan and the first law's stage both held word for word (and the apply `word_of`) are the settle include's, in its three sections LIQUID_SETTLE_WORDS (`word_of`, `amount_of`), LIQUID_SETTLE_CLASSES (`class_of`, `viscosity_of`) and LIQUID_SETTLE_LAW (`speeds`, `guard_open`, `slope_of`, `held_to`, `paces`, `paced_amount`, `sink_gain`, `xshare_amount`); `liq_settle.glsl` lost its copies of the thirteen and renamed its four functions whose names the plan holds with other texts (`pass_takes_part`, `pass_optimum`, `pass_gain_of`, `pass_invocation`), no other change of its text (the file leaves at Task F9). The plan stores the order words (`settle_orders`) alone, by plain stores of its own text and through `op_or`, which reads and stores the one word in one statement; no value it reads from an order word is held in a local across a store (every read of the op word is made where it is used, through `op_of`, `class_at`, `takes_part` and `passed`), and it stores no particle word, so every value formed from a particle word is clear. The apply reads its slot's op word once (`op`) and stores that word last, behind every use; it clears words 1 to 5 through `clear_words`, a call that stores other words than `op`'s; its seat's `v_was` is an operand of the one store to its word and `a_was` is read before the share's store to the amount; `gain` (word 5) is used before `clear_words` stores its word: held by order or clear. No place, no value held by a law, no exception, no atomic of the stages' own text (their particle stores go through the grid include's `set_particle`, whose atomic on `changed` is counted there). `liquid_readback.glslinc`'s comment above `same_key` was reworded in as many lines (its rows stand). Line numbers: the two new tables', the include rows marked F8 and the `liq_merge_split` rows marked F8 are the tree's at that commit; the grid include's rows of the sections DRIVER and STORE stand 19 lines later in the F8 tree than written (the flight section stands between); the other rows of `liq_merge_split` keep the numbers of the tree before F8, and in the F8 tree each stands 28 lines later up to `divides_at`'s end (old L603) and 59 lines later from `splits_due` (old L606) on; the first law's table keeps the numbers of its Tasks 19 and 20b (its F8 text moved by the removals and stands one task more). The functions now number 262 over 36 files: 71 in the five includes (from 58: the grid's 16 from 15, the settle include's 12 from none) and 191 in the 31 stages (from 181 in 29: `liq_settle_plan` 17 and `liq_settle_apply` 4 new, `liq_merge_split` 14 from 12, `liq_settle` 59 from 72); the atomics stay 39. This reading was made once, by function, by the task's implementer; it was not read a second time mechanically by buffer.

## The rule (ruling R165 of the liquids plan, 2026-11-16)

- **Subject**: a value formed from a buffer read, directly, by an expression or through a function that stores nothing, that the source assigns once. Outside the rule: a local assigned more than once (a running sum, a counter, a value assigned on several paths: a variable in every translation, F16), a parameter passed by value (F07), the result of a function that itself stores (F15).
- **Rule**: such a value is not used behind a store to its word.
- **Exception**, only where no order of statements removes the use: one of the value's uses stands, in the text, behind a plain store of the function's own text to that buffer (the path then keeps the value for every use, a loop's next turn among them: F04, F19, F20, F26); named in the stage's header with the parity row that holds it.
- **Never an exception**: a value none of whose uses stands behind such a store in the text (F05); a store through a call (F01, F02, F02b, F08, F10, F12); a store by an atomic (F06).

The forms (`F01` to `F27`) are the rows of `REPORT.md`, probe 5.

Why, in short (`src/shaders/liquids/liq_merge_split.glsl`'s header and `REPORT.md`, probe 5, have it whole): a use behind such a store is right GLSL and right on Metal, and on the Vulkan path of the machine the liquids were built on it can read what the store left.

The reading was made against the rule's first wording (ruling R131 of 2026-11-11: no value read from a buffer before a store to its word, direct or through a call, may be used after the store) and its verdicts are by that letter, which knows no subject and asks the same of a plain store as of any other: a row here may be a parameter passed by value, the locals assigned more than once are named apart as carried, and a use behind a plain store of the function's own text is a place. "What the table holds", at the end, says how the rows stand under R165.

## How a row is read

A **row** is a local assigned once, or a parameter passed by value, whose value is formed from a read of a buffer (the read itself, or arithmetic and calls over it; by data flow, not by a test that guards it). For each: the words it was formed from, its uses, and the stores to those words that can lie between the read and a use. A store is any write of the word: a plain store, an atomic, or either made in a called function to any depth; a read made before a loop is taken with the loop's own stores, at every turn. A store is counted **by word**: a store to another word of the same buffer is named as the nearest store and is no store "to its word". Verdicts:

- **clear**: no store to a word it was formed from lies between the read and any use (the nearest store is named);
- **held by order**: such a store exists and every use stands before it (or is an operand of it), or the word is read again behind it;
- **a place**: a use stands behind a store to a word it was formed from. Twelve were found, each one by the letter only: none was computed wrongly on either driver ("What the table holds"). Ten were put in order at `e6d1eae` and read "a place at the base, mended"; two stand;
- **held by a law**: a use stands behind such a store and the value formed again behind the store is the same value, by a law cited.

Two kinds of local are not rows, and are named where they stand:

- **carried**: a local assigned at more than one place (a running sum, a counter, a value updated on several paths). A sum carried across a walk that stores over the words it summed is used behind those stores by its nature, and no order of statements changes that. It is not what the rule is about, and ruling R165 puts it outside the rule by its subject: it is a variable in every translation (the compiler emits a function variable with several stores, and the engine's optimizing step turns only a local with one store into a value: over the 28 stages 2004 function variables as compiled and 1487 as the Vulkan path's translator received them, with the same calls, functions and `OpPhi`; the record's form F16 holds it), so there is no read to make again;
- **an atomic's own result** (`was`, `slot`, `n`): the value the atomic returned, formed by the store itself.

Push-block words (`k.*`), loop indexes and the invocation's id are not buffer reads and are not listed.

## The includes

**`liquid_math.glslinc`** (20 functions: `udivmod64_32`, `udiv64_32`, `umod64_32`, `mul_div_u`, `div_oriented`, `mul_div_oriented`, `div_oriented64`, `add64`, `carry_of`, `mul64`, `less64`, `sub64`, `mul64_32` (these three since the settling plan's Task 19), `shr64`, `mul_shr`, `umul64_low`, `hash_fold`, `hash32`, `thermal_mass_fine`, `ambient_energy_of`): no buffer is named in the file and none of its functions stores to one. Their parameters hold whatever a caller read; nothing inside can lie behind a store. **clear**, every one.

**`liquid_grid.glslinc`**

| function | local or parameter | formed from | uses | stores between | verdict |
|---|---|---|---|---|---|
| `kept` L133, `side_type` L169, `u_kept` L178, `v_kept` L184, `dominant_of` L213, `is_majority` L218, `rests_in_medium` L271, `flag_word` L284, `sleeps` L296, `idle` L307 | none | reads in the returning statement | | none in the function | clear |
| `stencil` L142 | `sx`, `sy` (by value) and `gx` to `f0` formed from them | the caller's read of a position | L143–162 | stores to its own `out` arrays alone | clear |
| `cell_of_particle` L193 | `cx`, `cy` | `particles` W_POS_X, W_POS_Y | L197 | none | clear |
| `carried_below` L230 | `below` | the particle's position | L231–238 | none; the fit test reads W_AMOUNT (L235) and W_SUBSTANCE (L238) in its tests, with no local | clear |
| `supported` L247 | `c`, `rho_self`, `rho_amb`, `dest` | the position, W_SUBSTANCE, `dominant`, `substance_density` | L250–267 | none; W_KIND (L261) and W_AMOUNT (L264) are read in their tests, with no local | clear |
| `in_flight` L286 (F8, section LIQUID_GRID_FLIGHT; moved from `liq_merge_split` and `liq_settle`, whose rows it was) | `cell` (L287) | the particle's position (`cell_of_particle`) | the two tests (L288, L291) | none: the function stores nothing; `type` and the fit test's words (`carried_below`) are read in the tests | clear |
| `set_particle` L322 | `value` (by value) | the caller's expression, often a read of the very word | L324 (the test), L325 (the store) | `particles[at]` at L325, the store itself; behind it stand `word` (L326), a constant at every call, and `flag_word()` (L327), read then | held by order |

**`liquid_readback.glslinc`**

| function | local or parameter | formed from | uses | stores between | verdict |
|---|---|---|---|---|---|
| `merge_index` L134, `sign_word` L140, `build_nonce` L152, `list_room` L158, `slot_base` L164, `vel_base` L170, `escaped_base` L176, `overflow_base` L181, `row_base` L187 | none | the push block | | none | clear |
| `merge_entry` L199 | `cell`, `substance`, `kind` | the particle's position, W_SUBSTANCE, W_KIND | L204 | none | clear |
| `first_of` L209 | `id_a` | W_SOLUTE_A | L211 | none | clear |
| `other_id` L216 | `id_a`, `id_b`, `new_a`, `new_b`; `first` (by value) | W_SOLUTE_A, W_SOLUTE_B; the caller's claim | L219–228 | none | clear |
| `same_key` L241 | none | reads in the returning statement (`particles`; in this include's section LIQUID_READBACK_KEY since the settling plan's Task 19, moved from `liq_merge_split`, whose row it was) | | none | clear |
| `first_id` L255 | `claim` | `merge_solute_a[at]` | L257 | none | clear |
| `second_id` L262 | `claim`; `first` (by value) | `merge_solute_b[at]`; the first claim | L264 | none | clear |
| `put_pair` L273 | `lo`, `hi` (by value) | the caller's reads of the scratch (`merge_*`, `escaped_*`) | L274, L275 | `readback` at L274, before the use of `hi`: a buffer neither was formed from | clear |

**`liquid_apply.glslinc`**: `edit_rows_room` L100, `edit_rows_base` L106, `block_count` L112 (the push block), `halted` L121, `run_first` L133, `run_count` L139, `run_particle` L144 (a read in the returning statement; `cell_start` and `cell_particles` are stored by `liq_cell_lists` and `liq_cell_sort` alone; the settle stage reads them too since the settling plan's Task 19). No local, no store. **clear**.

**`liquid_settle.glslinc`** (F8: functions since amendment 3's Task F8, in three sections; before it the include held constants alone): `word_of` L152, `amount_of` L157 (LIQUID_SETTLE_WORDS), `class_of` L171, `viscosity_of` L176 (LIQUID_SETTLE_CLASSES): a read in the returning statement (`particles`, `substance_density`, `substance_viscosity`), no local, no store; `speeds` L190, `guard_open` L197, `slope_of` L213, `held_to` L226, `paces` L242, `paced_amount` L248, `sink_gain` L260, `xshare_amount` L271 (LIQUID_SETTLE_LAW): arithmetic on their parameters, which hold whatever a caller read, no buffer named and none stored. Moved word for word from the plan and the first law's stage, whose rows they were. **clear**, every one.

## The stages

The buffers a stage stores are named after its file; every other buffer it binds is `readonly` there.

**`liq_advect.glsl`** (stores `particles` through `set_particle`, and the changed flag by its atomic)

| function | local or parameter | formed from | uses | stores between | verdict |
|---|---|---|---|---|---|
| `blocked` L91, `open_cell` L100 | none | `obstacle` | | none | clear |
| `advect` L110 | `px`, `py`, `vx`, `vy`, `carry_x`, `carry_y` (L117–122; each assigned again at L126–179) | the particle's six motion words | to the six stores, L182–187, each to its own word | **carried**. Two of them stand behind a store to a word they were formed from: `carry_x` (L130, from `vx + carry_x`) is stored at L186 behind the store of W_VEL_X (L184), `carry_y` (L143, from `vy + carry_y`) at L187 behind the store of W_VEL_Y (L185) | **held by a law**: where the velocity stored on an axis differs from the one the carry was formed from (a wall, L135 and L148; the push-out, L176–177) the carry is the constant 0 (L136, L149, L178–179); elsewhere the velocity stored is the one the carry was formed from (on x the word read, which `set_particle` then does not store; on y the word read with gravity's quantum added at L126, before L141). A carry formed again from the stored velocity is the same carry. Nothing mended; the header says it (L46–58) |
| | `cx`, `cy` (L123–124, again L156–157) | the position | L125–174 | carried; before the first store | clear |
| | `total_x`, `step_x`, `new_x`, `total_y`, `step_y`, `new_y` (L128–145), `nx`, `ny`, `found` (L159–171) | the velocity, the carries, the position | L129–177 | the first store is L182 | held by order |
| `main` L191 | none | `sc.live`, read in its test | | | clear |

**`liq_apply.glsl`** (stores `particles` through `set_particle`)

| function | local or parameter | formed from | uses | stores between | verdict |
|---|---|---|---|---|---|
| `mul_div_wide` L180 | no buffer | | | | clear |
| `matches` L215 | none | reads in the returning statement | | | clear |
| `leave` L224 | `amount` (by value) | the caller's read of W_AMOUNT, less a share | the test L225; the store L230 | W_ENERGY and the two solute amounts (L226–228), other words; W_AMOUNT at L230, the store itself | **a place at the base, mended**: at `cd57344:liq_apply.glsl:173–174` the store stood first and the test `amount == 0` behind it. Now held by order |
| `remove_edit` L237 | `first`, `n`, `substance`, `kind`, `c`, `d` (by value) | `cell_start`, `edits` (read-only) | | | clear |
| | `i` (L246, L262) | `cell_particles` (read-only) | | | clear |
| | `amount` (L250), `share` (L251) | W_AMOUNT of `i` (and `c`, `d`) | L252, L253 (`taken += share`), L254 (the operands of `leave`, which stores W_AMOUNT) | W_AMOUNT through `leave` at L254 | **a place at the base, mended**: at `cd57344:liq_apply.glsl:199–200` `taken += share` stood behind the call of `leave`. Now held by order |
| | `amount` (L266), `part` (L267) | W_AMOUNT of `i`, `remainder` | L268 (`remainder -= part`), L269 (the operands of `leave`) | W_AMOUNT through `leave` at L269 | **a place at the base, mended**: at `cd57344:liq_apply.glsl:214–215` `remainder -= part` stood behind the call. Now held by order |
| | `taken` (L241, L253), `remainder` (L257, L268) | sums of shares and parts | | carried | |
| `scale_solute_edit` L275 | `i` | `cell_particles` | | each word is read in the statement that stores it (L286, L289) | clear |
| `add_to_slot` L298 | `share` (by value) | W_AMOUNT words and `edits` | an operand of a store (L301, L303), or L306/L309 behind the store of the solute's id (L305, L308) | W_SOLUTE_A/B, words it was not formed from | clear |
| `add_solute_edit` L315 | `sum` (L330) | W_AMOUNT | L331–332 | none in the first walk | clear |
| | `share` (L349) | `amount` (`edits`), W_AMOUNT of `i`, the totals | L350, L351 (`add_to_slot`), L352 (`given += share`, behind that call) | the solute words of `i` through `add_to_slot`; no amount is stored by this edit | clear |
| | `total_hi`, `total_lo`, `lowest`, `given` | sums of W_AMOUNT; an index | | carried; the edit stores no amount | |
| `fine_of` L362 | `sub` | W_SUBSTANCE | L365 | none | clear |
| `set_energy_edit` L373 | `sum` (L385) | fine masses | L386–387 | none in the first walk | clear |
| | `massive` (L392) | the fine masses (W_AMOUNT, W_SUBSTANCE, the table) | L400, in a walk whose turns store W_ENERGY | W_ENERGY, a word it was not formed from | clear |
| | `mass_hi`, `mass_lo`, `lowest`, `given`, `share` (L399, L401) | | `share`: the store L403, then L404 | carried; `share` is formed from fine masses, not from W_ENERGY. L407 reads the lowest particle's W_ENERGY again behind the walk's stores and means the stored share | |
| `walk_item` L414 | `first`, `n`, `kind` | `cell_start`, `edits` (read-only) | | | clear |
| `main` L436 | `rows`, `cell`, `row_first`, `row_count` | `edits` (read-only) | | | clear |

**`liq_cell_lists.glsl`** (stores `cell_start`, `cell_particles`, `sc.listed`)

| function | local or parameter | formed from | uses | stores between | verdict |
|---|---|---|---|---|---|
| `main` L73 | `running` (part 2, L89–94) | the cells' counts | | carried: `running += cell_start[c]` reads the word in the statement before the one that stores it (L91, L92) | |
| | `slot` (part 3, L99) | | L100 | an atomic's own result | |
| | none else | parts 0 and 1 store a constant and add atomically; `sc.listed = sc.live` is one statement | | | clear |

**`liq_cell_sort.glsl`** (stores `cell_particles`)

| function | local or parameter | formed from | uses | stores between | verdict |
|---|---|---|---|---|---|
| `sift_down` L117 | `first`, `n` (by value) | `cell_start` (read-only) | | | clear |
| | `value` (L118) | `cell_particles[first + root]` | the test L128 at each turn; the store L134 | L131, `cell_particles[first + at] = cell_particles[first + child]`: at the walk's first turn `at` is the root, the word `value` was read from | **a place, standing**: no order of statements removes the use; the rule's one exception, named in the stage's header |
| `main` L138 | `first`, `n` (L148–149) | `cell_start` (read-only) | | | clear |
| | `largest` (L154) | `cell_particles[first]` | L156 | L155, the store to `cell_particles[first]` | **a place, standing**: no order of statements removes the use; the rule's one exception, named in the stage's header |

**`liq_clear.glsl`** (stores the six face accumulators, the nine cell sums, `cell_sub_amount`, `cell_sub_condensed`, `cell_slab_amount`, `rest_liquid` and the changed flag): `main` L66 stores constants, the `sub` loop (L101–105) among them; `flag_word()` is read in the statement that stores the flag (L108). No local is formed from a buffer read. No row. **clear**.

**`liq_compact_scan.glsl`** (stores `compaction`, `sc.live`)

| function | local or parameter | formed from | uses | stores between | verdict |
|---|---|---|---|---|---|
| `sum_blocks` L88 | (at the base) `count` | `compaction[CO_HEADER_WORDS + b]` | `running += count` behind the store of the running sum to that word | | **a place at the base, mended**: `cd57344:liq_compact_scan.glsl:74–76`. Now the count is read at L92 in the statement that adds it, before the store of its word (L93) |
| | `running` (L89, L92), `before` (L91, a copy of it) | the blocks' counts | L93, L96–97 | carried | |
| | none | `sc.live` is read once (L95, for CO_OLD) and stored at L97 | | | held by order |
| `main` L101 | none | reads in its tests; an atomic add (part 1) | | | clear |

**`liq_compact_scatter.glsl`** (stores `moved` in part 0, `particles` in part 1)

| function | local or parameter | formed from | uses | stores between | verdict |
|---|---|---|---|---|---|
| `move_out` L75 | `to` (L87) | `compaction` (read-only here), the count `before` | L89 | `moved`, a buffer it was not formed from | clear |
| | `before` | a counter of live amounts; part 0 stores no particle | | carried | |
| `main` L94 | `found`, `kept_count` (L99–100) | `compaction` (read-only here) | L101–111 | `moved`, `particles` | clear |

**`liq_divergence.glsl`** (stores `div`)

| function | local or parameter | formed from | uses | stores between | verdict |
|---|---|---|---|---|---|
| `main` L51 | `d` (L63, again L65: carried) | `u`, `v` (read-only) | the store L68 | none before it | clear |

**`liq_extrapolate.glsl`** (stores the invocation's own face of `u` or `v`)

| function | local or parameter | formed from | uses | stores between | verdict |
|---|---|---|---|---|---|
| `candidate` L65, `face_kept` L73, `kept_in` L86, `was_valid` L97 | none | `type` | | | clear |
| `face_candidate` L79 | `first` (L80) | `type` (read-only) | L81 | none | clear |
| `take` L111 | `value` (L118) | a neighbour's face | L121 | `take` stores to its `inout` sums alone | clear |
| `extrapolate` L131 | `mean` (L145) | the neighbour faces' sum | the store L147 or L149, its one use | the store is to the invocation's own face, another word than the ones read | held by order |
| | `total_hi`, `total_lo`, `n` | | | carried (`inout`) | |
| `main` L155 | none | | | | clear |

**`liq_g2p.glsl`** (stores `particles` through `set_particle`)

| function | local or parameter | formed from | uses | stores between | verdict |
|---|---|---|---|---|---|
| `face_word` L110 | none | `u`, `v`, `u_old`, `v_old` (read-only) | | | clear |
| `sample_lattice` L126 | `sx`, `sy` (by value) | the particle's position | L129 | none; `acc_hi`, `acc_lo`, `wsum` are carried | clear |
| `blend` L154 | `vel`, `pic`, `old` (by value); `delta`, `pull` | W_VEL_X or W_VEL_Y, the samples | L155–157 | none | clear |
| `blends` L163 | `t` | `type` | L165 | none | clear |
| `field_at_rest` L172 | `pic_x`, `old_x`, `pic_y`, `old_y` (by value) | the caller's samples of the faces | L174–175 | none | clear |
| `g2p` L179 | none | W_AMOUNT in the test L181, and what `blends(i)` reads (the position, the type, W_AMOUNT through `carried_below`) | | the first store is L203 | clear |
| | `px`, `py` (L186–187) | W_POS_X, W_POS_Y | L188–191 | the stores are L203–204, to the velocity | clear |
| | `pic_x`, `pic_y` (L188, L190) | the faces, the position | L192, L193–194 (copied to `old_x`, `old_y`), L196–197 | the first store is L203, to W_VEL_X, a word neither was formed from | clear |
| | `old_x`, `old_y` (L189, L191; again L193–194) | the saved faces, the position | L192, L196–197 | carried; the first store is L203, behind every use | clear |
| | `vx`, `vy` (L196–197; again L200–201) | the velocity, the position, the faces | the stores L203 (`vx`), L204 (`vy`) | carried. `vy` is stored behind the store of W_VEL_X, a word it was not formed from | clear |
| `quantum` L209 | no buffer | | | | clear |
| `buoyancy` L217 | none | W_AMOUNT and W_KIND in the test L219; the function returns there for every particle that is not gas, before anything is read of the cell | | the store is L237 | clear |
| | `c` (L222), `term` (L226) | the position, W_SUBSTANCE, `dominant`, the table | L223–235 | the store is L237 | held by order |
| | `vy` (L230; again L233, L235) | W_VEL_Y | the store L237, to its own word | carried | |
| `main` L240 | none | | | | clear |

**`liq_gradient.glsl`** (stores the invocation's own faces of `u` and `v`)

| function | local or parameter | formed from | uses | stores between | verdict |
|---|---|---|---|---|---|
| `loss` L84 | `there_fluid`, `here_fluid`, `p_there`, `p_here` (L87–90); `weight` (L91, again L94, L97: carried) | `type`, `p`, `p_air`, `inv_rho` (read-only) | L92–108 | none in `loss` | clear |
| `main` L112 | none | the face is read in the statement that stores it (L125, L129) | | | clear |

**`liq_gravity.glsl`** (stores `v`): `main` L42, `v[f] = v[f] + k.gravity_substep_q` (L55): the word is read in the statement that stores it. No row. **clear**.

**`liq_jacobi.glsl`** (stores `p_next` in parts 0 and 2 and, by an atomic, the changed flag in parts 2 and 1; `p` in part 1)

| function | local or parameter | formed from | uses | stores between | verdict |
|---|---|---|---|---|---|
| `gather` L133 | `y`, `inv_c` (by value); `t` (L134) | the caller's row and `inv_rho`; `type` (read-only) | L135–147 | its `inout` sums alone | clear |
| | `w`, `p_n` (L139–147: each assigned on several paths) | `inv_rho`, `p_air` (read-only), the neighbour's `p`: `gather` is called in parts 0 and 2 alone, where the buffer named `p` is read and never stored | L149, L152 | its `inout` sums alone | carried |
| `sweep` L165 | `cur` (L167) | `p[c]` | L186, L187 | `p` is not stored in parts 0 and 2: the store L196 is to `p_next`, the atomic L193 to the flag | clear |
| | `inv_c` (L170), `p_new` (L185), `gap` (L186) | `inv_rho`, `div`, the neighbours' `p` and `p_air` | L171–187 | none | clear |
| | `over` (L191; part 2 alone) | `p_next[c]`, the invocation's own word of the buffer it writes: the cell's pressure two sweeps before | L192, an operand of the comparison, its one use | the atomic L193 is to the flag, a word of `changed`; the store L196 to `p_next[c]`, the word `over` was formed from, stands behind the comparison and the atomic, and neither `over` nor the comparison's truth value is used behind it | held by order |
| | `compared` (by value) | the push block's part (L225) | L190 | | not a buffer read |
| | `wsum`, `wp_hi`, `wp_lo`, `kept_value` | | | | carried |
| `copy_back` L203 | `last` (L205) | `p_next[c]` | L207 (the comparison), L210 (the store to `p[c]`, a word of another buffer) | the atomic L208 to the flag; `p_next` is not stored in part 1 | clear |
| | `before` (L206) | `p[c]` | L207, an operand of the comparison, its one use | the atomic L208 is to the flag; the store L210 to `p[c]`, the word `before` was formed from, stands behind the comparison and the atomic, and neither `before` nor the comparison's truth value is used behind it | held by order |
| `main` L213 | none | the part, a push-block word, in its tests (L222, L225) | | | clear |

**`liq_merge_compact.glsl`** (stores `merge_solute_a`, `merge_solute_b`, `readback`)

| function | local or parameter | formed from | uses | stores between | verdict |
|---|---|---|---|---|---|
| `log_key` L84 | `n` (L85) | | L86–89 | an atomic's own result; the scratch is read in the storing statements | clear |
| `put_slot` L105 | `id_a`, `id_b`, `amt_a`, `amt_b` (by value) | the claims, the particles, `merge_solute_amt_a/b` | L111–114 | `readback` (L106–113), a buffer none was formed from | clear |
| `clear_slot` L118 | none | | | | clear |
| `compact` L131 | `first` (L136) | `merge_solute_a[at]`, the particles | L137, L142–145, L151 (the store of its own word) | `merge_solute_b[at]` at L150, a word it was not formed from | **a place at the base, mended** (with `second`): at `cd57344:liq_merge_compact.glsl:124–125` the two stores stood at the head of the turn and both ids were named behind them (the order's test and the slot, `:133–136`). Now held by order |
| | `second` (L137) | `merge_solute_b[at]`, and `merge_solute_a[at]` through `first` | L142–145, L150 (the store of its own word, the first of the two) | none before L150 | as above |
| | `n` | a counter | | carried | |
| `main` L160 | none | | | | clear |

**`liq_merge_escaped.glsl`** (stores `readback`, zeroes `escaped_*`, stores `sc.spigot_amount` and `sc.spigot_energy`)

| function | local or parameter | formed from | uses | stores between | verdict |
|---|---|---|---|---|---|
| `escaped_at` L87 | none | | | | clear |
| `count_row` L92 | `count` | a counter | the store L101 | carried | clear |
| `head` L106 | `escaped`, `whole` (by value) | the rows' counts (`readback[row_base() + row]`), `sc.live`, `readback[RB_OVERFLOW_COUNT]` | L112, L113, L118 | the readback's head words (L107–116) and two words of `sc` (L119–120): none a word they were formed from, which part 1 stores nowhere | clear |
| `write_row` L126 | `count` (L130) | `readback[row_base() + row]` | L131–134 | none in that walk | clear |
| | `whole` (L136) | `sc.live`, the counts, `readback[RB_OVERFLOW_COUNT]` | L138 (the call of `head`), L140 | `head`'s stores, as above | clear |
| | `above`, `escaped`, `n` | sums of the counts | | carried; the counts' words are not stored by part 1 | |
| | none | the escaped sums are read in `put_pair`'s operands (L153–154) and zeroed behind them (L155–157) | | | held by order |
| `main` L164 | none | | | | clear |

**`liq_merge_scatter.glsl`** (stores the merge scratch, by atomics and in `clear_cell`, and `readback`)

| function | local or parameter | formed from | uses | stores between | verdict |
|---|---|---|---|---|---|
| `clear_cell` L93, `first_claim` L113 | none | `particles` (read-only) | | constants; an atomic min | clear |
| `second_claim` L125 | `at` (L129), `first` (L130) | the particle; `merge_solute_a[at]` | L131, L134 | the atomic min on `merge_solute_b[at]` (L135), behind every use | clear |
| `add_solute` L141 | `id`, `amount`, `first` (by value) | the particle, the first claim | L142–148 | atomic adds to `merge_solute_amt_a/b`, buffers none was formed from | clear |
| `scatter` L153 | `amount`, `id_a`, `id_b`, `energy` (L155–164) | `particles` (read-only) | L156–190 | | clear |
| | `at` (L159), `first` (L160), `second` (L161), `fits_a`, `fits_b` | the particle; the two claims | L165–190 | part 3 stores `readback` and adds atomically to the sums; the claims (`merge_solute_a/b`) are stored by parts 0 to 2 alone | clear |
| | `n` (L168), `was` (L186) | | | atomics' own results | |
| `main` L194 | none | | | | clear |

**`liq_merge_split.glsl`** (stores `particles` through `set_particle` and, for a half's slot, directly; `splits`; `sc.live`; the wake by an atomic). Read again at the settling plan's Task 17 (the size rule: the mend, the division's two clauses, the cap, the credit's mean); line numbers the tree's at that task's commit, less 5 from L443 on since the settling plan's Task 19, which moved `same_key` (L433 here at Task 17) to the readback include's section LIQUID_READBACK_KEY and put the define with its comment above the include (its row is the include's now). Read again in part at amendment 3's Task F8 (S33's lone particle: the rows marked F8, numbered at that task's commit; every other row keeps the numbers above, which stand 28 lines later in the F8 tree up to old L603 and 59 lines later from old L606 on: the header's bullet of Task F8).

| function | local or parameter | formed from | uses | stores between | verdict |
|---|---|---|---|---|---|
| `mean_of` L438 | no buffer | | | | clear |
| `join` L461 | `a_i`, `a_j` (L464–465) | W_AMOUNT of `i` and of `j` | L466–471 | the position, the velocity and the sink credit of `i` (L466–470), other words; W_AMOUNT at L471 (its operands) and L472, behind every use | held by order (the reviewer's reading at the base, checked; the credit's mean, L470, is one more use before the amounts' stores) |
| | none | L473–478: each sum reads its two words in the statement that stores | | | clear |
| `count_pass` L484 | `count`, `least` (out) | the run's live W_AMOUNT | L493–494 | none: the pass stores no buffer | assigned at several places (F16); clear |
| | `amount` (L491) | W_AMOUNT | L492–494 | none | clear |
| `mend_run` L509 | `first`, `n` (by value) | `cell_start` (read-only) | | | clear |
| | `i` (L515), `j` (L524, L538) | `cell_particles` (read-only) | | | clear |
| | none (the walk's test, L517) | W_AMOUNT of `i`, read in the test | | | clear |
| | `a_j` (L525) | W_AMOUNT of `j`, read at each step of the first scan | L526, with the sliver's amount read in the test itself | `join(j, i)` at L529, behind every use; the scan breaks behind it | held by order |
| | `a_i` (L534), `a_j` (L539) | W_AMOUNT of `i`, of `j`, read at each step of the second scan | L535, L540 | `join(i, j)` at L543, behind every use; neither is named behind it, and the next step reads both again | held by order (merge_run's form) |
| | `mended` | a flag of no buffer | | | clear |
| `merge_run` L556 | `first`, `n` (by value) | `cell_start` (read-only) | | | clear |
| | `least` (by value) | the least live W_AMOUNT of the run, found by the count pass behind the mend | L564, L569, in turns behind joins | W_AMOUNT of the run's particles, through `join` (L577) | **held by a law**: `least` is used as a bound alone. A join only grows an amount or kills its particle, so the least found stays under every live amount; a least taken again behind the joins could only be larger, and passes over no particle that has a partner (the header's paragraph on the merge, L127 on). The joins are the same for either; the header says it (L259–268) |
| | `count` (by value; `count--` L578) | a counter of the count pass | L559, L569 | carried: one less at each join, which is what a count taken again would read | |
| | `i`, `j` (L562, L572) | `cell_particles` (read-only) | | | clear |
| | `a_i` (L568), `a_j` (L573) | W_AMOUNT of `i`, of `j`, read at each step | L569, L574 | `join` at L577, behind every use; neither is named behind it | held by order (the worked case) |
| `divides_at` L598 | `amount`, `held` (by value) | no buffer | | | clear |
| `lone_divides` L637 (F8) | `base` (L638) | no buffer (the slot's index) | | | clear |
| | none (L639) | the particle's W_AMOUNT and W_KIND, read in the test | | none: the function stores nothing | clear |
| | `j` (L646) | `cell_particles` (read-only) | L647 | | clear |
| | none (L647) | W_AMOUNT of `j` and the two keys (`same_key`), read in the test; the flight test (the grid include's `in_flight`, its row) read last | | none | clear |
| `split_clause` L657 (F8) | none | the particle's W_AMOUNT, read in the call of `divides_at`; `lone_divides` reads its own | | none: the function stores nothing, and its callers store the particle behind its answer | clear |
| `splits_due` L606 (read again at F8: L665) | `first`, `n`, `count` (by value) | `cell_start` (read-only); the count pass | L609, L612 | none: the function stores no buffer | clear |
| | none (L612; F8: L671) | what the clauses weigh, read in the call of `split_clause` (`divides_at` before F8) | | | clear |
| | `due` | a counter | | carried | |
| `halve` L622 | `whole` (L623), `part` (L624) | the particle's word | L625 (the store of the half), L626 (the store of the rest, to the particle's own word) | `particles[to + word]` at L625: the half's slot, another word (it lies at or past SL_FIRST, the live count the lists were built under, and a listed particle lies under it) | clear |
| `split_run` L635 | `before` (L636), `free_slots` (L637), `to` (L651) | `splits`, which part 2 does not store | L643–661 | `particles` | clear |
| | `draw`, `pos_word` (L638–640) | no buffer | | | clear |
| | `count` (by value) | the count pass | L648, at each turn behind the turn's stores (the half's slot; the halved words of `i`) | W_AMOUNT of the list's particles through `halve` | **held by a law**: a split by either clause kills no particle of the list (an amount above the spawn amount halves to two amounts above 0) and the halves stand in no list, so a count taken again reads the same; the header says it (L271–276) |
| | `i` (L646) | `cell_particles` (read-only) | | | clear |
| | none (L648; F8: L707) | what the clauses weigh (W_AMOUNT of `i`; for S33 its kind, the run's keys and the flight test's fields), read in the call of `split_clause` (`divides_at` before F8), before the turn's stores | | | clear |
| | none (L652–654) | each word of `i`, read in the statement that stores it to the half's slot, another word | | | clear |
| | `place` (L659), `forward` (L660) | the half's position word | operands of the one store to that word (L661) | | held by order |
| | `made` | a counter | | carried | |
| `sum_splits` L669 | (at the base) `due` | `splits[SL_HEADER_WORDS + c]` | `running += due` behind the store of the running sum to that word | | **a place at the base, mended**: `cd57344:liq_merge_split.glsl:313–315`. Now the count is read at L673, held to SPLITS_PER_CELL by a clamp in the statement that adds it, before the store of its word (L674) |
| | `running` (L670, L673), `before` (L672) | the cells' counts | L674, L680 | carried | |
| | `first` (L676), `free_slots` (L677) | `sc.live` | L677–680 | `splits` (L678–679); `sc.live` is stored last (L680) | held by order |
| `reshape_cell` L687 | `first`, `n` | `cell_start` (read-only) | | | clear |
| | `count`, `least` (L694–695) | `count_pass`'s out parameters, behind the mend (L696) and, in a cell above MERGE_ABOVE, again behind the merge (L702) | L698–706 | assigned at two places (F16); they reach `merge_run`, `splits_due` and `split_run` by value (above) | clear |
| | `woken` | the results of `mend_run`, `merge_run` and `split_run`, functions that store (F15) | L708 | the wake, one atomic OR on the driver's word (L709), which this function read nothing from | clear |
| `main` L714 | none | | | | clear |

**`liq_normalise.glsl`** (part 0 stores `u`, `v`, `fill_liquid`, `fill_all`, `dominant`; part 1 `cell_mass_hi`, `cell_mass_lo`, `mass`, `rho`, `inv_rho`, `type`, `p_air`)

| function | local or parameter | formed from | uses | stores between | verdict |
|---|---|---|---|---|---|
| `face_velocity` L110 | `hi`, `lo`, `weight` (by value) | the accumulators (read-only) | L112–113 | none; `value` (L111, again L113) is carried | clear |
| `normalise` L119 | `liquid` (L132) | `cell_amount_liquid` (read-only) | L133, L139 | the stores L124, L128, L133, L134 (`u`, `v`, `fill_liquid`, `fill_all`): words it was not formed from, and no part 0 buffer it reads is stored by the part | clear |
| | `a` (L139); `best`, `best_amount` (carried) | `cell_sub_condensed`, `cell_sub_amount` (read-only) | L140–142 | each store's operands come from buffers the part does not store; the store of `best` is L145, to `dominant`, which is not read | clear |
| `type_of` L154 | none | `obstacle[c]` and `fill_all[c]` in its tests | | none in the function | clear |
| `slabs_density` L184 | `amount` (L187; L201), `id` (L200) | `cell_slab_amount`, `slab_order` (read-only) | L188–189, L201–211 | none: the function stores nothing | clear |
| | `top` (L205), `hb`, `ht`, `w` (L206–208), `term_hi`, `term_lo` (L209–211), `next_hi`, `next_lo` (L212–214) | `amount`, the carried `below` and `total`, `substance_density` (read-only) | L205–217 | none | clear |
| | `total` (L185, again L189), `sum_hi`, `sum_lo` (L196–197, again L215–216), `below` (L198, again L217) | sums of the slabs' amounts | | carried; no store | |
| `rest_weight` L229 | `rest` (by value) | the caller's read of `rest_liquid` | L232 | none | clear |
| | `prod_hi`, `prod_lo` (L230–231), `hi`, `lo` (L234–235) | `rest`, the push block | L234–236 | none | clear |
| `air_pressure` L244 | `t`, `inv` (by value) | the caller's `type_of(c)`; the inverse density the caller formed from the held mass words and `fill_all` | L245, L249, L256 | none: the function stores nothing | clear |
| | `rest` (L248) | `rest_liquid` (read-only) | L249, L256 | none | clear |
| `density` L260 | `all_fill` (L265) | `fill_all[c]`, which part 1 does not store | L297–298 | `cell_mass_hi/lo` (L280–281), `mass` (L295): words it was not formed from | clear |
| | `liquid` (L266) | `fill_liquid[c]`, which part 1 does not store | L271, L274 | `cell_mass_hi/lo` (L280–281), behind both uses | clear |
| | `thrust_hi`, `thrust_lo` (L272–273) | `liquid`, `slabs_density(c)` (read-only buffers, no store in the call) | L277 | `cell_mass_hi/lo` (L280–281), words they were not formed from | clear |
| | `with_hi`, `with_lo` (L275–276, out of `add64`) | `mass_hi`, `mass_lo`, the thrust | L278–279 | `cell_mass_hi/lo` at L280–281, behind both uses | held by order |
| | `mass_hi` (L269; again L278), `mass_lo` (L270; again L279) | `cell_mass_hi[c]`, `cell_mass_lo[c]`, read once | L277 (operands of `add64`), L280–281 (the stores), L294 (the shift) | their own words, at L280–281, behind which L294 stands | **carried**, and the use at L294 stands behind the stores of the words they were formed from. **Held by a law**: on the path that stores, L278–279 assign the sum and L280–281 store those two variables, so the value L294 holds is the value the words hold; on the path that does not store (`liquid` not above 0) no store lies behind the read. A word read again behind the stores is the same value. Nothing mended; the header says it (L57–60) |
| | `m` (L294), `r` (L296, again L298: carried), `inv` (L313, again L318: carried), `one_hi`, `one_lo` (L315–316) | formed behind the stores from the held `mass_hi`, `mass_lo`, from `all_fill` and the push block: no read of a mass word after L270 | L295–323 | `mass` L295, `rho` L300, `inv_rho` L320, `type` L322, `p_air` L323: none a word they were formed from | clear |
| | `t` (L321) | `type_of(c)`: `obstacle[c]`, `fill_all[c]` (neither stored by part 1) | L322–323 | `type[c]` at L322, the store of `t` itself, a word it was not formed from | clear |
| `main` L326 | none | | | | clear |

**`liq_p2g.glsl`** (stores the face accumulators, the cell sums, the condensed sums, `rest_liquid` and the slab bank by atomic adds alone; `particles` is read-only)

| function | local or parameter | formed from | uses | stores between | verdict |
|---|---|---|---|---|---|
| `p2g` L115 | `px`, `py`, `vx`, `vy`, `sub`, `kind`, `amount`, `energy` (L119–126), `c` (L154), `at` (L156) | `particles` (read-only) | L127–173 | atomic adds to the accumulators (L138–140, L149–151) and to the cell's sums: `cell_amount_all` (L155), `cell_sub_amount` (L157), `cell_amount_liquid` (L159), `cell_sub_condensed` (L160), `rest_liquid` (L162), the energy words (L165–166), the viscosity words (L171–173) | clear |
| | `prod_hi`, `prod_lo` (L135–136, L146–147), `visc_hi`, `visc_lo` (L168–169) | `vx`, `vy`, `amount`, the weights, `substance_viscosity` (read-only) | L138–140, L149–151, L171–173 | the same atomic adds, to words none was formed from | clear |
| | `face`, `weight` (L130–131; filled by the two calls of `stencil`, L132 and L143) | the position | L133–152 | the same atomic adds | clear |
| | `was` (L138, L149), `energy_was` (L165), `visc_was` (L171) | | | atomics' own results | |
| `mass_of` L180 | `amount` (L182), `c` (L186), `own` (L187), `held` (L188) | `particles`, `dominant`, `fill_all`, `obstacle` (all read-only; `held` through `rests_in_medium`, which stores nothing) | L183–197 | atomic adds to the mass words (L193–194) and to the slab bank (L197) | clear |
| | `mass_hi`, `mass_lo` (L190–191, out of `mul64`) | `amount`, `substance_density` (read-only) | L193–194 | the same atomic adds | clear |
| | `was` (L193) | | | an atomic's own result | |
| `main` L200 | none | | | | clear |

**`liq_save_vel.glsl`** (stores `u_old`, `v_old`): `main` L41 copies a face in one statement (L54, L58). No row. **clear**.

**`liq_seal.glsl`** (stores one word of `driver`): `main` L40 is the one statement `driver[k.live] = k.substep;`: it reads no buffer. No row. **clear**.

**`liq_settle.glsl`** (stores `particles` through the grid include's `set_particle` alone, in `apply_best`'s callees and `finish_pair`, with the wake by that function's atomic OR on `changed`; stores `settle_work`, its own scratch, directly in `begin_pair`, `due` and `pay`). Read at the settling plan's Task 19, the stage's first text; line numbers the tree's at that task's commit, but the five rows marked Task 20b, read and numbered at that task's commit (the header's bullet of Task 20b). The rule's subject is a value formed from a buffer read; the stage's globals (the pair's, the pass's, the best candidate's, `paced_keys`) are no buffer, and are read here only where a buffer read forms them. Amendment 3's Task F8: `word_of`, `amount_of`, `class_of`, `viscosity_of`, `speeds`, `in_flight`, `guard_open`, `slope_of`, `held_to`, `paces`, `paced_amount`, `sink_gain` and `xshare_amount` left this file for the includes (their rows below stand as read, of the include's text now, which is the same), and `takes_part`, `optimum`, `gain_of` and `invocation` are named `pass_takes_part`, `pass_optimum`, `pass_gain_of` and `pass_invocation` (the plan holds the four names with other texts); no other line changed. The file leaves at Task F9.

| function | local or parameter | formed from | uses | stores between | verdict |
|---|---|---|---|---|---|
| `run_end` L210, `walk_start` L216, `walk_more` L221, `walk_in_a` L227, `walk_head` L238, `walk_next` L243 | `at` (by value) | `cell_start`, `cell_particles` through the apply include (read-only to the stage) | the returning statements | none; the lists are stored by `liq_cell_lists` and `liq_cell_sort` alone | clear |
| `word_of` L248, `amount_of` L253, `class_of` L259, `viscosity_of` L264, `side_of` L270, `member_of` L276, `takes_part` L281, `toward_b` L287, `speeds` L293, `paces` L595 | none | reads in the returning statement (`particles`, `substance_density`, `substance_viscosity`, `settle_work`) | | none in the function | clear |
| `holds_live` L299 | `at`, `i` | the lists | the walk's test, the next turn | none: the function stores nothing | clear |
| `in_flight` L313 | `cell` | the particle's position | the two tests | none | clear |
| `begin_pair` L326 | `i` (each turn of both walks) | `cell_particles` (read-only) | | | clear |
| | `gas_alone`, `fast`, `first_rho`, `many` | W_KIND, W_VEL_X/Y, W_SUBSTANCE of the runs' particles | the second walk and the globals behind the first | none in the first walk; the second stores `settle_work` alone, a buffer none was formed from | carried (F16); clear |
| | `flags` | W_AMOUNT, W_KIND, the position, `type`, `carried_below` | the store of the scratch's word 1 | `settle_work[i * 2]` just before, a buffer `flags` was not formed from | clear |
| `guard_open` L378, `begin_pass` L440 (Task 20b) | `x_hi`, `rho_hi`, `fill_a`, `fill_b` (globals), `q`, the words | W_AMOUNT, W_SUBSTANCE of the runs' live particles | to the function's end | none: neither stores a buffer; `begin_pass` sets the memo's two counts, `slope_count` and `under_count`, to 0 (globals, no buffer), which ends the life of every kept value of the pass before | carried (F16); clear |
| `comp_change` L427, `compression` L439, `slope_of` L451, `cell_change` L511, `pair_change` L546, `value_under` L558, `offer` L571, `sink_gain` L602, `share_cap` L663, `held_to` L1003, `paced_amount` L1057, `xshare_amount` L1140, `xshare_g` L1117, `transfer_change` L524 | parameters by value and out words | the caller's values; `slopes` for the last two | to the function's end | none: no buffer is stored in them | clear |
| `slopes_walk` L512 (Task 20b; the body of Task 19's `slopes`, unchanged) | `below_*`, `own_*`, `lifted_*` | W_AMOUNT, W_SUBSTANCE of the runs' live particles | the two `slope_of` calls | none | carried (F16); clear |
| `slopes` L559 (Task 20b) | the four out words; the kept words `slope_a_hi[n]` to `slope_b_lo[n]` | `slopes_walk` (stores no buffer), at the class's first asking in the pass; a kept entry at every later asking | the caller's slope (transfer_change, optimum, xshare_g), at that asking and at every later asking of the class in the pass | none: the valuing functions store no particle word (`settle_work` alone, through `due`, which no scan reads), and `particles` is stored by `apply_best`'s callees, behind the pass's last asking, and by `finish_pair`, behind the last pass, which asks neither memo; `begin_pass` empties the memo before the next pass asks | clear (a value formed in the pass and used later in it, before any store to the particles; the memo's words are globals, no buffer) |
| `gain_of` L614 | `in_a_*`, `in_b_*`, `thick_*`, the totals, `medium` | W_AMOUNT, W_SUBSTANCE, `substance_viscosity` | `sink_gain` at the end | none | carried (F16); clear |
| `due` L670 | `g` | `gain_of` (stores nothing) | the two stores of the scratch | `settle_work[holder * 2]` (the credit: W_SINK_CREDIT of `particles` read in the storing statement) and `settle_work[holder * 2 + 1]` (its own word read in the storing statement); `g` is an operand of both | held by order |
| | none (the test before, the return behind) | `settle_work` words 1 and 0 | | word 0 is read again in the returning statement, behind its store | clear (read again) |
| `moves_from` L681, `swaps` L718, `exchanges_from` L906, `exchange_with` L867, `try_exchange` L776, `try_change` L834, `change_receiver` L800, `next_class_walk` L832 (Task 20b; the body of Task 19's `next_class`, unchanged), `first_of_key` L929, `read_key` L966, `share_limit` L994, `optimum` L1021, `shares` L1067, `exchange_shares` L1161, `waits` L709 | the walks' `i`, `j`, `x`, `first`, `first_a`, `first_b`; `amount`, `reached`, `before`, `need`, `least`, `most`, `under`, `t`, `held`, `t_max`, the keys read (`ivec3`), the classes | the runs' particle words, `p`, `substance_density`, `substance_viscosity` | to the candidate's offer | `settle_work` alone, by `due` (through `waits`): a buffer none of them was formed from; `particles` is stored by no valuing function | clear |
| `next_class` L848 (Task 20b) | `found`; the kept answer `under_next[n]` | `next_class_walk` (stores no buffer), at the key's first asking in the pass; a kept entry at every later asking | `exchanges_from`'s chain of classes, at that asking and at every later asking of the key in the pass | none, as `slopes`' row says; `begin_pass` empties the memo before the next pass asks | clear (as `slopes`) |
| `is_paced` L946, `mark_paced` L957 | `paced_keys[n]` | a particle index the stage chose (no buffer read) | `same_key` | none | clear |
| `pay` L1225 | none | `settle_work` words 0 and 1, read in the storing statement | | the store itself | clear |
| `finish_pair` L1236 | `i` | `cell_particles` (read-only) | | | clear |
| | none | `settle_work` words 1 (the tests) and 0 (the clamp, in the storing call's argument) | | `particles[i]`'s W_SINK_CREDIT through `set_particle`, behind every use; `settle_work` is stored by no statement here | clear |
| `seat` L1251, `exchange_words` L1281 | `value_i`, `value_j` (by value) | the caller's reads | the stores | `set_particle` of `i`, then of `j` | a parameter passed by value (F07); clear |
| `cross_over` L1258 | `face`, `axis` | the pair's cell (no buffer) | | | clear |
| | none | the particle's W_POS of the axis, read in the storing call's argument | | `set_particle(i, axis, ...)`, the store itself; `seat` stores two other words behind it | clear |
| `cross_group` L1267 | `j` (each turn) | `cell_particles` (read-only) | | | clear |
| | none | `member_of(j, side)`, `takes_part(j)`, `class_of(j)`: `j`'s position, amount, substance, its scratch word, read in the test | `cross_over(j)` in the test's body | `cross_over(j)` stores `j`'s position and velocity, behind the test; each particle is met once, and a later turn reads another particle's words | held by order |
| `swap_places` L1288 | none | the four positions, read as arguments of `exchange_words` | | by value into `exchange_words` (F07): each pair of reads is made before that call's two stores; the second call reads W_POS_Y, which the first does not store | clear |
| `pass_word` L1297 | `whole` | the giver's word | `part` (by `mul_div_u`) and the store to the giver's word | `set_particle(receiver, word, ...)`, another particle's word (a giver is never its receiver), then `set_particle(giver, word, whole - part)`, of which `whole` is an operand | held by order |
| | none | the receiver's word, read in the storing call's argument | | the store itself | clear |
| `pass_amount` L1306 | `held` | the giver's W_AMOUNT | the three `pass_word` calls and the giver's last store | the energy and the two solute amounts of both particles, through `pass_word` (other words); the receiver's W_AMOUNT (another particle's word); then the giver's W_AMOUNT, of which `held` is an operand | held by order |
| | none | the receiver's W_AMOUNT, read in the storing call's argument | | the store itself | clear |
| `take_share` L1317, `take_exchange_share` L1327 | `marks` | the givers' W_SUBSTANCE and `substance_viscosity` | `mark_paced`, behind `pass_amount` | `pass_amount` stores amounts, energies and solute amounts; W_SUBSTANCE is stored by no statement of the stage | clear |
| `apply_best` L1340, `settle_pair` L1364, `invocation` L1387, `main` L1414 | `x`, `y`, `parity` | the cell's index (no buffer); `obstacle` (read-only) in the test | | | clear |
| | the best candidate's fields (`best_i` to `best_holder`, `best_amount`) | globals the valuing functions set from their reads (W_AMOUNT among them: a share's or a change's amount) | the applying calls | the stores of the calls before each use (a crossing's positions before a change's `pass_amount`; the first share's amounts before an exchange share's second, whose four particles are four: the two keys are of two classes) | assigned at several places (F16): outside the rule by its subject; each is the pack's value, taken on the state the pass valued, as the pack takes it |

**`liq_spawn.glsl`** (part 0 stores the header of `spawns`, a word of `readback`, the changed flag and `sc.live`; part 1 stores `particles`)

| function | local or parameter | formed from | uses | stores between | verdict |
|---|---|---|---|---|---|
| `open_spawns` L99 | `count` (L100) | `spawns[SP_COUNT]` | L102 | none | clear |
| | `first` (L101), `taken` (L102) | `sc.live`; `sc.live` and `spawns[SP_COUNT]` | L103, L104, L105, the test L106, L109 (the operands of the store of `sc.live`) | `spawns[SP_FIRST]`, `spawns[SP_TAKEN]`, `readback` (L103–105): none a word they were formed from; `sc.live` at L109, last | **a place at the base, mended**: at `cd57344:liq_spawn.glsl:88–89` `sc.live` was stored before the readback's word and the test of `taken`. Now held by order |
| `spawn_entry` L113 | `cell` (L115), `draw` (L116), `base` (L118) | the entry, `spawns[SP_FIRST]` | L119–127 | `particles`, which part 1 does not read; `spawns` is not stored by part 1 | clear |
| `main` L131 | none | | | | clear |

**`liq_spigot.glsl`** (stores the mark in `driver`, `particles`, and four words of `sc`: the two sums, the live count, the carry)

| function | local or parameter | formed from | uses | stores between | verdict |
|---|---|---|---|---|---|
| `spawn` L121 | `slot`, `amount`, `energy` (by value); `base` (L132) | `sc.live`; the rate and the carry; the substance and the table | L132–145 | the slot's words (L134–143) and, at L144, `sc.spigot_amount`, before the use of `energy` at L145: none a word they were formed from | clear |
| | `aim_x`, `aim_y` (L124–125), `vx`, `vy` (L129, L131) | `sc.spigot_vel_x_q`, `sc.spigot_vel_y_q` | L128–139 | the slot's words | clear |
| `main` L149 | `total` (L156), `share`, `amount`, `full`, `rest`, `count` (L157–161) | `sc.spigot_rate_q`, `sc.spigot_carry` | to L179 | the mark (L167: `driver`, read by `idle()` alone); `spawn`'s stores (`particles`; `sc.spigot_amount`, `sc.spigot_energy`); `sc.live` (L178); the carry, last (L179) | **a place at the base, mended**: at `cd57344:liq_spigot.glsl:147` the carry was stored before the spawns (`:152`, `:156`) and the live count (`:158`), whose count and amounts are formed from it. Now held by order |
| | `first` (L162) | `sc.live` | L163–178 | `sc.live` at L178, its last use | held by order |
| | `sub` (L168), `energy` (L170) | `sc.spigot_substance`, the table | L170–176 | `spawn`'s stores, to words they were not formed from | clear |

**`liq_surface.glsl`** (stores `particles` through `set_particle`; adds atomically to `escaped_*`)

| function | local or parameter | formed from | uses | stores between | verdict |
|---|---|---|---|---|---|
| `covered` L61 | none | | | | clear |
| `surface` L73 | `amount` (L75), `energy` (L84) | W_AMOUNT, W_ENERGY | L76, L85; L86–87 | the stores L88 (W_AMOUNT) and L89 (W_ENERGY) stand behind every use | held by order |
| | `c` (L79), `at` (L83) | the position, W_SUBSTANCE | L80–87 | their words are not stored | clear |
| | `was` (L86) | | | an atomic's own result | |
| `main` L93 | none | | | | clear |

**`liq_turn.glsl`** (stores words of `driver` and `sc.flag`)

| function | local or parameter | formed from | uses | stores between | verdict |
|---|---|---|---|---|---|
| `count_one` L87 | `hi`, `lo` (the `out` of `add64`, L90) | `hi`: both of the counter's words (the low word's carry); `lo`: the low word alone | the stores L91 (`hi`, to the high word), L92 (`lo`, to the low word) | the high word at L91, from which `lo` was not formed | **a place at the base, mended**: at `cd57344:liq_turn.glsl:72–73` the low word was stored first and `hi` used behind it. Now held by order |
| `open_call` L96 | none | D_FAULT is read in the statement that stores it | | | clear |
| `turn` L104 | `mark` (L112) | `driver[D_SPIGOT_MARK]` | the tests L113, L115 | cleared at L118, behind both (the fault set at L114 or L116 is another word) | **a place at the base, mended**: at `cd57344:liq_turn.glsl:94–95` the mark was cleared before its tests. Now held by order |
| | `f` (L119) | `sc.flag` | L120, L122 (the operand of the flag's store) | `driver` (L120–121) | held by order |
| `main` L126 | none | | | | clear |

**`liq_velocity_field.glsl`** (stores `readback`): `half_sum` L43 names no buffer; `main` L51 reads two faces in each storing statement (L61, L62). No row. **clear**.

**`liq_settle_plan.glsl`** (amendment 3's Task F8; stores `settle_orders` alone: by plain stores in `write_orders`, `exchanges` (a holder's gain) and `plan_pair`'s second walk (each particle's op word written whole), and through `op_or`; it stores no particle word). Line numbers the tree's at that task's commit. The particle's words, its class and viscosity, the law's arithmetic and the flight test are the includes' (`liquid_settle.glslinc`, `liquid_grid.glslinc`: their rows).

| function | local or parameter | formed from | uses | stores between | verdict |
|---|---|---|---|---|---|
| `op_of` L185, `class_at` L193, `takes_part` L197, `passed` L204, `moving_against` L212 | none (`v` in `moving_against`, used in the returning statement) | reads in the returning statement (`settle_orders`; `particles` in `moving_against`) | | none in the function | clear |
| `op_or` L189 | none | the op word, read in the statement that stores it | the operand of its own store | | held by order |
| `class_slope` L220, `optimum` L242, `gain_of` L280 | none from a buffer: the plan's running sums and the gather's figures (globals) | | | none: the functions store no buffer | clear |
| `eligible` L294, `is_crosser` L300 | `d` (by value) | the delivery | | none; the op word and the particle's words are read in the tests | clear |
| `deliver` L315 | `i` (each turn) | `cell_particles` (read-only) | | none: the function stores no buffer | clear |
| | the walk's amounts, credits, velocities and tests | W_AMOUNT, W_SINK_CREDIT, the velocity words and the op word of the run's particles | to the function's end | none | clear; `whole`, `giver`, `stopper`, `under`, `least`, `taker` carried (F16) |
| `write_orders` L433 | `i` (each turn) | `cell_particles` | `is_crosser`, `op_or` | `op_or` stores the op word of `i`, which `is_crosser` reads in the same turn before it | held by order |
| | `held` (L451) and the giver's energy and solute amounts | the giver's W_AMOUNT, W_ENERGY and solute words | the stores of words 1 to 4 of the giver's and the receiver's slots | `settle_orders` only: no particle word is stored | clear |
| `exchanges` L476 | the walks' `i` | `cell_particles` | the sums of `avail_a`, `avail_b` (arrays of the invocation, carried), `op_or` and the store of the gain word | `op_or` on the holder's op word, behind the test that read it (`takes_part`, `class_at`) in the same turn | held by order |
| | the slopes, `g`, `h`, `t`, `gain`, `cap`, the two deliveries | the running sums (globals) and `deliver`, which stores nothing | to the function's end | `write_orders` and `op_or` store order words; no value formed from an order word is used behind them (the next class pair's walks read the words again) | clear |
| `plan_pair` L640 | the gather's `i` and its tests | `cell_particles`; W_AMOUNT, W_KIND, the velocity words, W_SUBSTANCE, the viscosity | the classes, sums, fills (globals, carried) | walk 2 stores each particle's op word whole, a word no value of the walk was formed from | clear |
| | `gravity`, `fall`, `relief_only`, `marks` | the gather's figures, `type`, the fills | to the function's end | the op words, through `op_or` and the deliveries' writes | clear (no value formed from an order word) |
| `invocation` L799, `main` L820 | none | | | | clear |

**`liq_settle_apply.glsl`** (amendment 3's Task F8; stores `particles` through the grid include's `set_particle` alone, its own particle's words, with the wake on `changed` by that function's atomic OR; stores its own slot's six words of `settle_orders` directly). Line numbers the tree's at that task's commit; `word_of` is the settle include's.

| function | local or parameter | formed from | uses | stores between | verdict |
|---|---|---|---|---|---|
| `order_of` L83 | none | a read in the returning statement | | none | clear |
| `clear_words` L88 | none | | | stores words 1 to 5 of the slot | clear |
| `apply` L94 | `op` (L95) | the slot's op word | every test of the function | `clear_words` (words 1 to 5, other words) and then the op word's own store, the function's last statement, behind every use (L98 and L143 on the two paths) | held by order |
| | `v_was` (L104) | the velocity word on the phase's axis | the test, the magnitude, the store's operand (L109) | the store to its word (L109), of which it is an operand | held by order |
| | `a_was` (L106), `magnitude` (L107), `slowed` (L108) | W_AMOUNT; the velocity word; the slot's amount word, read in the statement | the quotient (L108), the store (L109) | none before their use; the share's store to W_AMOUNT (L117) stands behind | held by order |
| | `way` (L113); none (L114–117) | each particle word and order word read in the statement that stores the particle word | | | clear |
| | `gain` (L122) | word 5 of the slot | L123, L127 | `clear_words` (L142) stores its word behind every use | held by order |
| | `credit` | assigned on several paths | | | carried (F16) |
| | `pos` (L135), `c`, `face` | the position word on the axis | operands of the one store to that word (L138) | the store itself | held by order |
| `main` L146 | none | | | | clear |

**`liq_viscosity.glsl`** (part 0 stores `u_src`, `v_src`; part 1 `u`, `v`)

| function | local or parameter | formed from | uses | stores between | verdict |
|---|---|---|---|---|---|
| `face_viscosity` L85 | `weight` (L86) | `cell_visc_w` (read-only) | L87–93 | none | clear |
| `copied` L99, `laplacian` L108 | none | `u_src`, `v_src` | | | clear |
| `gain` L116 | `visc`, `lap` (by value) | the cells' sums, the copies | L119 | none | clear |
| `main` L124 | none | part 0 copies a face in one statement (L138, L142); part 1 stores a face from its copy and the copies around it (L148, L152), and stores no copy | | | clear |

**`liq_wall_zero.glsl`** (stores `u`, `v`): `main` L48 stores 0 behind a test of `type`. No row. **clear**.

## What the table holds

- **Twelve places by the letter of R131**, in eleven functions of eight stages: `sum_blocks` (`count`), `sum_splits` (`due`), `turn` (`mark`), `count_one` (`hi`), the spigot's `main` (the values formed from the carry), `open_spawns` (`first` and `taken`), `leave` (`amount`), `remove_edit` (`share`; `part`), `compact` (`first` and `second`, counted once), and `liq_cell_sort`'s `sift_down` (`value`) and `main` (`largest`). Ten were put in order at `e6d1eae`, each a reorder of independent statements (ruling R161 a); one of the ten, `leave`'s `amount`, is a parameter passed by value and stands outside the rule as R165 words it, and its reorder stands. The sort's two stand, and are the rule's one exception as R165 words it: no order of statements removes either use; one of each value's uses stands, in the text, behind a plain store of its function's own text to the buffer (`largest`'s one use, behind `main`'s store of the last entry over the first word: F19; `value`'s last use, the store at the walk's end, behind the walk's store: F20); and the stage's header names them with the row that holds them (`liquid_parity_stages`, "stage liq_cell_lists"). `sift_down`'s other use of `value`, the walk's test, stands before the walk's store in the text and behind it in the run from the second turn on: the path keeps such a value for every use, a loop's next turn among them, so the test reads the kept entry (F20 is this walk).
- **Six values held by a law**: `advect`'s two carries, `merge_run`'s `least`, `split_run`'s `count`, and, since the reading of 2026-12-23, `liq_normalise`'s `density` with its `mass_hi` and `mass_lo`. As R165 words the rule all six stand outside it by its subject: the carries and the two mass words are assigned on several paths (F16), `least` and `count` are parameters passed by value (F07); the law is why each is right on any path. (`halve`'s `whole` is clear by word, on the law that the half's slot is another word.)
- **None of the twelve was computed wrongly on either driver.** At the base each was a form the Vulkan path of that machine keeps: seven had a use standing, in the text, behind a plain store of the function's own text to the buffer (`count`, `due`, `mark`, the spigot's values, `first` and `taken`, `value`, `largest`); `leave`'s `amount` is a parameter; `count_one`'s `hi` is the out value of a call, a local of its own; `share`, `part`, and `compact`'s `first` and `second` were each named more than once. Each place has a row in the windowed tests on which the value before the store differs from the word behind it (eleven in a parity, `count_one`'s in `liquid_gpu_driver`).
- **No stage holds a form the path gets wrong** (the record's F01, F02, F02b, F05, F06, F08, F10 and F12): no local assigned once from a buffer read, directly, by an expression or through a function, is used behind a call that stores to its word, once or often, in a loop or out of one; none is used behind an atomic on its word (of the 39 atomics, 38 in the stages and one in the grid's include, since the settling plan's Task 17, whose `liq_merge_split` takes the wake once where it took it twice; none stands between a read of its word and a use of what was read; the two of `liq_jacobi` since the settling plan's Task 16c, part 2's at L193 and the copy's at L208, each take the flag after a comparison of a word the invocation read, and the flag's word is no word it read); none is read before a loop and used in it before the loop's own store to its word with no use behind that store. These are the three that R165 says are never an exception. The scan of `liq_merge_split` held the first of them until plan Task 21b mended it.
- **How the table stands under R165.** The rows that are parameters passed by value and the locals named carried are outside the rule by its subject (F07, F16). Of the values of its subject, none is used behind a store to its word but `liq_cell_sort`'s two, which are its exception.
- **No store by another invocation to a word this one read** was seen in any stage. The settle stage's invocations of a phase run pairs that share no cell (S2) and each reads and writes the particles of its own pair's two runs alone, and their scratch words alone (its header, "The dispatch").
- **The source reviewer's confirmation** (2026-11-15): 156 functions over 32 files read again; no place.
