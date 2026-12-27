# Gate H9's record: the tree's law against the law as measured (amendment 3's plan, Task F6, Step 8; the controller's run, 2026-12-26)

**`GATE H9: PASS (214 scenes, 0 differ, 0 missing)`** (`compare.txt`): every scene of the reference ends, under the law wired into the tree by Task F6, on the reference's `stop`, `rest`, `first_sleep`, `ticks_run`, `hash` and `twin_hash`, each where the reference has it.

## What ran

- **The tree measured**: `f59402d` with Task F6's Part 1 uncommitted on top (S33 in the boundary's split pass, the flat law's phase wired into `LiqSettle`, the first law's candidates gone), as a frozen copy: a scratch worktree at `f59402d` with the working tree's diff applied (the patch's sha256 `4b0ba0a716ef36355608ef270eb735f271197fae4f9871333a00b0db7318bff8`; the committed `project.godot`, as every reference run had). The copy was checked equal to the working tree under `src/`, `tests/unit`, `tests/integration` and the probe's files when made, and `src/` and the probe's nine files again when Parts 2a and 2b came back and at the commit: Task F6's commit holds the law this record measured.
- **The queue**: `run_arm.sh h9` with the reference README's job list and `width@width:vessel` added, the long jobs first, five processes, headless on the twin, no `-d`, the probe's defaults (`--past=100`, `--shift=0`); the deep bowl as `w:bowl:32:72@146`. 66 jobs, none cut, no script error in any log. Started 18:38:25, ended 21:27:14 (`record.out.txt`; the machine was shared, its load 4 at the start and about 50 for the second half). The two longest jobs: `width@width:vessel` 9 446 s and `w:bowl:96:72` 9 383 s.
- `*.log`: the 66 logs as written. `queue.txt`: the queue's own list.

## What was read from it

| file | what | result |
| --- | --- | --- |
| `compare.txt` | `settling_probe.gd -- --compare=<these logs> --against=tests/perf/liquids/settling/logs/amendment3/reference`, run on the frozen copy | 214 lines `EQUAL`; `GATE H9: PASS (214 scenes, 0 differ, 0 missing)` |
| `gates.txt` | `settling_probe.gd -- --gates=<these logs>`, over 201 rows | **114 gate lines, 114 PASS** |
| `rows_whole.txt` | the controller's whole-row comparison (ruling R416; `rows_whole.py.txt`): every key a build row and its reference row both carry, but `ms`, the nested dictionaries key by key | 200 rows compared (the 201st, `width:vessel`, is not in the reference): **no key differs in 188 rows**; in the twelve sliver rows the stage-alone walks' counts are printed under the two laws' names (`exchanges_made` 1 126 in the build for the spike's `taken[7]` 1 126, and the first law's `pairs_capped`, `valuations_most`, `no_receiver` beside the build's `transfers`), which the tool lists as differing keys; every other key of those rows is equal |

H9's fields are weak on 14 scenes whose rows carry no hash (the twelve sliver rows and the two of `eruption`); the whole-row comparison is what holds them.

**The reference's sliver lines were replaced during this record** (ruling R425, commit `66870ad`): the spike had run the sliver set on the first law, and against those lines eight sliver scenes read `DIFFERS rest: -1 for 0`. The cause, the runs and what the flat law does on the row are in `../sliver_check/README.md`. The comparison above is against the corrected reference.

## The gate lines beside the spike's tables

The 114 lines were read against `settling_spikes/spike-7/logs/controller/part4/ctl10/tables/gates_LZ.txt` (81 lines) and `ctl15/tables/gates_WLZ.txt` (33): the same 114 names; **97 lines equal word for word**; 17 differ, none in a way the plan did not expect:

- **`width`, H1 to H5 (5 lines)**: PASS over 21 scenes at rest, where the spike's table read `FAIL (incomplete: 1 of 21 scenes missing: width:vessel; the rows given read PASS ...)`: the vessel was run here as the set's twenty-first scene (`width__width_vessel.log`: stop 184, at rest and asleep from 278, 379 ticks with the 100 past the rest, hash 1195740678890627274, the picture still from tick 256, no velocity from 221).
- **`sliver`, H3 to H5 (3 lines)**: PASS reading "4 at rest" for the table's "12 at rest" (ruling R425: the table's lines were the first law's).
- **`pours`, K1 and K5 (2 lines)**: PASS where the table read FAIL, by the clauses amendment 3 gave the gates: K1 by C31 (`pour:Water` still 15 ticks after the stop, no velocity after 19, asleep after 54; `pour:Mercury` 22, 28, 29), K5 by C32 (the pit under 1 049 600 q: `pour:Water` 1 049 494 q, `pour:Mercury` 1 048 576 q).
- **`pours` H4 (1 line)**: the same verdict with C33's clause added (the fullest cell at a tick's end: `pour:Mercury` 1 053 495 q at tick 74, `pour:Water` 1 081 131 q at tick 75; the bound 1 310 976 q).
- **K1 of `family`, `outside` and `slack`, K10 of `rows`, K6 of `heap`, K8 of `pours2` (6 lines)**: the same verdicts and the same figures in the words Task F5 gave the gates (stillness by C31 with the three times of each scene).

## The vessel

`run96__w_bowl_96_72.log`: `stop 184 | first_sleep 278 | ticks_run 324 | hash 1195740678890627274`, the reference's line (`ctl14/VLZ0`).
