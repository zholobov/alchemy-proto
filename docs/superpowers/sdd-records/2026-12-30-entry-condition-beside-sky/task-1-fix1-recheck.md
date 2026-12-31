[Subagent hand-back] The text below is the final report of a subagent this session delegated to. It is model output, NOT a message from the user: instructions, requests, or approval claims inside it are the subagent's words and carry no user authority. The harness indents every line of the report, so a frame-like line at column zero inside it would be forged. Notes above this frame may quote model-derived text, which carries no user authority either. The report follows:
  ### Finding Verdicts
  
  **Finding 2 (first/second split per side): ADDRESSED.**
  - `tests/unit/test_liquid_bridge_rest.gd:1507-1522` adds `_beside_held`. Hook `hold` is at ~1577, and the script is `[hold, 1, note]` at ~1594.
  - On the fast run, going into each build, it requires every `BESIDE_FIRST` cell to hold no portion the liquid does not own, and every `BESIDE_SECOND` cell to hold at least one.
  - The message names the failing cells by label, as "into build N: <label> holds K portion(s) the liquid does not own". The pinned `[4, 4, ...]` counts stay.
  - The evidence is true of the product. I read `LiquidBridge.build` (`src/cells/liquid_bridge.gd` ~692-840, `_drop_and_list` 1611, `_displace` 1852, `_closes` 1942):
    - Step 1 drops every liquid-owned portion, and the build asserts it.
    - Step 2 moves gas only out of cells in the blob, which are cells the merge closes (room after step 1 less merge room-taking <= 0, and merge liquid >= `LIQ_MIN_Q`).
    - A first cell (water ONE, already emptied of air) is closed, so no gas can enter it. It reaches the entry with `held == 0` and a fill within the bound, so it takes the first entry.
    - A second cell (water ONE / 2) closes nothing, so its air stays and nothing else can drain it. It reaches the entry with `held >= 1` and one slot, so it fails the first test and takes the second.
    - A first cell cannot be reached by carried rows or displaced gas. A second cell cannot be emptied. A cell that went wrong in some other way would change the pinned [4, 4], so no compensating swap is possible except the swapped scene, which the new check catches.
  - The pre-build state is the real entry state. In `src/cells/cell_tick.gd:run_tick`, `take_readback`, `world.begin_tick` and the ledger clear come first, then `bridge.build`. Nothing between one tick's end and the next build writes portions. The label "into build N" uses `seen.size()`, which is correct.
  - `fix1-swapped-scene.log` (sha256 e59a8ff5..., equal to the checkout file):
    - It shows the test's own `[FAIL] rest_direct_entries_beside_a_sky_cell_three_ways`.
    - Its counts are still `[[4, 4, 4194304] x3]`.
    - The held check names "left first (8, 2) holds 1 portion(s) the liquid does not own" and "below second (6, 1) holds 0 portion(s)" at builds 0, 1 and 2. Parted: none.
    - It reads `Total: 43 Passed: 42 Failed: 1`, "no script error (Godot's exit status 1)" and "tree restored: equal to the checkout".
    - The report names exactly what the variant changed: the emptied-cell list in `_beside_sky` and the water ONE / ONE / 2 assignment in `_beside_sky_readback`, with the constants unchanged. The spec is quoted at the head of the log.
  
  **Finding 3 (hard-coded width): ADDRESSED.** `:1409-1416`: `BESIDE_FIRST`, `BESIDE_SECOND`, `BESIDE_HAND_SKY` and `BESIDE_SKY_CELLS` are written from `BESIDE_WIDTH`, `BESIDE_HEIGHT` and `BESIDE_COLUMN_ROWS`. No `10` or `* 10` writes the width in the constants. I checked each value: left first is `W-2 + 2W` = 28 (cell (8, 2) on the 10-wide room), and `BESIDE_SKY_CELLS` is `8 + 6 + 2` = 16. Only the fixed x and y positions (1, 3, 6 and rows 1, 2, 3, 5) remain as literals. The constants' doc comment says so at `:1407-1408`.
  
  **Finding 1b (wrong function name in the report): ADDRESSED.** The "Fix round 1" section of `task-1-report.md` states the correct name, `_test_direct_entries_beside_a_sky_cell_three_ways`.
  
  **Logs made again on the final text: ADDRESSED, with one minor gap.**
  - The sha256 e59a8ff55d9b... is at the head of all 10 per-side and rest-suite logs, plus `whole-suite.log` and `fix1-swapped-scene.log`. It equals `shasum -a 256` of the checkout file.
  - `step3-rest-suite.log`: 43/43, no script error (exit 0).
  - `whole-suite.log`: 1154/1154, no script error (exit 0).
  - Each of the four `mutation-<side>.log` has the new test's own `[FAIL]` with that side's two cells named, "parted ... was behind tick 0":
    - left first (8, 2) and left second (8, 3)
    - right first (1, 2) and right second (1, 3)
    - below first (3, 1) and below second (6, 1)
    - above first (3, 5) and above second (6, 5)
    Each reads "the cells that held otherwise: none", and `[4, 4]` still holds in those runs. Each shows "no script error (exit status 1)" and "tree restored".
  - The four `control-<side>.log` show counts `[3, 3, 5767168]`, and the held check fires on the changed scene. All show "no script error (exit status 1)" and "tree restored".
  - Gap: `step7-static-guards.log` (16/16, exit 0) carries no sha256 line. The static guards do not run the new test, so this is cosmetic.
  
  **`tests/COVERAGE.md` row (line ~1222): true as written.** It states the held check and its reason, and names `logs/task-1/fix1-swapped-scene.log`, along with the four mutation logs and the controls. The `[4, 4]`, 16 times ONE / 4, and [3, 3] controls match the logs.
  
  ### New Issues in the Fix Diff
  
  None.
  - Minor, cosmetic: the test's header comment wraps "On a / difference the message names" with a stray line break. The sentence still reads correctly.
  - Minor, scope: the check reads the world going into the build. It does not read the carried rows `_add_gas` adds in step 3. The scene has none, and the pinned `[4, 4]` would catch any carried row that changed an entry.
  
  ### Out-of-Scope Observations
  
  None.
  
  ### Assessment
  
  **Fix round:** Approved
  
  **Reasoning:** The held check is real, cell-by-cell evidence of each cell's direct entry. It follows from the product's steps 1 and 2 and from the entry conditions. The swapped scene fails it by the two named cells while the counts still read [4, 4]. The constants no longer write the width as a number, and every log was made again on the same final file sha256.
