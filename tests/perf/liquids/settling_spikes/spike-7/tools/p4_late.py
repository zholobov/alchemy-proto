#!/usr/bin/env python3
"""Spike 7 part 4: the drawn cells that change late in one scene's course.

usage: p4_late.py <log> <scene> <first tick> [<last tick>]

For every tick from <first tick> on: the cells whose drawn code differs from the tick before,
as (x, y) old>new, and per row the count; then the rows' totals. From the CRS lines alone.
No log over 200 MB is read.
"""
import sys, os, collections


def decode(g):
    out = []
    for run in g.split(','):
        v, n = run.split('*')
        out.extend([int(v)] * int(n))
    return out


path, scene, first = sys.argv[1], sys.argv[2], int(sys.argv[3])
last = int(sys.argv[4]) if len(sys.argv) > 4 else 10 ** 9
if os.path.getsize(path) > 200 * 1048576:
    sys.exit('refused: over 200 MB')
w = 0
prev = None
rows = collections.Counter()
cols = collections.Counter()
kinds = collections.Counter()
lines = []
for line in open(path, errors='replace'):
    if line.startswith('CRSH ' + scene + ' '):
        w = int(line.split('|')[1].split()[1])
    elif line.startswith('CRS ' + scene + ' '):
        f = [x.strip() for x in line.split('|')]
        t = int(f[1].split()[1])
        g = decode(f[-1][2:])
        if prev is not None and first <= t <= last:
            ch = [(i % w, i // w, a, b) for i, (a, b) in enumerate(zip(prev, g)) if a != b]
            if ch:
                lines.append('t %d: %s' % (t, ' '.join('(%d,%d) %d>%d' % c for c in ch)))
                for x, y, a, b in ch:
                    rows[y] += 1
                    cols[x] += 1
                    kinds['%d>%d' % (a, b)] += 1
        prev = g
print('%s %s, drawn changes from tick %d: %d ticks hold one, %d cell changes' % (path, scene, first, len(lines), sum(rows.values())))
print('by row: %s' % ', '.join('row %d: %d' % (y, n) for y, n in sorted(rows.items())))
print('by column: %s' % ', '.join('%d: %d' % (x, n) for x, n in sorted(cols.items())))
print('by kind (old>new code; 0 not drawn, 8 full water, 9 partial water): %s' % ', '.join('%s: %d' % kv for kv in sorted(kinds.items())))
for l in lines[:60]:
    print(l)
