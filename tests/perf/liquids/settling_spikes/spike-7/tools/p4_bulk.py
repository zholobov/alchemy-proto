#!/usr/bin/env python3
"""Spike 7 part 4: the room under liquid that is drawn, by windows of ticks, from the CRS lines alone.

usage: p4_bulk.py <scene> <windows lo-hi,lo-hi,...> name=log [name=log ...]
A row an arm and a window, the mean over the window's ticks of: the cells drawn partial (at most 191/255 of a cell)
that lie under a drawn cell (a room in the pool that the eye sees as a paler cell under liquid); the cells not drawn
(under a sixteenth) under a drawn cell, less their count at the arm's last tick (the wall under the pool); the course line's own "over" (cells filled over one cell and their largest
particle) and "holes" (cells under a sixteenth with a full cell above). No log over 200 MB is read.
"""
import sys, os, re


def decode(g):
    out = []
    for run in g.split(','):
        v, n = run.split('*')
        out.extend([int(v)] * int(n))
    return out


scene = sys.argv[1]
wins = [tuple(int(v) for v in w.split('-')) for w in sys.argv[2].split(',')]
print('| arm | ticks | states | partial under a drawn cell | not drawn under a drawn cell | over | holes |')
print('| --- | --- | --- | --- | --- | --- | --- |')
for a in sys.argv[3:]:
    name, path = a.split('=', 1)
    if os.path.getsize(path) > 200 * 1048576:
        sys.exit('refused: over 200 MB')
    w = 0
    rows = {}
    for line in open(path, errors='replace'):
        if line.startswith('CRSH ' + scene + ' '):
            w = int(line.split('|')[1].split()[1])
        elif line.startswith('CRS ' + scene + ' '):
            f = [x.strip() for x in line.split('|')]
            g = decode(f[-1][2:])
            part = sum(1 for i in range(w, len(g)) if g[i] % 2 == 1 and g[i - w] != 0 and g[i] != 0)
            void = sum(1 for i in range(w, len(g)) if g[i] == 0 and g[i - w] != 0)
            rows[int(f[1].split()[1])] = (part, void, int(f[5].split()[1]), int(f[6].split()[1]))
    base = rows[max(rows)][1]   # the wall cells under the pool at the last tick: not rooms
    rows = {t: (r[0], r[1] - base, r[2], r[3]) for t, r in rows.items()}
    for lo, hi in wins:
        tt = [t for t in rows if lo <= t <= hi]
        if not tt:
            continue
        m = lambda k: sum(rows[t][k] for t in tt) / len(tt)
        print('| %s | %d to %d | %d | %.1f | %.1f | %.1f | %.1f |' % (name, lo, hi, len(tt), m(0), m(1), m(2), m(3)))
