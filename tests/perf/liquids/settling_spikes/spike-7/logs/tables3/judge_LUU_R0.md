# judge2: LUU (the candidate; samples LUU, LUUs) against R0 (the reference; samples R0, R0s+R0cs): 58 scenes in both first samples

## the counts (scenes)

- later: 0
- later (not drawn): 0
- end state worse: 0
- end state worse in q: 0
- stillness worse: 0
- sooner: 5 (a3:3, a3:4, gen:1:11:8:2, gen:1:3:8:4, gen:1:6:8:2)
- sooner (not drawn): 4 (a1, a3:4, gen:1:11:8:2, gen:1:6:8:2)
- end state better: 7 (a5, fill:11/16, fill:12/16, fill:14/16, fill:15/16, fill:16/16, gen:1:6:11:4)
- end state better in q: 1 (a8)
- stillness better: 0
- later or worse on any measure: 0 scenes; later or worse on a drawn measure: 0 scenes

## every finding

| scene | finding | the figures (a pairing's reasons for an end state or stillness) |
| --- | --- | --- |
| fill:11/16 | end state better | stranded 0 for 4; drawn cells against the amount +1.12 for +5.12 |
| fill:12/16 | end state better | stranded 0 for 4; drawn cells against the amount +0.91 for +4.91 |
| fill:14/16 | end state better | stranded 0 for 2; drawn cells against the amount +0.82 for +2.82 |
| fill:15/16 | end state better | stranded 1 for 4; drawn cells against the amount +1.78 for +4.78 |
| fill:16/16 | end state better | stranded 0 for 2; drawn cells against the amount +0.73 for +2.73 |
| a1 | sooner (not drawn) | rest: LUU 13/16 for R0 27/28 |
| a3:3 | sooner | drawn sorted: LUU 1/0 for R0 14/17 |
| a3:4 | sooner | drawn sorted: LUU 0/0 for R0 15/17 |
| a3:4 | sooner (not drawn) | sorted: LUU 7/9 for R0 25/21 |
| a3:4 | sooner (not drawn) | motion0: LUU 12/12 for R0 27/26 |
| a5 | end state better | stranded 0 for 1 |
| a8 | end state better in q | spread 9049 q for 63266 |
| gen:1:3:8:4 | sooner | drawn sorted: LUU 0/0 for R0 14/15 |
| gen:1:6:8:2 | sooner | drawn sorted: LUU 4/0 for R0 15/18 |
| gen:1:6:8:2 | sooner | still: LUU 4/6 for R0 17/19 |
| gen:1:6:8:2 | sooner (not drawn) | sorted: LUU 7/6 for R0 19/21 |
| gen:1:6:8:2 | sooner (not drawn) | rest: LUU 12/13 for R0 26/26 |
| gen:1:6:8:2 | sooner (not drawn) | motion0: LUU 11/11 for R0 23/25 |
| gen:1:6:11:4 | end state better | stranded 0 for 1 |
| gen:1:11:8:2 | sooner | drawn sorted: LUU 0/0 for R0 15/17 |
| gen:1:11:8:2 | sooner (not drawn) | sorted: LUU 7/9 for R0 25/21 |
| gen:1:11:8:2 | sooner (not drawn) | motion0: LUU 12/12 for R0 27/26 |

## the totals, a sample (never averaged)

| sample | scenes | stranded drawn cells | scenes holding them | cells holding liquid and not drawn | their q | live particles | scene-ticks with a denser liquid drawn over a lighter |
| --- | --- | --- | --- | --- | --- | --- | --- |
| R0 | 58 | 25 | 11 | 77 | 1772040 | 10216 | 838 |
| R0s+R0cs | 58 | 33 | 19 | 71 | 1908842 | 10265 | 873 |
| LUU | 58 | 1 | 1 | 118 | 2906997 | 10581 | 119 |
| LUUs | 58 | 0 | 0 | 115 | 2771657 | 10532 | 96 |
