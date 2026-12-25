#!/usr/bin/env python3
"""Spike 7 part 4: the pool's motion during a pour, by windows of ticks (the P4D lines of spk_stage4.gd).

usage: p4_pour.py name=log [name=log ...] [--windows lo-hi,lo-hi,...]
A row a log and a window: the mean over the window's ticks of the loud pairs (horizontal, vertical), of the sum of
|momentum| on x and on y (millions), of the live particles and of the levelling open in every pair (cells).
"""
import sys, re, os
wins = [(20, 60), (60, 100), (100, 120), (120, 160), (160, 184), (184, 200), (200, 230), (230, 280)]
args = []
for a in sys.argv[1:]:
    if a.startswith('--windows'):
        continue
    args.append(a)
if '--windows' in sys.argv:
    wins = [tuple(int(v) for v in w.split('-')) for w in sys.argv[sys.argv.index('--windows') + 1].split(',')]
    args = [a for a in args if '=' in a]
print('| arm | ticks | states | loud h | loud v | absmom x (M) | absmom y (M) | live | open h (cells) | open v (cells) |')
print('| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |')
for a in args:
    name, path = a.split('=', 1)
    if os.path.getsize(path) > 200 * 1048576:
        sys.exit('refused: over 200 MB')
    rows = {}
    for line in open(path, errors='replace'):
        if line.startswith('P4D '):
            p = [x.strip() for x in line.split('|')]
            n = lambda s: [int(x) for x in re.findall(r'-?\d+', s)]
            rows[int(p[1].split()[1])] = (n(p[2]), n(p[3]), n(p[4]), n(p[5]))
    for lo, hi in wins:
        tt = [t for t in rows if lo <= t < hi]
        if not tt:
            continue
        m = lambda f: sum(f(rows[t]) for t in tt) / len(tt)
        print('| %s | %d to %d | %d | %.0f | %.0f | %.2f | %.2f | %.0f | %.1f | %.1f |' % (name, lo, hi - 1, len(tt), m(lambda r: r[0][1]), m(lambda r: r[1][1]),
              m(lambda r: r[2][0]) / 1e6, m(lambda r: r[2][1]) / 1e6, m(lambda r: r[3][0]), m(lambda r: r[0][3]) / 1048576, m(lambda r: r[1][3]) / 1048576))
