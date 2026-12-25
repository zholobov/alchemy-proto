#!/usr/bin/env python3
"""Spike 7 part 2: what is left off the pool at the end, drawn or not, over the scenes of a set.
For each arm: the stranded drawn cells (verdict.py's A: drawn components of fewer than 4 cells)
and the cells that hold liquid and are not drawn (under a sixteenth of a cell), with their amounts.
usage: leftover.py <scene prefix list, comma separated (a name ending in $ is matched whole), or all> <logs dir> [...]"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import verdict as V
pre = sys.argv[1].split(',')
for d in sys.argv[2:]:
    A = V.parse_dir(d)
    n = sc_n = und = und_q = st = st_q = 0
    for name, sc in A.items():
        if '#' in name or not (pre == ['all'] or any((name == p[:-1]) if p.endswith('$') else name.startswith(p) for p in pre)) or not sc.ticks:
            continue
        n += 1
        g = sc.ticks[-1]['g']
        e = V.end_state(sc)
        st += e['stranded']; st_q += e['stranded_q']
        u = [fl for i, (fl, cnt) in sc.end_cells.items() if g[i] == 0]
        und += len(u); und_q += sum(u)
    print('%s: %d scenes | stranded drawn cells %d, %d q | cells holding liquid and not drawn %d, %d q' % (os.path.basename(d), n, st, st_q, und, und_q))
