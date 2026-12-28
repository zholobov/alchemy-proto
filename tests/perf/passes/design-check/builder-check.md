# Builder check of docs/superpowers/specs/2026-12-28-pass-speed-design.md (2026-12-28)

Read-only check against the tree at HEAD 0572363 (the sources are those of 40d9f59; the commits after it change docs and records only). No Godot run, no edit.

Checked and found to hold (so a plan can lean on them): the tick's order (sleep.begin_tick right before heat.run, nothing marks between them, cell_tick.gd:257-267); W1's walk claims (bottom-up walks, one row down, `_moved`/`_fed` filled whole, powder_pass.gd:84-96, 245-251); W2's claims (an exchange writes, compacts and refreshes cell and u only and marks the cell below; `_feeding_slot` reads the cell and u only, gas_advection.gd:197-215, 281-331); W3's claims (`_sole_gas` is one early return of `_list_diffusion` among several that list nothing, gas_pass.gd:309-365; the field is as current for `sole` as for `kind`/`perm`); `heat_exact_sleeping` stays green under W4; the E4 hashes match spike-1/hashes/h_base.txt and logs/base_idle_parts.log; E5's norm (12/1/0/11) and 1077 of 1077 match final-review/gate/gate_40d9f59_summary.txt; `heat.substeps` above 1 is set only by tests and the probes copying it; the probe's equal-hash line exists (bridge_probe.gd:95).

## Questions, ranked

### 1. W4: which gives way, the test or the form?

Under C5's form (begin_tick copies `changed` into `marked`), `heat_visits_transport_active` fails, though E2 says it stays green unedited (see the false statements below). The answer can be one of three: (a) edit the test or `H.half_awake` (for example a mark_cell or mark_all after the hand-set flags), against "unedited"; (b) build the spike's epoch form, against C5, with its own cost at every mark; (c) give `marked` a meaning that a hand-set `active` still visits.

*Why it changes the plan:* the W4 task's acceptance list and its review hinge on it. If the plan guesses (a), it edits a test of record so that a new rule passes, which a reviewer would reject unless the owner or controller allows it. If it guesses (b), it builds a form the design ruled out.

### 2. What part of section 9's open-ended rounds is this plan?

Section 8 orders the tasks: W5, W3, W2, W1, W4, the soak, the gates and the record, then the coverage audit. Section 9 says further speed-ups are "admitted into the plan" and that "the plan's last task then writes what is left". Neither section says:
- whether the rounds are tasks of this plan or a later plan;
- whether M1 to M3 are taken once after W1 to W5 or again after each admitted round;
- whether the coverage audit comes before or after the rounds;
- whether the plan should wait for spike 2's result, which is running now.

*Why it changes the plan:* this sets the plan's structure: a fixed list of about eight tasks, or a loop task with an exit test. It also sets when the record is written and when the branch can merge.

### 3. Must W1 to W5 be in the build the owner plays on 2027-01-03?

The playtest is six days off. Section 3.1 says the playtest "should judge the game the laws now give", which W1 to W5 leave unchanged. It does not say whether this branch must be merged into experiment/blocky-grid before that day, or must stay out of it.

*Why it changes the plan:* a deadline changes how many tasks go into a batch, whether section 9's rounds come after the playtest, and when the merge gate (E4, E5, M1, M2) is scheduled.

### 4. What if M1 or M2 misses on the loaded machine?

The spike's whole-tick takes spread by about 20 percent, and the machine of record is loaded by other projects (load 9 to 33). The expected ratio is about 0.52 against a gate of 0.60, and 1.10 for M2. The design does not say what follows a miss: more takes, waiting for a quieter machine, falling back on the counts (as section 9 rule 1 allows for admissions), or stopping and asking the owner.

*Why it changes the plan:* it decides whether the gate task can close on its own or needs the owner's word.

### 5. Commit the uncommitted project.godot change, or leave it?

The working tree has `config/features` changed from "4.6" to "4.8" in project.godot, not committed. The logs show Godot 4.8 was already in use at 40d9f59, so this is the editor rewriting the file, not a new engine version.

*Why it changes the plan:* every task's commit either includes it or must leave it out deliberately. It also decides what the scratch copy of 40d9f59 for M1 is compared against.

### 6. Is a change of HeatPass.substeps between ticks inside V1's "any inputs"? (low)

W4 is off when substeps is above 1, and on when it is 1. After a change from 2 to 1, a chunk that moved no quantum at half the rate per cycle may move one at the full rate. W4 would then pass it by, unmarked and not heat-active, while today it is visited because it is active. Today's sleep already has this hole for chunks that are not active; W4 widens it to active chunks.

*Why it changes the plan:* if a dial change is a V1 input, W4 needs a full visit (or mark_all) after any change of the dial, plus a test for it. If it is not, the plan writes down the exclusion.

### 7. Where does W2's switch live? (low, decidable if allowed)

GasAdvection is created lazily inside GasPass.run (null before the first gas run, gas_pass.gd:86-91) and is rebuilt on a new world. So `GasAdvection.pass_by_dead` cannot be set to false before the soak's first tick.

*Why it changes the plan:* the switch has to be forwarded from GasPass (a change to the named API) or set after a first tick (then the "off" run is not off from tick 0). I would forward it from GasPass unless told otherwise.

## Statements of the document about the code that are false

1. **Section 7.1, E2, the W4 item (line 146):** "`heat_visits_transport_active` and `heat_exact_sleeping` stay green unedited." This is false for the first test under the form section 5.4 and C5 prescribe.
   - `H.half_awake` (tests/unit/cell_test_helpers.gd:105-113) calls `begin_tick()` twice, so a copy of `changed` taken at begin_tick leaves `marked` all 0. The helper then sets `active[0] = 1` by hand.
   - `_test_visits_transport_active` (tests/unit/test_heat_pass.gd:376-398) clears heat_active and expects chunk 0 to be visited (3 016 289 / 2 439 572). Under W4 the chunk is active but not marked, so it is passed by and the test fails.
   - The spike's form kept the test green only because `mark_epoch` still held the value `mark_all` wrote at construction (spike-1/diffs/c4_heat_by_marks.diff). The spike report's reason ("by asking `active` as well") does not carry over to the copy form.
2. **Section 5.4 (line 111) and risk 5 (line 199):** "the two visit the same chunks" holds only in run_tick's flow. It does not hold when the flags are stepped by hand (the helper above), which is where the unit suite's heat tests set them. This is the same fault as item 1. The plan should treat C5 and the spike's form as different outside the tick's flow.
3. **Section 5.5 (line 121), minor:** the list of `refresh_cell`'s other callers leaves out `refresh_all` (gas_field.gd:262-266, called from gas_pass.gd:90 on a new world and by many tests). This does not change the plan, since `refresh_all` goes through `refresh_cell` and so writes `sole`. A plan that lists the callers of the law texts should name it.
