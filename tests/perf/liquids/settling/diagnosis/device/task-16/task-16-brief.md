### Task 16 (normal): The device's changed stages: 7, 13b, the support, 3b, the mask

**Files:**
- Modify: `src/shaders/liquids/liq_divergence.glsl`, `liq_g2p.glsl`, `liq_p2g.glsl` (only if R24 went), `liquid_grid.glslinc`, every stage's `// include-hash` line; `src/liquids/liquid_gpu_frame.gd`, `src/liquids/liquid_constants.gd`
- Test: `tests/unit/test_liquid_gpu_frame.gd`, `test_liquid_constants.gd`, `test_liquid_shaders.gd`; `tests/integration/liquids/test_liquid_parity_stages.gd`, `liquid_edge_states.gd`, `liquid_particle_states.gd`

**Interfaces:**
- `liq_divergence` is the outflow alone (`correction` and `at_free_surface` leave it); the push block's word 12 keeps its place as `reserved_12`, 0, so the block stays 32 words; `LiquidConstants.DENSITY_STIFFNESS_Q` is removed. `liq_g2p` part 1 skips every particle that is not gas. `carried_below` and `supported` of the include's `LIQUID_GRID_SUPPORT` section read the fit test, so stage 3b, 13, 13b and 14 read one predicate still. `liq_p2g` part 1 weighs by Task 14's outcome. `MOTION_WORD_MASK` is 28799, so a differing store of word 14 sets the flag. `liq_spawn` and `liq_spigot` are read for word 14: each writes 0.

- [ ] **Step 1: Write the failing tests:** headless, `gpu_frame_push_words` (word 12 is 0 and named `reserved_12`), `liquid_constants_pinned` without the stiffness, `shaders_motion_mask_agrees` (the include's constant equals `LiquidState.MOTION_WORD_MASK`); windowed, the stage parity's clauses for stages 3b, 7, 13, 13b and 14 over its scenes and hand states, with the tally of branches re-counted (the correction's two branches gone, the fit test's two sides met, a liquid and a sediment minority met by 13b's skip).
- [ ] **Step 2: Run: the headless tests fail; windowed, the five stages differ.** - [ ] **Step 3: Implement**, the include-hash lines last, by the guard's print.
- [ ] **Step 4: Run both gates; then the windowed runner on Vulkan, then Metal.** Expected: `test_liquid_parity_stages` equal for every stage alone; the tests that run a whole substep, a tick or an apply still differ, by stage 14b and the boundary's walk and by nothing else, which the task's report shows by naming each failing test's first differing stage.
- [ ] **Step 5: Commit** `feat(liquids): the device's stage 7 without the correction, 13b for gas alone, the support by the fit test`

