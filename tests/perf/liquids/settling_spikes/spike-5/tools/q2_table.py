#!/usr/bin/env python3
"""Spike 5, part 2, question 2: the table of the fixtures.
usage: q2_table.py name=file [name=file ...]
Each file is the output of tools/spk_fixtures.gd under one arm (its FIXT
lines). A row a fixture: what it was, and for each arm whether and when
it came to rest, from which tick it was sorted, the unsorted amount and
the spread at the end, cells over, holes and short cells, the books."""
import re
import sys

WHAT = {
    'a:w1': 'a. a sliver of mercury alone at the surface above a full cell of water, one cell wide, air above',
    'a:w3': 'a. the same in a box three cells wide (a full row of water)',
    'b:w1': 'b. a sliver of water alone at the floor under a full cell of mercury, one cell wide, air above',
    'b:w3': 'b. the same three cells wide (the sliver in the middle floor cell, mercury beside and above it)',
    'g1:in': 'g. a sliver of water inside a full floor cell of mercury, a full cell of mercury and one of water over it, air above',
    'g1:sealed': 'g. the same sealed (no air)',
    'c:prefix': 'c. sealed well 1 by 2: mercury (5 particles) over water (6), no prefix of one equal to a prefix of the other',
    'c:small': 'c. the same with every remainder of a mercury particle against the water\'s prefixes under SIZE_MIN_Q',
    'c:w2': 'c. the same shape two cells wide',
    'd:ceil': 'd. sealed well: mercury (FRAC_ONE - 500 and 500 q) over water (FRAC_ONE - 700 and 700 q): no receiver has room',
    'd:one': 'd. sealed well: one particle of a whole cell of mercury over one of water',
    'd:one_two': 'd. sealed well: one whole-cell particle of mercury over two of water',
    'e:step': 'e. one liquid, every particle a key of its own (equal eighths), a step two cells high beside one cell high, four wide, air above',
    'e:step_one_key': 'e. the control: the same step with one key',
    'e:layer': 'e. a layer of mercury over a layer of water, two wide, every particle a key of its own, equal eighths, air above',
    'e:layer_uneven': 'e. the same with sevenths of mercury over fifths and sixths of water',
    'e:layer_sealed': 'e. the same sealed',
    'e:well_keys': 'e. sealed well 1 by 2: sevenths of mercury over fifths of water, every particle a key of its own',
    'e:well_keys_open': 'e. the same with a row of air above',
    'f:three': 'f. sealed well 1 by 3 of full cells: mercury over water over oil, eighths',
    'f:three_w2': 'f. the same two cells wide',
    'f:three_uneven': 'f. the same one wide with sevenths, fifths and sixths',
    'f:three_keys': 'f. the same with every particle a key of its own',
    'h:bead': 'h. a bead: one particle of mercury (100 000 q) and one of water (200 000 q) in one floor cell beside an empty cell',
    'h:bead_w3': 'h. the same in the middle of a floor three cells wide',
    'h:bead_even': 'h. the control: mercury 200 000 q, water 100 000 q (the water is under its optimum and crosses whole)',
    'h:bead_ledge': 'h. the bead on a ledge two cells wide over a drop of two rows',
    'h:keys_pair': 'h. one liquid, three particles each a key of its own: 200 000 and 150 000 q in a cell, 100 000 q in the next',
    'h:lone_on_other': 'h. one particle of water (250 000 q) beside a cell that holds 60 000 q of mercury only',
    'g2:big_over': 'g. one particle of mercury at SIZE_MAX_Q alone above a full cell of water in eighths, one wide',
    'g3:over_800': 'g. one liquid on a floor two wide: eight eighths and 800 q more beside four eighths',
    'g4:lone_big': 'g. one particle of mercury (150 000 q) above a full cell of water in quarters, one wide',
    'g5:keys_sliver': 'g. a\'s 5 000 q sliver with every particle a key of its own',
}


def read(path):
    out = {}
    for line in open(path, errors='replace'):
        if not line.startswith('FIXT '):
            continue
        name = line.split(' | ')[0][5:]
        g = lambda pat: re.search(pat, line).group(1)
        out[name] = {
            'rest': int(g(r'at rest (-?\d+)')), 'ticks': int(g(r'ticks run (\d+)')), 'sorted': int(g(r'sorted from (-?\d+)')),
            'unsorted': int(g(r'unsorted (\d+) q')), 'spread': int(g(r'spread (\d+) q')),
            'over': int(g(r'over (\d+) holes')), 'holes': int(g(r'holes (\d+) short')), 'short': int(g(r'short (\d+) \|')),
            'books': g(r'equal to the start (\w+)') == 'true' and g(r'stage books bad (\d+)') == '0', 'fixed': int(g(r'fixed point (-?\d+)')),
        }
    return out


def cell(r):
    if r is None:
        return '-'
    rest = ('at rest from %d' % r['rest']) if r['rest'] >= 0 else ('NOT at rest in %d ticks' % r['ticks'])
    order = 'sorted' if r['unsorted'] == 0 else ('UNSORTED %d q' % r['unsorted'])
    if r['unsorted'] == 0 and r['sorted'] > 0:
        order = 'sorted from %d' % r['sorted']
    wrong = []
    for key in ('over', 'holes', 'short'):
        if r[key]:
            wrong.append('%s %d' % (key, r[key]))
    return '%s; %s; spread %d q%s; books %s' % (rest, order, r['spread'], ('; ' + ', '.join(wrong)) if wrong else '', 'kept' if r['books'] else 'BROKEN')


arms = []
for a in sys.argv[1:]:
    name, path = a.split('=', 1)
    arms.append((name, read(path)))
print('| fixture | what it is | ' + ' | '.join(n for n, _ in arms) + ' |')
print('| --- | --- |' + ' --- |' * len(arms))
for name in arms[0][1]:
    base = name
    size = ''
    parts = name.split(':')
    if len(parts) == 3 and parts[2].isdigit():
        base = parts[0] + ':' + parts[1]
        size = ', the sliver %s q' % parts[2]
    print('| %s | %s%s | %s |' % (name, WHAT.get(base, ''), size, ' | '.join(cell(rows.get(name)) for _, rows in arms)))
