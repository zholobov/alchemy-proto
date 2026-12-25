#!/usr/bin/env python3
"""Spike 7: the brief's E (physical sense), from the course lines alone.

usage: escenes.py <logs arm 1> [<logs arm 2> ...]

E1 b:column: the greatest offset of the water's centre of mass from the box's centre
   (x = 8.5 cells), in cells, over the run; the halves' amounts at the end (x < 8 against
   x > 8; the centre column 8 in neither), and their difference in q.
E2 b:sink:*, b:rise:*, b:fall:*, b:sinkrow:*, b:riserow:*: the moving liquid's centre of
   mass, and the first tick from which it stays within half a cell of where it ends ("there");
   the free fall (b:fall) beside the sinking.
E3 b:dam:*: the front (the rightmost drawn column) at ticks 1 to 12, 15, 20, 30, and the
   drawn-still tick (the time to level).
E4 the dams' drawn-still and motion-0 ticks, ordered, against the data's viscosity order.
E5 w:second:*: the drawn changes after the second pour starts (tick 130: it wakes), and
   verdict.py's end checks; times from the second stop (160).
E6 w:three, E7 w:idle: verdict.py's end checks and stillness (flicker after the quiet).
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import verdict as V


def com(sc, t, name):
    for sub, (a, sx, sy) in t['subs'].items():
        if V.liquid_of(sc, sub)[0] == name and a > 0:
            return sx / a / V.POS_CELL, sy / a / V.POS_CELL
    return None


def main(argv):
    arms = [(os.path.basename(d.rstrip('/')), V.parse_dir(d)) for d in argv[1:]]
    print('## E1: the symmetric column (b:column)\n')
    print('| arm | greatest offset of the centre of mass, cells | at tick | left half at the end, q | right half, q | difference, q | drawn cells unlike their mirror at the end | ticks with any |')
    print('| --- | --- | --- | --- | --- | --- | --- | --- |')
    for name, S in arms:
        sc = S.get('b:column')
        if not sc:
            continue
        best = (0, 0)
        for t in sc.ticks:
            c = com(sc, t, 'Water')
            if c and abs(c[0] - 8.5) > best[0]:
                best = (abs(c[0] - 8.5), t['t'])
        left = sum(f for i, (f, n) in sc.end_cells.items() if i % sc.w < 8)
        right = sum(f for i, (f, n) in sc.end_cells.items() if i % sc.w > 8)
        def unlike(g):
            return sum(1 for i, c in enumerate(g) if c != g[(i // sc.w) * sc.w + sc.w - 1 - i % sc.w])
        ticks_any = sum(1 for t in sc.ticks if unlike(t['g']) > 0)
        print('| %s | %.4f | %d | %d | %d | %d | %d | %d |' % (name, best[0], best[1], left, right, left - right, unlike(sc.ticks[-1]['g']), ticks_any))
    print('\n## E2: sinking, rising and the free fall\n')
    print('| scene | arm | liquid | centre y at 0 | at the end | there from tick | at ticks 5, 10, 20, 40 |')
    print('| --- | --- | --- | --- | --- | --- | --- |')
    for name, S in arms:
        for n in sorted(S):
            if not any(n.startswith(p) for p in ('b:sink', 'b:rise', 'b:fall')):
                continue
            sc = S[n]
            liq = n.split(':')[2].split('@')[0]
            ys = [(t['t'], com(sc, t, liq)) for t in sc.ticks]
            ys = [(t, c[1]) for t, c in ys if c]
            end = ys[-1][1]
            there = None
            for t, y in reversed(ys):
                if abs(y - end) > 0.5:
                    break
                there = t
            pick = {t: y for t, y in ys}
            print('| %s | %s | %s | %.2f | %.2f | %s | %s |' % (n, name, liq, ys[0][1], end, there,
                  ', '.join('%.2f' % pick[t] if t in pick else '-' for t in (5, 10, 20, 40))))
    print('\n## E3: the dam break: the front (rightmost drawn column) by tick, and the time to level\n')
    ticks = list(range(1, 13)) + [15, 20, 30]
    print('| scene | arm | ' + ' | '.join('t%d' % t for t in ticks) + ' | drawn-still | motion 0 |')
    print('|' + ' --- |' * (len(ticks) + 4))
    e4 = {}
    for name, S in arms:
        for n in sorted(S):
            if not n.startswith('b:dam:'):
                continue
            sc = S[n]
            mirror = n.endswith(':m')
            front = {}
            for t in sc.ticks:
                xs = [i % sc.w for i, c in enumerate(t['g']) if c]
                if xs:
                    front[t['t']] = (sc.w - 1 - min(xs)) if mirror else max(xs)
            tm = V.times(sc)
            print('| %s | %s | ' % (n, name) + ' | '.join(str(front.get(t, '-')) for t in ticks) + ' | %s | %s |' % (V.fmt(tm['still']), V.fmt(tm['motion0'])))
            if not mirror:
                e4.setdefault(name, []).append((n.split(':')[2], tm['still'], tm['motion0']))
    print('\n## E4: the viscosity order (the dams)\n')
    print('| arm | by the data\'s viscosity | by drawn-still | by motion 0 | the drawn-still order agrees |')
    print('| --- | --- | --- | --- | --- |')
    visc = {v[0]: v[2] for v in V.LIQ.values()}
    for name, rows in e4.items():
        byv = sorted(rows, key=lambda r: visc.get(r[0], 9))
        bys = sorted(rows, key=lambda r: (r[1] if r[1] is not None else 10 ** 6))
        bym = sorted(rows, key=lambda r: (r[2] if r[2] is not None else 10 ** 6))
        print('| %s | %s | %s | %s | %s |' % (name, ' < '.join('%s %.2f' % (r[0], visc.get(r[0], 0)) for r in byv),
              ' < '.join('%s %s' % (r[0], V.fmt(r[1])) for r in bys), ' < '.join('%s %s' % (r[0], V.fmt(r[2])) for r in bym),
              'yes' if [r[0] for r in byv] == [r[0] for r in bys] else 'no'))
    print('\n## E5 to E7: the second pours, the three liquids, the long idle\n')
    print('| scene | arm | drawn changes after tick 130 | quiet from | drawn-still | flicker | churn late | order | floating | mottle | steps | stranded | beads | speckle | unsorted q | spread q | books |')
    print('|' + ' --- |' * 17)
    for name, S in arms:
        for n in sorted(S):
            if not n.startswith('w:'):
                continue
            sc = S[n]
            ch = V.changes(sc)
            woke = sum(c for t, c in zip([r['t'] for r in sc.ticks], ch) if t > 130)
            st = V.stillness(sc)
            e = V.end_state(sc)
            print('| %s | %s | %d | %s | %s | %d | %d | %d | %d | %d | %d | %d | %d | %d | %d | %d | %d |' % (n, name, woke, V.fmt(st['quiet_from']),
                  st['still_from'], st['flicker'], st['churn_late'], e['order'], e['floating'], e['mottle'], e['steps'], e['stranded'], e['beads'],
                  e['speckle'], e['unsorted_q'], e['spread_q'], e['books']))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
