# judge2 --fixtures: LV (the candidate) against R0 (the reference): 53 fixtures in both

## the counts (fixtures)

- later: 0
- later (not drawn): 6 (c:prefix, c:small, f:three_keys, f:three_uneven, h:bead_ledge, r:oil)
- worse: 2 (f:three_uneven, r:oil)
- sooner: 1 (f:three_uneven)
- sooner (not drawn): 8 (d:one, e:layer_sealed, e:layer_uneven, e:well_keys, e:well_keys_open, f:three, f:three_uneven, r:oil)
- better: 5 (d:one, e:layer_sealed, e:layer_uneven, e:well_keys, e:well_keys_open)
- wrong at the end: R0 8, LV 5; never at rest: R0 3, LV 3

## every finding

| fixture | finding | the figures |
| --- | --- | --- |
| c:prefix | later (not drawn) | sorted from: LV 18 for R0 5 |
| c:small | later (not drawn) | sorted from: LV 17 for R0 5 |
| d:one | sooner (not drawn) | at rest: LV 13 for R0 never |
| d:one | better | right at its end where the reference is wrong (unsorted 0 q, over 0, holes 0, at rest never) |
| e:layer_uneven | sooner (not drawn) | sorted from: LV 2 for R0 never |
| e:layer_uneven | better | right at its end where the reference is wrong (unsorted 1048576 q, over 0, holes 0, at rest 3) |
| e:layer_sealed | sooner (not drawn) | sorted from: LV 2 for R0 never |
| e:layer_sealed | better | right at its end where the reference is wrong (unsorted 1048576 q, over 0, holes 0, at rest 2) |
| e:well_keys | sooner (not drawn) | at rest: LV 13 for R0 never |
| e:well_keys | better | right at its end where the reference is wrong (unsorted 0 q, over 0, holes 0, at rest never) |
| e:well_keys_open | sooner (not drawn) | sorted from: LV 2 for R0 never |
| e:well_keys_open | better | right at its end where the reference is wrong (unsorted 1048576 q, over 0, holes 0, at rest 2) |
| f:three | sooner (not drawn) | sorted from: LV 182 for R0 197 |
| f:three_uneven | later (not drawn) | at rest: LV never for R0 204 |
| f:three_uneven | sooner (not drawn) | sorted from: LV 28 for R0 199 |
| f:three_uneven | sooner | drawn-still from: LV 22 for R0 193 |
| f:three_uneven | worse | wrong at its end (unsorted 658 q, over 0, holes 0, books True, at rest never) |
| f:three_keys | later (not drawn) | at rest: LV never for R0 2 |
| h:bead_ledge | later (not drawn) | at rest: LV 15 for R0 3 |
| r:oil | sooner (not drawn) | at rest: LV 7 for R0 27 |
| r:oil | later (not drawn) | sorted from: LV never for R0 26 |
| r:oil | worse | wrong at its end (unsorted 5242880 q, over 0, holes 0, books True, at rest 7) |
