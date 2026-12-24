#!/usr/bin/env python3
"""Spike 5, part 2, question 3: a scene tick by tick from the probe's CNT
lines (SPK_COUNT): the unsorted amount, the pairs of two classes run in
the tick and the loud ones among them (S5's quiet gate), and the
crossings of two classes so far (the tally's swap, exchange, exchange
share and exchange with change). The unsorted amount is
SettlingMeasure.measure_state's of the twin's state at the tick's end
(the probe's "sorted from" is read from its own per-tick measure and
can differ from this column's first 0 by a tick or two).
usage: q3_ticks.py <scene> <from tick> <to tick> <step> name=log [name=log ...]"""
import re
import sys

scene = sys.argv[1]
lo, hi, step = int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4])
arms = []
for a in sys.argv[5:]:
    name, path = a.split('=', 1)
    rows = {}
    stop = None
    for line in open(path, errors='replace'):
        m = re.match(r'CNT (\S+) tick (\d+) \| live (\d+) \|.*\| pairs of two classes (\d+), loud (\d+) \| unsorted (\d+) q \| taken \[([^\]]*)\]', line)
        if m and m.group(1) == scene:
            t = [int(x) for x in m.group(7).split(',')]
            rows[int(m.group(2))] = (int(m.group(6)), int(m.group(4)), int(m.group(5)), t[3] + t[4] + t[6] + t[7])
        m = re.match(r'SCENE (\S+) \| stop (-?\d+)', line)
        if m and m.group(1) == scene:
            stop = int(m.group(2))
    arms.append((name, rows, stop))
print('| ticks after the stop | ' + ' | '.join('%s (stop %s): unsorted q; pairs of two classes, loud; two-class crossings so far' % (n, s) for n, _, s in arms) + ' |')
print('| --- |' + ' --- |' * len(arms))
for d in range(lo, hi + 1, step):
    cells = []
    for _, rows, stop in arms:
        r = rows.get((stop or 0) + d)
        cells.append('%d; %d, %d; %d' % r if r else '-')
    print('| %+d | %s |' % (d, ' | '.join(cells)))
print()
for name, rows, stop in arms:
    after = [t for t in rows if t >= stop]
    quiet = min([t for t in after if all(rows[u][2] == 0 for u in after if u >= t)] or [-1])
    print('- %s: no loud pair of two classes from tick %d (+%d) on' % (name, quiet, quiet - stop))
