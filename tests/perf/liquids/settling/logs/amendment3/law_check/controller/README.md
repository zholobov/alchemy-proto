# The controller's two runs: does the call-by-call check see a difference? (2026-12-26, 13:00 to 13:05)

Task F4's check found 0 differing calls in 50 208. Its record holds no run in which the check itself was seen to fail, so the controller made two, in the same scratch copy (`a3dev`), by the same runner and switches, on the job `heap` (825 settle calls, 6 913 single transfers, 6 908 seat orders), each with one line of the build's `settle_apply.gd` broken and the file put back after (`cmp` against the tree's file: equal).

| run | the break | the check's closing line |
| --- | --- | --- |
| `RED/heap.log` | the seat divides by one more than the amount after (`a_was + share + 1`) | `calls 825 ... differing 0` |
| `RED2/heap.log` | a crosser lands one quantum short of its mirror | `A3CHECK FIRST DIFFERENCE call 7 (tick 0, substep 6, flags 0, build flags 0): particles[0]: twin 319486, gpu 319487`; `calls 825 ... differing 8` |

**The check sees a difference of one quantum in one particle word** (RED2).

**RED is not a blind check: the break changes nothing in this job.** In `heap` no seated receiver has a velocity on the pair's axis: the spike's own counter `seats` (seat orders carried out on a velocity that is not 0) reads 0 beside `seat_orders 6908` in the same closing line, and the law leaves a velocity of 0 as it is. It is kept here because it says something about the queue: a seat that changes a velocity needs a scene where receivers move (the pours: spike 8 counts them).
