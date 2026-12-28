# Spike 1 of the pass-speed work (2026-12-28): what each speed-up of the cell world's CPU passes saves, results unchanged

On 2026-12-28 the owner chose to make the cell world's CPU passes faster in GDScript
("3-speed up passes"), and, asked what counts as done, answered "as fast as possible".
Before any design was put to the owner the candidates were measured, by the owner's
standing rule ("first verify with exact tests and only then present me with choice based
on exact facts"). This folder is that measurement. Nothing in it is product code: the
code was throwaway, written in scratch copies of commit `40d9f59` and never committed;
what is kept here is the report, the brief, each candidate's diff against the untouched
copy, the logs and the scripts that made them. The folder carries a `.gdignore`.

## What is here

- `report.md`: the measuring seat's report (one Opus seat, about 2.5 hours, 340 thousand
  tokens). Its paths are those of the session's scratch folder; read
  `/private/tmp/claude-501/s/920716249564/scratchpad/pass-spike-1/X` as `X` here, with
  three changes of place: the scripts are under `scripts/` as `.sh.txt` and `.py.txt`,
  the hash lists `h_*.txt` under `hashes/`, and the unit suite's and the import's logs
  (thirteen files, 7 MB) are packed in `logs/unit-and-import-logs.tar.xz`, with each
  one's totals, its counts of `[FAIL]` and `WARNING` lines and the wrapper's last line in
  `logs/unit-and-import-logs-summary.txt`.
- `brief.md`: what the seat was asked, with the bar (every result identical) and the
  measuring protocol under this machine's load.
- `diffs/`: one diff a candidate against the untouched copy, the combined tree's, and the
  counting instruments'.
- `logs/`: the probes' logs (`<tree>-check-bridge.log`, `<tree>-check-idle.log`), the
  three timing rounds (`time-r<round>-<tree>.log`), `timing-summary.md`, `counts.log`,
  the bench of candidate 6, the queue's own lines.
- `controller-checks/`: the controller's check behind the report, below.

## The result in short

With a poured pool moving, the tick's CPU side went from 250.0 ms (218.4 to 267.9) to
128.8 ms (111.7 to 137.5) with the five candidates that were built, in one tree: 52
percent of the base's, in both moving scenes. The machine was loaded by other projects
(load 9 to 33), so every figure here is about twice the record's for the same code: the
ratios are the finding, not the milliseconds. Every state hash of both probes stayed
equal to the base's and the unit suite stayed at 1 077 of 1 077 with no script error, in
every candidate's tree and in the combined one.

| # | candidate | its own part, `moving`, ms | verdict |
|---|---|---|---|
| 1 | powder passes by a chunk that holds no powder | powder 42.6 to 1.3 | works |
| 2 | the gas snapshot refreshes only the cells marked since the last one | snapshot 28.1 to 18.8 | works if every write marks the cell it writes |
| 3 | advection passes by a segment with no live cell; diffusion tests a cached sole gas first | advection 61.6 to 21.9, diffusion 18.9 to 5.2 | works |
| 4 | heat passes by an active chunk nothing marked since the last heat run | heat 26.2 to 21.0 | works with one conduction cycle a tick |
| 5 | the bridge's build leaves an unchanged cell alone | not built: 102 of 2 377 cells are unchanged a tick | not worth it in these scenes |
| 6 | the snapshot's refresh rewritten as one loop, the same statements | 3.37 to 0.91 us a cell; snapshot 28.1 to 13.3 | works |

## The controller's checks (2026-12-28, 05:55 to 06:02)

- **The hash lists.** `hashes/h_base.txt` compared byte for byte (`cmp`) with each of
  `h_c1-check`, `h_c2-check`, `h_c2-fix-check`, `h_c3-check`, `h_c4-check`, `h_c6-check`,
  `h_comb-check`, `h_comb-fix-check`: all eight equal.
- **The unit suite's logs.** Each tree's final log reads "Total: 1077  Passed: 1077
  Failed: 0", no `[FAIL]` line, no `WARNING` line, and the wrapper's "no script error
  (Godot's exit status 0)" (`logs/unit-and-import-logs-summary.txt`). The three first
  runs that failed are kept beside them with their causes in the report's section 5 (the
  scratch copies lacked the git-ignored `.import` files; a scratch bench script without
  the entry guard; candidate 2 before its fix round).
- **The seat's scripts** (`scripts/`) signal no process; every Godot run in them carries a
  time limit.
- **The other side of the candidates: scenes where powder falls and gas moves.** Neither
  probe of the spike holds powder or moving gas, so the controller ran the gas probe of
  record (`tests/perf/gas_probe.gd`: idle, a pour of 57 sand blobs, a puff of steam) on
  the untouched copy and on the combined copy in turn, twelve rounds
  (`controller-checks/`). In all 24 logs every line agrees once the milliseconds and the
  timing gates are taken out (active chunks tick by tick, the steam's quanta tick by
  tick, the rest and sleep ticks, the sand's quanta). Medians of twelve takes, gas pass
  and whole tick: the pour's first tick 25.1 and 52.2 ms to 13.8 and 31.7; the puff's
  first tick 88.8 and 115.0 to 23.4 and 27.6; the idle scene's resting tick 1.230 ms
  (0.715 to 1.867) to 1.203 (0.836 to 2.170). The candidates cost nothing where there is
  powder or moving gas in these scenes, and nothing at rest
  (`controller-checks/gas_side_summary.txt`).
- **The crash report the seat named.** `~/Library/Logs/DiagnosticReports/Godot-2026-12-28-040605.ips`
  (with `gtimeout-2026-12-28-040602.ips`, the time limit's own process ending with the
  signal of its child) is not this project's: the process was a windowed Godot whose
  threads include `RefCounted(chunk_builder.gd)::_run`, a script this repository does not
  hold (it is in the peninsula trees of other projects on this machine), and the seat's
  queue log shows its own two runs of that time ending with their totals.

## What follows

The design that takes these candidates into the product is
`docs/superpowers/specs/2026-12-28-pass-speed-design.md` (written after this record; it
says which candidates it takes and which it leaves, and why). Spike 2, on what is left of
the tick after these, will have its own folder beside this one.
