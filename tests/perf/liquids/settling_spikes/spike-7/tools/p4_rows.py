#!/usr/bin/env python3
"""Spike 7 part 4: where the drawn changes of a scene's course are, by windows of ticks.

usage: p4_rows.py <scene> <windows lo-hi,lo-hi,...> name=log [name=log ...]
A row an arm and a window: the drawn cell changes (a cell whose drawn code differs from the tick before), split by
the cell's row against the row the surface ends in (<surface row>: the highest row with a drawn cell at the arm's last
tick): above it, in it, the row under it, deeper; and by kind (to not drawn, from not drawn, between full and
partial). From the CRS lines alone. No log over 200 MB is read.
"""
import sys, os, collections


def decode(g):
    out = []
    for run in g.split(','):
        v, n = run.split('*')
        out.extend([int(v)] * int(n))
    return out


scene = sys.argv[1]
wins = [tuple(int(v) for v in w.split('-')) for w in sys.argv[2].split(',')]
print('| arm | ticks | changes | above the surface row | in it | the row under | deeper | to not drawn | from not drawn | full to or from partial | surface row |')
print('| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |')
for a in sys.argv[3:]:
    name, path = a.split('=', 1)
    if os.path.getsize(path) > 200 * 1048576:
        sys.exit('refused: over 200 MB')
    w = 0
    grids = {}
    for line in open(path, errors='replace'):
        if line.startswith('CRSH ' + scene + ' '):
            w = int(line.split('|')[1].split()[1])
        elif line.startswith('CRS ' + scene + ' '):
            f = [x.strip() for x in line.split('|')]
            grids[int(f[1].split()[1])] = decode(f[-1][2:])
    ticks = sorted(grids)
    lastg = grids[ticks[-1]]
    surf = min(i // w for i, v in enumerate(lastg) if v in (8, 9))
    for lo, hi in wins:
        c = collections.Counter()
        for t in ticks:
            if lo <= t <= hi and t - 1 in grids:
                for i, (p, q) in enumerate(zip(grids[t - 1], grids[t])):
                    if p != q:
                        y = i // w
                        c['n'] += 1
                        c['above' if y < surf else 'in' if y == surf else 'under' if y == surf + 1 else 'deep'] += 1
                        c['off' if q == 0 else 'on' if p == 0 else 'tone'] += 1
        print('| %s | %d to %d | %d | %d | %d | %d | %d | %d | %d | %d | %d |' % (name, lo, hi, c['n'], c['above'], c['in'], c['under'], c['deep'], c['off'], c['on'], c['tone'], surf))
