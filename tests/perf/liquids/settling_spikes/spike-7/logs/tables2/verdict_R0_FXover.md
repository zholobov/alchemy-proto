# verdict: R0 (A) against FXover (B), 2 scenes in both; in one arm only: a1, a1w, a3:0, a3:1, a3:2, a3:3, a3:4, a3:5, a5, a6, a7, a8, b:column, b:dam:Acid, b:dam:Mercury, b:dam:Oil, b:dam:Water, b:dam:Water:m, b:fall:Mercury, b:rise:Acid, b:rise:Oil, b:rise:Oil@17, b:riserow:Oil, b:sink:Mercury, b:sinkrow:Mercury, deep:Mercury, deep:Water, fill:10/16, fill:11/16, fill:12/16, fill:13/16, fill:14/16, fill:15/16, fill:16/16, fill:6/16, fill:7/16, fill:7/16#2, fill:8/16, fill:9/16, g:fill, g:laid, g:poured, g:wash, game:calm, game:fill, game:fill_10, game:laid_scaled, game:level, game:poured, gen:1:11:11:2, gen:1:11:11:4, gen:1:11:13:2, gen:1:11:13:4, gen:1:11:8:2, gen:1:11:8:4, gen:1:3:11:2, gen:1:3:11:4, gen:1:3:13:2, gen:1:3:13:4, gen:1:3:8:2, gen:1:3:8:4, gen:1:6:11:2, gen:1:6:11:4, gen:1:6:13:2, gen:1:6:13:4, gen:1:6:8:2, gen:1:6:8:4, gen:2:11:11:2, gen:2:11:11:4, gen:2:11:13:2, gen:2:11:8:2, gen:2:11:8:4, gen:2:3:11:2, gen:2:3:11:4, gen:2:3:13:2, gen:2:3:13:4, gen:2:3:8:2, gen:2:3:8:4, gen:2:6:11:2, gen:2:6:11:2#2, gen:2:6:11:4, gen:2:6:11:4#2, gen:2:6:13:2, gen:2:6:13:4, gen:2:6:8:2, gen:2:6:8:2#2, gen:2:6:8:4, heap:Acid, heap:Mercury, heap:Oil, heap:Water, lay:2:m, lay:4:m, lay:6:m, odd:pile, odd:pocket, odd:sealed, odd:three, pour2:mw, pour:Mercury, pour:Water, rows:drop:eighth, rows:drop:floor, rows:drop:layer, rows:drop:oil, rows:film:0:1, rows:film:0:3, rows:film:0:4, rows:film:0:4:oil, rows:film:1:3, rows:mix:0:8:half, rows:mix:1:7:half, rows:mix:3:5:alt, rows:mix:3:5:floor, rows:mix:3:5:half, rows:mix:3:5:iron, rows:mix:3:5:oil, rows:mix:3:5:surface, rows:rec:acid_water, rows:rec:water_oil, t3:1, thin:2:m, thin:4:m, thin:6:m, w:idle, w:pour2:Oil:Water, w:second:Mercury, w:second:Water, w:three

## A. the end state (at the run's last tick)

| scene | arm | books | order | unsorted_q | floating | spread_q | mottle | steps | over | holes | drawn | amount_cells | drawn_less_amount | stranded | stranded_q | beads | speckle | pools |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| gen:2:11:13:4 | R0 | 0 | 0 | 0 | 0 | 21291 | 0 | 0 | 0 | 0 | 30 | 30.00 | 0.00 | 0 | 0 | 0 | 0 | 1 |
| gen:2:11:13:4 | FXover | 0 | 0 | 0 | 0 | 10611 | 0 | 0 | 0 | 0 | 31 | 30.00 | 1.00 | 1 | 84990 | 0 | 0 | 2 |
| pour2:wm | R0 | 0 | 0 | 0 | 0 | 78884 | 0 | 0 | 0 | 0 | 141 | 110.91 | 30.09 | 0 | 0 | 0 | 0 | 1 |
| pour2:wm | FXover | 0 | 0 | 0 | 0 | 46368 | 0 | 0 | 0 | 0 | 141 | 110.91 | 30.09 | 0 | 0 | 0 | 0 | 1 |

## B. stillness

| scene | arm | stop | quiet_from | still_from | flicker | churn_late | churn_after_stop | changes_after_stop | ran_to |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| gen:2:11:13:4 | R0 | 47 | 60 | 59 | 0 | 0 | 42 | 95 | 167 |
| gen:2:11:13:4 | FXover | 47 | 57 | 56 | 0 | 0 | 16 | 48 | 162 |
| pour2:wm | R0 | 147 | 168 | 167 | 0 | 0 | 479 | 912 | 357 |
| pour2:wm | FXover | 142 | 166 | 165 | 0 | 0 | 454 | 746 | 285 |

## C. times from the stop (ticks; never = not within the run)

| scene | stop A | stop B | sorted A | sorted B | drawn sorted A | drawn sorted B | drawn-still A | drawn-still B | at rest A | at rest B | motion 0 A | motion 0 B | verdict |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| gen:2:11:13:4 | 47 | 47 | 13 | 10 | 7 | 9 | 12 | 9 | 20 | 15 | 18 | 14 | same |
| pour2:wm | 147 | 142 | 24 | 36 | 18 | 23 | 20 | 23 | 110 | 43 | 31 | 41 | same |

### C: the distribution of B less A (ticks; +1e6 = B never where A does, -1e6 the reverse)

| time | scenes | B later by > 10 | within 10 | B sooner by > 10 | median | least | greatest |
| --- | --- | --- | --- | --- | --- | --- | --- |
| sorted | 2 | 1 | 1 | 0 | 12 | -3 | 12 |
| drawn sorted | 2 | 0 | 2 | 0 | 5 | 2 | 5 |
| still | 2 | 0 | 2 | 0 | 3 | -3 | 3 |
| rest | 2 | 0 | 1 | 1 | -5 | -67 | -5 |
| motion0 | 2 | 0 | 2 | 0 | 10 | -4 | 10 |

## The verdict lines (B against A)

- gen:2:11:13:4 A: worse; worse: stranded 1 for 0
- pour2:wm A: better in q; better in q: spread 46368 q for 78884

## Counts

- A: better in q 1, worse 1
- B: same 2
- C: same 2
- D: 
