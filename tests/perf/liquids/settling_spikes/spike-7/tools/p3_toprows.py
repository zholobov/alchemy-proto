#!/usr/bin/env python3
"""Spike 7 part 3 (the controller's added item, b): the top rows of a scene's end state, a cell's fill by column
(the CRSE line), with the step from each column to the next: to see whether a surface that is not flat is a slope
whose every step is inside the level transfer's dead band (a transfer of half the step under SHARE_MIN_Q = 1 024 q:
a step under 2 048 q passes nothing).

usage: p3_toprows.py <scene> <rows from the top, default 2> <arm>=<logs dir> ...
"""
import os
import sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import verdict as V

BAND = 2 * 1024


def main(argv):
    scene = argv[1]
    nrows = int(argv[2])
    for a in argv[3:]:
        name, _, d = a.partition('=')
        sc = V.parse_dir(d).get(scene)
        if sc is None:
            print('%s: no scene %s' % (name, scene))
            continue
        w = sc.w
        g = sc.ticks[-1]['g']
        rows = {}
        for i, (fl, cnt) in sc.end_cells.items():
            rows.setdefault(i // w, {})[i % w] = fl
        ys = sorted(rows)
        print('## %s, %s: %d by %d, liquid in rows %d to %d, live %d at the end' % (name, scene, sc.w, sc.h, ys[0], ys[-1], sc.ticks[-1]['live']))
        for y in ys[:nrows]:
            r = rows[y]
            xs = sorted(r)
            steps = [abs(r[x + 1] - r[x]) for x in xs if x + 1 in r]
            drawn = [x for x in xs if g[y * w + x]]
            small = sum(1 for s in steps if s < BAND)
            print('row %d: %d cells holding liquid (columns %d to %d), %d of them drawn%s; fill least %d q, most %d q' % (
                y, len(xs), xs[0], xs[-1], len(drawn), (' (columns %d to %d)' % (drawn[0], drawn[-1])) if drawn else '', min(r.values()), max(r.values())))
            if steps:
                st = sorted(steps)
                print('  steps between neighbouring columns: %d, of them under the dead band\'s %d q: %d; median %d q, greatest %d q' % (
                    len(steps), BAND, small, st[len(st) // 2], st[-1]))
            runs = []
            cur = None
            for x in xs:
                if x + 1 in r and 0 < abs(r[x + 1] - r[x]) < BAND:
                    sgn = 1 if r[x + 1] > r[x] else -1
                    if cur and cur[2] == sgn and cur[1] == x:
                        cur[1] = x + 1
                    else:
                        cur = [x, x + 1, sgn]
                        runs.append(cur)
                else:
                    cur = None
            long_runs = [c for c in runs if c[1] - c[0] >= 8]
            for c in long_runs:
                print('  a slope of one sign, every step under the dead band: columns %d to %d (%d columns), from %d q to %d q (%d q a column)' % (
                    c[0], c[1], c[1] - c[0], r[c[0]], r[c[1]], abs(r[c[1]] - r[c[0]]) // (c[1] - c[0])))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
