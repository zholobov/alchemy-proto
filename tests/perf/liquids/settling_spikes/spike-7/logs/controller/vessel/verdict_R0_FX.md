# verdict: R0 (A) against FX (B), 1 scenes in both

## A. the end state (at the run's last tick)

| scene | arm | books | order | unsorted_q | floating | spread_q | mottle | steps | over | holes | drawn | amount_cells | drawn_less_amount | stranded | stranded_q | beads | speckle | pools |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| width:vessel | R0 | 0 | 0 | 0 | 0 | 90395 | 0 | 0 | 0 | 0 | 2285 | 2285.00 | 0.00 | 0 | 0 | 0 | 0 | 1 |
| width:vessel | FX | 0 | 0 | 0 | 0 | 161977 | 0 | 1 | 0 | 0 | 2299 | 2285.00 | 14.00 | 0 | 0 | 0 | 0 | 1 |

## B. stillness

| scene | arm | stop | quiet_from | still_from | flicker | churn_late | churn_after_stop | changes_after_stop | ran_to |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| width:vessel | R0 | 184 | 216 | 215 | 0 | 0 | 227 | 371 | 323 |
| width:vessel | FX | 184 | 263 | 307 | 5 | 0 | 533 | 898 | 370 |

## C. times from the stop (ticks; never = not within the run)

| scene | stop A | stop B | sorted A | sorted B | drawn sorted A | drawn sorted B | drawn-still A | drawn-still B | at rest A | at rest B | motion 0 A | motion 0 B | verdict |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| width:vessel | 184 | 184 | 0 | 0 | 16 | 47 | 31 | 123 | 79 | 126 | 35 | 66 | worse |

### C: the distribution of B less A (ticks; +1e6 = B never where A does, -1e6 the reverse)

| time | scenes | B later by > 10 | within 10 | B sooner by > 10 | median | least | greatest |
| --- | --- | --- | --- | --- | --- | --- | --- |
| sorted | 1 | 0 | 1 | 0 | 0 | 0 | 0 |
| drawn sorted | 1 | 1 | 0 | 0 | 31 | 31 | 31 |
| still | 1 | 1 | 0 | 0 | 92 | 92 | 92 |
| rest | 1 | 1 | 0 | 0 | 47 | 47 | 47 |
| motion0 | 1 | 1 | 0 | 0 | 31 | 31 | 31 |

## The verdict lines (B against A)

- width:vessel A: worse; worse: steps 1 for 0; drawn cells against the amount +14.00 for +0.00; worse in q: spread 161977 q for 90395
- width:vessel B: worse; worse: flicker 5 for 0
- width:vessel C: worse; worse: drawn sorted +47 for +16; still +123 for +31; worse in q: rest +126 for +79; motion0 +66 for +35

## Counts

- A: worse 1
- B: worse 1
- C: worse 1
- D: 
