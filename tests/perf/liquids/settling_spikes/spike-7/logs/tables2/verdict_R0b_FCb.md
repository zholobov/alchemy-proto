# verdict: R0b (A) against FCb (B), 2 scenes in both

## A. the end state (at the run's last tick)

| scene | arm | books | order | unsorted_q | floating | spread_q | mottle | steps | over | holes | drawn | amount_cells | drawn_less_amount | stranded | stranded_q | beads | speckle | pools |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| b:rise:Oil | R0b | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 115 | 115.00 | 0.00 | 0 | 0 | 0 | 0 | 1 |
| b:rise:Oil | FCb | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 115 | 115.00 | 0.00 | 0 | 0 | 0 | 0 | 1 |
| b:rise:Oil@17 | R0b | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 115 | 115.00 | 0.00 | 0 | 0 | 0 | 0 | 1 |
| b:rise:Oil@17 | FCb | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 115 | 115.00 | 0.00 | 0 | 0 | 0 | 0 | 1 |

## B. stillness

| scene | arm | stop | quiet_from | still_from | flicker | churn_late | churn_after_stop | changes_after_stop | ran_to |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| b:rise:Oil | R0b | 0 | 2 | 1 | 0 | 0 | 0 | 1 | 300 |
| b:rise:Oil | FCb | 0 | 2 | 1 | 0 | 0 | 0 | 1 | 300 |
| b:rise:Oil@17 | R0b | 0 | 2 | 1 | 0 | 0 | 0 | 1 | 300 |
| b:rise:Oil@17 | FCb | 0 | 2 | 1 | 0 | 0 | 0 | 1 | 300 |

## C. times from the stop (ticks; never = not within the run)

| scene | stop A | stop B | sorted A | sorted B | drawn sorted A | drawn sorted B | drawn-still A | drawn-still B | at rest A | at rest B | motion 0 A | motion 0 B | verdict |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| b:rise:Oil | 0 | 0 | 112 | 112 | 1 | 1 | 1 | 1 | n/a | n/a | 0 | 0 | same |
| b:rise:Oil@17 | 0 | 0 | 56 | 57 | 1 | 1 | 1 | 1 | n/a | n/a | 0 | 0 | same |

### C: the distribution of B less A (ticks; +1e6 = B never where A does, -1e6 the reverse)

| time | scenes | B later by > 10 | within 10 | B sooner by > 10 | median | least | greatest |
| --- | --- | --- | --- | --- | --- | --- | --- |
| sorted | 2 | 0 | 2 | 0 | 1 | 0 | 1 |
| drawn sorted | 2 | 0 | 2 | 0 | 0 | 0 | 0 |
| still | 2 | 0 | 2 | 0 | 0 | 0 | 0 |
| motion0 | 2 | 0 | 2 | 0 | 0 | 0 | 0 |

## The verdict lines (B against A)


## Counts

- A: same 2
- B: same 2
- C: same 2
- D: 
