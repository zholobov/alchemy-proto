#!/usr/bin/env python3
"""Spike 7 part 2: the fixtures of tools/spk_fixtures2.gd side by side by arm, with the
drawn measure (the DRAWN line) beside the state's.

usage: fixtures2.py [--only-diff] <name>=<file> ...   (the first is the reference)

A cell of the table: at rest (the tick, or "never"), sorted from (or "unsorted <q>"),
spread q, then the drawn measure: changes / flicker / churn (the drawn changes of the
whole run; those later than quiet + 20, or than tick 20 when the run is never quiet; the
cells that went A, B, A within 10 ticks). A fixture is "wrong" in an arm as tools/
fixtures.py has it (unsorted at its end, over or holed, books failed, or never at rest),
and "churns" when its flicker is above 0. Files written by spike 5's tool have no DRAWN
line: their drawn measure reads "-".
"""
import re
import sys


def parse(path):
    out = {}
    for line in open(path, errors='replace'):
        if line.startswith('FIXT '):
            parts = line.rstrip('\n')[5:].split(' | ')
            d = {'drawn': None}
            for p in parts[1:]:
                m = re.match(r'at rest (-?\d+)', p)
                if m:
                    d['rest'] = int(m.group(1))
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
                    d['over'] = int(m.group(1))
                    d['holes'] = int(m.group(2))
                m = re.match(r'amounts by substance equal to the start (\w+)', p)
                if m:
                    d['books'] = m.group(1) == 'true'
                m = re.match(r'live (\d+)', p)
                if m:
                    d['live'] = int(m.group(1))
            out[parts[0]] = d
        elif line.startswith('DRAWN '):
            parts = line.rstrip('\n')[6:].split(' | ')
            name = parts[0]
            if name not in out:
                continue
            g = {}
            for p in parts[1:]:
                m = re.match(r'drawn changes (\d+)', p)
                if m:
                    g['changes'] = int(m.group(1))
                m = re.match(r'flicker .* (\d+)$', p)
                if m:
                    g['flicker'] = int(m.group(1))
                m = re.match(r'churn .*? (\d+), among the flicker (\d+)', p)
                if m:
                    g['churn'] = int(m.group(1))
                    g['churn_late'] = int(m.group(2))
                m = re.match(r'drawn-still from (\d+)', p)
                if m:
                    g['still'] = int(m.group(1))
            out[name]['drawn'] = g
    return out


def wrong(d):
    return d.get('unsorted', 0) > 0 or d.get('over', 0) > 0 or d.get('holes', 0) > 0 or not d.get('books', True) or d.get('rest', -1) < 0


def cell(d):
    if d is None:
        return 'not run'
    rest = 'never' if d.get('rest', -1) < 0 else str(d['rest'])
    srt = ('unsorted %d' % d['unsorted']) if d.get('unsorted', 0) > 0 else ('sorted %d' % d.get('sorted', 0))
    g = d.get('drawn')
    dr = '-' if g is None else '%d / %d / %d' % (g.get('changes', 0), g.get('flicker', 0), g.get('churn', 0))
    return 'rest %s; %s; spread %d; drawn %s' % (rest, srt, d.get('spread', 0), dr)


def main(argv):
    only_diff = '--only-diff' in argv
    args = [a for a in argv[1:] if not a.startswith('--')]
    arms = []
    for a in args:
        name, path = a.split('=', 1)
        arms.append((name, parse(path)))
    names = []
    for _, t in arms:
        for n in t:
            if n not in names:
                names.append(n)
    print('| fixture | ' + ' | '.join(n for n, _ in arms) + ' |')
    print('| --- |' + ' --- |' * len(arms))
    for n in names:
        cells = [cell(t.get(n)) for _, t in arms]
        if only_diff and len(set(cells)) == 1:
            continue
        print('| %s | %s |' % (n, ' | '.join(cells)))
    print()
    ref_name, ref = arms[0]
    for name, t in arms:
        w = [n for n in names if n in t and wrong(t[n])]
        ch = [n for n in names if n in t and t[n].get('drawn') and t[n]['drawn'].get('flicker', 0) > 0]
        print('- %s: %d fixtures; wrong in %d: %s; drawn flicker in %d: %s' % (name, len(t), len(w), ', '.join(w) or 'none', len(ch), ', '.join(ch) or 'none'))
    for name, t in arms[1:]:
        worse = [n for n in names if n in t and n in ref and wrong(t[n]) and not wrong(ref[n])]
        better = [n for n in names if n in t and n in ref and not wrong(t[n]) and wrong(ref[n])]
        print('- %s against %s: wrong where the reference is right: %s; right where the reference is wrong: %s' % (name, ref_name, ', '.join(worse) or 'none', ', '.join(better) or 'none'))


if __name__ == '__main__':
    main(sys.argv)
