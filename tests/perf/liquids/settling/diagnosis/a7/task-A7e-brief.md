# Task A7e: a text round on comments (the review's Minors 2 to 5)

Comments only. You change no code line, no string, no number, no test
name. You do not run Godot; the controller runs the gates after you.

Read `.superpowers/sdd/2026-11-23-liquid-settling/review-A7-report.md`,
the section "Findings (all Minor)", findings 2, 3, 4 and 5: each names its
files and lines and says what is wrong. Line numbers are of the working
tree as it stands; read around each before editing.

What to do for each:

- **Minor 2.** Comments that still state what removed laws gave.
  - `tests/unit/test_liquid_scenarios.gd`, the break line of
    `scenario_2_water_laid_on_mercury`: keep its first change (a full cell
    carrying nothing) and say what the test then shows, from the
    reviewer's run `review-A7-logs/m2.log`: the pool still comes to rest,
    and the test fails on its replay pins (name them). Remove the second
    change: the function it names is no longer in the twin.
  - `tests/unit/test_liquid_probes.gd`, `twin_splash_rests`: the sentence
    that credits R26's pull. Say what makes the pool rest under the laws in
    force only if the surrounding comment or the design
    (`docs/superpowers/specs/2026-11-23-liquid-settling-design.md`, section
    6) tells you; otherwise remove the cause and keep the observed fact.
  - `tests/unit/test_liquid_probes.gd`, `twin_pool_rests`: "pinned by
    replay at 79dea16" is stale; make it agree with the constant's own
    comment.
- **Minor 3.** Seven places where a comment tells how the test or the code
  got to its present form. Re-word each to say what is so now. Where the
  sentence holds nothing but history, remove it.
- **Minor 4.** Re-wrap the listed comment lines to the file's width (the
  lines around them show it); where the boilerplate says "re-took it" of
  several pins, make the number agree; in `src/liquids/liquid_state.gd`
  near line 180 restore the blank line the re-wrap removed and mend the
  short line.
- **Minor 5.** `tests/unit/test_liquid_bridge_rest.gd`, the opening of the
  trapped-gas test's comment: it names the displacement as the subject.
  The subject is that a closed cell's gas is trapped by the gas pass and
  the bridge comes to rest behind it; the rest of the comment and the
  break line already say so. Make the opening agree.

Style of this project's comments: plain sentences that state what the code
or the test does and why; no history, no task or ruling numbers added by
you (existing ruling references that are still true stay); no dashes used
as punctuation; the file's own line width.

When done, run `git diff --stat` yourself (read-only) and check that every
line you changed is a comment line (begins, after its indent, with `#`).

Reply with ONLY, in under 12 lines: DONE or what stopped you; the files
changed with a count of lines each; any place you left as it was and why;
"Processes stopped: none" (you start none).
