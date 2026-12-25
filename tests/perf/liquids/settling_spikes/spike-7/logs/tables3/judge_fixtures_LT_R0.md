# judge2 --fixtures: LT (the candidate) against R0 (the reference): 53 fixtures in both

## the counts (fixtures)

- later: 1 (d:one)
- later (not drawn): 10 (c:prefix, c:small, d:ceil, d:one, d:one_two, e:well_keys, f:three_uneven, r:oil, r:oil_one, r:oil_two)
- worse: 5 (c:small, f:three_uneven, r:oil, r:oil_one, r:oil_two)
- sooner: 1 (f:three_uneven)
- sooner (not drawn): 10 (d:one, e:layer_sealed, e:layer_uneven, e:well_keys, e:well_keys_open, f:three, f:three_uneven, r:oil, r:oil_one, r:oil_two)
- better: 5 (d:one, e:layer_sealed, e:layer_uneven, e:well_keys_open, f:three)
- wrong at the end: R0 8, LT 8; never at rest: R0 3, LT 2

## every finding

| fixture | finding | the figures |
| --- | --- | --- |
| c:prefix | later (not drawn) | at rest: LT 39 for R0 10 |
| c:prefix | later (not drawn) | sorted from: LT 25 for R0 5 |
| c:small | later (not drawn) | at rest: LT never for R0 10 |
| c:small | later (not drawn) | sorted from: LT 37 for R0 5 |
| c:small | worse | wrong at its end (unsorted 0 q, over 0, holes 0, books True, at rest never) |
| d:ceil | later (not drawn) | at rest: LT 26 for R0 11 |
| d:ceil | later (not drawn) | sorted from: LT 16 for R0 5 |
| d:one | sooner (not drawn) | at rest: LT 32 for R0 never |
| d:one | later (not drawn) | sorted from: LT 30 for R0 5 |
| d:one | later | drawn-still from: LT 18 for R0 6 |
| d:one | better | right at its end where the reference is wrong (unsorted 0 q, over 0, holes 0, at rest never) |
| d:one_two | later (not drawn) | at rest: LT 28 for R0 10 |
| d:one_two | later (not drawn) | sorted from: LT 23 for R0 5 |
| e:layer_uneven | sooner (not drawn) | sorted from: LT 2 for R0 never |
| e:layer_uneven | better | right at its end where the reference is wrong (unsorted 1048576 q, over 0, holes 0, at rest 3) |
| e:layer_sealed | sooner (not drawn) | sorted from: LT 2 for R0 never |
| e:layer_sealed | better | right at its end where the reference is wrong (unsorted 1048576 q, over 0, holes 0, at rest 2) |
| e:well_keys | sooner (not drawn) | at rest: LT 13 for R0 never |
| e:well_keys | later (not drawn) | sorted from: LT never for R0 10 |
| e:well_keys_open | sooner (not drawn) | sorted from: LT 2 for R0 never |
| e:well_keys_open | better | right at its end where the reference is wrong (unsorted 1048576 q, over 0, holes 0, at rest 2) |
| f:three | sooner (not drawn) | at rest: LT 192 for R0 never |
| f:three | sooner (not drawn) | sorted from: LT 180 for R0 197 |
| f:three | better | right at its end where the reference is wrong (unsorted 1005 q, over 0, holes 0, at rest never) |
| f:three_uneven | later (not drawn) | at rest: LT never for R0 204 |
| f:three_uneven | sooner (not drawn) | sorted from: LT 19 for R0 199 |
| f:three_uneven | sooner | drawn-still from: LT 10 for R0 193 |
| f:three_uneven | worse | wrong at its end (unsorted 622 q, over 0, holes 0, books True, at rest never) |
| r:oil | sooner (not drawn) | at rest: LT 7 for R0 27 |
| r:oil | later (not drawn) | sorted from: LT never for R0 26 |
| r:oil | worse | wrong at its end (unsorted 5242880 q, over 0, holes 0, books True, at rest 7) |
| r:oil_one | sooner (not drawn) | at rest: LT 7 for R0 27 |
| r:oil_one | later (not drawn) | sorted from: LT never for R0 26 |
| r:oil_one | worse | wrong at its end (unsorted 5242880 q, over 0, holes 0, books True, at rest 7) |
| r:oil_two | sooner (not drawn) | at rest: LT 7 for R0 27 |
| r:oil_two | later (not drawn) | sorted from: LT never for R0 26 |
| r:oil_two | worse | wrong at its end (unsorted 4194320 q, over 0, holes 0, books True, at rest 7) |
