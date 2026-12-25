#!/usr/bin/env python3
"""Controller's check (2026-12-25): the drawn cells in the air of a poured bowl, a tick: cells drawn above
the pool's top row (the highest row that is drawn over more than half the bowl's width at that tick) and
not in the stream's columns (the columns drawn in the top third of the air).
usage: ctl_air.py <scene> <name>=<logs dir> [...]"""
import sys
sys.dont_write_bytecode = True
sys.path.insert(0, '/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling_spikes/spike-7/tools')
import verdict as V
scene = sys.argv[1]
for a in sys.argv[2:]:
    name, d = a.split('=', 1)
    sc = V.parse_dir(d)[scene]
    w = sc.w
    tot = 0; worst = (0, -1); ticks_any = 0; series = []
    for t in sc.ticks:
        g = t['g']
        rows = [sum(1 for x in range(w) if g[y * w + x]) for y in range(sc.h)]
        top = next((y for y in range(sc.h) if rows[y] > w // 2), sc.h)
        stream = set()
        for y in range(0, max(1, top // 3)):
            for x in range(w):
                if g[y * w + x]:
                    stream.add(x)
        cols = set()
        for x in stream:
            cols.update((x - 1, x, x + 1))
        n = sum(1 for y in range(0, top - 1) for x in range(w) if g[y * w + x] and x not in cols)
        series.append((t['t'], n))
        tot += n
        if n:
            ticks_any += 1
        if n > worst[0]:
            worst = (n, t['t'])
    print('%s: ticks %d; cell-ticks in the air %d; ticks with any %d; most %d at tick %d' % (name, len(sc.ticks), tot, ticks_any, worst[0], worst[1]))
    print('   by 20 ticks: ' + ', '.join('%d-%d: %d' % (k, k + 19, sum(n for tt, n in series if k <= tt < k + 20)) for k in range(0, series[-1][0] + 1, 20)))
