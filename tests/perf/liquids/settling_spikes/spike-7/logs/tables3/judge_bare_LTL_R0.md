# judge2: LTLb (the candidate; samples LTLb) against R0b (the reference; samples R0b+R0bb): 3 scenes in both first samples

## the counts (scenes)

- later: 0
- later (not drawn): 3 (b:rise:Oil, b:rise:Oil@17, b:sinkrow:Mercury)
- end state worse: 0
- end state worse in q: 2 (b:rise:Oil, b:rise:Oil@17)
- stillness worse: 0
- sooner: 0
- sooner (not drawn): 0
- end state better: 0
- end state better in q: 1 (b:sinkrow:Mercury)
- stillness better: 0
- later or worse on any measure: 3 scenes; later or worse on a drawn measure: 0 scenes

## every finding

| scene | finding | the figures (a pairing's reasons for an end state or stillness) |
| --- | --- | --- |
| b:rise:Oil | later (not drawn) | sorted: LTLb never for R0b 112 |
| b:rise:Oil | end state worse in q | unsorted_q 23068672 for 0 |
| b:rise:Oil@17 | later (not drawn) | sorted: LTLb never for R0b 56 |
| b:rise:Oil@17 | end state worse in q | unsorted_q 11534336 for 0 |
| b:sinkrow:Mercury | later (not drawn) | sorted: LTLb 66 for R0b 43 |
| b:sinkrow:Mercury | end state better in q | spread 13319 q for 48671 |

## the totals, a sample (never averaged)

| sample | scenes | stranded drawn cells | scenes holding them | cells holding liquid and not drawn | their q | live particles | scene-ticks with a denser liquid drawn over a lighter |
| --- | --- | --- | --- | --- | --- | --- | --- |
| R0b+R0bb | 3 | 0 | 0 | 2 | 70622 | 2749 | 19 |
| LTLb | 3 | 0 | 0 | 0 | 0 | 2735 | 23 |
