# verdict: R0 (A) against FXlone (B), 1 scenes in both

## A. the end state (at the run's last tick)

| scene | arm | books | order | unsorted_q | floating | spread_q | mottle | steps | over | holes | drawn | amount_cells | drawn_less_amount | stranded | stranded_q | beads | speckle | pools |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| width:vessel | R0 | 0 | 0 | 0 | 0 | 90395 | 0 | 0 | 0 | 0 | 2285 | 2285.00 | 0.00 | 0 | 0 | 0 | 0 | 1 |
| width:vessel | FXlone | 0 | 0 | 0 | 0 | 109710 | 0 | 0 | 0 | 0 | 2285 | 2285.00 | 0.00 | 0 | 0 | 0 | 0 | 1 |

## B. stillness

| scene | arm | stop | quiet_from | still_from | flicker | churn_late | churn_after_stop | changes_after_stop | ran_to |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| width:vessel | R0 | 184 | 216 | 215 | 0 | 0 | 227 | 371 | 323 |
| width:vessel | FXlone | 184 | 303 | 302 | 0 | 0 | 371 | 754 | 383 |

## C. times from the stop (ticks; never = not within the run)

| scene | stop A | stop B | sorted A | sorted B | drawn sorted A | drawn sorted B | drawn-still A | drawn-still B | at rest A | at rest B | motion 0 A | motion 0 B | verdict |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| width:vessel | 184 | 184 | 0 | 0 | 16 | 51 | 31 | 118 | 79 | 139 | 35 | 60 | worse |

### C: the distribution of B less A (ticks; +1e6 = B never where A does, -1e6 the reverse)

| time | scenes | B later by > 10 | within 10 | B sooner by > 10 | median | least | greatest |
| --- | --- | --- | --- | --- | --- | --- | --- |
| sorted | 1 | 0 | 1 | 0 | 0 | 0 | 0 |
| drawn sorted | 1 | 1 | 0 | 0 | 35 | 35 | 35 |
| still | 1 | 1 | 0 | 0 | 87 | 87 | 87 |
| rest | 1 | 1 | 0 | 0 | 60 | 60 | 60 |
| motion0 | 1 | 1 | 0 | 0 | 25 | 25 | 25 |

## The verdict lines (B against A)

- width:vessel A: worse in q; worse in q: spread 109710 q for 90395
- width:vessel C: worse; worse: drawn sorted +51 for +16; still +118 for +31; worse in q: rest +139 for +79; motion0 +60 for +35

## Counts

- A: worse in q 1
- B: same 1
- C: worse 1
- D: 
