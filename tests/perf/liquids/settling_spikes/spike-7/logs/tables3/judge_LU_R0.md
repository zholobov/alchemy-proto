# judge2: LU (the candidate; samples LU, LUs) against R0 (the reference; samples R0, R0s+R0cs): 85 scenes in both first samples

## the counts (scenes)

- later: 0
- later (not drawn): 2 (rows:drop:oil, w:three)
- end state worse: 0
- end state worse in q: 1 (w:pour2:Oil:Water)
- stillness worse: 0
- sooner: 5 (a3:3, a3:4, gen:1:11:8:2, gen:1:6:8:2, rows:rec:acid_water)
- sooner (not drawn): 5 (a3:3, a6, gen:2:6:8:2, rows:rec:acid_water, rows:rec:water_oil)
- end state better: 7 (a5, fill:11/16, fill:12/16, fill:14/16, fill:15/16, fill:16/16, gen:1:6:11:4)
- end state better in q: 3 (a8, rows:film:0:3, w:three)
- stillness better: 0
- later or worse on any measure: 3 scenes; later or worse on a drawn measure: 0 scenes
- judged on fewer samples: rows:mix:3:5:half (1 of 2 reference samples, 1 of 2 candidate samples); rows:mix:3:5:alt (1 of 2 reference samples, 1 of 2 candidate samples); rows:mix:1:7:half (1 of 2 reference samples, 1 of 2 candidate samples); rows:mix:0:8:half (1 of 2 reference samples, 1 of 2 candidate samples); rows:mix:3:5:floor (1 of 2 reference samples, 1 of 2 candidate samples); rows:mix:3:5:surface (1 of 2 reference samples, 1 of 2 candidate samples); rows:mix:3:5:oil (1 of 2 reference samples, 1 of 2 candidate samples); rows:mix:3:5:iron (1 of 2 reference samples, 1 of 2 candidate samples); rows:film:1:3 (1 of 2 reference samples, 1 of 2 candidate samples); rows:film:0:3 (1 of 2 reference samples, 1 of 2 candidate samples); rows:film:0:1 (1 of 2 reference samples, 1 of 2 candidate samples); rows:film:0:4 (1 of 2 reference samples, 1 of 2 candidate samples); rows:film:0:4:oil (1 of 2 reference samples, 1 of 2 candidate samples); rows:drop:floor (1 of 2 reference samples, 1 of 2 candidate samples); rows:drop:layer (1 of 2 reference samples, 1 of 2 candidate samples); rows:drop:oil (1 of 2 reference samples, 1 of 2 candidate samples); rows:drop:eighth (1 of 2 reference samples, 1 of 2 candidate samples); rows:rec:acid_water (1 of 2 reference samples, 1 of 2 candidate samples); rows:rec:water_oil (1 of 2 reference samples, 1 of 2 candidate samples); g:fill (2 of 2 reference samples, 1 of 2 candidate samples); g:poured (2 of 2 reference samples, 1 of 2 candidate samples); w:pour2:Oil:Water (1 of 2 reference samples, 2 of 2 candidate samples)

## every finding

| scene | finding | the figures (a pairing's reasons for an end state or stillness) |
| --- | --- | --- |
| fill:11/16 | end state better | stranded 0 for 4; drawn cells against the amount +1.12 for +5.12 |
| fill:12/16 | end state better | stranded 0 for 4; drawn cells against the amount +0.91 for +4.91 |
| fill:14/16 | end state better | stranded 0 for 2; drawn cells against the amount +0.82 for +2.82 |
| fill:15/16 | end state better | stranded 1 for 4; drawn cells against the amount +1.78 for +4.78 |
| fill:16/16 | end state better | stranded 0 for 2; drawn cells against the amount +0.73 for +2.73 |
| a3:3 | sooner | still: LU 9/9 for R0 20/26 |
| a3:3 | sooner (not drawn) | rest: LU 13/14 for R0 25/32 |
| a3:4 | sooner | drawn sorted: LU 3/3 for R0 15/17 |
| a5 | end state better | stranded 0 for 1 |
| a8 | end state better in q | spread 17454 q for 63266 |
| a6 | sooner (not drawn) | rest: LU 13/13 for R0 26/24 |
| gen:1:6:8:2 | sooner | drawn sorted: LU 0/2 for R0 15/18 |
| gen:1:6:11:4 | end state better | stranded 0 for 1 |
| gen:1:11:8:2 | sooner | drawn sorted: LU 3/3 for R0 15/17 |
| gen:2:6:8:2 | sooner (not drawn) | rest: LU 15/14 for R0 27/26 |
| rows:film:0:3 | end state better in q | spread 322321 q for 356603 |
| rows:drop:oil | later (not drawn) | rest: LU 20 for R0 9 |
| rows:drop:oil | later (not drawn) | motion0: LU 19 for R0 8 |
| rows:rec:acid_water | sooner | still: LU 2 for R0 21 |
| rows:rec:acid_water | sooner (not drawn) | rest: LU 11 for R0 32 |
| rows:rec:water_oil | sooner (not drawn) | rest: LU 18 for R0 37 |
| w:pour2:Oil:Water | end state worse in q | spread 64506 q for 29850 |
| w:three | later (not drawn) | sorted: LU 118/92 for R0 28/37 |
| w:three | end state better in q | spread 57922 q for 75560 |

## the totals, a sample (never averaged)

| sample | scenes | stranded drawn cells | scenes holding them | cells holding liquid and not drawn | their q | live particles | scene-ticks with a denser liquid drawn over a lighter |
| --- | --- | --- | --- | --- | --- | --- | --- |
| R0 | 85 | 25 | 11 | 99 | 2016076 | 26002 | 1074 |
| R0s+R0cs | 65 | 36 | 22 | 71 | 1908842 | 15819 | 1071 |
| LU | 85 | 1 | 1 | 138 | 3096495 | 25421 | 294 |
| LUs | 64 | 0 | 0 | 116 | 2804885 | 15572 | 251 |
