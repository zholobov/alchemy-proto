#!/usr/bin/env python3
"""Size drift and quanta measures per scene. usage: sizes.py ref=logdir name=logdir [name=logdir ...]   (ref: the live counts to compare with, e.g. V5)"""
import sys, glob, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import digest, table

args = [a.split('=') for a in sys.argv[1:]]
data = {n: digest.parse(sorted(glob.glob(d + '/family_*.log')) + sorted(glob.glob(d + '/extra.log'))) for n, d in args}
ref = args[0][0]
names = [n for n, _ in args[1:]]
print('Summary (family and the eight outside scenes together)')
print('| | ' + ' | '.join(names) + ' |')
print('| --- |' + ' --- |' * len(names))
def row(label, f):
    print('| %s | %s |' % (label, ' | '.join(str(f([r for r in data[n].values() if 'spread_q' in r], n)) for n in names)))
row('scenes measured', lambda g, n: len(g))
row('surface spread at the end within 64 q', lambda g, n: sum(1 for r in g if r['spread_q'] <= 64))
row('within 1024 q', lambda g, n: sum(1 for r in g if r['spread_q'] <= 1024))
row('within a 64th of a cell (16384 q)', lambda g, n: sum(1 for r in g if r['spread_q'] <= 16384))
row('within an eighth of a cell (131072 q)', lambda g, n: sum(1 for r in g if r['spread_q'] <= 131072))
row('largest surface spread, q', lambda g, n: max(r['spread_q'] for r in g))
row('unsorted amount of the worst column: none', lambda g, n: sum(1 for r in g if r.get('unsorted_q', 0) == 0))
row('within 1024 q', lambda g, n: sum(1 for r in g if r.get('unsorted_q', 0) <= 1024))
row('within a 64th of a cell', lambda g, n: sum(1 for r in g if r.get('unsorted_q', 0) <= 16384))
row('within an eighth of a cell', lambda g, n: sum(1 for r in g if r.get('unsorted_q', 0) <= 131072))
row('largest unsorted amount, q', lambda g, n: max(r.get('unsorted_q', 0) for r in g))
row('live particles, all scenes (%s: %d)' % (ref, sum(r['live'] for s, r in data[ref].items() if 'live' in r)), lambda g, n: sum(r['live'] for r in g))
row('least live amount met, q', lambda g, n: min(r['least'] for r in g))
row('largest live amount met, q', lambda g, n: max(r['largest'] for r in g))
row('scenes whose largest particle is over a quarter of a cell', lambda g, n: sum(1 for r in g if r['largest'] > 262144))
row('scenes whose largest particle is over half a cell', lambda g, n: sum(1 for r in g if r['largest'] > 524288))
row('particles under a 64th of a cell, all scenes', lambda g, n: sum(r['under64'] for r in g))
row('scenes holding a particle under a 64th', lambda g, n: sum(1 for r in g if r['under64'] > 0))
row('fixed-point check failed', lambda g, n: sum(1 for r in g if r.get('fixed', 'ok') != 'ok'))
row('evaluations past 2^62', lambda g, n: sum(r.get('overflow', 0) for r in g))
row('books bad (stage or tick)', lambda g, n: sum(r['books'] + r['books16'] for r in g))
if '--scenes' in sys.argv or True:
    last = names[-1]
    print()
    print('Per scene, %s: live (%s) | least..largest q | under a 64th | surface spread q | unsorted amount q | shares h/v' % (last, ref))
    print('| scene | live %s | live %s | least | largest | under a 64th | spread q | unsorted q | shares h / v |' % (ref, last))
    print('| --- | --- | --- | --- | --- | --- | --- | --- | --- |')
    for scene, r in data[last].items():
        if 'spread_q' not in r: continue
        print('| %s | %s | %d | %d | %d | %d | %d | %d | %d / %d |' % (scene, data[ref].get(scene, {}).get('live', '?'), r['live'], r['least'], r['largest'], r['under64'], r['spread_q'], r.get('unsorted_q', -1), r['sh_h'], r['sh_v']))
