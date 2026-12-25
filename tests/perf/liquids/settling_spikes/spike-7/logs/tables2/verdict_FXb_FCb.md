# verdict: FXb (A) against FCb (B), 2 scenes in both

## A. the end state (at the run's last tick)

| scene | arm | books | order | unsorted_q | floating | spread_q | mottle | steps | over | holes | drawn | amount_cells | drawn_less_amount | stranded | stranded_q | beads | speckle | pools |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| b:rise:Oil | FXb | 0 | 0 | 23068672 | 0 | 0 | 0 | 0 | 0 | 0 | 115 | 115.00 | 0.00 | 0 | 0 | 0 | 0 | 1 |
| b:rise:Oil | FCb | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 115 | 115.00 | 0.00 | 0 | 0 | 0 | 0 | 1 |
| b:rise:Oil@17 | FXb | 0 | 0 | 11534336 | 0 | 0 | 0 | 0 | 0 | 0 | 115 | 115.00 | 0.00 | 0 | 0 | 0 | 0 | 1 |
| b:rise:Oil@17 | FCb | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 115 | 115.00 | 0.00 | 0 | 0 | 0 | 0 | 1 |

## B. stillness

| scene | arm | stop | quiet_from | still_from | flicker | churn_late | churn_after_stop | changes_after_stop | ran_to |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| b:rise:Oil | FXb | 0 | 2 | 1 | 0 | 0 | 0 | 1 | 300 |
| b:rise:Oil | FCb | 0 | 2 | 1 | 0 | 0 | 0 | 1 | 300 |
| b:rise:Oil@17 | FXb | 0 | 2 | 1 | 0 | 0 | 0 | 1 | 300 |
| b:rise:Oil@17 | FCb | 0 | 2 | 1 | 0 | 0 | 0 | 1 | 300 |

## C. times from the stop (ticks; never = not within the run)

| scene | stop A | stop B | sorted A | sorted B | drawn sorted A | drawn sorted B | drawn-still A | drawn-still B | at rest A | at rest B | motion 0 A | motion 0 B | verdict |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| b:rise:Oil | 0 | 0 | never | 112 | 1 | 1 | 1 | 1 | n/a | n/a | 0 | 0 | better in q |
| b:rise:Oil@17 | 0 | 0 | never | 57 | 1 | 1 | 1 | 1 | n/a | n/a | 0 | 0 | better in q |

### C: the distribution of B less A (ticks; +1e6 = B never where A does, -1e6 the reverse)

| time | scenes | B later by > 10 | within 10 | B sooner by > 10 | median | least | greatest |
| --- | --- | --- | --- | --- | --- | --- | --- |
| sorted | 2 | 0 | 0 | 2 | -1000000 | -1000000 | -1000000 |
| drawn sorted | 2 | 0 | 2 | 0 | 0 | 0 | 0 |
| still | 2 | 0 | 2 | 0 | 0 | 0 | 0 |
| motion0 | 2 | 0 | 2 | 0 | 0 | 0 | 0 |

## The verdict lines (B against A)

- b:rise:Oil A: better in q; better in q: unsorted_q 0 for 23068672
- b:rise:Oil C: better in q; better in q: sorted +112 for +never
- b:rise:Oil@17 A: better in q; better in q: unsorted_q 0 for 11534336
- b:rise:Oil@17 C: better in q; better in q: sorted +57 for +never

## Counts

- A: better in q 2
- B: same 2
- C: better in q 2
- D: 
