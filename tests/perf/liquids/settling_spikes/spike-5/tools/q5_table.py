#!/usr/bin/env python3
"""Spike 5, part 2, question 5: the particle counts tick by tick.
usage: q5_table.py <scene> name=log [name=log ...]
Reads the probe's CNT lines (a line a tick under SPK_COUNT: the live
particles after the tick's boundary, and since the tick before the size
rule's mends, merges and divisions and the givers a share emptied) and
its CNTEND line, and prints for each arm the running sums every tenth
tick and the totals."""
import re
import sys

scene = sys.argv[1]
arms = []
for a in sys.argv[2:]:
    name, path = a.split('=', 1)
    rows = {}
    end = ''
    for line in open(path, errors='replace'):
        if line.startswith('CNT %s tick ' % scene):
            m = re.search(r'tick (\d+) \| live (\d+) \| mends (\d+) merges (\d+) divisions (\d+) \| givers emptied (\d+)', line)
            rows[int(m.group(1))] = [int(m.group(k)) for k in range(2, 7)]
        elif line.startswith('CNTEND %s |' % scene):
            end = line.split(' | ', 1)[1].strip()
    arms.append((name, rows, end))
last = max(max(r) for _, r, _ in arms if r)
print('| tick | ' + ' | '.join('%s: live; mends, merges, divisions, givers emptied so far' % n for n, _, _ in arms) + ' |')
print('| --- |' + ' --- |' * len(arms))
sums = [[0, 0, 0, 0] for _ in arms]
for t in range(0, last + 1):
    cells = []
    for k, (_, rows, _) in enumerate(arms):
        if t in rows:
            for j in range(4):
                sums[k][j] += rows[t][1 + j]
            cells.append('%d; %d, %d, %d, %d' % (rows[t][0], sums[k][0], sums[k][1], sums[k][2], sums[k][3]))
        else:
            cells.append('(run ended)')
    if t % 10 == 0 or t == last:
        print('| %d | %s |' % (t, ' | '.join(cells)))
print()
for name, rows, end in arms:
    print('- %s at the end: %s' % (name, end))
