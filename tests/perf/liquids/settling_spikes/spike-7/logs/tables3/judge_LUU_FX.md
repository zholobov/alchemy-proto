# judge2: LUU (the candidate; samples LUU, LUUs) against FX (the reference; samples FX, FXs+FXcs): 58 scenes in both first samples

## the counts (scenes)

- later: 0
- later (not drawn): 0
- end state worse: 0
- end state worse in q: 0
- stillness worse: 0
- sooner: 2 (a3:5, gen:1:3:8:4)
- sooner (not drawn): 3 (a3:5, gen:1:3:8:4, gen:1:6:8:2)
- end state better: 9 (a5, fill:10/16, fill:11/16, fill:12/16, fill:13/16, fill:14/16, fill:15/16, fill:16/16, fill:9/16)
- end state better in q: 2 (a8, gen:2:11:8:4)
- stillness better: 0
- later or worse on any measure: 0 scenes; later or worse on a drawn measure: 0 scenes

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
| a3:5 | sooner | drawn sorted: LUU 11/3 for FX 31/101 |
| a3:5 | sooner | still: LUU 17/14 for FX 40/118 |
| a3:5 | sooner (not drawn) | sorted: LUU 12/12 for FX 39/115 |
| a3:5 | sooner (not drawn) | rest: LUU 19/22 for FX 45/124 |
| a3:5 | sooner (not drawn) | motion0: LUU 17/17 for FX 44/122 |
| a5 | end state better | stranded 0 for 1 |
| a8 | end state better in q | spread 9049 q for 64191 |
| gen:1:3:8:4 | sooner | drawn sorted: LUU 0/0 for FX 13/15 |
| gen:1:3:8:4 | sooner | still: LUU 6/6 for FX 18/20 |
| gen:1:3:8:4 | sooner (not drawn) | sorted: LUU 9/10 for FX 22/22 |
| gen:1:3:8:4 | sooner (not drawn) | motion0: LUU 11/12 for FX 24/25 |
| gen:1:6:8:2 | sooner (not drawn) | sorted: LUU 7/6 for FX 18/19 |
| gen:2:11:8:4 | end state better in q | stranded 0 for 1 |

## the totals, a sample (never averaged)

| sample | scenes | stranded drawn cells | scenes holding them | cells holding liquid and not drawn | their q | live particles | scene-ticks with a denser liquid drawn over a lighter |
| --- | --- | --- | --- | --- | --- | --- | --- |
| FX | 58 | 34 | 14 | 74 | 1313299 | 9011 | 161 |
| FXs+FXcs | 58 | 34 | 10 | 62 | 1005508 | 9070 | 164 |
| LUU | 58 | 1 | 1 | 118 | 2906997 | 10581 | 119 |
| LUUs | 58 | 0 | 0 | 115 | 2771657 | 10532 | 96 |
