# judge2: LV (the candidate; samples LV, LVs) against R0 (the reference; samples R0, R0s+R0cs): 59 scenes in both first samples

## the counts (scenes)

- later: 0
- later (not drawn): 0
- end state worse: 1 (gen:2:11:11:2)
- end state worse in q: 0
- stillness worse: 0
- sooner: 4 (a3:3, a3:4, gen:1:11:8:2, gen:1:6:8:2)
- sooner (not drawn): 3 (a3:3, a6, gen:2:6:8:2)
- end state better: 7 (a5, fill:11/16, fill:12/16, fill:14/16, fill:15/16, fill:16/16, gen:1:6:11:4)
- end state better in q: 1 (a8)
- stillness better: 0
- later or worse on any measure: 1 scenes; later or worse on a drawn measure: 1 scenes
- judged on fewer samples: a1w (1 of 2 reference samples, 1 of 2 candidate samples)

## every finding

| scene | finding | the figures (a pairing's reasons for an end state or stillness) |
| --- | --- | --- |
| fill:11/16 | end state better | stranded 0 for 4; drawn cells against the amount +1.12 for +5.12 |
| fill:12/16 | end state better | stranded 0 for 4; drawn cells against the amount +0.91 for +4.91 |
| fill:14/16 | end state better | stranded 0 for 2; drawn cells against the amount +0.82 for +2.82 |
| fill:15/16 | end state better | stranded 1 for 4; drawn cells against the amount +1.78 for +4.78 |
| fill:16/16 | end state better | stranded 0 for 2; drawn cells against the amount +0.73 for +2.73 |
| a3:3 | sooner | still: LV 9/9 for R0 20/26 |
| a3:3 | sooner (not drawn) | rest: LV 13/14 for R0 25/32 |
| a3:4 | sooner | drawn sorted: LV 3/3 for R0 15/17 |
| a5 | end state better | stranded 0 for 1 |
| a8 | end state better in q | spread 17454 q for 63266 |
| a6 | sooner (not drawn) | rest: LV 13/13 for R0 26/24 |
| gen:1:6:8:2 | sooner | drawn sorted: LV 0/2 for R0 15/18 |
| gen:1:6:11:4 | end state better | stranded 0 for 1 |
| gen:1:11:8:2 | sooner | drawn sorted: LV 3/3 for R0 15/17 |
| gen:2:6:8:2 | sooner (not drawn) | sorted: LV 7/7 for R0 19/18 |
| gen:2:6:8:2 | sooner (not drawn) | rest: LV 15/13 for R0 27/26 |
| gen:2:11:11:2 | end state worse | beads 1 for 0 |

## the totals, a sample (never averaged)

| sample | scenes | stranded drawn cells | scenes holding them | cells holding liquid and not drawn | their q | live particles | scene-ticks with a denser liquid drawn over a lighter |
| --- | --- | --- | --- | --- | --- | --- | --- |
| R0 | 59 | 25 | 11 | 77 | 1772040 | 10386 | 838 |
| R0s+R0cs | 58 | 33 | 19 | 71 | 1908842 | 10265 | 873 |
| LV | 59 | 1 | 1 | 123 | 2902118 | 10389 | 177 |
| LVs | 58 | 0 | 0 | 120 | 2778909 | 10349 | 155 |
