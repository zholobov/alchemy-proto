# judge2 --fixtures: LUR (the candidate) against R0 (the reference): 53 fixtures in both

## the counts (fixtures)

- later: 0
- later (not drawn): 4 (c:prefix, c:small, f:three_keys, f:three_uneven)
- worse: 1 (f:three_uneven)
- sooner: 1 (f:three_uneven)
- sooner (not drawn): 7 (d:one, e:layer_sealed, e:layer_uneven, e:well_keys, e:well_keys_open, f:three, f:three_uneven)
- better: 5 (d:one, e:layer_sealed, e:layer_uneven, e:well_keys, e:well_keys_open)
- wrong at the end: R0 8, LUR 4; never at rest: R0 3, LUR 3

## every finding

| fixture | finding | the figures |
| --- | --- | --- |
| c:prefix | later (not drawn) | sorted from: LUR 18 for R0 5 |
| c:small | later (not drawn) | sorted from: LUR 17 for R0 5 |
| d:one | sooner (not drawn) | at rest: LUR 13 for R0 never |
| d:one | better | right at its end where the reference is wrong (unsorted 0 q, over 0, holes 0, at rest never) |
| e:layer_uneven | sooner (not drawn) | sorted from: LUR 2 for R0 never |
| e:layer_uneven | better | right at its end where the reference is wrong (unsorted 1048576 q, over 0, holes 0, at rest 3) |
| e:layer_sealed | sooner (not drawn) | sorted from: LUR 2 for R0 never |
| e:layer_sealed | better | right at its end where the reference is wrong (unsorted 1048576 q, over 0, holes 0, at rest 2) |
| e:well_keys | sooner (not drawn) | at rest: LUR 16 for R0 never |
| e:well_keys | better | right at its end where the reference is wrong (unsorted 0 q, over 0, holes 0, at rest never) |
| e:well_keys_open | sooner (not drawn) | sorted from: LUR 2 for R0 never |
| e:well_keys_open | better | right at its end where the reference is wrong (unsorted 1048576 q, over 0, holes 0, at rest 2) |
| f:three | sooner (not drawn) | sorted from: LUR 182 for R0 197 |
| f:three_uneven | later (not drawn) | at rest: LUR never for R0 204 |
| f:three_uneven | sooner (not drawn) | sorted from: LUR 94 for R0 199 |
| f:three_uneven | sooner | drawn-still from: LUR 20 for R0 193 |
| f:three_uneven | worse | wrong at its end (unsorted 0 q, over 0, holes 0, books True, at rest never) |
| f:three_keys | later (not drawn) | at rest: LUR never for R0 2 |
