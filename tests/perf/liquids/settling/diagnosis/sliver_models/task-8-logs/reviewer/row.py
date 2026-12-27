#!/usr/bin/env python3
"""Task 8 reviewer, concern 3 beyond one pair: a row of n exactly full cells on a floor, each holding one
mercury particle under one water particle, the mercury's top a staircase of `step` q a column. With
step < 2 * SHARE_MIN_Q the row is at rest under S15 (every exchange share is under the dead band).
One sand sliver of `grain` q is carved out of cell 0's water. Only the stage's horizontal phases are
run (phase 0: x even with x + 1; phase 1: x odd), each pair to its end or the pass cap, as S2 and S7
say; no other stage and no vertical pair (the row above would be water alone and the row below mercury
alone: neither offers the sliver a descent). The chooser is the implementer's model (impl_model.py);
every take is held to the potential formed whole by replay.potential. A 'substep' here is one phase 0
and one phase 1.

usage: row.py n step grain [max_substeps]"""
import sys
import impl_model as M
import replay as R
F = 1 << 20
SUB = {'m': (8, 221_184, 157_286), 'w': (4, 16_384, 314_572), 's': (2, 40_960, 0)}

def run(n, step, grain, max_substeps=200000, quiet=False):
    ps = []; idx = 0; g = {}
    for x in range(n):
        m = 500_000 + step * x
        rows = [('m', m), ('w', F - m - (grain if x == 0 else 0))] + ([('s', grain)] if x == 0 else [])
        for sub, amount in rows:
            p = M.P(idx, 0, amount, SUB[sub][1], sub, SUB[sub][2]); g[idx] = x; ps.append(p); idx += 1
    subid = {p.idx: SUB[p.key][0] for p in ps}
    def profile(): return [sum(p.amount for p in ps if g[p.idx] == x and p.key == 'm') for x in range(n)]
    start = profile()
    dirty = [True] * n; takes = crossings = capped = bad = 0; valued_most = 0; last_active = 0; sub = 0
    by = {}
    while sub < max_substeps:
        sub += 1; active = False
        for phase in (0, 1):
            for x in range(phase, n - 1, 2):
                if not (dirty[x] or dirty[x + 1]): continue
                mine = [p for p in ps if g[p.idx] in (x, x + 1)]
                for p in mine: p.cell = g[p.idx] - x
                pr = M.Pair(mine, False); took = 0; valued = 0
                for _ in range(M.CAP):
                    best, _g = M.choose(pr); valued += best.valued
                    if best.kind == 'NONE': break
                    rp = lambda: [R.P(p.idx, p.cell, subid[p.idx], p.amount, 0) for p in mine]
                    before = R.potential(rp(), False); M.apply(pr, best); after = R.potential(rp(), False)
                    d = (after[0] - before[0], after[1] - before[1])
                    if d != best.v or not d < (0, 0): bad += 1
                    took += 1; by[best.kind] = by.get(best.kind, 0) + 1
                    if best.kind == 'CHANGE' and mine[[p.idx for p in mine].index(best.what[0])].key == 's': crossings += 1
                for p in mine: g[p.idx] = x + p.cell
                valued_most = max(valued_most, valued)
                if took == M.CAP: capped += 1
                if took:
                    takes += took; active = True
                    # a pair that took anything may offer more next phase (the paced marks are per phase), and its neighbours too
                    dirty[x] = dirty[x + 1] = True
                else:
                    pass
            # cells not touched this phase keep their flag; a pair that took nothing is clean until a neighbour pair changes one of its cells
        if active: last_active = sub
        else: break
        # clean flags of cells whose both pairs took nothing is handled by leaving dirty True only where something was taken
        # (recomputed below)
        # recompute: mark every cell dirty when anything happened in the substep (simple and safe)
        dirty = [True] * n
    end = profile()
    grain_cell = [g[p.idx] for p in ps if p.key == 's'][0]
    spread = lambda pr: max(abs(pr[i] - pr[i + 1]) for i in range(n - 1))
    print(f'row n {n} step {step} grain {grain}: substeps with a take {last_active}' + (' (STOPPED at the limit)' if sub >= max_substeps and last_active == sub else '') +
          f', takes {takes} {by}, the sliver\'s crossings {crossings}, pair-phases capped {capped}, most valuations a pair a phase {valued_most}, bad {bad}')
    if not quiet:
        print(f'   mercury by column before {start}')
        print(f'   mercury by column after  {end}; the sliver ends in column {grain_cell}; largest step between neighbours {spread(start)} -> {spread(end)}')

if __name__ == '__main__':
    a = [int(x) for x in sys.argv[1:]]
    run(a[0], a[1], a[2], a[3] if len(a) > 3 else 200000)
