#!/usr/bin/env python3
"""Digest of c3 logs: one line per scene with the goal's criteria. usage: digest.py log [log...] [--table]"""
import re, sys, glob

def parse(paths):
    rows = {}
    for p in paths:
        scene = None
        for line in open(p, errors='replace'):
            m = re.match(r'(\S+) \| rest (-?\d+) \(ran (\d+)\) \| moving (\d+) max (\d+) \|', line)
            if m:
                scene = m.group(1)
                rows[scene] = {'scene': scene, 'rest': int(m.group(2)), 'ran': int(m.group(3)), 'moving': int(m.group(4)), 'maxv': int(m.group(5)),
                               'books16': int(re.search(r'books bad (\d+)', line).group(1))}
                continue
            m = re.match(r'  GOAL live (\d+) p (\d+)\.\.(\d+) \| worst fill ([\d.]+) \(most over one cell: ([\d.]+) of.*?\), cells over a cell and a particle (\d+) \| holes (\d+), cells a particle above would fit (\d+) \| layer row (-?\d+) of (\d+) cells: level spread ([\d.]+) p \(top row fills ([\d.]+) to ([\d.]+)\), stray above ([\d.]+) \|(?: surface spread ([\d.]+) p, beads ([\d.]+), depth under the pool.s top in sixteenths (\S*) \|)? unsorted columns (\d+)(?: \(by over a particle (\d+)\))?, mixed cells (\d+) \| profile (\S*) \| stop (\d+) rest (-?\d+) \| settle h (\d+) v (\d+) swaps (\d+) books_bad (\d+)', line)
            if m and scene:
                r = rows[scene]
                (r['live'], r['minp'], r['maxp']) = map(int, m.group(1, 2, 3))
                r['worst'] = float(m.group(4)); r['overp'] = float(m.group(5)); r['over'] = int(m.group(6))
                r['holes'] = int(m.group(7)); r['short'] = int(m.group(8)); r['row'] = int(m.group(9)); r['cells'] = int(m.group(10))
                r['spread'] = float(m.group(11)); r['tmin'] = float(m.group(12)); r['tmax'] = float(m.group(13)); r['stray'] = float(m.group(14))
                r['row_spread'] = r['spread']
                if m.group(15) is not None:
                    r['spread'] = float(m.group(15)); r['beads'] = float(m.group(16)); r['surface'] = m.group(17)
                else:
                    r['beads'] = -1.0; r['surface'] = '?'
                r['unsorted'] = int(m.group(18)); r['unsorted_p'] = int(m.group(19)) if m.group(19) is not None else -1
                r['mixed'] = int(m.group(20)); r['profile'] = m.group(21); r['stop'] = int(m.group(22))
                r['mh'], r['mv'], r['sw'], r['books'] = map(int, m.group(24, 25, 26, 27))
            m = re.match(r'  SIZE live (\d+) least (\d+) largest (\d+) under a 64th (\d+) \| surface spread (\d+) q .*? shares h (\d+) v (\d+) moved (\d+) q dead (\d+) \|(?: exchange shares \d+ \|)? overflow (\d+)(?:.*?worst column (\d+) q)?', line)
            if m and scene:
                r = rows[scene]
                r['least'], r['largest'], r['under64'], r['spread_q'], r['sh_h'], r['sh_v'], r['sh_q'], r['dead'], r['overflow'] = map(int, m.group(2, 3, 4, 5, 6, 7, 8, 9, 10))
                r['unsorted_q'] = int(m.group(11)) if m.group(11) is not None else -1
            m = re.match(r'  FIXED (\S+) (\S+):', line)
            if m and m.group(1) in rows:
                rows[m.group(1)]['fixed'] = m.group(2)
            m = re.match(r'  SERIES (\S+) (.*)', line)
            if m and m.group(1) in rows:
                rows[m.group(1)]['series'] = m.group(2).strip()
    return rows

def verdict(r):
    fails = []
    if 'worst' not in r:
        return ['no goal line']
    if r['rest'] < 0: fails.append('no rest')
    elif r['rest'] - r['stop'] > 50: fails.append('rest late')
    if r['over'] > 0: fails.append('over')
    if r['holes'] > 0: fails.append('hole')
    if r['short'] > 0: fails.append('short')
    if r['spread'] > 1.0: fails.append('not flat')
    if r['unsorted'] > 0: fails.append('unsorted' if r['unsorted_p'] != 0 else 'unsorted within a particle')
    if r['books'] > 0 or r['books16'] > 0: fails.append('books')
    return fails

def klass(scene):
    if scene.startswith('fill'): return 'one-liquid fills'
    if scene.startswith('gen'):
        cells = int(scene.split(':')[2])
        return 'generated pours, 11 cells (full row)' if cells == 11 else 'generated pours, 3 and 6 cells (partial top layer)'
    return "step 1's two-liquid scenes"

if __name__ == '__main__':
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    paths = []
    for a in args: paths += sorted(glob.glob(a))
    rows = parse(paths)
    table = '--table' in sys.argv
    by = {}
    for scene, r in rows.items():
        f = verdict(r)
        k = klass(scene)
        b = by.setdefault(k, {'n': 0, 'rest': 0, 'rest50': 0, 'pass': 0, 'noover': 0, 'flat': 0, 'sorted': 0, 'nohole': 0, 'pass_p': 0, 'sorted_p': 0})
        b['n'] += 1
        if 'worst' in r:
            b['rest'] += r['rest'] >= 0
            b['rest50'] += r['rest'] >= 0 and r['rest'] - r['stop'] <= 50
            b['pass'] += not f
            b['pass_p'] += not [x for x in f if x != 'unsorted within a particle']
            b['sorted_p'] += r['unsorted_p'] == 0
            b['noover'] += r['over'] == 0
            b['flat'] += r['spread'] <= 1.0
            b['sorted'] += r['unsorted'] == 0
            b['nohole'] += r['holes'] == 0 and r['short'] == 0
        if not table and 'worst' in r:
            print("  %-14s rest %4d (+%s) mov %3d max %6d | worst %.3f over %d holes %d short %d | spread %.2fp %7d q | unsorted %d (>p %d, %d q) | settle %d/%d/%d shares %d/%d dead %d | live %d p %d..%d u64 %d | fx %s ov %d | %s" % (
                scene, r['rest'], (r['rest'] - r['stop']) if r['rest'] >= 0 else '-', r['moving'], r['maxv'], r['worst'], r['over'], r['holes'], r['short'],
                r['spread'], r.get('spread_q', -1), r['unsorted'], r['unsorted_p'], r.get('unsorted_q', -1), r['mh'], r['mv'], r['sw'], r.get('sh_h', 0), r.get('sh_v', 0), r.get('dead', 0),
                r['live'], r.get('least', r['minp']), r.get('largest', r['maxp']), r.get('under64', -1), r.get('fixed', '-'), r.get('overflow', 0), 'PASS' if not f else ', '.join(f)))
        elif not table:
            print("  %-14s (no goal line)" % scene)
    tot = {'n': 0, 'rest': 0, 'rest50': 0, 'pass': 0, 'noover': 0, 'flat': 0, 'sorted': 0, 'nohole': 0, 'pass_p': 0, 'sorted_p': 0}
    for k in sorted(by):
        b = by[k]
        for key in tot: tot[key] += b[key]
        print("  CLASS %-50s n %2d | rest %2d (within 50: %2d) | not over %2d | no hole %2d | flat %2d | sorted %2d (to a particle %2d) | PASS %2d (sorting to a particle: %2d)" % (k, b['n'], b['rest'], b['rest50'], b['noover'], b['nohole'], b['flat'], b['sorted'], b['sorted_p'], b['pass'], b['pass_p']))
    g = [r for r in rows.values() if 'spread_q' in r]
    if g:
        print("  QUANTA unsorted amount of the worst column: none %d, within 1024 q %d, within a 64th of a cell %d, within an eighth %d | largest particle over a quarter cell in %d scenes, least under a 64th in %d | live in all %d" % (
            sum(1 for r in g if r.get('unsorted_q', 0) == 0), sum(1 for r in g if r.get('unsorted_q', 0) <= 1024), sum(1 for r in g if r.get('unsorted_q', 0) <= 16384), sum(1 for r in g if r.get('unsorted_q', 0) <= 131072),
            sum(1 for r in g if r['largest'] > 262144), sum(1 for r in g if r['least'] < 16384), sum(r['live'] for r in g)))
        print("  QUANTA spread at the end: within a 64th of a cell %d, within an eighth %d, within 1024 q %d, within 64 q %d (of %d) | fixed point broken %d | overflow %d | books bad %d" % (
            sum(1 for r in g if r['spread_q'] <= 16384), sum(1 for r in g if r['spread_q'] <= 131072), sum(1 for r in g if r['spread_q'] <= 1024), sum(1 for r in g if r['spread_q'] <= 64), len(g),
            sum(1 for r in g if r.get('fixed', 'ok') != 'ok'), sum(r.get('overflow', 0) for r in g), sum(r['books'] + r['books16'] for r in g)))
    print("  TOTAL %-50s n %2d | rest %2d (within 50: %2d) | not over %2d | no hole %2d | flat %2d | sorted %2d (to a particle %2d) | PASS %2d (sorting to a particle: %2d)" % ('', tot['n'], tot['rest'], tot['rest50'], tot['noover'], tot['nohole'], tot['flat'], tot['sorted'], tot['sorted_p'], tot['pass'], tot['pass_p']))
