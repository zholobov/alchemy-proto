#!/usr/bin/env python3
"""Spike 7 part 3 (the controller's added item, a): the course of one scene around its stop, by arm, from the CRS
lines alone: the particles with a velocity other than 0, the live count, the liquid's centre of mass (cells; y grows
down), the momentum sums (1e9), the surface's spread in q and the drawn changes of the tick.

usage: p3_course.py <scene> <first tick> <last tick> <step> <arm>=<logs dir> <arm>=<logs dir>
"""
import os
import sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import verdict as V


def main(argv):
    scene, t0, t1, step = argv[1], int(argv[2]), int(argv[3]), int(argv[4])
    arms = []
    for a in argv[5:]:
        name, _, d = a.partition('=')
        arms.append((name, V.parse_dir(d)[scene]))
    print('| tick | ' + ' | '.join('%s: moving of live; centre x, y; momentum x, y; spread q; drawn changes' % n for n, _ in arms) + ' |')
    print('|' + ' --- |' * (len(arms) + 1))
    ch = {n: V.changes(sc) for n, sc in arms}
    for t in range(t0, t1 + 1, step):
        cells = []
        for n, sc in arms:
            k = [i for i, x in enumerate(sc.ticks) if x['t'] == t]
            if not k:
                cells.append('-')
                continue
            x = sc.ticks[k[0]]
            am = sum(v[0] for v in x['subs'].values())
            sx = sum(v[1] for v in x['subs'].values())
            sy = sum(v[2] for v in x['subs'].values())
            cells.append('%d of %d; %.3f, %.3f; %.1f, %.1f; %d; %d' % (x['nonzero'], x['live'], sx / am / V.POS_CELL if am else 0,
                         sy / am / V.POS_CELL if am else 0, x['px'] / 1e9, x['py'] / 1e9, x['spread'], ch[n][k[0]]))
        print('| %d%s | %s |' % (t, ' (the stop)' if t == V.stop_of(arms[0][1]) else '', ' | '.join(cells)))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
