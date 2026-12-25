#!/usr/bin/env python3
"""Spike 7 part 4: one runner scene (a bowl, a film, a dam) under several arms, side by side.

usage: p4_bowl.py <scene> <name>=<log> [<name>=<log> ...] [--stage] [--demand]

From each log's CRS lines (the course, a line a tick): the stop (the RUN96 bowl line's, 0 for a
laid scene), the particles moving at the stop and 12, 20, 32, 48, 64 ticks after it, motion 0
from (the first tick from which no particle moves to the run's end), the drawn cells that change
in windows of 30 ticks after the stop, the last tick with a drawn change, and the end's spread
and live count (the CRSR line). A log that is still being written (.part) is read as far as it
goes and marked.
--demand: the P4D lines (spk_stage4.gd) at the same ticks: loud pairs, the levelling asked and
          the levelling the state is from (all), by axis.
--stage:  the P4S lines: the two laws on one state, summed over windows of ticks.
No log over 200 MB is read.
"""
import sys, os, re


def decode(g):
    out = []
    for run in g.split(','):
        v, n = run.split('*')
        out.extend([int(v)] * int(n))
    return out


def read(path):
    if os.path.getsize(path) > 200 * 1048576:
        print('refused (over 200 MB): %s' % path)
        sys.exit(3)
    d = {'crs': {}, 'p4d': {}, 'p4s': {}, 'stop': 0, 'end': None, 'part': path.endswith('.part')}
    for line in open(path, errors='replace'):
        if line.startswith('CRS '):
            f = [x.strip() for x in line.split('|')]
            t = int(f[1].split()[1])
            rec = {}
            for x in f[2:]:
                k, _, v = x.partition(' ')
                rec[k] = v
            d['crs'][t] = rec
        elif line.startswith('RUN96 bowl'):
            m = re.search(r'pour until tick (\d+)', line)
            d['stop'] = int(m.group(1))
        elif line.startswith('P4D '):
            f = [x.strip() for x in line.split('|')]
            d['p4d'][int(f[1].split()[1])] = f[2:]
        elif line.startswith('P4S '):
            f = [x.strip() for x in line.split('|')]
            d['p4s'].setdefault(int(f[1].split()[1]), {})[f[2]] = f[3:]
        elif line.startswith('CRSR '):
            d['end'] = line.strip()
    return d


def nums(s):
    return [int(x) for x in re.findall(r'-?\d+', s)]


def main():
    scene = sys.argv[1]
    arms = [a.split('=', 1) for a in sys.argv[2:] if '=' in a]
    data = [(n, read(p)) for n, p in arms]
    print('## %s' % scene)
    print()
    print('| arm | stop | ticks run | moving at the stop, +12, +20, +32, +48, +64 | motion 0 from (after the stop) | drawn changes, +1 to +30, +31 to +60, +61 to +90, +91 on | last drawn change (after the stop) | end spread q | live at the end |')
    print('| --- | --- | --- | --- | --- | --- | --- | --- | --- |')
    for name, d in data:
        ts = sorted(d['crs'])
        stop = d['stop']
        last = ts[-1]
        mv = [d['crs'][stop + k]['nonzero'] if stop + k in d['crs'] else '-' for k in (0, 12, 20, 32, 48, 64)]
        m0 = None
        for t in reversed(ts):
            if int(d['crs'][t]['nonzero']) != 0:
                m0 = t + 1
                break
        m0s = 'never (to %d)' % (last - stop) if m0 is None or m0 > last else str(m0 - stop)
        if m0 is None:
            m0s = '0'
        wins = [0, 0, 0, 0]
        lastch = None
        prev = None
        for t in ts:
            g = decode(d['crs'][t]['g'])
            if prev is not None and t > stop:
                ch = sum(1 for a, b in zip(prev, g) if a != b)
                if ch:
                    lastch = t
                    k = min(3, (t - stop - 1) // 30)
                    wins[k] += ch
            prev = g
        spread = live = '-'
        if d['end']:
            m = re.search(r'spread (\d+)', d['end'])
            spread = m.group(1)
            live = re.search(r'live (\d+)', d['end']).group(1)
        print('| %s%s | %d | %d | %s | %s | %s | %s | %s | %s |' % (name, ' (running)' if d['part'] else '', stop, last, ', '.join(mv), m0s,
              ', '.join(str(w) for w in wins), '-' if lastch is None else str(lastch - stop), spread, live))
    if '--demand' in sys.argv:
        print()
        print('The levelling the state asks for (P4D; loud pairs h and v, asked h and v in cells, all h and v in cells, |momentum| x and y, live, particles over half a cell):')
        print()
        print('| arm | tick | loud h | loud v | asked h | asked v | all h | all v | absmom x | absmom y | live | big |')
        print('| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |')
        for name, d in data:
            stop = d['stop']
            for k in (-40, -20, -4, 0, 4, 8, 12, 20, 32, 48, 64, 96):
                t = stop + k
                if t not in d['p4d']:
                    continue
                f = d['p4d'][t]
                h, v, mom, live, big = nums(f[0]), nums(f[1]), nums(f[2]), nums(f[3]), nums(f[4])
                print('| %s | %+d | %d | %d | %.2f | %.2f | %.2f | %.2f | %d | %d | %d | %d |' % (name, k, h[1], v[1], h[2] / 1048576, v[2] / 1048576,
                      h[3] / 1048576, v[3] / 1048576, mom[0], mom[1], live[0], big[0]))
    if '--stage' in sys.argv:
        print()
        print('The two laws on one state (P4S), sums over the listed ticks of each window (ticks from the stop). moved: the amount that changed cell, in cells; crossed: particles that changed cell (h, v); left: the levelling still asked after the stage (asked h + v) and the levelling the result is from (all h + v), in cells; absmom: the sum of |momentum| after the stage.')
        print()
        print('| arm (whose states) | window | states | law | moved | crossed h | crossed v | shared | asked left | all left | absmom x | absmom y | loud h after | loud v after |')
        print('| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |')
        for name, d in data:
            stop = d['stop']
            for lo, hi in ((-1000, -41), (-40, 0), (1, 20), (21, 60), (61, 1000)):
                tt = [t for t in sorted(d['p4s']) if lo <= t - stop <= hi and 'tree' in d['p4s'][t] and 'flat' in d['p4s'][t]]
                if not tt:
                    continue
                for law in ('before', 'tree', 'flat', 'flat2'):
                    if any(law not in d['p4s'][t] for t in tt):
                        continue
                    acc = [0] * 10
                    for t in tt:
                        f = d['p4s'][t][law]
                        if law == 'before':
                            h, v, mom = nums(f[0]), nums(f[1]), nums(f[2])
                            vals = [0, 0, 0, 0, h[2] + v[2], h[3] + v[3], mom[0], mom[1], h[1], v[1]]
                        else:
                            mvd, cr, sh = nums(f[0])[0], nums(f[1]), nums(f[2])[0]
                            h, v, mom = nums(f[3]), nums(f[4]), nums(f[5])
                            vals = [mvd, cr[0], cr[1], sh, h[2] + v[2], h[3] + v[3], mom[0], mom[1], h[1], v[1]]
                        acc = [a + b for a, b in zip(acc, vals)]
                    print('| %s | %+d to %+d | %d | %s | %.2f | %d | %d | %d | %.2f | %.2f | %d | %d | %d | %d |' % (name, max(lo, min(tt) - stop), min(hi, max(tt) - stop),
                          len(tt), law, acc[0] / 1048576, acc[1], acc[2], acc[3], acc[4] / 1048576, acc[5] / 1048576, acc[6], acc[7], acc[8], acc[9]))


main()
