#!/usr/bin/env python3
"""The per-scene table and the summary rows. usage: table.py name=logdir [name=logdir ...]  (logdir holds family_*.log and optionally extra.log)"""
import sys, glob, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import digest

def code(r):
    f = digest.verdict(r)
    if f == ['no goal line']: return '?'
    out = ''
    rest = 'none' if r['rest'] < 0 else str(r['rest'] - r['stop'])
    m = {'no rest': 'R', 'rest late': 'L', 'over': 'O', 'hole': 'S', 'short': 'S', 'not flat': 'F', 'unsorted': 'U', 'unsorted within a particle': 'u', 'books': 'B'}
    for x in f:
        c = m[x]
        if c not in out: out += c
    return rest + ' ' + (out if out else 'ok')

def summary(rows):
    n = len(rows)
    g = [r for r in rows.values() if 'worst' in r]
    rested = [r for r in g if r['rest'] >= 0]
    t = sorted(r['rest'] - r['stop'] for r in rested)
    return {
        'n': n, 'rest': len(rested), 'rest50': sum(1 for r in rested if r['rest'] - r['stop'] <= 50),
        'noover': sum(1 for r in g if r['over'] == 0), 'nohole': sum(1 for r in g if r['holes'] == 0 and r['short'] == 0),
        'flat': sum(1 for r in g if r['spread'] <= 1.0), 'sorted': sum(1 for r in g if r['unsorted'] == 0),
        'sorted_p': sum(1 for r in g if r['unsorted_p'] == 0),
        'pass': sum(1 for r in g if not digest.verdict(r)),
        'pass_p': sum(1 for r in g if not [x for x in digest.verdict(r) if x != 'unsorted within a particle']),
        'times': '%d, %d, %d' % (t[0], t[len(t) // 2], t[-1]) if t else '-',
    }

if __name__ == '__main__':
    names = []
    fam = {}
    ext = {}
    for a in sys.argv[1:]:
        name, d = a.split('=')
        names.append(name)
        fam[name] = digest.parse(sorted(glob.glob(d + '/family_*.log')))
        ext[name] = digest.parse(sorted(glob.glob(d + '/extra.log')))
    keys = [('rest', 'family: at rest, of 58'), ('rest50', 'family: at rest within 50 ticks of the stop'), ('times', 'family: ticks from stop to rest, least, median, most'),
            ('noover', 'family: no cell over a cell and a particle'), ('nohole', 'family: no hole, no cell a particle above would fit'),
            ('flat', 'family: surface flat within a particle'), ('sorted', 'family: heavier under lighter in every column, strictly'),
            ('sorted_p', 'family: the same to within one particle'), ('pass', 'family: every criterion, strict sorting'), ('pass_p', 'family: every criterion, sorting to within a particle')]
    print('| | ' + ' | '.join(names) + ' |')
    print('| --- |' + ' --- |' * len(names))
    S = {n: summary(fam[n]) for n in names}
    for k, label in keys:
        print('| %s | %s |' % (label, ' | '.join(str(S[n][k]) for n in names)))
    E = {n: summary(ext[n]) if ext[n] else None for n in names}
    print('| the eight scenes outside the family: at rest / flat / every criterion | %s |' % ' | '.join(('%d / %d / %d' % (E[n]['rest'], E[n]['flat'], E[n]['pass'])) if E[n] else 'not run' for n in names))
    print()
    print('| class | n | ' + ' | '.join(names) + ' |')
    print('| --- | --- |' + ' --- |' * len(names))
    classes = {}
    for scene in fam[names[0]]:
        classes.setdefault(digest.klass(scene), []).append(scene)
    for k in sorted(classes):
        cells = []
        for n in names:
            sub = {s: fam[n][s] for s in classes[k] if s in fam[n]}
            x = summary(sub)
            cells.append('%d / %d / %d / %d / %d' % (x['rest'], x['rest50'], x['flat'], x['pass'], x['pass_p']))
        print('| %s | %d | %s |' % (k, len(classes[k]), ' | '.join(cells)))
    print()
    print('| scene | stop | ' + ' | '.join(names) + ' |')
    print('| --- | --- |' + ' --- |' * len(names))
    order = list(fam[names[0]].keys())
    def keyf(s):
        p = s.split(':')
        if p[0] == 'fill': return (0, int(p[1].split('/')[0]))
        if p[0] == 'gen': return (2, int(p[1]), int(p[2]), int(p[3]), int(p[4]))
        return (1, s)
    for scene in sorted(order, key=keyf):
        print('| %s | %s | %s |' % (scene, fam[names[0]][scene].get('stop', '?'), ' | '.join(code(fam[n][scene]) if scene in fam[n] else '-' for n in names)))
    for scene in ext[names[-1]] or {}:
        print('| %s (outside) | %s | %s |' % (scene, ext[names[-1]][scene].get('stop', '?'), ' | '.join(code(ext[n][scene]) if ext[n] and scene in ext[n] else '-' for n in names)))
