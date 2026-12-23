# Task B1, fix round 1: scoped re-check (Sonnet, 2026-12-22)

Written to this file by the controller from the seat's hand-back, word for word (the seat did not write the file itself). Fix base d0342c5, head 719d519 (the controller's 657b965 and the implementer's 719d519); package `review-B1-fix1.diff`.

### Finding Verdicts
1. ADDRESSED. test_liquid_settle_scenes.gd:1296-1309 now says the front cell (15, 3) is a lone particle of 406 517 q and the largest, 410 258 q, stands alone two columns back in (13, 3). It cites `pincheck/front_check.log` and says the placing is held only through the hash, with only the largest size and the count pinned. COVERAGE.md:502 says the same and cites the log. Both match front_check.log (cell (15,3) = [406517], cell (13,3) = [410258], the two ABOVE lines, (16,3) dry). A grep finds no remaining "lone particle of 410" or "at its front" claim in either file.
2. ADDRESSED. Bare comment (:1305-1309): the amount is counted from the layout; the 15-column reach, the count above SIZE_MAX_Q, the tick, the hash, the largest particle and the live count are replay pins. Boundary comment (:1336-1340): the amount is counted from the layout, 16 of 16 is the whole row, and the count above (0), the tick, the hash, the largest particle and the live count are replay pins. COVERAGE.md:502 and :503 list the same split, each true to its own test.
3. ADDRESSED. REPORT.md, item-5 bullet. Counts checked by command: `gzip -dc trace3_v0_t_w33.log.gz | grep -c WOULD-REFUSE` gives 104227 and the two `c_v0_t_*` logs give 0 and 0. The run ends the text states match the logs: first sleep 1260, ran_to 1262 (bare 33 box); 246 and 248 (33 box with boundary); 1291 and 1293 (90 box with boundary). The end hashes -9026395124073475609 and -9071139663642443665 match the section's earlier hashes. The identification as V0's trace copy and the meaning of WOULD-REFUSE come from the file names, README.md and spike-pump-report.md. The implementer's report admits the logs do not name their copy inside, and the text rests on those sources.
4. ADDRESSED. REPORT.md item-2 bullet: (15, 3) is a lone particle of 406 517 q, 0.39 of a cell (406517/1048576 = 0.388); 410 258 q stands alone in (13, 3); (16, 3) is dry; cites `pincheck/front_check.log`.
5. ADDRESSED. REPORT.md "Two unit tests hold the cause" now reads "`task-B1-report.md`, in the plan's workspace".
6. ADDRESSED. Checked against the records:
   - Design section 2, item 2: 406 517 q in (15, 3), 410 258 q in (13, 3), the pair above SIZE_MAX_Q. No call changes.
   - Design item 5: the 104 227 count is cited to the gz log and the 0 counts to the two c_v0 logs. The reliefs taken stay on the c_v1 logs. No figure changed.
   - Design C27: dated correction added after the original sentence, which is kept. Its content is consistent with the tests' comments.
   - Plan Step 3 "Bare" bullet and Step 8 row: dated insertions that keep the old text and mark it wrong.
   - pump/README.md new line: 406 517 q, 410 258 q, (16, 3) dry, "two to eight particles of 54 138 to 207 212 q". The log gives min 54138 (cell 1) and max 207212 (cell 11), and the other cells hold 2 to 8 particles.
   - All additions are dated 2026-12-22. None rewrites earlier text or alters a decision.

Confirmed from the diff:
- test_liquid_settle_scenes.gd: only `##` comment lines changed. Every +/- line is a comment, so no assertion, constant, pin or code moved.
- `git diff d0342c5..719d519 -- src` is empty.
- REPORT.md: the three hunks fall at about lines 3412-3430, inside the section starting at line 3357 ("finding 2 closed (2026-12-22)"). Nothing dated 2026-12-20 was touched.
- The fix report (task-B1-report.md, "Gate") names the unit run with Total: 1033 Passed: 1033 Failed: 0, and the integration run with Total: 11 Passed: 1 Failed: 0 Skipped: 10. Both read "godot_safe: no script error". I did not re-run them.

### New Breakage in the Fix Diff
None. Minor note, not a defect: the plan's Step 3 bullet still carries the original sentence about "a lone particle of 410 258 q" at the front, with the correction placed inside the same bullet. The correction says to treat it as wrong, which the dated-correction rule requires.

### Out-of-Scope Observations
None.

### Verdict
**Fix round:** All findings addressed, no new Critical/Important breakage

## The controller's own check of the same diff (2026-12-22, 20:35)

`git diff 657b965 719d519 -- tests/unit/test_liquid_settle_scenes.gd`: 0 changed lines that are not `##` comment lines. `git diff --stat 1625393 719d519 -- src`: empty.
