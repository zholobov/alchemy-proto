#!/usr/bin/env python3
"""controller, 2026-12-25: what is drawn inside a poured pool besides full cells of its liquid.
usage: ctl_plume.py <tools dir> name=dir:scene ...
A tick: "inner pale" = a drawn cell in its partial tone under the pool's top row (the highest row drawn over more than
half the grid's width at that tick) with a drawn cell directly over it and one directly under it (a pale cell inside the
body: not on the surface, not the stream in the air); "other" = a drawn cell of another dominant than the run's main one;
"gap" = a cell not drawn, not wall, with drawn cells over it, under it, left and right (a hole in the body).
Printed a run: the codes met (code = 2 * palette index + 1 for the partial tone), and for the pour (tick 13 to the
stop) and for after the stop: cell-ticks, ticks with any, the most in a tick (and its tick)."""
import sys

sys.path.insert(0, sys.argv[1])
import verdict  # noqa: E402


def measures(sc, g, main):
    w = sc.w
    pale = other = gap = 0
    n = len(g)
    top = next((y for y in range(sc.h) if sum(1 for x in range(w) if g[y * w + x]) > w // 2), sc.h)
    for i, c in enumerate(g):
        up = g[i - w] if i >= w else 0
        dn = g[i + w] if i + w < n else 0
        if c:
            if c // 2 != main:
                other += 1
            elif c % 2 == 1 and up and dn and i // w > top:
                pale += 1
        elif not verdict.solid(sc, i):
            x = i % w
            lf = g[i - 1] if x > 0 else 0
            rt = g[i + 1] if x < w - 1 else 0
            if up and dn and lf and rt:
                gap += 1
    return pale, other, gap


def main(argv):
    print('| run | codes met | pour: inner pale (cell-ticks; ticks; most at) | pour: other dominant | pour: gaps | after the stop: inner pale | after: other dominant | after: gaps | last tick with any of the three |')
    print('| --- | --- | --- | --- | --- | --- | --- | --- | --- |')
    for arg in argv:
        name, _, rest = arg.partition('=')
        cut = rest.find(':', rest.rfind('/'))
        d, scene = rest[:cut], rest[cut + 1:]
        sc = verdict.parse_dir(d)[scene]
        stop = verdict.stop_of(sc)
        codes = {}
        for t in sc.ticks:
            for c in t['g']:
                if c:
                    codes[c] = codes.get(c, 0) + 1
        main_sub = max(codes, key=codes.get) // 2
        acc = {'pour': [[0, 0, (0, -1)] for _ in range(3)], 'after': [[0, 0, (0, -1)] for _ in range(3)]}
        last_any = -1
        for t in sc.ticks:
            if t['t'] < 13:
                continue
            m = measures(sc, t['g'], main_sub)
            key = 'pour' if t['t'] <= stop else 'after'
            for k in range(3):
                a = acc[key][k]
                a[0] += m[k]
                if m[k]:
                    a[1] += 1
                if m[k] > a[2][0]:
                    a[2] = (m[k], t['t'])
            if any(m):
                last_any = t['t']
        cell = lambda a: '%d; %d; %d at %d' % (a[0], a[1], a[2][0], a[2][1])
        print('| %s | %s | %s | %s | %s | %s | %s | %s | %s |' % (
            name, ' '.join('%d:%d' % (c, n) for c, n in sorted(codes.items())),
            cell(acc['pour'][0]), cell(acc['pour'][1]), cell(acc['pour'][2]),
            cell(acc['after'][0]), cell(acc['after'][1]), cell(acc['after'][2]),
            ('+%d' % (last_any - stop)) if last_any > stop else str(last_any)))


if __name__ == '__main__':
    main(sys.argv[2:])
