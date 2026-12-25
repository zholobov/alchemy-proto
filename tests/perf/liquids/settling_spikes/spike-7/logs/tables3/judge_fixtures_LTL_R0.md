# judge2 --fixtures: LTL (the candidate) against R0 (the reference): 53 fixtures in both

## the counts (fixtures)

- later: 1 (c:small)
- later (not drawn): 10 (c:prefix, c:small, d:ceil, d:one, d:one_two, e:well_keys, f:three_keys, f:three_uneven, h:bead_ledge, r:oil)
- worse: 2 (f:three_uneven, r:oil)
- sooner: 1 (f:three_uneven)
- sooner (not drawn): 9 (d:one, e:layer_sealed, e:layer_uneven, e:well_keys, e:well_keys_open, f:three, f:three_keys, f:three_uneven, r:oil)
- better: 6 (d:one, e:layer_sealed, e:layer_uneven, e:well_keys, e:well_keys_open, f:three)
- wrong at the end: R0 8, LTL 4; never at rest: R0 3, LTL 2

## every finding

| fixture | finding | the figures |
| --- | --- | --- |
| c:prefix | later (not drawn) | at rest: LTL 50 for R0 10 |
| c:prefix | later (not drawn) | sorted from: LTL 45 for R0 5 |
| c:small | later (not drawn) | at rest: LTL 43 for R0 10 |
| c:small | later (not drawn) | sorted from: LTL 41 for R0 5 |
| c:small | later | drawn-still from: LTL 18 for R0 6 |
| d:ceil | later (not drawn) | sorted from: LTL 16 for R0 5 |
| d:one | sooner (not drawn) | at rest: LTL 30 for R0 never |
| d:one | later (not drawn) | sorted from: LTL 28 for R0 5 |
| d:one | better | right at its end where the reference is wrong (unsorted 0 q, over 0, holes 0, at rest never) |
| d:one_two | later (not drawn) | at rest: LTL 40 for R0 10 |
| d:one_two | later (not drawn) | sorted from: LTL 37 for R0 5 |
| e:layer_uneven | sooner (not drawn) | sorted from: LTL 2 for R0 never |
| e:layer_uneven | better | right at its end where the reference is wrong (unsorted 1048576 q, over 0, holes 0, at rest 3) |
| e:layer_sealed | sooner (not drawn) | sorted from: LTL 2 for R0 never |
| e:layer_sealed | better | right at its end where the reference is wrong (unsorted 1048576 q, over 0, holes 0, at rest 2) |
| e:well_keys | sooner (not drawn) | at rest: LTL 24 for R0 never |
| e:well_keys | later (not drawn) | sorted from: LTL 21 for R0 10 |
| e:well_keys | better | right at its end where the reference is wrong (unsorted 0 q, over 0, holes 0, at rest never) |
| e:well_keys_open | sooner (not drawn) | sorted from: LTL 2 for R0 never |
| e:well_keys_open | better | right at its end where the reference is wrong (unsorted 1048576 q, over 0, holes 0, at rest 2) |
| f:three | sooner (not drawn) | at rest: LTL 196 for R0 never |
| f:three | sooner (not drawn) | sorted from: LTL 183 for R0 197 |
| f:three | better | right at its end where the reference is wrong (unsorted 1005 q, over 0, holes 0, at rest never) |
| f:three_uneven | later (not drawn) | at rest: LTL never for R0 204 |
| f:three_uneven | sooner (not drawn) | sorted from: LTL 21 for R0 199 |
| f:three_uneven | sooner | drawn-still from: LTL 10 for R0 193 |
| f:three_uneven | worse | wrong at its end (unsorted 595 q, over 0, holes 0, books True, at rest never) |
| f:three_keys | later (not drawn) | at rest: LTL never for R0 2 |
| f:three_keys | sooner (not drawn) | sorted from: LTL 10 for R0 never |
| h:bead_ledge | later (not drawn) | at rest: LTL 15 for R0 3 |
| r:oil | sooner (not drawn) | at rest: LTL 7 for R0 27 |
| r:oil | later (not drawn) | sorted from: LTL never for R0 26 |
| r:oil | worse | wrong at its end (unsorted 5242880 q, over 0, holes 0, books True, at rest 7) |
