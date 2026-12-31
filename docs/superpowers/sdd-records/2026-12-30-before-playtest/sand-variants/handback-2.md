DONE_WITH_CONCERNS

**The report's first six lines** (/private/tmp/claude-501/s/920716249564/scratchpad/sand-variants/report-2.md):

J is not clean: stroke 12 stays awake 688 ticks after the last paint (start 1 553, G 754), with pores 65 220 a cell at the painting's end, 24% over the share; stroke 30 3 952 (9 213, 4 392); events 12 is clean at 5 (1 502, 151); pour 39 (41, 40); steam 689 (716, 723).
The rest no longer comes from the gas pass: the links now take nothing from the free air (free to pile 0). It comes from the powder pass, which runs before the levelling and moves grains into the paint's still-overfilled exits (10.1 M quanta over the painting). N moves the levelling before the powder pass: 581 ticks, pores 20% over, stroke 30 3 561.
J moves: 4 unit tests of 1 150 (G's reference-run test, tick_golden_pour, scenario_5_stream_washes_sand, soak_timed_doubles_in_step), 0 of 16 hashes, 0 gas probe lines; paint tick 14.9 ms against 12.8 (start) and 12.6 (G); awake tick 12.1 against 14.7 and 11.7.
Sealed vessel: J keeps "painting into a sealed vessel raises its pressure": free air at 1.105 ambient when the painting ends and 1.105 asleep (start 1.074 and 1.093). It sleeps after 587 ticks (start 1 984), but its paint tick costs 35.3 ms (start 26.2), because the levelling then works on the whole unpinned body.
No-exit slot (a lid over row 59, the last free row 60 painted): pores at 3.55 ambient in all three trees; the start sleeps after 3 163 ticks, but G and J do not sleep in 8 000 ticks (30 chunks awake, gas moves of at most 96 quanta a tick). This comes from A + C, not from the levelling.
Worse: the slot scene (G, J), the sealed paint tick, +2.1 ms on every open paint tick, pour 71 for I alone, and N adds a fifth failing test and costs 16.6 ms a paint tick.

**One line a tree** (ticks awake: stroke 12 / events 12 / pour / stroke 30; then pores at the painting's end):
- **I** (the levelling alone): 1 552 / 1 484 / 71 / 9 117; pores 340 863. 3 unit tests fail (tick_golden_pour, scenario_5_stream_washes_sand, soak_timed_doubles_in_step); hashes and gas probe lines unchanged; paint tick 15.0 ms.
- **J** (A + C + I): 688 / 5 / 39 / 3 952; steam 689; pores 65 220 (24% over). 4 unit tests fail; hashes and gas probe lines unchanged; air books close after every tick (checked with --books).
- **K** (A + I): 802 / 1 484 / 40; pores 73 032. No checks, as the brief asked.
- **L** (C + I): 1 536 / 5 / 48; pores 339 736. No checks, as the brief asked.
- **M** (J + E): 297 / 5 / 64 / 1 674; steam 387; pores 61 500. 17 unit tests fail (H's 16 plus soak_timed_doubles_in_step).
- **N** (J with the levelling moved before the powder pass): 581 / 5 / 38 / 3 561; steam 688; pores 62 862 (20% over). 5 unit tests fail (J's four plus rest_far_activity_leaves_the_pool_at_rest); hashes and gas probe lines unchanged; paint tick 16.6 ms.

**What was built (I):** GasPass gains `level_first`; when the paint's displacement put gas into exits (the blob's gas sum fell in CellTick._displace_blob_gas), the next GasPass.run calls pooling.run + field.refresh_touched right after _snapshot and before _links; the usual pooling stays at the end; both book into the one ledger cleared at the run's head. In this tree only powder paints build a blob and displace gas, so in practice every powder paint that moved gas sets the flag; the liquid bridge's build displacement does not.

**Concerns:**
1. **J is not clean, and neither is N.** A budget run shows the paint gives the share exactly and the gas pass adds nothing; the excess comes from the powder pass (PowderPass._push_gas_back keeps the pressure share of an overfilled exit). In N's top band the powder pass still raises some full pile cells by 100 000 to 190 000 quanta each while their powder stays unchanged (rows 61 to 62, the left column of each two-brush blob). I located that writer but did not explain it, keeping to the brief's "one step".
2. **G and J never sleep in the no-exit slot.** The start does, after 3 163 ticks. The slot is a fully sealed box, so it is an extreme case. G shows the same thing, so the cause is A + C, but I did not analyse it.
3. **The levelling's cost depends on the size of the gas body.** In the sealed vessel J's paint tick costs 35.3 ms against 26.2 for the start. In the open vessel the levelling adds about 2.1 ms a paint tick.
4. **The levelling's own unit failures:** two pinned hashes (tick_golden_pour, scenario_5_stream_washes_sand, whose books and conservation still hold) and soak_timed_doubles_in_step (the timed doubles do not carry the new step). Merging the levelling would mean updating these tests.
5. **Housekeeping.** The round ran well past the hour the brief gave, about one hour fifty minutes. The queue's own calls to fails.py ran from the wrong folder and wrote "no suite found"; I rewrote the grouped failure files from the same logs. The probe changed during the round; round 1's version is kept as scripts/sv_probe_round1.gd. Every run was a single Godot process with a time limit, and every -d run went through tests/godot_safe.sh. No process was signalled and no crash report appeared. Nothing outside the scratch folder was touched, and report.md is unchanged.

**Files** (in /private/tmp/claude-501/s/920716249564/scratchpad/sand-variants/):
- report-2.md
- diffs/variant-I.diff to diffs/variant-N.diff
- scripts/make_level.py, scripts/make_n.py
- scripts/queue4.sh, scripts/queue5.sh, scripts/queue6.sh
- logs/ (the round's logs are named var-I-… to var-N-…, check-var-[IJMN]-…, start-slot, start-sealed, plus var-J-stroke-budget, var-N-stroke-budget and the *-books runs)
