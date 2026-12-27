# H9's reference: the law as measured (amendment 3, 8.4; decision 8 of its plan)

Gate H9 holds a build's rows to these lines (`settling_probe.gd -- --compare=<the build's logs> --against=tests/perf/liquids/settling/logs/amendment3/reference`; `SettlingGates.compare_dirs`). Each file here is one log of spike 7's controller runs with its `ROW` and `CRSR` lines alone, every other line left out, under the log's own name. Nothing in a kept line was changed. Made by Task F5 on 2026-12-26 from the logs committed under `tests/perf/liquids/settling_spikes/spike-7/logs/controller/part4/`.

## The sources

Every source run was made by spike 7's `tools/compare_arm.sh` on the spike's scratch copy (the tree at `079f573` with `spike-4.diff` applied), headless on the twin, with no `-d`, under exactly LZ's switches, `LIQ_SPIKE='flat,change,both,paceup,paydue,loudx,liqfall,lone,loudway,rounds4,seatshare'`, with `SPK_COURSE=1`, `SPK_PAST=100` (every scene that comes to a held rest runs 100 ticks past it) and `SPK_SHIFT` unset. Each source folder's `arm.txt` records the switches of every job it ran.

| source folder | made | files here | what they hold | `ROW` lines | `CRSR` lines (of them, the runner's) |
| --- | --- | --- | --- | --- | --- |
| `ctl10/LZ/` | 2026-12-25 | the 13 probe sets' logs: `deep.log`, `family.log`, `flips.log`, `game.log`, `heap.log`, `odd.log`, `order.log`, `outside.log`, `pockets.log`, `pours__pour_Mercury.log`, `pours__pour_Water.log`, `pours2__pour2_mw.log`, `pours2__pour2_wm.log`, `rows.log`, the nine `sink__*.log`; and the 17 runner logs `run96__*.log` | the probe's sets `deep`, `family`, `flips`, `game`, `heap`, `odd`, `order`, `outside`, `pockets`, `pours`, `pours2`, `rows`, `sink`; the 96 by 72 runner's seven boundary scenes `b:column`, `b:dam:Acid`, `b:dam:Mercury`, `b:fall:Mercury`, `b:rise:Acid`, `b:riserow:Oil`, `b:sink:Mercury`, the game's four `g:fill`, `g:laid`, `g:poured`, `g:wash`, and `w:bowl:32:72` (the deep bowl), `w:idle`, `w:pour2:Oil:Water`, `w:second:Mercury`, `w:second:Water`, `w:three` | 162 | 179 (17) |
| `ctl15/WLZ/` | 2026-12-26 | `eruption.log`, `motion.log`, `slack.log`, `sliver.log`, `trap.log`, the twenty `width__*.log` | the six sets the candidate's ring had left out: `width` (the twenty boxes), `slack`, `motion`, `eruption`, `trap`, `sliver` (rulings R395, R396) | 38 | 38 (0) |
| `ctl14/VLZ0/` | 2026-12-26 | `run96__w_bowl_96_72.log` | the vessel, `w:bowl:96:72` (stop 184, first asleep 278, 324 ticks, hash 1195740678890627274) | 0 | 1 (1) |

Together, as decision 8 counts them: **200 `ROW` lines** (162 and 38) over the probe's nineteen sets, and the **`CRSR` lines of 18 runner scenes** (17 and the vessel). The other 200 `CRSR` lines are the probe's own, one beside each `ROW` (the spike's probe printed both for every scene); they carry the same figures as their rows. The files hold 66 logs.

Four scenes are in both `family.log` and `flips.log` (`fill:7/16`, `gen:2:6:8:2`, `gen:2:6:11:2`, `gen:2:6:11:4`); their two rows are equal in H9's fields, and the comparer reads each as one scene.

## What H9 reads

Each scene's `stop`, `rest`, `first_sleep`, `ticks_run`, `hash` and `twin_hash`, each where the line has it (`SettlingGates.H9_FIELDS`): a probe scene's `ROW` and its `CRSR`, a runner scene's `CRSR` (the runner's `rest` is the spike's -9: it has no held rest). The build is run by the tree's probe and runner under their defaults (`--past=100`, `--shift=0`).
