# judge2: LT (the candidate; samples LT, LTs) against R0 (the reference; samples R0, R0s+R0cs): 58 scenes in both first samples

## the counts (scenes)

- later: 0
- later (not drawn): 0
- end state worse: 2 (fill:10/16, gen:2:6:8:4)
- end state worse in q: 0
- stillness worse: 0
- sooner: 7 (a1, a3:4, a6, gen:1:11:8:2, gen:1:3:8:4, gen:1:6:8:2, gen:2:6:11:2)
- sooner (not drawn): 5 (a1, a3:4, gen:1:11:8:2, gen:1:6:8:2, gen:2:6:13:2)
- end state better: 1 (gen:1:6:11:4)
- end state better in q: 0
- stillness better: 0
- later or worse on any measure: 2 scenes; later or worse on a drawn measure: 2 scenes

## every finding

| scene | finding | the figures (a pairing's reasons for an end state or stillness) |
| --- | --- | --- |
| fill:10/16 | end state worse | stranded 2 for 0; drawn cells against the amount +3.75 for +1.75 |
| a1 | sooner | drawn sorted: LT 0/1 for R0 12/16 |
| a1 | sooner (not drawn) | rest: LT 13/13 for R0 27/28 |
| a3:4 | sooner | drawn sorted: LT 0/3 for R0 15/17 |
| a3:4 | sooner | still: LT 9/8 for R0 22/20 |
| a3:4 | sooner (not drawn) | motion0: LT 12/13 for R0 27/26 |
| a6 | sooner | drawn sorted: LT 0/0 for R0 12/14 |
| gen:1:3:8:4 | sooner | drawn sorted: LT 3/3 for R0 14/15 |
| gen:1:6:8:2 | sooner | drawn sorted: LT 0/0 for R0 15/18 |
| gen:1:6:8:2 | sooner | still: LT 6/5 for R0 17/19 |
| gen:1:6:8:2 | sooner (not drawn) | rest: LT 15/14 for R0 26/26 |
| gen:1:6:8:2 | sooner (not drawn) | motion0: LT 12/12 for R0 23/25 |
| gen:1:6:11:4 | end state better | stranded 0 for 1 |
| gen:1:11:8:2 | sooner | drawn sorted: LT 0/3 for R0 15/17 |
| gen:1:11:8:2 | sooner | still: LT 9/8 for R0 22/20 |
| gen:1:11:8:2 | sooner (not drawn) | motion0: LT 12/13 for R0 27/26 |
| gen:2:6:8:4 | end state worse | stranded 1 for 0 |
| gen:2:6:11:2 | sooner | drawn sorted: LT 0/0 for R0 13/12 |
| gen:2:6:13:2 | sooner (not drawn) | motion0: LT 11/12 for R0 23/25 |

## the totals, a sample (never averaged)

| sample | scenes | stranded drawn cells | scenes holding them | cells holding liquid and not drawn | their q | live particles | scene-ticks with a denser liquid drawn over a lighter |
| --- | --- | --- | --- | --- | --- | --- | --- |
| R0 | 58 | 25 | 11 | 77 | 1772040 | 10216 | 838 |
| R0s+R0cs | 58 | 33 | 19 | 71 | 1908842 | 10265 | 873 |
| LT | 58 | 32 | 12 | 83 | 1473668 | 8858 | 126 |
| LTs | 58 | 34 | 10 | 80 | 1439497 | 8866 | 118 |
