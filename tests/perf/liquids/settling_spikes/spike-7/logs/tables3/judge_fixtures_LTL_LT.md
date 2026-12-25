# judge2 --fixtures: LTL (the candidate) against LT (the reference): 53 fixtures in both

## the counts (fixtures)

- later: 0
- later (not drawn): 6 (c:prefix, d:one_two, e:well_keys, f:three_keys, r:oil_one, r:oil_two)
- worse: 0
- sooner: 0
- sooner (not drawn): 5 (c:small, e:well_keys, f:three_keys, r:oil_one, r:oil_two)
- better: 4 (c:small, e:well_keys, r:oil_one, r:oil_two)
- wrong at the end: LT 8, LTL 4; never at rest: LT 2, LTL 2

## every finding

| fixture | finding | the figures |
| --- | --- | --- |
| c:prefix | later (not drawn) | at rest: LTL 50 for LT 39 |
| c:prefix | later (not drawn) | sorted from: LTL 45 for LT 25 |
| c:small | sooner (not drawn) | at rest: LTL 43 for LT never |
| c:small | better | right at its end where the reference is wrong (unsorted 0 q, over 0, holes 0, at rest never) |
| d:one_two | later (not drawn) | at rest: LTL 40 for LT 28 |
| d:one_two | later (not drawn) | sorted from: LTL 37 for LT 23 |
| e:well_keys | later (not drawn) | at rest: LTL 24 for LT 13 |
| e:well_keys | sooner (not drawn) | sorted from: LTL 21 for LT never |
| e:well_keys | better | right at its end where the reference is wrong (unsorted 149796 q, over 0, holes 0, at rest 13) |
| f:three_keys | later (not drawn) | at rest: LTL never for LT 9 |
| f:three_keys | sooner (not drawn) | sorted from: LTL 10 for LT never |
| r:oil_one | later (not drawn) | at rest: LTL 34 for LT 7 |
| r:oil_one | sooner (not drawn) | sorted from: LTL 27 for LT never |
| r:oil_one | better | right at its end where the reference is wrong (unsorted 5242880 q, over 0, holes 0, at rest 7) |
| r:oil_two | later (not drawn) | at rest: LTL 34 for LT 7 |
| r:oil_two | sooner (not drawn) | sorted from: LTL 27 for LT never |
| r:oil_two | better | right at its end where the reference is wrong (unsorted 4194320 q, over 0, holes 0, at rest 7) |
