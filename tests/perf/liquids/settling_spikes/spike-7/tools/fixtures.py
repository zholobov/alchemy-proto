#!/usr/bin/env python3
"""Spike 7: spike 5 part 2's 45 fixtures (spk_fixtures.gd) side by side by arm.

usage: fixtures.py <name>=<FIXT file> ...   (the first is the reference)

A fixture is "wrong" in an arm when at its end it is unsorted, or over or holed, or its
books fail, or it never rests in the run; the table gives at rest, sorted from, unsorted q
and spread q per arm, and the lines below list every fixture whose state differs from the
reference's in being wrong or right.
"""
import sys, re


def parse(f):
    out = {}
    for line in open(f, errors='replace'):
        if not line.startswith('FIXT '):
            continue
        parts = line.rstrip('\n')[5:].split(' | ')
        name = parts[0]
        d = {}
        for p in parts[1:]:
            m = re.match(r'at rest (-?\d+|never)', p)
            if m:
                d['rest'] = m.group(1)
            m = re.match(r'sorted from (-?\d+)', p)
            if m:
                d['sorted'] = int(m.group(1))
            m = re.match(r'unsorted (\d+) q', p)
            if m:
                d['unsorted'] = int(m.group(1))
            m = re.match(r'spread (\d+) q', p)
            if m:
                d['spread'] = int(m.group(1))
            m = re.match(r'over (\d+) holes (\d+)', p)
            if m:
                d['over'], d['holes'] = int(m.group(1)), int(m.group(2))
            m = re.match(r'amounts by substance equal to the start (\w+)', p)
            if m:
                d['books'] = m.group(1) == 'true'
        d['wrong'] = d.get('unsorted', 0) > 0 or d.get('over', 0) > 0 or d.get('holes', 0) > 0 or not d.get('books', True) or d.get('rest') in ('-1', 'never')
        out[name] = d
    return out


def main(argv):
    arms = []
    for a in argv[1:]:
        n, f = a.split('=', 1)
        arms.append((n, parse(f)))
    names = list(arms[0][1])
    print('| fixture | ' + ' | '.join('%s rest / sorted / unsorted q / spread q' % n for n, _ in arms) + ' |')
    print('|' + ' --- |' * (len(arms) + 1))
    for f in names:
        cells = []
        for n, d in arms:
            r = d.get(f)
            cells.append('-' if r is None else '%s / %s / %d / %d%s' % (r.get('rest'), r.get('sorted'), r.get('unsorted', -1), r.get('spread', -1),
                                                                   ' WRONG' if r['wrong'] else ''))
        print('| %s | %s |' % (f, ' | '.join(cells)))
    ref_n, ref = arms[0]
    for n, d in arms:
        wrong = sorted(f for f in names if d.get(f, {}).get('wrong'))
        print('\n%s: wrong in %d of %d: %s' % (n, len(wrong), len(names), ', '.join(wrong)))
        if n != ref_n:
            print('  wrong where %s is right: %s' % (ref_n, ', '.join(f for f in wrong if not ref[f]['wrong']) or 'none'))
            print('  right where %s is wrong: %s' % (ref_n, ', '.join(f for f in names if ref[f]['wrong'] and not d.get(f, {}).get('wrong')) or 'none'))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
