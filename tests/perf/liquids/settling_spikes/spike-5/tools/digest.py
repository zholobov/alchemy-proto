#!/usr/bin/env python3
"""Spike 5: tables from the settling probe's logs.

usage: digest.py <name>=<log dir> [<name>=<log dir> ...] [--set=<set>] [--scenes]
Reads every .log (and .log.part) of each directory, takes the SCENE and SPK
lines (the SPK line is spike 5's: still at, flicker, fill motion, steps), and
prints one summary row a set and arm, and with --scenes one row a scene.
A record directory without SPK lines gives '-' in those columns.
"""
import re, sys, os, glob, statistics

def read(d):
    rows = {}
    for path in sorted(glob.glob(os.path.join(d, '*.log')) + glob.glob(os.path.join(d, '*.log.part'))):
        setname = None
        for line in open(path, errors='replace'):
            m = re.match(r'=== settling probe: set (\S+),', line)
            if m:
                setname = m.group(1)
            if line.startswith('SCENE '):
                name = line.split(' | ')[0][6:].strip()
                r = rows.setdefault((setname, name), {})
                def g(pat, cast=int, default=None):
                    mm = re.search(pat, line)
                    return cast(mm.group(1)) if mm else default
                r['stop'] = g(r'\| stop (-?\d+)')
                rest = re.search(r'\| at rest (-?\d+|never|-)', line)
                r['rest'] = int(rest.group(1)) if rest and re.match(r'-?\d+$', rest.group(1)) else -1
                r['sorted_from'] = g(r'sorted from (-?\d+)')
                r['over'] = g(r'\| over (\d+)')
                r['holes'] = g(r'holes (\d+)')
                r['short'] = g(r'short (\d+)')
                r['spread'] = g(r'spread (-?\d+) q')
                r['cols'] = g(r'over (\d+) columns')
                r['unsorted'] = g(r'unsorted (\d+) q')
                r['live'] = g(r'\| live (\d+)')
                r['fixed'] = g(r'fixed point (-?\d+)')
                r['books'] = g(r'\| books (\d+)')
                r['stage_books'] = g(r'stage books (\d+)')
                r['moving'] = g(r'\| moving (\d+)')
                r['nonzero'] = g(r'nonzero (\d+)')
                r['waiting'] = g(r'waiting (\d+)')
                r['valuations'] = g(r'valuations most (\d+)')
                r['hash'] = g(r'\| hash (-?\d+)')
                r['ms'] = g(r'\| (\d+) ms')
            if line.startswith('SPK '):
                name = line.split(' | ')[0][4:].strip()
                r = rows.setdefault((setname, name), {})
                def g(pat):
                    mm = re.search(pat, line)
                    return int(mm.group(1)) if mm else None
                r['first_sleep'] = g(r'first sleep (-?\d+)')
                r['still'] = g(r'still at (-?\d+)')
                r['past'] = g(r'\(\+(-?\d+) past\)')
                r['flicker'] = g(r'\| flicker (\d+)')
                r['flicker_after'] = g(r'flicker after the stop (\d+)')
                r['fill_motion'] = g(r'fill motion (\d+)')
                r['ticks'] = g(r'\| ticks (\d+)')
                r['steps_most'] = g(r'steps most (\d+)')
                r['sum_most'] = g(r'sum most (\d+)')
                r['steps_total'] = g(r'total (\d+) threads')
                r['runs'] = g(r'runs (\d+)')
                r['members'] = g(r'members most (\d+)')
    return rows

def s(v):
    return '-' if v is None else str(v)

def main():
    arms = []
    want = None
    scenes = False
    for a in sys.argv[1:]:
        if a.startswith('--set='):
            want = a[6:]
        elif a == '--scenes':
            scenes = True
        else:
            n, d = a.split('=', 1)
            arms.append((n, read(d)))
    sets = []
    for _, rows in arms:
        for (st, _n) in rows:
            if st not in sets:
                sets.append(st)
    for st in sets:
        if want and st != want:
            continue
        print('\n### set %s\n' % st)
        print('| arm | scenes | at rest | within 50 of the stop | median wait | latest rest (+ticks) | fixed point broken | over | holes | short | unsorted > 0 | spread < 1/16 | spread < 1/64 | books bad | still: median +ticks after the stop | still: latest +ticks | flicker > 0 | fill motion most q | moving at the end | steps most (one thread) | sum most (a substep) |')
        print('|' + ' --- |' * 21)
        for n, rows in arms:
            rs = [r for (stn, _), r in rows.items() if stn == st and 'stop' in r]
            if not rs:
                continue
            rested = [r for r in rs if r['rest'] >= 0]
            waits = sorted(r['rest'] - r['stop'] for r in rested)
            stills = sorted(r['still'] - r['stop'] for r in rs if r.get('still') is not None)
            def cnt(f):
                return sum(1 for r in rs if f(r))
            print('| %s | %d | %d | %d | %s | %s | %d | %d | %d | %d | %d | %d | %d | %d | %s | %s | %s | %s | %d | %s | %s |' % (
                n, len(rs), len(rested), cnt(lambda r: r['rest'] >= 0 and r['rest'] - r['stop'] <= 50),
                s(int(statistics.median(waits)) if waits else None), s(waits[-1] if waits else None),
                cnt(lambda r: r['fixed'] == 0), cnt(lambda r: (r['over'] or 0) > 0), cnt(lambda r: (r['holes'] or 0) > 0),
                cnt(lambda r: (r['short'] or 0) > 0), cnt(lambda r: (r['unsorted'] or 0) > 0),
                cnt(lambda r: r['spread'] is not None and r['spread'] < 65536), cnt(lambda r: r['spread'] is not None and r['spread'] < 16384),
                cnt(lambda r: (r['books'] or 0) > 0 or (r['stage_books'] or 0) > 0),
                s(int(statistics.median(stills)) if stills else None), s(stills[-1] if stills else None),
                s(cnt(lambda r: (r.get('flicker') or 0) > 0) if stills else None),
                s(max((r.get('fill_motion') or 0) for r in rs) if stills else None),
                cnt(lambda r: (r['nonzero'] or 0) > 0),
                s(max((r.get('steps_most') or 0) for r in rs) if stills else None), s(max((r.get('sum_most') or 0) for r in rs) if stills else None)))
        if scenes:
            print('\n| scene | arm | stop | at rest | sorted from | over | holes | short | spread q | unsorted q | live | fixed | books | still at | flicker (last 50) | fill motion q | moving, nonzero | first sleep | ticks run | steps most | sum most |')
            print('|' + ' --- |' * 21)
            names = []
            for _, rows in arms:
                for (stn, nm) in rows:
                    if stn == st and nm not in names:
                        names.append(nm)
            for nm in names:
                for n, rows in arms:
                    r = rows.get((st, nm))
                    if not r or 'stop' not in r:
                        continue
                    print('| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s, %s | %s | %s | %s | %s |' % (
                        nm, n, s(r['stop']), s(r['rest']) if r['rest'] >= 0 else 'never', s(r['sorted_from']), s(r['over']), s(r['holes']), s(r['short']),
                        s(r['spread']), s(r['unsorted']), s(r['live']), s(r['fixed']), s(r['books']), s(r.get('still')), s(r.get('flicker')),
                        s(r.get('fill_motion')), s(r['moving']), s(r['nonzero']), s(r.get('first_sleep')), s(r.get('ticks')), s(r.get('steps_most')), s(r.get('sum_most'))))

main()
