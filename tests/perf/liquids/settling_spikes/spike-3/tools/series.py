#!/usr/bin/env python3
"""Spike 1's section 7 series from pour logs: moving / top speed at chosen ticks. usage: series.py name=log [name=log ...]"""
import re, sys
TICKS = [10, 30, 60, 65, 70, 75, 80, 90, 100, 150, 200]
cols = []
for a in sys.argv[1:]:
    name, path = a.split('=')
    rows = {}
    rest = None
    for line in open(path, errors='replace'):
        m = re.match(r'T (\d+) live (\d+) moving (\d+) nonzero (\d+) top (\d+) asleep (\w+)', line)
        if m:
            rows[int(m.group(1))] = (int(m.group(2)), int(m.group(3)), int(m.group(5)), m.group(6))
        m = re.match(r'REST asleep from tick (-?\d+)', line)
        if m:
            rest = int(m.group(1))
    cols.append((name, rows, rest))
print('| tick | ' + ' | '.join(c[0] for c in cols) + ' |')
print('| --- |' + ' --- |' * len(cols))
for t in TICKS:
    cells = []
    for name, rows, rest in cols:
        if t in rows:
            live, mov, top, asleep = rows[t]
            cells.append('asleep' if asleep == 'true' else '%d / %s (live %d)' % (mov, ('%dk' % (top // 1000)) if top >= 1000 else str(top), live))
        elif rest is not None and rest >= 0 and t > rest:
            cells.append('asleep from %d' % rest)
        else:
            cells.append('-')
    print('| %d | %s |' % (t, ' | '.join(cells)))
