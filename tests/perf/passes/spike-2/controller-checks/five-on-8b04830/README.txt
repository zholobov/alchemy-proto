The controller's check before round 2's plan (2026-12-28, 18:59 to 19:01, headless, no -d).

Question: do spike 2's speed-ups hold on the head as built (W1 to W5 merged), not only on spike 1's combined tree?

What was run (r2_head_check.sh.txt): two scratch copies of commit 8b04830 (git archive), one plain, one patched;
both imported; then the bridge probe with --parts on the patched copy and the plain copy in turn, twice
(bridge-patched-1, bridge-plain-1, bridge-patched-2, bridge-plain-2), one process at a time; then the idle probe
on the patched copy. The patched copy's 16 hash lines (hashes.txt) were compared with the base's list
tests/perf/passes/spike-1/hashes/h_base.txt.

The patch: the five candidates of spike 2 whose diffs apply to the head as they stand:
1 (the bridge's build, with GasDisplacement.run), 4 (links and pooling), 5 (the bridge's apply),
6 (the bodies' rebuild), 7 (the touched cells' refresh by refresh_list).
Candidates 1 and 5 both edit src/cells/liquid_bridge.gd and their own diffs collide when applied one after the
other (first-run-failed-to-parse.out: two hunks rejected, the patched copy did not parse, nothing was measured),
so the sections of spike-2/diffs/combined.diff for liquid_bridge.gd, gas_displacement.gd, gas_pooling.gd and
gas_field.gd were taken (pick-bridge-pooling-field.diff, cut by diff_pick.py.txt) and candidate 4's section for
gas_pass.gd (pick-gas-pass-links.diff). Both applied with no reject (patch.log).
Candidates 2 (advection), 3 (heat), 8 (diffusion) and 9 (powder) do not apply to the head: their files were
changed by W1 to W4 (dry runs: 2 of 3, 1 of 3, 2 of 2 and 2 of 3 hunks fail). They were not in this check.

Result (check.out):
- the 16 hash lines equal the base's; "the two state hashes are equal" in all five scenes; no script or parse
  error in any log; every status 0.
- the whole tick on the main thread, mean, plain then timed, ms (load 8.3 to 8.7 at the takes' heads):
    moving          plain copy 60.824, 59.282 and 59.948, 60.358   patched copy 41.446, 41.317 and 41.761, 41.469
    layered_moving  plain copy 60.049, 59.723 and 60.656, 61.066   patched copy 41.959, 42.516 and 41.453, 41.677
  so about 0.69 of the head's tick with five of the nine.
- parts in moving, the first takes' timed pass: the build 15.593 to 7.416 ms, the apply 4.160 to 1.579, the gas snapshot 6.308 to 5.108 (the plain pass: the build 16.082 to 7.464, the apply 4.277 to 1.601).
- the resting scenes' ticks are 0.70 to 0.75 ms in both copies.

Not a gate's run: single alternating takes on a loaded machine; the unit suite was not run on the patched copy.
The copy 8b04830 differs from the merged head 4b7826c in documents alone.
