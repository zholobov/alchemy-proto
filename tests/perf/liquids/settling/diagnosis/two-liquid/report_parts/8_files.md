## 5. Scripts, logs and notes, by name

All under `/Users/zholobov/src/gd-alchemy-proto/.superpowers/sdd/2026-11-23-liquid-settling/diagnosis/two-liquid/`.

**Notes:** `notes.md` (a line per finding and per experiment, in the order made).

**Scripts.**

- `trace.gd`: the tracer, the probe's own tick loop on a scene of `SettlingScenes` (or `wl:<sixteenths>:<m|w>`, water laid from the left over a mercury or a water floor in the 16 x 12 cauldron). A line a tick (substeps run, moving, top speed, type flips, FLUID cells, candidates taken by kind, waits, no receiver, capped, interface row); `--byrow` per-row amounts; `--sub=on` a line a substep with the particles that changed cell; `--dump` per-cell amounts, types and p; `--mend=on` the boundary's changes. Carries the entry guard.
- `hand.gd`: a hand-built interface on a bare twin 14 x 7 (mercury row, water row, optional bead, pocket, per-column water); prints the stage's own first choice for the bead's and the pocket's pairs and the potential's value of the bead's whole move, whole exchange and half exchange, then a line a tick. Carries the entry guard.
- `scratch_switches.py`: patches the scratch copy only (it asserts the path), putting the trials behind environment switches: `DIAG_FACE`, `DIAG_LONE_SPLIT`, `DIAG_NO_MEND`, `DIAG_NO_DIVIDE`.
- `queue1.sh`, `queue2.sh`: the run queues (one Godot at a time, each under `timeout`, `< /dev/null`, `nice -n 5`); their records `logs/queue1.txt`, `logs/queue2.txt`, `logs/e1_queue.txt`.

**Diffs of the scratch copy.** `logs/e3a_fluid_3_8.diff`, `logs/e3b_fluid_5_8.diff` (the constant, with `logs/e3_liquid_constants.orig.gd`; restored after E3, checked equal to the repository's); `logs/scratch_switches.diff` (the switches, with `logs/sw_stage_merge_split.orig.gd`, `logs/sw_stage_gradient.orig.gd`, `logs/sw_stage_jacobi.orig.gd`); `logs/e3_import.log` (the copy's import).

**Logs, by experiment.**

| experiment | logs |
| --- | --- |
| `lay:4:m` traced, 40 ticks | `logs/lay4m_m1_t40.log` |
| E1, the level swept over mercury | `logs/e1_wl6m_m1.log`, `logs/e1_wl7m_m1.log`, `logs/e1_wl8m_m1.log`, `logs/e1_wl9m_m1.log`, `logs/e1_wl10m_m1.log` |
| E2, the threshold level in one liquid | `logs/e2_wl8w_m1.log` |
| E3a, threshold 3/8 (scratch) | `logs/e3a_fluid_3_8_lay_4_m.log`, `logs/e3a_fluid_3_8_wl_6_m.log` |
| E3b, threshold 5/8 (scratch) | `logs/e3b_fluid_5_8_lay_4_m.log`, `logs/e3b_fluid_5_8_a1.log`, `logs/e3b_fluid_5_8_game_poured.log` |
| `a1` by arm | `logs/a1_m1.log`, `logs/a1_m2.log`, `logs/a1_m3.log` |
| `game:poured` traced, 150 ticks | `logs/game_poured_m1_rows.log` |
| X1..X6, the lone bead | `logs/x1_lone_bead_fluid_m1.log`, `logs/x2_two_particles_m1.log`, `logs/x3_four_slivers_size_on.log`, `logs/x3_four_slivers_size_off.log`, `logs/x4_bead_beside_pocket.log`, `logs/x5_lone_bead_r24_off.log`, `logs/x6_lone_bead_air_cap.log` |
| X7, the flat interface under split caps | `logs/x7_pump_sign_m1.log`, `logs/x7_pump_sign_m2.log` |
| `pour2:mw`, ticks 225..228 a substep at a time | `logs/pour2_mw_m1_t227.log` |
| `pour2:wm`, the tail in two arms | `logs/pour2_wm_m1_tail.log`, `logs/pour2_wm_m3_tail.log` |
| the patched copy's control | `logs/sw_control_a1.log` |
| P1, the face law (scratch) | `logs/p1_face_x7.log`, `logs/p1_face_a1.log`, `logs/p1_face_lay4m.log`, `logs/p1_face_wl8w.log`, `logs/p1_face_wl6w.log`, `logs/p1_face_game_poured.log`, `logs/p1_face_game_laid_scaled.log`; baseline `logs/base_wl6w.log` |
| P3, the lone split (scratch) | `logs/p3_lone_x1.log`, `logs/p3_lone_a1.log`, `logs/p3_lone32_a1.log`, `logs/p3_lone_wl6w.log` |
| the size rule's halves (scratch) | `logs/sw_nomend_a1.log`, `logs/sw_nodivide_a1.log`, `logs/sw_nomend_game_laid_scaled.log`, `logs/sw_nodivide_game_laid_scaled.log` |

**Read, not mine:** `tests/perf/liquids/settling/logs/{m1,m2,m3}/pours2__pour2_mw.log`, `.../pours2__pour2_wm.log`, `tests/perf/liquids/settling/logs/traces/game_laid_scaled_m1_end.log`, `.../game_laid_scaled_m3_end.log`, `.../lay4m_m1_substeps.log`, `tests/perf/liquids/settling/REPORT.md`.

No log of mine holds a script error (each checked for `SCRIPT ERROR` and `ERROR`). No run of mine was under `-d`. No Godot process of mine is running at hand-back.
