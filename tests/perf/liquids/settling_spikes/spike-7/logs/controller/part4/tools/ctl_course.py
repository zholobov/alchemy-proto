#!/usr/bin/env python3
"""Controller's check after spike 7 part 4 (2026-12-25): the end-state measures of tools/verdict.py
(the ones read from a tick's drawn grid alone) at EVERY tick of a scene, an arm a column, so that a
scene whose run ends while it still moves (deep:Water: 60 ticks, 1500 to 2300 particles moving at the
end in every arm) is not judged on its last tick's snapshot alone.

usage: ctl_course.py <scene> <from tick> <name>=<logs dir> [...]

A tick's measures: stranded (drawn cells in a component of fewer than 4), steps (neighbouring columns
of the main pool whose top rows differ), floating (a drawn cell over an open undrawn cell), inside
(an undrawn open cell with a drawn cell somewhere above it in its column and drawn cells on both
sides in its row: a hole or a bubble in the body), the drawn cells less the amount in cells.
Printed: the mean of each over the ticks from <from tick> to the end, the ticks with any, the worst.
"""
import os
import sys
sys.dont_write_bytecode = True
S7 = '/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling_spikes/spike-7/tools'
sys.path.insert(0, S7)
import verdict as V


def inside(sc, g):
    n = 0
    w = sc.w
    for i, c in enumerate(g):
        if c != 0 or V.solid(sc, i):
            continue
        x, y = i % w, i // w
        above = any(g[yy * w + x] != 0 for yy in range(0, y))
        if not above:
            continue
        left = any(g[y * w + xx] != 0 for xx in range(0, x))
        right = any(g[y * w + xx] != 0 for xx in range(x + 1, w))
        if left and right:
            n += 1
    return n


def measures(sc, t):
    g = t['g']
    comps = V.components(sc, g)
    main = max(comps, key=len) if comps else []
    stranded = sum(len(c) for c in comps if len(c) < 4)
    _, steps = V.surface(sc, g, main)
    amount = sum(a for a, _, _ in t['subs'].values())
    drawn = sum(1 for c in g if c)
    return {'stranded': stranded, 'steps': steps, 'floating': len(V.floating(sc, g)), 'inside': inside(sc, g),
            'drawn-amount': round(drawn - amount / V.ONE, 2)}


def main(argv):
    scene, t0 = argv[0], int(argv[1])
    keys = ['stranded', 'steps', 'floating', 'inside', 'drawn-amount']
    print('scene %s, ticks from %d to each run\'s end' % (scene, t0))
    print('| arm | ticks | ' + ' | '.join('%s: mean, ticks with any, worst' % k for k in keys) + ' | at the last tick |')
    print('| --- | --- | ' + ' | '.join('---' for _ in keys) + ' | --- |')
    for a in argv[2:]:
        name, d = a.split('=', 1)
        sc = None
        for dd in d.split('+'):
            scs = V.parse_dir(dd)
            if scene in scs:
                sc = scs[scene]
                break
        if sc is None:
            print('| %s | no such scene | | | | | | |' % name)
            continue
        rows = [measures(sc, t) for t in sc.ticks if t['t'] >= t0]
        cells = []
        for k in keys:
            vals = [r[k] for r in rows]
            if k == 'drawn-amount':
                cells.append('%+.2f, -, %+.2f' % (sum(vals) / len(vals), max(vals, key=abs)))
            else:
                cells.append('%.2f, %d, %d' % (sum(vals) / len(vals), sum(1 for v in vals if v), max(vals)))
        last = rows[-1]
        print('| %s | %d | %s | %s |' % (name, len(rows), ' | '.join(cells),
                                        ', '.join('%s %s' % (k, last[k]) for k in keys)))


if __name__ == '__main__':
    main(sys.argv[1:])
