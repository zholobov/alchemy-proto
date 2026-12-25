# judge2 --fixtures: LZ (the candidate) against R0 (the reference): 53 fixtures in both

## the counts (fixtures)

- later: 0
- later (not drawn): 5 (c:prefix, c:small, f:three, f:three_keys, h:bead_ledge)
- worse: 0
- sooner: 1 (f:three_uneven)
- sooner (not drawn): 7 (d:one, e:layer_sealed, e:layer_uneven, e:well_keys, e:well_keys_open, f:three, f:three_uneven)
- better: 7 (d:one, e:layer_sealed, e:layer_uneven, e:well_keys, e:well_keys_open, f:three, f:three_uneven)
- wrong at the end: R0 8, LZ 2; never at rest: R0 3, LZ 1

## every finding

| fixture | finding | the figures |
| --- | --- | --- |
| c:prefix | later (not drawn) | sorted from: LZ 18 for R0 5 |
| c:small | later (not drawn) | sorted from: LZ 18 for R0 5 |
| d:one | sooner (not drawn) | at rest: LZ 14 for R0 never |
| d:one | better | right at its end where the reference is wrong (unsorted 0 q, over 0, holes 0, at rest never) |
| e:layer_uneven | sooner (not drawn) | sorted from: LZ 2 for R0 never |
| e:layer_uneven | better | right at its end where the reference is wrong (unsorted 1048576 q, over 0, holes 0, at rest 3) |
| e:layer_sealed | sooner (not drawn) | sorted from: LZ 2 for R0 never |
| e:layer_sealed | better | right at its end where the reference is wrong (unsorted 1048576 q, over 0, holes 0, at rest 2) |
| e:well_keys | sooner (not drawn) | at rest: LZ 13 for R0 never |
| e:well_keys | better | right at its end where the reference is wrong (unsorted 0 q, over 0, holes 0, at rest never) |
| e:well_keys_open | sooner (not drawn) | sorted from: LZ 2 for R0 never |
| e:well_keys_open | better | right at its end where the reference is wrong (unsorted 1048576 q, over 0, holes 0, at rest 2) |
| f:three | sooner (not drawn) | at rest: LZ 217 for R0 never |
| f:three | later (not drawn) | sorted from: LZ 210 for R0 197 |
| f:three | better | right at its end where the reference is wrong (unsorted 1005 q, over 0, holes 0, at rest never) |
| f:three_uneven | sooner (not drawn) | at rest: LZ 115 for R0 204 |
| f:three_uneven | sooner (not drawn) | sorted from: LZ 101 for R0 199 |
| f:three_uneven | sooner | drawn-still from: LZ 28 for R0 193 |
| f:three_uneven | better | flicker 0 for 4 |
| f:three_keys | later (not drawn) | at rest: LZ never for R0 2 |
| h:bead_ledge | later (not drawn) | at rest: LZ 15 for R0 3 |
