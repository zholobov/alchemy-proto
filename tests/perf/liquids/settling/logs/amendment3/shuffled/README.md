# H6 with the threads reversed and shuffled (amendment 3's plan, Task F7; ruling R433)

The order set (H6's four scenes) with each scene's second walk under `LiqSettle.REVERSED | LiqSettle.SHUFFLED` (the seeded shuffle of the ascending order, the plan's decision 4), by the probe's switch `--shuffled` (added in Task F7; `tests/unit/test_settling_args.gd`, `probe_shuffled_second_walk`). The row's key stays `hash_reversed`.

## What ran

`SETTLING_DIR=tests/perf/liquids/settling/logs/amendment3 SETTLING_JOBS=1 SETTLING_TIMEOUT=7200 timeout 7500 tests/perf/liquids/settling/run_arm.sh shuffled --shuffled order`: one process, headless, no `-d`, `< /dev/null`; 2026-12-26 23:54 to 23:55, 60 s, exit 0 (`queue.txt`). The tree: `3ef76bf` with Task F7's change to the probe and the runner (the commit that carries this folder).

## What it shows

- `order.log`: the header reads "the second walk reversed and shuffled"; no script error line; `GATE H6 order: PASS (4 scenes, the hashes differ in: none)`.
- `rows_whole.txt`: the four rows against `../h9/order.log`'s (the plain run's second walk was `REVERSED` alone) by `../h9/rows_whole.py.txt`: 4 rows compared, no key differs, no key in one row and not the other. Every row equals its `h9/` row on every key but the time, `hash_reversed` among them: `order:a1` -3743540231492907538, `order:gen:2:6:13:2` 1760685358821167254, `order:a3:5` -3565475993174056539, `order:fill:11/16` 8972136812172910939.
