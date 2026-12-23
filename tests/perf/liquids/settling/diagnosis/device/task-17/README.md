# Task 17's records (the settling plan, Phase C; 2026-12-23)

Task 17 ported the tick boundary's walk to the device: `src/shaders/liquids/liq_merge_split.glsl` takes the size rule (the mend of slivers, the merge, the division's two clauses with three splits a cell at most, the join's mean of the sink credit), a transcription of `LiquidApplyPack.merge_split`. Commits `5c7652d` (the task) and `2d365f9` (the review's fixes) on base `bf8d3ff`.

| file | what it is |
| --- | --- |
| `task-17-brief.md` | the plan's text of the task (thirteen lines, written 2026-11-23) |
| `task-17-context.md` | the task as it was run: the pre-flight's reading of the text against the code and the controller's ten calls (ruling R294) |
| `task-17-report.md` | the implementer's report over four rounds: the task, the round behind rulings R301 and R302, and the two fix rounds behind R303 and R304, with every command that ran Godot |
| `review-17-report.md` | the one review: quality good, spec compliance short by one Important finding (the lost read's pools), three Minors, and what no run showed |
| `review-17-fix-report.md` | the scoped re-check of the fix commit: every finding addressed, three Minors of wording |

The run logs and the tables are beside the baseline: `tests/perf/liquids/settling/logs/device/task17.md` and the logs named `*task17*` there.

## What happened, in order

1. The stage was written and equalled the twin on Vulkan in all 491 cases. **Metal refused it**: a GLSL function named `divides` collides with a function object of Metal's library (`windowed_metal_task17_refused.log`). Ruling R301: the stage's function is `divides_at`, and the unit guard `shaders_names_clear_of_metal_functors` refuses that family of names headless.
2. Three lines of the apply's parity remained, in a clause whose pools were slivers under a sentence saying nothing merges or splits. Ruling R302: the premise restored (particles of 20 000), every wanted list unchanged. `liquid_parity_apply` then passed on both drivers.
3. The review found the same stale premise in the lost read's pools (five listed lines given to the settle stage in the record, caused by this task's mend). Ruling R303: the premise restored there too, a sweep of every windowed fixture (a third instance found in the readback's hold mark), and one run printing every difference of the seven failing tests (`windowed_vulkan_task17_all_lines.log`).
4. That run showed eight lines of read counts in the lost read: its two constants counted 49 state arrays where the frame has listed 54 since Task 14. Ruling R304: recounted by hand, and held headless by `lost_read_counts_follow_buffer_rows`, red first.

## The outcome

Unit suite 1 039 of 1 039. Windowed on both drivers 11 run, 4 passed, 7 failed, the drivers equal but for timings: `liquid_parity_apply` passes; the seven that fail are, by the all-lines run, differences of a substep's state or of what follows from one (for the boundary test and two of the lost read's three lines that is an inference: see the dated notes in `task17.md`), and the scenarios' pins that Task 20 re-takes. The all-lines tally is the list of what must turn equal at Task 20.

Left for later (the ledger's rulings and `final-review-minors.md`): a bound for a join's energy and solute sums under the size rule; the cost of a cell of slivers without partners (280 ms at 1 024); no mutant run of the stage.
