#!/usr/bin/env python3
"""Spike 7 part 4: rows of a scene's drawn picture as text at chosen ticks, from the CRS lines.

usage: p4_text.py <log> <scene> <first row>-<last row> <tick,tick,...>
'#' a cell drawn full, '+' drawn partial (at most 191/255), '.' not drawn. No log over 200 MB is read.
"""
import sys, os
path, scene = sys.argv[1], sys.argv[2]
r0, r1 = [int(v) for v in sys.argv[3].split('-')]
ticks = set(int(v) for v in sys.argv[4].split(','))
if os.path.getsize(path) > 200 * 1048576:
    sys.exit('refused: over 200 MB')
w = 0
for line in open(path, errors='replace'):
    if line.startswith('CRSH ' + scene + ' '):
        w = int(line.split('|')[1].split()[1])
    elif line.startswith('CRS ' + scene + ' '):
        f = [x.strip() for x in line.split('|')]
        t = int(f[1].split()[1])
        if t in ticks:
            g = []
            for run in f[-1][2:].split(','):
                v, n = run.split('*')
                g.extend([int(v)] * int(n))
            print('t %d (%s)' % (t, ' | '.join(f[2:9])))
            for y in range(r0, r1 + 1):
                print('  %2d %s' % (y, ''.join('.' if v == 0 else '+' if v % 2 else '#' for v in g[y * w:(y + 1) * w])))
