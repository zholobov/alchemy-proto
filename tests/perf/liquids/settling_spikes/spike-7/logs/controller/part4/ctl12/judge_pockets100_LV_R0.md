# judge2: LV (the candidate; samples /private/tmp/claude-501/s/920716249564/scratchpad/ctl12/PLV) against R0 (the reference; samples /private/tmp/claude-501/s/920716249564/scratchpad/ctl12/PR0): 40 scenes in both first samples

## the counts (scenes)

- later: 12 (pockets:cold:10:2:2, pockets:cold:6:1:1, pockets:cold:6:2:2, pockets:cold:6:2:3, pockets:cold:6:2:5, pockets:rest:10:2:0, pockets:rest:10:2:1, pockets:rest:10:2:2, pockets:rest:6:1:0, pockets:rest:6:1:3, pockets:rest:6:2:0, pockets:rest:6:2:1)
- later (not drawn): 11 (pockets:cold:10:2:2, pockets:cold:6:1:1, pockets:cold:6:2:2, pockets:cold:6:2:3, pockets:cold:6:2:5, pockets:rest:10:2:1, pockets:rest:10:2:2, pockets:rest:6:1:0, pockets:rest:6:1:3, pockets:rest:6:2:0, pockets:rest:6:2:1)
- end state worse: 11 (pockets:cold:10:2:2, pockets:cold:10:2:5, pockets:cold:6:1:1, pockets:cold:6:2:2, pockets:cold:6:2:5, pockets:rest:10:2:0, pockets:rest:10:2:1, pockets:rest:10:2:2, pockets:rest:6:1:0, pockets:rest:6:1:3, pockets:rest:6:2:3)
- end state worse in q: 0
- stillness worse: 2 (pockets:cold:6:2:5, pockets:rest:6:1:0)
- sooner: 5 (pockets:cold:10:2:0, pockets:cold:6:1:0, pockets:cold:6:1:5, pockets:cold:6:2:4, pockets:rest:6:1:1)
- sooner (not drawn): 6 (pockets:cold:10:2:0, pockets:cold:6:1:0, pockets:cold:6:1:5, pockets:cold:6:2:4, pockets:rest:10:2:0, pockets:rest:6:1:1)
- end state better: 4 (pockets:cold:10:2:0, pockets:cold:6:2:1, pockets:cold:6:2:4, pockets:rest:6:1:1)
- end state better in q: 0
- stillness better: 2 (pockets:rest:10:2:0, pockets:rest:10:2:1)
- later or worse on any measure: 14 scenes; later or worse on a drawn measure: 14 scenes

## every finding

| scene | finding | the figures (a pairing's reasons for an end state or stillness) |
| --- | --- | --- |
| pockets:cold:10:2:0 | sooner | still: LV 13 for R0 58 |
| pockets:cold:10:2:0 | sooner (not drawn) | rest: LV 20 for R0 66 |
| pockets:cold:10:2:0 | sooner (not drawn) | motion0: LV 19 for R0 64 |
| pockets:cold:10:2:0 | end state better | floating 0 for 1; holes 0 for 1; stranded 0 for 1 |
| pockets:cold:10:2:2 | later | still: LV 28 for R0 15 |
| pockets:cold:10:2:2 | later (not drawn) | rest: LV 35 for R0 19 |
| pockets:cold:10:2:2 | later (not drawn) | motion0: LV 33 for R0 18 |
| pockets:cold:10:2:2 | end state worse | floating 2 for 1; holes 2 for 1; stranded 2 for 1 |
| pockets:cold:10:2:5 | end state worse | floating 1 for 0; holes 1 for 0; stranded 1 for 0 |
| pockets:cold:6:1:0 | sooner | still: LV 27 for R0 42 |
| pockets:cold:6:1:0 | sooner (not drawn) | rest: LV 36 for R0 51 |
| pockets:cold:6:1:0 | sooner (not drawn) | motion0: LV 35 for R0 50 |
| pockets:cold:6:1:1 | later | still: LV 37 for R0 9 |
| pockets:cold:6:1:1 | later (not drawn) | rest: LV 43 for R0 17 |
| pockets:cold:6:1:1 | later (not drawn) | motion0: LV 42 for R0 15 |
| pockets:cold:6:1:1 | end state worse | floating 1 for 0; holes 1 for 0; stranded 1 for 0 |
| pockets:cold:6:1:5 | sooner | still: LV 18 for R0 90 |
| pockets:cold:6:1:5 | sooner (not drawn) | rest: LV 26 for R0 never |
| pockets:cold:6:1:5 | sooner (not drawn) | motion0: LV 25 for R0 96 |
| pockets:cold:6:2:1 | end state better | floating 0 for 2; holes 0 for 2; stranded 0 for 2 |
| pockets:cold:6:2:2 | later | still: LV 83 for R0 36 |
| pockets:cold:6:2:2 | later (not drawn) | rest: LV never for R0 45 |
| pockets:cold:6:2:2 | later (not drawn) | motion0: LV 89 for R0 44 |
| pockets:cold:6:2:2 | end state worse | floating 2 for 1; holes 2 for 1; stranded 2 for 1 |
| pockets:cold:6:2:3 | later | still: LV 40 for R0 13 |
| pockets:cold:6:2:3 | later (not drawn) | rest: LV 47 for R0 20 |
| pockets:cold:6:2:3 | later (not drawn) | motion0: LV 46 for R0 19 |
| pockets:cold:6:2:4 | sooner | still: LV 30 for R0 46 |
| pockets:cold:6:2:4 | sooner (not drawn) | rest: LV 36 for R0 53 |
| pockets:cold:6:2:4 | sooner (not drawn) | motion0: LV 35 for R0 51 |
| pockets:cold:6:2:4 | end state better | floating 1 for 2; holes 1 for 2; stranded 1 for 2 |
| pockets:cold:6:2:5 | later | still: LV 37 for R0 11 |
| pockets:cold:6:2:5 | later (not drawn) | rest: LV never for R0 19 |
| pockets:cold:6:2:5 | later (not drawn) | motion0: LV never for R0 17 |
| pockets:cold:6:2:5 | end state worse | floating 2 for 0; steps 2 for 0; holes 2 for 0; speckle 2 for 0; drawn cells against the amount +9.62 for +2.00; spread 512634 q for 4970 |
| pockets:cold:6:2:5 | stillness worse | never quiet (A quiet from 12) |
| pockets:rest:10:2:0 | later | still: LV 18 for R0 2 |
| pockets:rest:10:2:0 | sooner (not drawn) | motion0: LV 23 for R0 never |
| pockets:rest:10:2:0 | end state worse | stranded 1 for 0 |
| pockets:rest:10:2:0 | stillness better | quiet from 19 (A never) |
| pockets:rest:10:2:1 | later | still: LV 37 for R0 0 |
| pockets:rest:10:2:1 | later (not drawn) | motion0: LV 40 for R0 0 |
| pockets:rest:10:2:1 | end state worse | floating 2 for 0; holes 2 for 0; stranded 2 for 0; drawn cells against the amount +2.75 for +0.00 |
| pockets:rest:10:2:1 | stillness better | quiet from 38 (A never) |
| pockets:rest:10:2:2 | later | still: LV 56 for R0 14 |
| pockets:rest:10:2:2 | later (not drawn) | motion0: LV 63 for R0 20 |
| pockets:rest:10:2:2 | end state worse | floating 2 for 0; holes 2 for 0; stranded 2 for 0 |
| pockets:rest:6:1:0 | later | still: LV 100 for R0 58 |
| pockets:rest:6:1:0 | later (not drawn) | motion0: LV never for R0 64 |
| pockets:rest:6:1:0 | end state worse | steps 3 for 0; beads 1 for 0; drawn cells against the amount +5.50 for +1.50; spread 546452 q for 5685 |
| pockets:rest:6:1:0 | stillness worse | never quiet (A quiet from 59) |
| pockets:rest:6:1:1 | sooner | still: LV 10 for R0 69 |
| pockets:rest:6:1:1 | sooner (not drawn) | motion0: LV 16 for R0 76 |
| pockets:rest:6:1:1 | end state better | floating 0 for 1; holes 0 for 1; stranded 0 for 1 |
| pockets:rest:6:1:3 | later | still: LV 27 for R0 10 |
| pockets:rest:6:1:3 | later (not drawn) | motion0: LV 33 for R0 16 |
| pockets:rest:6:1:3 | end state worse | floating 1 for 0; holes 1 for 0; stranded 1 for 0 |
| pockets:rest:6:2:0 | later | still: LV 35 for R0 18 |
| pockets:rest:6:2:0 | later (not drawn) | motion0: LV 40 for R0 26 |
| pockets:rest:6:2:1 | later | still: LV 51 for R0 15 |
| pockets:rest:6:2:1 | later (not drawn) | motion0: LV 52 for R0 21 |
| pockets:rest:6:2:3 | end state worse | floating 2 for 1; holes 2 for 1; stranded 2 for 1 |

## the totals, a sample (never averaged)

| sample | scenes | stranded drawn cells | scenes holding them | cells holding liquid and not drawn | their q | live particles | scene-ticks with a denser liquid drawn over a lighter |
| --- | --- | --- | --- | --- | --- | --- | --- |
| /private/tmp/claude-501/s/920716249564/scratchpad/ctl12/PR0 | 40 | 19 | 15 | 12 | 8852832 | 15010 | 0 |
| /private/tmp/claude-501/s/920716249564/scratchpad/ctl12/PLV | 40 | 25 | 18 | 2 | 335015 | 15037 | 0 |
