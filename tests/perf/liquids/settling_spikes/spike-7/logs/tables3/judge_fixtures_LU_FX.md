# judge2 --fixtures: LU (the candidate) against FX (the reference): 53 fixtures in both

## the counts (fixtures)

- later: 1 (f:three_uneven)
- later (not drawn): 4 (f:three, f:three_keys, r:oil_one, r:oil_two)
- worse: 1 (f:three)
- sooner: 1 (c:small)
- sooner (not drawn): 8 (c:prefix, c:small, d:ceil, d:one, d:one_two, e:well_keys, r:oil_one, r:oil_two)
- better: 4 (c:small, e:well_keys, r:oil_one, r:oil_two)
- wrong at the end: FX 8, LU 5; never at rest: FX 2, LU 3

## every finding

| fixture | finding | the figures |
| --- | --- | --- |
| c:prefix | sooner (not drawn) | at rest: LU 19 for FX 39 |
| c:small | sooner (not drawn) | at rest: LU 19 for FX never |
| c:small | sooner (not drawn) | sorted from: LU 17 for FX 37 |
| c:small | sooner | drawn-still from: LU 3 for FX 14 |
| c:small | better | right at its end where the reference is wrong (unsorted 0 q, over 0, holes 0, at rest never) |
| d:ceil | sooner (not drawn) | at rest: LU 13 for FX 26 |
| d:one | sooner (not drawn) | at rest: LU 13 for FX 32 |
| d:one | sooner (not drawn) | sorted from: LU 7 for FX 30 |
| d:one_two | sooner (not drawn) | at rest: LU 12 for FX 28 |
| d:one_two | sooner (not drawn) | sorted from: LU 7 for FX 23 |
| e:well_keys | sooner (not drawn) | sorted from: LU 4 for FX never |
| e:well_keys | better | right at its end where the reference is wrong (unsorted 149796 q, over 0, holes 0, at rest 13) |
| f:three | later (not drawn) | at rest: LU never for FX 192 |
| f:three | worse | wrong at its end (unsorted 0 q, over 0, holes 0, books True, at rest never) |
| f:three_uneven | later | drawn-still from: LU 22 for FX 10 |
| f:three_keys | later (not drawn) | at rest: LU never for FX 9 |
| r:oil_one | later (not drawn) | at rest: LU 34 for FX 7 |
| r:oil_one | sooner (not drawn) | sorted from: LU 27 for FX never |
| r:oil_one | better | right at its end where the reference is wrong (unsorted 5242880 q, over 0, holes 0, at rest 7) |
| r:oil_two | later (not drawn) | at rest: LU 34 for FX 7 |
| r:oil_two | sooner (not drawn) | sorted from: LU 27 for FX never |
| r:oil_two | better | right at its end where the reference is wrong (unsorted 4194320 q, over 0, holes 0, at rest 7) |
