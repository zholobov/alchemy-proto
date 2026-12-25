# judge2: LV (the candidate; samples LV, LVs) against FX (the reference; samples FX, FXs+FXcs): 59 scenes in both first samples

## the counts (scenes)

- later: 0
- later (not drawn): 0
- end state worse: 1 (gen:2:11:11:2)
- end state worse in q: 0
- stillness worse: 0
- sooner: 2 (a3:5, gen:1:3:8:4)
- sooner (not drawn): 2 (a3:5, gen:1:3:8:4)
- end state better: 9 (a5, fill:10/16, fill:11/16, fill:12/16, fill:13/16, fill:14/16, fill:15/16, fill:16/16, fill:9/16)
- end state better in q: 2 (a8, gen:2:11:8:4)
- stillness better: 0
- later or worse on any measure: 1 scenes; later or worse on a drawn measure: 1 scenes
- judged on fewer samples: a1w (1 of 2 reference samples, 2 of 2 candidate samples)

## every finding

| scene | finding | the figures (a pairing's reasons for an end state or stillness) |
| --- | --- | --- |
| fill:9/16 | end state better | stranded 0 for 2; drawn cells against the amount +2.38 for +4.38 |
| fill:10/16 | end state better | stranded 0 for 2; drawn cells against the amount +1.75 for +3.75 |
| fill:11/16 | end state better | stranded 0 for 4; drawn cells against the amount +1.12 for +5.12 |
| fill:12/16 | end state better | stranded 0 for 4; drawn cells against the amount +0.91 for +4.91 |
| fill:13/16 | end state better | stranded 0 for 4; drawn cells against the amount +0.87 for +4.87 |
| fill:14/16 | end state better | stranded 0 for 4; drawn cells against the amount +0.82 for +4.82 |
| fill:15/16 | end state better | stranded 1 for 4; drawn cells against the amount +1.78 for +4.78 |
| fill:16/16 | end state better | stranded 0 for 4; drawn cells against the amount +0.73 for +4.73 |
| a3:5 | sooner | drawn sorted: LV 10/17 for FX 31/101 |
| a3:5 | sooner | still: LV 16/23 for FX 40/118 |
| a3:5 | sooner (not drawn) | sorted: LV 13/22 for FX 39/115 |
| a3:5 | sooner (not drawn) | rest: LV 19/27 for FX 45/124 |
| a3:5 | sooner (not drawn) | motion0: LV 18/25 for FX 44/122 |
| a5 | end state better | stranded 0 for 1 |
| a8 | end state better in q | spread 17454 q for 64191 |
| gen:1:3:8:4 | sooner | still: LV 4/6 for FX 18/20 |
| gen:1:3:8:4 | sooner (not drawn) | sorted: LV 9/9 for FX 22/22 |
| gen:1:3:8:4 | sooner (not drawn) | rest: LV 12/13 for FX 25/28 |
| gen:1:3:8:4 | sooner (not drawn) | motion0: LV 10/12 for FX 24/25 |
| gen:2:11:8:4 | end state better in q | stranded 0 for 1 |
| gen:2:11:11:2 | end state worse | beads 1 for 0 |

## the totals, a sample (never averaged)

| sample | scenes | stranded drawn cells | scenes holding them | cells holding liquid and not drawn | their q | live particles | scene-ticks with a denser liquid drawn over a lighter |
| --- | --- | --- | --- | --- | --- | --- | --- |
| FX | 59 | 34 | 14 | 74 | 1313299 | 9172 | 161 |
| FXs+FXcs | 58 | 34 | 10 | 62 | 1005508 | 9070 | 164 |
| LV | 59 | 1 | 1 | 123 | 2902118 | 10389 | 177 |
| LVs | 59 | 0 | 0 | 120 | 2778909 | 10525 | 155 |
