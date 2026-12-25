# verdict: R0 (A) against C1g (B), 1 scenes in both

## A. the end state (at the run's last tick)

| scene | arm | books | order | unsorted_q | floating | spread_q | mottle | steps | over | holes | drawn | amount_cells | drawn_less_amount | stranded | stranded_q | beads | speckle | pools |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| width:vessel | R0 | 0 | 0 | 0 | 0 | 90395 | 0 | 0 | 0 | 0 | 2285 | 2285.00 | 0.00 | 0 | 0 | 0 | 0 | 1 |
| width:vessel | C1g | 0 | 0 | 0 | 0 | 139687 | 0 | 1 | 0 | 0 | 2289 | 2284.91 | 4.09 | 0 | 0 | 0 | 0 | 1 |

## B. stillness

| scene | arm | stop | quiet_from | still_from | flicker | churn_late | churn_after_stop | changes_after_stop | ran_to |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| width:vessel | R0 | 184 | 216 | 215 | 0 | 0 | 227 | 371 | 323 |
| width:vessel | C1g | 184 | 337 | 336 | 0 | 0 | 484 | 911 | 399 |

## C. times from the stop (ticks; never = not within the run)

| scene | stop A | stop B | sorted A | sorted B | drawn sorted A | drawn sorted B | drawn-still A | drawn-still B | at rest A | at rest B | motion 0 A | motion 0 B | verdict |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| width:vessel | 184 | 184 | 0 | 0 | 16 | 49 | 31 | 152 | 79 | 155 | 35 | 58 | worse |

### C: the distribution of B less A (ticks; +1e6 = B never where A does, -1e6 the reverse)

| time | scenes | B later by > 10 | within 10 | B sooner by > 10 | median | least | greatest |
| --- | --- | --- | --- | --- | --- | --- | --- |
| sorted | 1 | 0 | 1 | 0 | 0 | 0 | 0 |
| drawn sorted | 1 | 1 | 0 | 0 | 33 | 33 | 33 |
| still | 1 | 1 | 0 | 0 | 121 | 121 | 121 |
| rest | 1 | 1 | 0 | 0 | 76 | 76 | 76 |
| motion0 | 1 | 1 | 0 | 0 | 23 | 23 | 23 |

## The verdict lines (B against A)

- width:vessel A: worse; worse: steps 1 for 0; drawn cells against the amount +4.09 for +0.00; worse in q: spread 139687 q for 90395
- width:vessel C: worse; worse: drawn sorted +49 for +16; still +152 for +31; worse in q: rest +155 for +79; motion0 +58 for +35

## Counts

- A: worse 1
- B: same 1
- C: worse 1
- D: 
