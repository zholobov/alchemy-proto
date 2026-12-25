# judge2: LZ (the candidate; samples /private/tmp/claude-501/s/920716249564/scratchpad/ctl12/PLZ) against LV (the reference; samples /private/tmp/claude-501/s/920716249564/scratchpad/ctl12/PLV): 40 scenes in both first samples

## the counts (scenes)

- later: 6 (pockets:cold:10:2:0, pockets:cold:6:1:5, pockets:rest:10:2:0, pockets:rest:6:1:1, pockets:rest:6:1:3, pockets:rest:6:2:3)
- later (not drawn): 7 (pockets:cold:10:2:0, pockets:cold:6:1:5, pockets:cold:6:2:2, pockets:rest:10:2:0, pockets:rest:6:1:1, pockets:rest:6:1:3, pockets:rest:6:2:3)
- end state worse: 10 (pockets:cold:10:2:0, pockets:cold:10:2:4, pockets:cold:6:2:2, pockets:cold:6:2:3, pockets:cold:6:2:4, pockets:cold:6:2:5, pockets:rest:10:2:3, pockets:rest:6:1:0, pockets:rest:6:1:1, pockets:rest:6:2:3)
- end state worse in q: 0
- stillness worse: 2 (pockets:cold:6:2:2, pockets:rest:6:2:3)
- sooner: 9 (pockets:cold:10:2:2, pockets:cold:6:1:0, pockets:cold:6:1:1, pockets:cold:6:2:2, pockets:cold:6:2:5, pockets:rest:10:2:1, pockets:rest:10:2:2, pockets:rest:6:2:0, pockets:rest:6:2:1)
- sooner (not drawn): 8 (pockets:cold:10:2:2, pockets:cold:6:1:0, pockets:cold:6:1:1, pockets:cold:6:2:5, pockets:rest:10:2:1, pockets:rest:10:2:2, pockets:rest:6:2:0, pockets:rest:6:2:1)
- end state better: 5 (pockets:cold:10:2:2, pockets:cold:6:1:0, pockets:rest:10:2:2, pockets:rest:6:2:1, pockets:rest:6:2:2)
- end state better in q: 0
- stillness better: 1 (pockets:cold:6:2:5)
- later or worse on any measure: 13 scenes; later or worse on a drawn measure: 13 scenes

## every finding

| scene | finding | the figures (a pairing's reasons for an end state or stillness) |
| --- | --- | --- |
| pockets:cold:10:2:0 | later | still: LZ 46 for LV 13 |
| pockets:cold:10:2:0 | later (not drawn) | rest: LZ 54 for LV 20 |
| pockets:cold:10:2:0 | later (not drawn) | motion0: LZ 52 for LV 19 |
| pockets:cold:10:2:0 | end state worse | floating 1 for 0; holes 1 for 0; stranded 1 for 0 |
| pockets:cold:10:2:2 | sooner | still: LZ 10 for LV 28 |
| pockets:cold:10:2:2 | sooner (not drawn) | rest: LZ 17 for LV 35 |
| pockets:cold:10:2:2 | sooner (not drawn) | motion0: LZ 16 for LV 33 |
| pockets:cold:10:2:2 | end state better | floating 0 for 2; holes 0 for 2; stranded 0 for 2 |
| pockets:cold:10:2:4 | end state worse | floating 1 for 0; holes 1 for 0; stranded 1 for 0 |
| pockets:cold:6:1:0 | sooner | still: LZ 12 for LV 27 |
| pockets:cold:6:1:0 | sooner (not drawn) | rest: LZ 18 for LV 36 |
| pockets:cold:6:1:0 | sooner (not drawn) | motion0: LZ 17 for LV 35 |
| pockets:cold:6:1:0 | end state better | floating 0 for 1; holes 0 for 1; stranded 0 for 1 |
| pockets:cold:6:1:1 | sooner | still: LZ 11 for LV 37 |
| pockets:cold:6:1:1 | sooner (not drawn) | rest: LZ 18 for LV 43 |
| pockets:cold:6:1:1 | sooner (not drawn) | motion0: LZ 17 for LV 42 |
| pockets:cold:6:1:5 | later | still: LZ 57 for LV 18 |
| pockets:cold:6:1:5 | later (not drawn) | rest: LZ 64 for LV 26 |
| pockets:cold:6:1:5 | later (not drawn) | motion0: LZ 62 for LV 25 |
| pockets:cold:6:2:2 | sooner | still: LZ 22 for LV 83 |
| pockets:cold:6:2:2 | later (not drawn) | motion0: LZ never for LV 89 |
| pockets:cold:6:2:2 | end state worse | steps 1 for 0; speckle 1 for 0; drawn cells against the amount +6.25 for +2.25; spread 1408423 q for 2346 |
| pockets:cold:6:2:2 | stillness worse | never quiet (A quiet from 84) |
| pockets:cold:6:2:3 | end state worse | floating 2 for 1; holes 2 for 1; stranded 2 for 1 |
| pockets:cold:6:2:4 | end state worse | floating 2 for 1; holes 2 for 1; stranded 2 for 1 |
| pockets:cold:6:2:5 | sooner | still: LZ 14 for LV 37 |
| pockets:cold:6:2:5 | sooner (not drawn) | rest: LZ 20 for LV never |
| pockets:cold:6:2:5 | sooner (not drawn) | motion0: LZ 18 for LV never |
| pockets:cold:6:2:5 | end state worse | stranded 1 for 0 |
| pockets:cold:6:2:5 | stillness better | quiet from 15 (A never) |
| pockets:rest:10:2:0 | later | still: LZ 80 for LV 18 |
| pockets:rest:10:2:0 | later (not drawn) | motion0: LZ 86 for LV 23 |
| pockets:rest:10:2:1 | sooner | still: LZ 18 for LV 37 |
| pockets:rest:10:2:1 | sooner (not drawn) | motion0: LZ 24 for LV 40 |
| pockets:rest:10:2:2 | sooner | still: LZ 15 for LV 56 |
| pockets:rest:10:2:2 | sooner (not drawn) | motion0: LZ 20 for LV 63 |
| pockets:rest:10:2:2 | end state better | floating 0 for 2; holes 0 for 2; stranded 0 for 2 |
| pockets:rest:10:2:3 | end state worse | floating 2 for 1; holes 2 for 1; stranded 2 for 1 |
| pockets:rest:6:1:0 | end state worse | drawn cells against the amount +8.00 for +5.50; spread 820277 q for 546452 |
| pockets:rest:6:1:1 | later | still: LZ 30 for LV 10 |
| pockets:rest:6:1:1 | later (not drawn) | motion0: LZ 35 for LV 16 |
| pockets:rest:6:1:1 | end state worse | floating 1 for 0; holes 1 for 0; stranded 1 for 0 |
| pockets:rest:6:1:3 | later | still: LZ 59 for LV 27 |
| pockets:rest:6:1:3 | later (not drawn) | motion0: LZ 65 for LV 33 |
| pockets:rest:6:2:0 | sooner | still: LZ 16 for LV 35 |
| pockets:rest:6:2:0 | sooner (not drawn) | motion0: LZ 22 for LV 40 |
| pockets:rest:6:2:1 | sooner | still: LZ 17 for LV 51 |
| pockets:rest:6:2:1 | sooner (not drawn) | motion0: LZ 22 for LV 52 |
| pockets:rest:6:2:1 | end state better | floating 1 for 2; holes 1 for 2; stranded 1 for 2 |
| pockets:rest:6:2:2 | end state better | floating 1 for 2; holes 1 for 2; stranded 1 for 2 |
| pockets:rest:6:2:3 | later | still: LZ 100 for LV 24 |
| pockets:rest:6:2:3 | later (not drawn) | motion0: LZ never for LV 29 |
| pockets:rest:6:2:3 | end state worse | floating 3 for 2; steps 4 for 0; holes 3 for 2; drawn cells against the amount +6.38 for +2.25; spread 582535 q for 6361 |
| pockets:rest:6:2:3 | stillness worse | never quiet (A quiet from 25) |

## the totals, a sample (never averaged)

| sample | scenes | stranded drawn cells | scenes holding them | cells holding liquid and not drawn | their q | live particles | scene-ticks with a denser liquid drawn over a lighter |
| --- | --- | --- | --- | --- | --- | --- | --- |
| /private/tmp/claude-501/s/920716249564/scratchpad/ctl12/PLV | 40 | 25 | 18 | 2 | 335015 | 15037 | 0 |
| /private/tmp/claude-501/s/920716249564/scratchpad/ctl12/PLZ | 40 | 23 | 18 | 5 | 1249404 | 15025 | 0 |
