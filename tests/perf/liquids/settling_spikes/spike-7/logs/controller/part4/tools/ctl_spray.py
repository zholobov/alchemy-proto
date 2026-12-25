#!/usr/bin/env python3
"""controller, 2026-12-25: spray over a poured pool (ctl_air.py read the stream itself as air once the pale top
row passed half the width; this one does not).
usage: ctl_spray.py <tools dir> name=dir:scene ...
The stream's column is the commonest column of the drawn cells in the grid's upper rows (above the first row that is
ever drawn over 30 cells) over the whole run. A tick's surface is its highest row drawn over 30 cells or more.
A spray cell is a drawn cell two rows or more above the surface and three columns or more from the stream's column.
A burst is a run of ticks, each with three spray cells or more (a gap of one tick allowed).
Printed a run: spray cell-ticks, ticks with any, and each burst: its ticks, the most cells in a tick, the highest
reach over the surface in cells, the columns it spans."""
import sys

sys.path.insert(0, sys.argv[1])
import verdict  # noqa: E402


def main(argv):
    print('| run | stop | spray cell-ticks | ticks with any | bursts (ticks first-last: most cells, reach in cells, columns) |')
    print('| --- | --- | --- | --- | --- |')
    for arg in argv:
        name, _, rest = arg.partition('=')
        cut = rest.find(':', rest.rfind('/'))
        d, scene = rest[:cut], rest[cut + 1:]
        sc = verdict.parse_dir(d)[scene]
        w, h = sc.w, sc.h
        stop = verdict.stop_of(sc)
        rows_of = []
        for t in sc.ticks:
            g = t['g']
            rows_of.append([sum(1 for x in range(w) if g[y * w + x]) for y in range(h)])
        first_wide = min((y for rows in rows_of for y in range(h) if rows[y] >= 30), default=h)
        cols = {}
        for t in sc.ticks:
            g = t['g']
            for y in range(0, max(0, first_wide - 4)):
                for x in range(w):
                    if g[y * w + x]:
                        cols[x] = cols.get(x, 0) + 1
        x0 = max(cols, key=cols.get) if cols else w // 2
        per = []
        for t, rows in zip(sc.ticks, rows_of):
            g = t['g']
            surf = next((y for y in range(h) if rows[y] >= 30), h)
            cells = [(x, y) for y in range(0, max(0, surf - 1)) for x in range(w) if g[y * w + x] and abs(x - x0) >= 3]
            per.append((t['t'], len(cells), (surf - min(y for x, y in cells)) if cells else 0,
                        (min(x for x, y in cells), max(x for x, y in cells)) if cells else None))
        bursts = []
        cur = None
        gap = 0
        for tt, n, reach, span in per:
            if n >= 3:
                if cur is None:
                    cur = [tt, tt, n, reach, span[0], span[1]]
                else:
                    cur[1] = tt
                    cur[2] = max(cur[2], n)
                    cur[3] = max(cur[3], reach)
                    cur[4] = min(cur[4], span[0])
                    cur[5] = max(cur[5], span[1])
                gap = 0
            elif cur is not None:
                gap += 1
                if gap > 1:
                    bursts.append(cur)
                    cur = None
        if cur is not None:
            bursts.append(cur)
        print('| %s | %d | %d | %d | %s |' % (
            name, stop, sum(n for _, n, _, _ in per), sum(1 for _, n, _, _ in per if n),
            '; '.join('%d-%d: %d, %d, %d-%d' % tuple(b) for b in bursts) or 'none'))


if __name__ == '__main__':
    main(sys.argv[2:])
