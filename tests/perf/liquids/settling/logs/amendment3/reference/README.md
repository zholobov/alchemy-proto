# H9's reference: the law as measured (amendment 3, 8.4; decision 8 of its plan)

Gate H9 holds a build's rows to these lines (`settling_probe.gd -- --compare=<the build's logs> --against=tests/perf/liquids/settling/logs/amendment3/reference`; `SettlingCompare.compare_dirs`). Each file here is one log of spike 7's controller runs with its `ROW` and `CRSR` lines alone, every other line left out, under the log's own name. Nothing in a kept line was changed. Made by Task F5 on 2026-12-26 from the logs committed under `tests/perf/liquids/settling_spikes/spike-7/logs/controller/part4/`.

## The sources

Every source run was made by spike 7's `tools/compare_arm.sh` on the spike's scratch copy (the tree at `079f573` with `spike-4.diff` applied), headless on the twin, with no `-d`, under exactly LZ's switches, `LIQ_SPIKE='flat,change,both,paceup,paydue,loudx,liqfall,lone,loudway,rounds4,seatshare'`, with `SPK_COURSE=1` (compare_arm.sh exports it), `SPK_PAST=100` (every scene that comes to a held rest runs 100 ticks past it) and `SPK_SHIFT` unset. Each source folder's `arm.txt` records the switches of every job it ran.

| source folder | made | files here | what they hold | `ROW` lines | `CRSR` lines (of them, the runner's) |
| --- | --- | --- | --- | --- | --- |
| `ctl10/LZ/` | 2026-12-25 | the 13 probe sets' logs: `deep.log`, `family.log`, `flips.log`, `game.log`, `heap.log`, `odd.log`, `order.log`, `outside.log`, `pockets.log`, `pours__pour_Mercury.log`, `pours__pour_Water.log`, `pours2__pour2_mw.log`, `pours2__pour2_wm.log`, `rows.log`, the nine `sink__*.log`; and the 17 runner logs `run96__*.log` | the probe's sets `deep`, `family`, `flips`, `game`, `heap`, `odd`, `order`, `outside`, `pockets`, `pours`, `pours2`, `rows`, `sink`; the 96 by 72 runner's seven boundary scenes `b:column`, `b:dam:Acid`, `b:dam:Mercury`, `b:fall:Mercury`, `b:rise:Acid`, `b:riserow:Oil`, `b:sink:Mercury`, the game's four `g:fill`, `g:laid`, `g:poured`, `g:wash`, and `w:bowl:32:72` (the deep bowl), `w:idle`, `w:pour2:Oil:Water`, `w:second:Mercury`, `w:second:Water`, `w:three` | 162 | 179 (17) |
| `ctl15/WLZ/` | 2026-12-26 | `eruption.log`, `motion.log`, `slack.log`, `sliver.log`, `trap.log`, the twenty `width__*.log` | the six sets the candidate's ring had left out: `width` (the twenty boxes), `slack`, `motion`, `eruption`, `trap`, `sliver` (rulings R395, R396) | 38 | 38 (0) |
| `ctl14/VLZ0/` | 2026-12-26 | `run96__w_bowl_96_72.log` | the vessel, `w:bowl:96:72` (stop 184, first asleep 278, 324 ticks, hash 1195740678890627274) | 0 | 1 (1) |

Together, as decision 8 counts them: **200 `ROW` lines** (162 and 38) over the probe's nineteen sets, and the **`CRSR` lines of 18 runner scenes** (17 and the vessel). The other 200 `CRSR` lines are the probe's own, one beside each `ROW` (the spike's probe printed both for every scene); they carry the same figures as their rows. The files hold 66 logs.

Four scenes are in both `family.log` and `flips.log` (`fill:7/16`, `gen:2:6:8:2`, `gen:2:6:11:2`, `gen:2:6:11:4`); their two rows are equal in H9's fields, and the comparer reads each as one scene.

## The sliver set's lines were replaced on 2026-12-26 (ruling R425)

`sliver.log` is **not** `ctl15/WLZ/sliver.log`'s lines any more. The spike's probe ran the sliver set's stage-alone walk on the tree's first law under every arm (the walk called `LiqSettle.run` directly, past the spike's switch), so that file's twelve rows were the first law's and said nothing of the law this reference stands for. `sliver.log` now holds the `ROW` and `CRSR` lines of a run of the set under the spike's flat law, made on the scratch spike copy with the walk patched to run `LiqSettleFlat` under Task F4's call-by-call check (11 008 settle calls, 0 differing from the tree's classes), under LZ's switches and `shuf` for the second walk. The run, the patch, the first law's lines as they were and what the two laws do on the row are in `../sliver_check/` (README). The counts above stand: 200 `ROW` lines, 66 logs; 12 of the `ROW` lines and 12 of the `CRSR` lines now come from that run. No other file here took the path (`settle_alone` is called for the sliver set alone).

## The switches the source jobs ran under

Read from `ctl10/LZ/arm.txt`, `ctl15/WLZ/arm.txt`, `ctl14/VLZ0/arm.txt` and the job lines (`start: ...`) of `ctl10/pool_w*.out`, `ctl15/pool_v*.out` and `ctl14/ctl14.out`, for every job that wrote into these three folders (60 job lines: 34 of LZ, 25 of WLZ, 1 of VLZ0):

- Every `arm.txt` job line reads `LIQ_SPIKE='flat,change,both,paceup,paydue,loudx,liqfall,lone,loudway,rounds4,seatshare' SPK_SHIFT='' SPK_PAST=100`.
- **One job ran with other switches: the deep bowl.** `ctl10/pool_w5.out`, 06:06:20: `P4_AFTER=90 P4_DEMAND=1 CAP=5400 ... $C LZ "$LZ" w:bowl:32:72`. `P4_AFTER=90` ran the bowl 90 ticks after its pour (stop 56, 146 ticks; the spike's default, 140, would run 196). `P4_DEMAND=1` printed a line a tick read on a copy of the tick's state and touched nothing of the run (`spike-4.diff`, `spk_stage4.gd`'s header); the tree does not take it. The tree's runner gives the same run as the job `w:bowl:32:72@146` (`run_arm.sh` hands the runner `--ticks=146`).
- The vessel (`ctl14/VLZ0`) ran with the default tail, 140 ticks after its pour (184 + 140 = 324). `ctl14/ctl14.out` names no switch, and its `arm.txt` none but the three above.
- No job ran with a tick count, `SPK_SHIFT=1`, `SPK_BOUNDARY` or `SPK_CELLS`. The other `CAP=` and `timeout` words of the job lines are each job's time limit.

## The run that reproduces it

With a build of the same law, this command reproduces every scene here (`run_arm.sh` under its defaults, `--past=100` and `--shift=0`; add `SETTLING_DIR` to write elsewhere):

```
tests/perf/liquids/settling/run_arm.sh h9 \
  pours2@pour2:wm pours2@pour2:mw pours family game \
  sink@sink:1 sink@sink:mercury_in_water sink@sink:mercury_in_oil sink@sink:mercury_in_acid \
  sink@sink:sand_in_water sink@sink:grain_in_water sink@sink:water_in_mercury sink@sink:oil_in_water \
  sink@sink:cell_of_mercury_in_water \
  width@width:90:Water width@width:90:Oil width@width:90:Acid width@width:90:Mercury \
  width@width:64:Water width@width:64:Oil width@width:64:Acid width@width:64:Mercury \
  width@width:33:Water width@width:33:Oil width@width:33:Acid width@width:33:Mercury \
  width@width:16:Water width@width:16:Oil width@width:16:Acid width@width:16:Mercury \
  width@width:half:90 width@width:half:64 width@width:half:33 width@width:half:16 \
  deep odd flips order outside heap slack motion eruption trap sliver rows pockets \
  b:column b:sink:Mercury b:fall:Mercury b:rise:Acid b:riserow:Oil b:dam:Acid b:dam:Mercury \
  g:fill g:laid g:poured g:wash \
  w:bowl:32:72@146 w:bowl:96:72 w:idle w:pour2:Oil:Water w:second:Mercury w:second:Water w:three
```

The probe's jobs are those of `run_arm.sh`'s own default list, in its order, with three changes. `width@width:vessel` is left out (it is not in the reference; a build scene the reference lacks is not judged). `pockets` is named (it is not in the default list). `pours` runs as one set where the spike ran its two scenes a job each; H9 keys rows by scene, not by log. Then come the 18 runner jobs by name. H9 then reads `--compare=tests/perf/liquids/settling/logs/h9 --against=` this folder.

How long each runner scene runs (the runner prints `rest -9`: no runner scene ends on a held rest):

| runner scene | its length | ticks |
| --- | --- | --- |
| `g:fill`, `g:laid`, `g:poured`, `g:wash` | a fixed count: the scene's own ticks (TestLiquidScenariosGpu.SCENES: 80, 70, 160, 60) and `--past` (100) | 180, 170, 260, 160 |
| `w:second:Mercury`, `w:second:Water`, `w:pour2:Oil:Water` | a fixed count | 410 |
| `w:three` | a fixed count | 440 |
| `w:idle` | a fixed count | 660 |
| `w:bowl:96:72` | a fixed count: the pour's stop (184) and the bowl's tail, 140 | 324 |
| `w:bowl:32:72` | a fixed count given by the job, `@146` (the stop, 56, and the source job's `P4_AFTER=90`) | 146 |
| `b:column` | a fixed count | 200 |
| `b:sink:Mercury`, `b:fall:Mercury`, `b:rise:Acid`, `b:riserow:Oil`, `b:dam:Acid`, `b:dam:Mercury` | a fixed count | 300 |

The probe's own scenes run by its run rule: a FORM_TICK or FORM_TWIN scene that comes to a held rest runs `--past` ticks past the rest's first tick. The game set and `rows` run whole, and `sink` ends on its own rule.

## What H9 reads

Each scene's `stop`, `rest`, `first_sleep`, `ticks_run`, `hash` and `twin_hash`, each where the line has it (`SettlingCompare.H9_FIELDS`). For a probe scene that is its `ROW` and its `CRSR` line. For a runner scene it is its `CRSR` line (the runner's `rest` is the spike's -9: it has no held rest). A reference scene with no `stop` is reported as not comparable. A line that cannot be read is counted and named, in either folder. Either one fails the gate.
