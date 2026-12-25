# judge2 --fixtures: LU (the candidate) against LTL (the reference): 53 fixtures in both

## the counts (fixtures)

- later: 1 (f:three_uneven)
- later (not drawn): 2 (f:three, f:three_keys)
- worse: 1 (f:three)
- sooner: 1 (c:small)
- sooner (not drawn): 5 (c:prefix, c:small, d:one, d:one_two, e:well_keys)
- better: 0
- wrong at the end: LTL 4, LU 5; never at rest: LTL 2, LU 3

## every finding

| fixture | finding | the figures |
| --- | --- | --- |
| c:prefix | sooner (not drawn) | at rest: LU 19 for LTL 50 |
| c:prefix | sooner (not drawn) | sorted from: LU 18 for LTL 45 |
| c:small | sooner (not drawn) | at rest: LU 19 for LTL 43 |
| c:small | sooner (not drawn) | sorted from: LU 17 for LTL 41 |
| c:small | sooner | drawn-still from: LU 3 for LTL 18 |
| d:one | sooner (not drawn) | at rest: LU 13 for LTL 30 |
| d:one | sooner (not drawn) | sorted from: LU 7 for LTL 28 |
| d:one_two | sooner (not drawn) | at rest: LU 12 for LTL 40 |
| d:one_two | sooner (not drawn) | sorted from: LU 7 for LTL 37 |
| e:well_keys | sooner (not drawn) | at rest: LU 13 for LTL 24 |
| e:well_keys | sooner (not drawn) | sorted from: LU 4 for LTL 21 |
| f:three | later (not drawn) | at rest: LU never for LTL 196 |
| f:three | worse | wrong at its end (unsorted 0 q, over 0, holes 0, books True, at rest never) |
| f:three_uneven | later | drawn-still from: LU 22 for LTL 10 |
| f:three_keys | later (not drawn) | sorted from: LU never for LTL 10 |
