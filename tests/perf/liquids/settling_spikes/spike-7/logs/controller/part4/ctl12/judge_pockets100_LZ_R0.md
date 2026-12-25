# judge2: LZ (the candidate; samples /private/tmp/claude-501/s/920716249564/scratchpad/ctl12/PLZ) against R0 (the reference; samples /private/tmp/claude-501/s/920716249564/scratchpad/ctl12/PR0): 40 scenes in both first samples

## the counts (scenes)

- later: 6 (pockets:cold:6:2:3, pockets:rest:10:2:0, pockets:rest:10:2:1, pockets:rest:6:1:0, pockets:rest:6:1:3, pockets:rest:6:2:3)
- later (not drawn): 6 (pockets:cold:6:2:2, pockets:cold:6:2:3, pockets:rest:10:2:1, pockets:rest:6:1:0, pockets:rest:6:1:3, pockets:rest:6:2:3)
- end state worse: 12 (pockets:cold:10:2:4, pockets:cold:10:2:5, pockets:cold:6:1:1, pockets:cold:6:2:2, pockets:cold:6:2:3, pockets:cold:6:2:5, pockets:rest:10:2:0, pockets:rest:10:2:1, pockets:rest:10:2:3, pockets:rest:6:1:0, pockets:rest:6:1:3, pockets:rest:6:2:3)
- end state worse in q: 0
- stillness worse: 3 (pockets:cold:6:2:2, pockets:rest:6:1:0, pockets:rest:6:2:3)
- sooner: 6 (pockets:cold:10:2:0, pockets:cold:6:1:0, pockets:cold:6:1:5, pockets:cold:6:2:2, pockets:cold:6:2:4, pockets:rest:6:1:1)
- sooner (not drawn): 6 (pockets:cold:10:2:0, pockets:cold:6:1:0, pockets:cold:6:1:5, pockets:cold:6:2:4, pockets:rest:10:2:0, pockets:rest:6:1:1)
- end state better: 5 (pockets:cold:10:2:2, pockets:cold:6:1:0, pockets:cold:6:2:1, pockets:rest:6:2:1, pockets:rest:6:2:2)
- end state better in q: 0
- stillness better: 2 (pockets:rest:10:2:0, pockets:rest:10:2:1)
- later or worse on any measure: 12 scenes; later or worse on a drawn measure: 12 scenes

## every finding

| scene | finding | the figures (a pairing's reasons for an end state or stillness) |
| --- | --- | --- |
| pockets:cold:10:2:0 | sooner | still: LZ 46 for R0 58 |
| pockets:cold:10:2:0 | sooner (not drawn) | rest: LZ 54 for R0 66 |
| pockets:cold:10:2:0 | sooner (not drawn) | motion0: LZ 52 for R0 64 |
| pockets:cold:10:2:2 | end state better | floating 0 for 1; holes 0 for 1; stranded 0 for 1 |
| pockets:cold:10:2:4 | end state worse | floating 1 for 0; holes 1 for 0; stranded 1 for 0 |
| pockets:cold:10:2:5 | end state worse | floating 1 for 0; holes 1 for 0; stranded 1 for 0 |
| pockets:cold:6:1:0 | sooner | still: LZ 12 for R0 42 |
| pockets:cold:6:1:0 | sooner (not drawn) | rest: LZ 18 for R0 51 |
| pockets:cold:6:1:0 | sooner (not drawn) | motion0: LZ 17 for R0 50 |
| pockets:cold:6:1:0 | end state better | floating 0 for 1; holes 0 for 1; stranded 0 for 1 |
| pockets:cold:6:1:1 | end state worse | floating 1 for 0; holes 1 for 0; stranded 1 for 0 |
| pockets:cold:6:1:5 | sooner | still: LZ 57 for R0 90 |
| pockets:cold:6:1:5 | sooner (not drawn) | rest: LZ 64 for R0 never |
| pockets:cold:6:1:5 | sooner (not drawn) | motion0: LZ 62 for R0 96 |
| pockets:cold:6:2:1 | end state better | floating 0 for 2; holes 0 for 2; stranded 0 for 2 |
| pockets:cold:6:2:2 | sooner | still: LZ 22 for R0 36 |
| pockets:cold:6:2:2 | later (not drawn) | rest: LZ never for R0 45 |
| pockets:cold:6:2:2 | later (not drawn) | motion0: LZ never for R0 44 |
| pockets:cold:6:2:2 | end state worse | steps 1 for 0; speckle 1 for 0; drawn cells against the amount +6.25 for +2.25; spread 1408423 q for 7673 |
| pockets:cold:6:2:2 | stillness worse | never quiet (A quiet from 37) |
| pockets:cold:6:2:3 | later | still: LZ 35 for R0 13 |
| pockets:cold:6:2:3 | later (not drawn) | rest: LZ 42 for R0 20 |
| pockets:cold:6:2:3 | later (not drawn) | motion0: LZ 40 for R0 19 |
| pockets:cold:6:2:3 | end state worse | floating 2 for 1; holes 2 for 1; stranded 2 for 1 |
| pockets:cold:6:2:4 | sooner | still: LZ 27 for R0 46 |
| pockets:cold:6:2:4 | sooner (not drawn) | rest: LZ 33 for R0 53 |
| pockets:cold:6:2:4 | sooner (not drawn) | motion0: LZ 32 for R0 51 |
| pockets:cold:6:2:5 | end state worse | floating 1 for 0; holes 1 for 0; stranded 1 for 0 |
| pockets:rest:10:2:0 | later | still: LZ 80 for R0 2 |
| pockets:rest:10:2:0 | sooner (not drawn) | motion0: LZ 86 for R0 never |
| pockets:rest:10:2:0 | end state worse | stranded 1 for 0 |
| pockets:rest:10:2:0 | stillness better | quiet from 81 (A never) |
| pockets:rest:10:2:1 | later | still: LZ 18 for R0 0 |
| pockets:rest:10:2:1 | later (not drawn) | motion0: LZ 24 for R0 0 |
| pockets:rest:10:2:1 | end state worse | floating 2 for 0; holes 2 for 0; stranded 2 for 0; drawn cells against the amount +2.88 for +0.00 |
| pockets:rest:10:2:1 | stillness better | quiet from 19 (A never) |
| pockets:rest:10:2:3 | end state worse | floating 2 for 1; holes 2 for 1; stranded 2 for 1 |
| pockets:rest:6:1:0 | later | still: LZ 100 for R0 58 |
| pockets:rest:6:1:0 | later (not drawn) | motion0: LZ never for R0 64 |
| pockets:rest:6:1:0 | end state worse | steps 2 for 0; beads 1 for 0; drawn cells against the amount +8.00 for +1.50; spread 820277 q for 5685 |
| pockets:rest:6:1:0 | stillness worse | never quiet (A quiet from 59) |
| pockets:rest:6:1:1 | sooner | still: LZ 30 for R0 69 |
| pockets:rest:6:1:1 | sooner (not drawn) | motion0: LZ 35 for R0 76 |
| pockets:rest:6:1:3 | later | still: LZ 59 for R0 10 |
| pockets:rest:6:1:3 | later (not drawn) | motion0: LZ 65 for R0 16 |
| pockets:rest:6:1:3 | end state worse | floating 1 for 0; holes 1 for 0; stranded 1 for 0 |
| pockets:rest:6:2:1 | end state better | floating 1 for 2; holes 1 for 2; stranded 1 for 2 |
| pockets:rest:6:2:2 | end state better | floating 1 for 2; holes 1 for 2; stranded 1 for 2 |
| pockets:rest:6:2:3 | later | still: LZ 100 for R0 16 |
| pockets:rest:6:2:3 | later (not drawn) | motion0: LZ never for R0 22 |
| pockets:rest:6:2:3 | end state worse | floating 3 for 1; steps 4 for 0; holes 3 for 1; stranded 2 for 1; drawn cells against the amount +6.38 for +2.00; spread 582535 q for 4629 |
| pockets:rest:6:2:3 | stillness worse | never quiet (A quiet from 17) |

## the totals, a sample (never averaged)

| sample | scenes | stranded drawn cells | scenes holding them | cells holding liquid and not drawn | their q | live particles | scene-ticks with a denser liquid drawn over a lighter |
| --- | --- | --- | --- | --- | --- | --- | --- |
| /private/tmp/claude-501/s/920716249564/scratchpad/ctl12/PR0 | 40 | 19 | 15 | 12 | 8852832 | 15010 | 0 |
| /private/tmp/claude-501/s/920716249564/scratchpad/ctl12/PLZ | 40 | 23 | 18 | 5 | 1249404 | 15025 | 0 |
