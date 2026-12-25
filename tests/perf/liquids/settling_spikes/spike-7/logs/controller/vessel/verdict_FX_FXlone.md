# verdict: FX (A) against FXlone (B), 1 scenes in both

## A. the end state (at the run's last tick)

| scene | arm | books | order | unsorted_q | floating | spread_q | mottle | steps | over | holes | drawn | amount_cells | drawn_less_amount | stranded | stranded_q | beads | speckle | pools |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| width:vessel | FX | 0 | 0 | 0 | 0 | 161977 | 0 | 1 | 0 | 0 | 2299 | 2285.00 | 14.00 | 0 | 0 | 0 | 0 | 1 |
| width:vessel | FXlone | 0 | 0 | 0 | 0 | 109710 | 0 | 0 | 0 | 0 | 2285 | 2285.00 | 0.00 | 0 | 0 | 0 | 0 | 1 |

## B. stillness

| scene | arm | stop | quiet_from | still_from | flicker | churn_late | churn_after_stop | changes_after_stop | ran_to |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| width:vessel | FX | 184 | 263 | 307 | 5 | 0 | 533 | 898 | 370 |
| width:vessel | FXlone | 184 | 303 | 302 | 0 | 0 | 371 | 754 | 383 |

## C. times from the stop (ticks; never = not within the run)

| scene | stop A | stop B | sorted A | sorted B | drawn sorted A | drawn sorted B | drawn-still A | drawn-still B | at rest A | at rest B | motion 0 A | motion 0 B | verdict |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| width:vessel | 184 | 184 | 0 | 0 | 47 | 51 | 123 | 118 | 126 | 139 | 66 | 60 | worse in q |

### C: the distribution of B less A (ticks; +1e6 = B never where A does, -1e6 the reverse)

| time | scenes | B later by > 10 | within 10 | B sooner by > 10 | median | least | greatest |
| --- | --- | --- | --- | --- | --- | --- | --- |
| sorted | 1 | 0 | 1 | 0 | 0 | 0 | 0 |
| drawn sorted | 1 | 0 | 1 | 0 | 4 | 4 | 4 |
| still | 1 | 0 | 1 | 0 | -5 | -5 | -5 |
| rest | 1 | 1 | 0 | 0 | 13 | 13 | 13 |
| motion0 | 1 | 0 | 1 | 0 | -6 | -6 | -6 |

## The verdict lines (B against A)

- width:vessel A: better; better: steps 0 for 1; drawn cells against the amount +0.00 for +14.00; better in q: spread 109710 q for 161977
- width:vessel B: better; better: flicker 0 for 5
- width:vessel C: worse in q; worse in q: rest +139 for +126

## Counts

- A: better 1
- B: better 1
- C: worse in q 1
- D: 
