# Builder check: amendment 3 (2026-12-26 draft)

The document under check is `docs/superpowers/specs/2026-12-26-liquid-settling-amendment-3-design.md`. The code was read in `scratchpad/chk10`, which is `079f573` with `spike-4.diff` applied, under exactly `flat, change, both, paceup, paydue, loudx, liqfall, lone, loudway, rounds4, seatshare`. Line numbers are those of `chk10/src/liquids/twin/settle_flat.gd` unless another file is named. This was a read-only job: nothing was run and no other file changed.

## Part 1. Questions to answer before planning, most important first

1. **What H9 compares, and over how many ticks.** The 162 reference rows (`spike-7/logs/controller/part4/ctl10/LZ/*.log`, which are byte-equal to `chk10/spk_gates/s7_LZ`) were made by the spike's probe with `SPK_PAST=100` (`arm.txt`). That probe carries every run 100 ticks past its held rest; `pour:Water`, for example, rests at 114 and has `ticks_run 215`. The tree's probe stops at the held rest (the line `spike-4.diff` replaces in `settling_probe.gd`, `_run_tick` and `_run_twin`). Each row also holds two hashes, `hash` (the CellTick's full hash) and `twin_hash`.
   - Should the measuring task's probe take over the spike's run rule? If it should not, every row's end hash differs for a reason that has nothing to do with the law.
   - Which of the two hashes is the gate's?
   - This decides how much probe work task 3 has, and whether H9 can pass as written.
2. **What K11 times at step 4, and what a "call" is.**
   - The 29.8 ms and 1.5 ms come from spike 6's T1 on poured at tick 57, a state the device reached under the tree's law (`spike-6/report.md` section 4). After step 3 the tree no longer has that law. Is K11 at step 4 timed on the state LZ reaches at tick 57, or on a stored tree-course state carried as a fixture?
   - Is "no call of 100 ms" about T2's call of twelve substeps, or about a whole tick with the boundary? F9's figures are 50.4 ms and 122.5 ms (same report, section 4). Under the second reading, spike 6's own arm fails K11.
   - Both answers decide whether step 1's go/no-go (C35) can be met.
3. **Where K12's runs come from.** `w:bowl:96:72` with its inputs shifted 1 to 4 ticks (`SPK_SHIFT`, `Course.shift_inputs`), `P4_AFTER=200`, and `deep:Water` run 240 ticks (`CTL_TICKS`, chk11 only) exist only in the spike's runners (`spk_run96.gd`, `chk11_ctl_ticks.diff`). The tree's probe has `width:vessel` (stop 184) and `deep` at its own length.
   - Are those runners, the input shift and the measures of `ctl_vessel.py` and `verdict.py` part of this plan's measuring task?
   - Which five inputs are "the five samples"? The candidate's five are `width:vessel` (ran 139 ticks after its stop), shift 1 (138 ticks after the stop, never asleep) and shifts 2 to 4 (198 ticks after the stop). They are three run forms of two scene names, not one procedure "as ctl13 ran it" (ctl13 ran three of them).
4. **Which rule governs a counted "at rest by the run's end" floor.** Take a wired-tree scene that ends drawn-still with no velocity but not asleep, in the family (58), outside (8), `rows` (19) or the heap (4).
   - Under 8.1 these counts "stay counted gates" with floors, so the scene is lost and goes to the owner.
   - Under 8.4's lost-gate rule, a clause lost "on a tick of sleep alone" is met by C31 and recorded.
   - The answer decides whether the measuring task stops for the owner (risk 49's never-asleep fixtures are the kind of scene this hits).
5. **What step 1's parity must cover.** Step 1 holds the device to the twin "by spike 6's own checks". Those are 197 settle states and five scenes, chosen for F9; poured and fill are one-liquid scenes, where `liqfall`, `loudway` and `rounds4` never act. Neither the phase checks nor the stage checks pass through the boundary where `lone` (S33) acts. Must each cure be shown to act in the compared states? That would mean a count of four-round exchanges, seats, `liqfall` pairs, `loudway` exclusions and S33 divisions, plus the boundary parity of Task 17. Without it, step 1's "0 differing words" can pass on states that never take a cure, and C35's go decision rests on a check that never ran the cures.

## Part 2. The words of section 5 against the code under LZ

1. **The holder walk does not pass over a particle that already holds an order.**
   - Code, lines 470–477: holders are every `takes_part` particle of class `down` in `mem[0]`. There is no `_passed` test and no `loudway` test.
   - S29: "Every walk of this step passes over a particle that already holds an order of this phase". N16 counts the holder walk as a walk of this step.
   - S30's own sentence ("the upper cell's taking-part particles of that class become holders") agrees with the code; S29's does not.
   - Effect: a particle of the denser class that crossed down, gave or received in a single transfer still becomes a holder. It gains, and if it crossed it pays `POS_ONE`, plus its gain on an even row (lines 951–962). Under S29's words it would be an upper non-holder, stored 0.
2. **A crossing with change against the due holder's share does not make it pay.**
   - Code, line 578: the due giver pays only when `not cross_2.is_empty()`. `cross_2` is the prefix's whole crossers (`_crossers`). The stopper of a lighter-class crossing with change is not in it: it gets `OP_CROSS` in `_write`, line 902.
   - S30, who pays: "so does a due holder that gave the share against which a whole particle of the lighter class crossed up". The stopper of a crossing with change crosses whole (S28), so the words make the holder pay and the code does not. The credit differs.
3. **The gravity guard and the quiet gate are formed once, on the pair as the phase found it.**
   - Code, lines 203–206 and 212–228: `gravity` (N5 from the largest amount and the larger fill at the plan's start), `pair.loud` and `sink_level` are formed once.
   - They serve every class's single transfer, `liqfall` and the exchanges. They are not formed again after the plan's own transfers have moved the fills.
   - The document says only "N5 guards them as before" (6.2). The design's N5 forms the guard "at the start of each pass", and the flat law has no passes, so a builder could form it per class or before the exchanges.
4. **How far `loudway` reaches.**
   - Code: it is tested only in the source walk's prefix (lines 763–764) and in the amounts (433–435).
   - It is not tested in the receiver walk of the other cell (794–797), in the change's taker walk (831–833) or in the holder walk.
   - S31.2: "takes no part in that delivery … It is passed over by the delivery's walk". Read as "takes no part", it would also bar such a particle from receiving or from taking the change.
5. **The seat leaves the carry alone.**
   - Code, lines 929–942: only the velocity word of the phase's axis is scaled. `W_CARRY_X` and `W_CARRY_Y` are untouched.
   - S32: "what the passed amount would have carried is taken, as S9 takes it". S9 zeroes velocity and carry, so a builder could scale the carry as well.
6. **Where S18's cap reaches, and which crossings with change are paced.**
   - Code: the cap applies only to a share (lines 813–817). The down side's crossing with change (lines 822–840: a due holder as stopper, with no receiver of its key below) arrives with its full `rest`, uncapped.
   - A crossing with change is also paced in a single transfer (line 306 runs on `D_SHARE`, which is `rest` there) and never in an exchange (the "made as delivered" branch, line 555 on).
   - S27 and S29 imply the pacing split. Nothing in S28 or S30 says that the down side's crossing with change is exempt from the cap.

Nothing else differs that I found. These all match the code: S26's order of the apply's steps and its face rule; S27's class order, the dead band, the pace and the drop of the change; S28's prefix, stopper, giver, receiver and taker ties; S29's direction, `t_max`, rounds, dead band, pace and cap; S30's due test, passage, `paydue`, even-row payment, reset and clamp; S31's three clauses; S32's figure; and every clause of S33 (`stage_merge_split.gd` 336–359).

## Part 3. The derivations of 5.10

| line | result |
| --- | --- |
| A particle moves down when it fits | Comes out. `t_g = 2ρ(F + m − F_b) / 4ρ = (F + m − F_b) / 2`; top `F − F_b`; `m ≤ ⌊(F + m − F_b) / 2⌋ ⟺ m ≤ F − F_b`. |
| The worked change | Comes out. `t_g = 2ρ · 200 000 / 4ρ = 100 000`; 131 072 > 100 000 stops it; share 100 000; water's pace is 157 286 / 314 572, exactly ½, giving 50 000. |
| The prefix | Comes out. `t* = 300 000` (inside [−148 576, 748 576]); 2 × 131 072 = 262 144 cross; the third gives 37 856; ⌊37 856 / 2⌋ = 18 928. |
| The tracer | Comes out. Both cells full, so no single transfer. `g = (ρ_w − ρ_m)(2F + 2·131 072) = −204 800 × 2 359 296 = −483 183 820 800 = −225·2³¹`; `h = 409 600 = 25·2¹⁴`; `|g| / 2h = 589 824 > t_max`, so `t = 131 072`; `gt + ht² = −225·2⁴⁸ + 25·2⁴⁸ = −56 294 995 342 131 200`. Gain `⌊10 922 · 204 800 / 221 184⌋ = 10 112`, halved to 5 056; due at 13 (13 × 5 056 = 65 728). Before that, d1 = 0 and d2 = 131 072, so v = 0 and there is no exchange. Each passage leaves +192, so passages fall at 13, 26, …, 78. |
| The grain | Comes out. `g = −(ρ_s − ρ_w)(2F + 2 · 16 573)`, `|g| / 2h = (2F + 33 146) / 4 = 532 574 > 16 573`, so `t = 16 573`. Water: the first eighth stops; the receiver of 114 499 gets 16 573 and holds 131 072. Gain `⌊⌊10 922 · 24 576 / 40 960⌋ / 2⌋ = ⌊6 553 / 2⌋ = 3 276`. The first passage takes 21 gains (surplus 3 260); every later one takes 20 (the surplus falls by 16 each time and never goes under 16 within 41 rows). 21 + 40 × 20 = 821. |
| The seat | Comes out: 16 000. |
| **The pit** | **Does not come out as worded.** "A cell 537 q over a cell *beside* a cell with room", read as a quiet horizontal pair: interval [537, r], `t_g = (D_a − D_b) / 4ρ = (537 + r) / 2`, so `t* = (537 + r) / 2`, not 537 (equal only at r = 537). It gives 537 only for a vertical pair with the room in the upper cell (interval [−r, −537], `t_g = (2F − 2r − 1 074) / 4 > 0`, held to −537), or for a loud pair or a closed guard (t_g reads 0). Also, LZ's own pit does not rest at 537 q over: `ctl10/LZ` and `LZs` `pour:Water` read `pit [1049494, …]` and `[1049388, …]`, 918 and 812 q over. That is outside 8.2's "537 to 794 q over a cell in every flat arm", and it differs from risk 50's "537 q". It still meets C32's bound of under 1 024. |

## Part 4. Gates that could be coded two ways with different verdicts

1. **H9: the run length and the hash.** See Part 1, question 1. A row's end hash is at `rest + 100` with the spike's probe and at the held rest with the tree's; and it could be either `hash` or `twin_hash`. "Its tick of rest" could be the row's `rest` (the held rest) or its `first_sleep`; they differ wherever a scene wakes after its first sleep.
2. **K11's state.** It could be the tree-course poured at tick 57 (as measured) or the LZ-course one. They are different states with different costs.
3. **K11's "call".** It could be the twelve-substep call or the whole tick with the boundary. Under F9 these are 50.4 ms and 122.5 ms, so the readings give pass and fail respectively.
4. **K11's figure.** It could be the least or the middle of three takes; spike 6 reports both. 3.0 ms has room for either today, but a figure near the line reads differently.
5. **"The picture is still from" (C31 and K12).**
   - `verdict.py`'s `still_from` is the tick of the last drawn change (75 for `pour:Water` under LZ). The spike probe's own `still at` is the first unchanged tick (76, the `SPK` line of the same run).
   - K12's ceilings are the candidate's worst samples exactly (139 and 48). Under the probe's convention, or a strict "by", the candidate fails on its own data (140 > 139).
6. **"Every particle's velocity is 0".** It could be read as the T line's `nonzero` count (verdict's `motion0`) or as its `moving` count. They differ while particles creep under the rest speed.
7. **K12's samples and run lengths.** "Stays so to the run's end" depends on how long each sample runs, which was 138, 139 or 198 ticks after the stop. A build that runs `w:bowl:96:72` 200 ticks after the stop for every sample can see a drawn change past +139 in a sample that the spike ended at +138.
8. **Counted rest floors against the lost-gate rule.** See Part 1, question 4. Also, 8.4's "the picture still and no velocity *inside the clause's window*" can be read without C31's "and stays so to the run's end"; a scene that goes still inside the window and changes again later passes one reading and fails the other.
9. **K6's order clause.** "Neither … the ticks to asleep fall from mercury to water to acid to oil": under C31 it could be read on the ticks to sleep (as recorded) or on the ticks to stillness. The two can order differently.
10. **H4 under C33.**
    - The probe's "over" carries +256 q of slack ("above `FRAC_ONE` plus its own largest particle plus 256 q", design 10.2). C33's `FRAC_ONE + SIZE_MAX_Q` can be coded with or without it.
    - "At every tick's end of a pour" could mean while pouring or to the run's end.
    - It could apply to `pours` only or to `pours2` as well. The LZ logs only show that the probe's own H4 line on `pours` failed in the second sample.
11. **H6 shuffled.**
    - The spike seeds the shuffle with a constant per phase (`_order`, seeds `7919 + phase` and `104729 + phase`), so every substep uses the same permutation for the same n.
    - A builder could re-seed per substep or tick, which tests more orders. Both pass only if the law is order-free, so this matters only where it is not.
