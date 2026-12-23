### Task 17 (normal): The device's boundary walk takes the size rule

**Files:**
- Modify: `src/shaders/liquids/liq_merge_split.glsl`; `src/liquids/liquid_apply_rest.gd` (its docstring: a cell that mended or divided nothing finds nothing again; a walk that did either wakes the device as a merge does)
- Test: `tests/integration/liquids/test_liquid_parity_apply.gd`

**Interfaces:**
- Consumes `LiquidApplyPack.merge_split` as Task 14 left it (the sized form) and `LiquidApplyStates`. The stage is its transcription, part for part: the mend in part 0 before the merge, the division's clause and the cap of `SPLITS_PER_CELL` in the count of splits due, `join` with the credit's mean, the half a copy. Its header takes the pack's argument for the mend and loses the sentence that defers a cell's count to the settling redesign. The re-read rule (R165) is read at every store of the new scan.

- [ ] **Step 1: Write the failing windowed test:** `test_liquid_parity_apply` gains the size rule's states and 400 drawn applies with slivers, particles above `SIZE_MAX_Q` and credits: the device equals the twin's apply word for word. - [ ] **Step 2: Run windowed: FAIL.** - [ ] **Step 3: Transcribe.**
- [ ] **Step 4: Run both gates; then windowed on Vulkan, then Metal:** the apply's parity equal on both; what still differs runs a substep, by stage 14b alone.
- [ ] **Step 5: Commit** `feat(liquids): the device's merge and split take the size rule and the credit`

