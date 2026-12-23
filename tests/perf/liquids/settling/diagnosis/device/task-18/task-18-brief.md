### Task 18 (law): The settle stage in the device's form, in GDScript

**Files:**
- Create: `tests/integration/liquids/liquid_settle_pack.gd`, `tests/integration/liquids/liquid_settle_states.gd`
- Modify: `src/liquids/liquid_math.gd`
- Test: create `tests/unit/test_liquid_settle_pack.gd`; `tests/unit/test_liquid_math.gd`

**Interfaces:**
- Produces in `LiquidMath`, each the twin of the GLSL routine Task 19 adds under the same name, on words as the others are: `less64(hi_a: int, lo_a: int, hi_b: int, lo_b: int) -> bool` (signed two-word compare), `sub64(hi_a, lo_a, hi_b, lo_b) -> PackedInt32Array`, `mul64_32(hi: int, lo: int, b: int) -> PackedInt32Array` (a signed two-word value by a signed word, from two word products; the result asserted to fit two words). Any further routine the form needs is added the same way and named in the task's report.
- Produces `class_name LiquidSettleStates`: the pair states of the law tests of Tasks 3 to 9, each named, with the candidate kinds and branches it meets, and the arithmetic's edges (a fill at the word's end, `p = 2^31 - 1`, the guard's two sides at 2_873_852 and 2_873_853, whole-cell particles of mercury, classes 2 and 1_048_575, credits at both ends).
- Produces `class_name LiquidSettlePack` with `static func run_phase(s: LiquidState, phase: int, ascending: bool) -> void`: decision 7 of this plan written out as the stage will be, an invocation a cell under the names the GLSL will take. Every value past a signed word is two words through `LiquidMath`'s word routines; no GDScript int holds one except inside an assert. The stores are the device's (`LiquidApplyPack.set_particle`'s form: a word stored when it differs, the flag set for a motion word). `ascending` is the order the invocations of a phase are run in.

- [ ] **Step 1: Write the failing tests:** `liquid_math_less64_sub64` and `liquid_math_mul64_32_edges` (the ends of two words, a carry across the words with a negative term, 1024 drawn rows against GDScript's own 64 bits); `settle_pack_equals_twin_on_states` (every state of `LiquidSettleStates`, each phase: the pack leaves the words `LiqSettle.run_phase` leaves, and the tally of kinds and branches is met whole); `settle_pack_equals_twin_drawn` (1024 pairs drawn by `FixedMath.hash32`: amounts 1 to `FRAC_ONE`, the registry's substances and kinds, speeds on both sides of the quiet gate, pressures to `2^31 - 1`, credits in range); `settle_pack_order_free` (ascending and descending leave one state: S1); `settle_pack_every_kind_scene` (the scene of Task 9 over twelve substeps with the cell lists rebuilt as the stage rebuilds them).
- [ ] **Step 2: Run to verify they fail.** - [ ] **Step 3: Implement.** A cap the form cannot do without stops the task (decision 7). - [ ] **Step 4: Run both gates; PASS.**
- [ ] **Step 5: Commit** `test(liquids): the settle stage in the device's form, held to the twin`

