#!/usr/bin/env python3
"""Spike 7 part 4: the end state's fills along the highest rows that hold liquid, from a log's CRSE line.

usage: p4_toprow.py <log> <scene> [<rows, default 2>]
Prints, for the highest <rows> rows that hold liquid: the fill of each cell in q (a "." for an empty cell),
the cells at or over the drawn threshold (65 536 q), the largest step between neighbouring columns.
"""
import sys
path, scene = sys.argv[1], sys.argv[2]
nrows = int(sys.argv[3]) if len(sys.argv) > 3 else 2
w = 0
for line in open(path, errors='replace'):
    if line.startswith('CRSH ' + scene + ' '):
        w = int(line.split('|')[1].split()[1])
    elif line.startswith('CRSE ' + scene + ' '):
        cells = {}
        for c in line.split('|')[1].split()[1:]:
            i, f, _ = c.split(':')
            cells[int(i)] = int(f)
        ys = sorted(set(i // w for i in cells))
        for y in ys[:nrows]:
            row = [cells.get(y * w + x, 0) for x in range(w)]
            xs = [x for x in range(w) if row[x] > 0]
            drawn = sum(1 for v in row if v >= 65536)
            steps = [abs(row[x + 1] - row[x]) for x in range(xs[0], xs[-1])]
            print('%s row %d: columns %d to %d hold liquid, %d cells drawn, largest %d q, least %d q, largest step between neighbours %d q' % (
                scene, y, xs[0], xs[-1], drawn, max(row), min(row[x] for x in xs), max(steps) if steps else 0))
            print('  ' + ' '.join(str(v) if v else '.' for v in row[max(0, xs[0] - 1):xs[-1] + 2]))
