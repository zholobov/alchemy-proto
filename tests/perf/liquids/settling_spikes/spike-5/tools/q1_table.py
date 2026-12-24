#!/usr/bin/env python3
"""Spike 5, part 2, question 1: the table of the FIX lines.
usage: q1_table.py <logs dir of the Q1 arm> [<part 1's F9 logs dir>]
Reads every FIX line (tests/perf/liquids/settling/spk_fixed.gd prints
one for each scene that came to a held rest) and prints the table of
the scenes whose rest is not a fixed point of the tree's stage, the
counts by set, and, with the second directory, whether each scene's end
hash under the probe equals part 1's (the run is the same arm)."""
import glob
import os
import re
import sys

KINDS = ['none', 'move a to b', 'move b to a', 'swap', 'exchange', 'share', 'exchange share', 'exchange with change']


def set_of(scene, path):
    return os.path.basename(path).split('.')[0].split('__')[0]


def read(d):
    rows = []
    hashes = {}
    for path in sorted(glob.glob(os.path.join(d, '*.log')) + glob.glob(os.path.join(d, '*.log.part'))):
        for line in open(path, errors='replace'):
            if line.startswith('SCENE '):
                name = line.split(' | ')[0][6:].strip()
                m = re.search(r'\| hash (-?\d+)', line)
                r = re.search(r'\| at rest (-?\d+)', line)
                if m:
                    hashes[name] = (m.group(1), r.group(1) if r else '?', set_of(name, path))
            if not line.startswith('FIX ') or 'books failed' in line:
                continue
            name = line.split(' | ')[0][4:].strip()
            g = lambda pat: re.search(pat, line)
            taken = [int(x) for x in g(r"stage alone: taken \d+ \[([^\]]*)\]").group(1).split(',')]
            carried = [int(x) for x in g(r"forced tick \d, taken \[([^\]]*)\]").group(1).split(',')]
            rows.append({
                'scene': name, 'set': set_of(name, path),
                'rest': int(g(r'at rest (-?\d+)').group(1)),
                'sum': int(g(r'stage alone: taken (\d+)').group(1)), 'taken': taken,
                'largest': int(g(r'the largest amount (\d+) q').group(1)),
                'particles': int(g(r'particles changed (\d+)').group(1)),
                'cells': g(r'cells \[([^\]]*)\]').group(1),
                'solver': int(g(r"solver: fixed point (\d)").group(1)),
                'woke': int(g(r'forced tick (\d)').group(1)), 'carried': carried,
                'drawn': int(g(r'drawn changes (\d+)').group(1)),
                'motion': int(g(r'fill motion (\d+) q').group(1)),
                'again': int(g(r'asleep again from \+(-?\d+)').group(1)) if g(r'asleep again from \+(-?\d+)') else -1,
                'unsorted': int(g(r'at the end: unsorted (\d+) q').group(1)),
                'spread': int(g(r'spread (\d+) q, over').group(1)),
                'over': int(g(r'over (\d+), holes').group(1)),
                'pit': int(g(r'pit (-?\d+)').group(1)),
            })
    return rows, hashes


def kinds(v):
    parts = ['%d %s' % (n, KINDS[k]) for k, n in enumerate(v) if n]
    return ', '.join(parts) if parts else 'nothing'


rows, hashes = read(sys.argv[1])
by_set = {}
for r in rows:
    e = by_set.setdefault(r['set'], [0, 0, 0, 0, 0])
    e[0] += 1
    e[1] += 1 if r['sum'] == 0 else 0
    e[2] += 1 if r['solver'] == 1 else 0
    e[3] += 1 if r['drawn'] > 0 else 0
    e[4] = max(e[4], r['largest'])
print('| set | scenes at rest under F9 | fixed points of the tree\'s stage run alone | fixed points of the tree\'s whole solver | scenes with a drawn change in the 60 ticks | the largest amount the tree\'s stage moves in one particle, q |')
print('| --- | --- | --- | --- | --- | --- |')
tot = [0, 0, 0, 0, 0]
for s in by_set:
    e = by_set[s]
    print('| %s | %d | %d | %d | %d | %d |' % (s, e[0], e[1], e[2], e[3], e[4]))
    for k in range(4):
        tot[k] += e[k]
    tot[4] = max(tot[4], e[4])
print('| all | %d | %d | %d | %d | %d |' % tuple(tot))
print()
print('| scene | at rest | the tree\'s stage alone takes | the largest amount of one particle, q | particles changed, in cells | the tree\'s solver: fixed point | carried 60 ticks under the tree: taken | drawn changes | the greatest fill change of a cell, q | asleep again from | at the end: unsorted q, spread q, over |')
print('| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |')
for r in rows:
    if r['sum'] == 0 and r['solver'] == 1 and r['woke'] == 0:
        continue
    cells = r['cells']
    if cells.count('(') > 6:
        cells = '%d cells' % cells.count('(')
    print('| %s | %d | %s | %d | %d, %s | %d | %s | %d | %d | %s | %d, %d, %d |' % (
        r['scene'], r['rest'], kinds(r['taken']), r['largest'], r['particles'], cells or '-', r['solver'], kinds(r['carried']), r['drawn'], r['motion'],
        ('+%d' % r['again']) if r['again'] >= 0 else 'not within 60', r['unsorted'], r['spread'], r['over']))
if len(sys.argv) > 2:
    _, old = read(sys.argv[2])
    same = [k for k in hashes if k in old and old[k][0] == hashes[k][0]]
    differ = [k for k in hashes if k in old and old[k][0] != hashes[k][0]]
    print()
    print('End hashes of this run against part 1\'s F9: %d scenes compared, %d equal, differing: %s' % (len(same) + len(differ), len(same), ', '.join(differ) or 'none'))
