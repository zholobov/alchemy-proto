#!/usr/bin/env python3
"""Spike 5, part 2: a table of scenes against arms, from the probe's
SCENE, SPK and XCH lines (questions 3 and 4).
usage: q3_table.py [--scenes=a,b,...] [--pit] name=dir [name=dir ...]
Each dir is an arm's log directory (.log and complete .log.part files).
A scene met in several files of one directory is read from the last."""
import glob
import os
import re
import sys


def read(d):
    out = {}
    for path in sorted(glob.glob(os.path.join(d, '*.log')) + glob.glob(os.path.join(d, '*.log.part'))):
        for line in open(path, errors='replace'):
            tag = line.split(' ', 1)[0]
            if tag not in ('SCENE', 'SPK', 'XCH'):
                continue
            name = line.split(' | ')[0][len(tag) + 1:].strip()
            r = out.setdefault(name, {})

            def g(key, pat):
                m = re.search(pat, line)
                if m:
                    r[key] = m.group(1)
            if tag == 'SCENE':
                g('stop', r'\| stop (-?\d+)')
                g('rest', r'\| at rest (-?\d+)')
                g('sorted', r'sorted from (-?\d+)')
                g('spread', r'spread (-?\d+) q')
                g('unsorted', r'unsorted (\d+) q')
                g('over', r'\| over (\d+)')
                g('holes', r'holes (\d+)')
                g('short', r'short (\d+)')
                g('live', r'live (\d+) dead')
                g('fixed', r'fixed point (-?\d+)')
                g('books', r'\| books (\d+)')
                g('hash', r'\| hash (-?\d+)')
                g('pit', r'pit \[(\d+)')
                g('first_sleep', r'first_sleep (-?\d+)')
                g('ticks', r'ticks_run (\d+)')
            elif tag == 'SPK':
                g('still', r'still at (-?\d+)')
                g('flicker', r'\| flicker (\d+)')
                g('motion', r'fill motion (\d+)')
                g('steps_most', r'steps most (\d+)')
                g('sum_most', r'sum most (\d+)')
                g('per', r'steps a particle of the pair, most ([\d.]+)')
            else:
                g('wanted', r'exchanges wanted (\d+)')
                g('wanted_paced', r'in a paced pair (\d+)')
                g('made', r'\| made (\d+)')
                g('made_paced', r'made \d+ \(paced (\d+)')
                g('second', r'second planning (\d+)')
                g('nothing', r'nothing deliverable on a side (\d+)')
                g('swapped', r'made as a swap (\d+)')
                g('dead', r'under the dead band (\d+)')
                g('uneven', r'unequal after the rounds (\d+)')
    return out


def plus(r, key):
    if key not in r or 'stop' not in r:
        return '-'
    v = int(r[key])
    if v < 0:
        return 'never'
    return '%d (+%d)' % (v, v - int(r['stop']))


arms = []
scenes = None
pit = False
for a in sys.argv[1:]:
    if a.startswith('--scenes='):
        scenes = a[9:].split(',')
    elif a == '--pit':
        pit = True
    else:
        name, d = a.split('=', 1)
        arms.append((name, read(d)))
if scenes is None:
    scenes = []
    for _, rows in arms:
        for k in rows:
            if k not in scenes:
                scenes.append(k)
head = ['scene', 'arm', 'stop', 'sorted from (after the stop)', 'at rest (after the stop)', 'first asleep', 'still at', 'unsorted q at the end', 'spread q',
        'over, holes, short', 'fixed point, books', 'live']
if pit:
    head += ['pit q', 'flicker, fill motion q']
head += ['exchanges wanted (paced)', 'made (paced; second planning)', 'nothing deliverable', 'made as a swap', 'under the dead band',
         'steps of the heaviest thread a particle of its pair', 'steps most: one thread, a substep']
print('| ' + ' | '.join(head) + ' |')
print('|' + ' --- |' * len(head))
for s in scenes:
    for name, rows in arms:
        r = rows.get(s)
        if not r or 'stop' not in r:
            continue
        cells = [s, name, r['stop'], plus(r, 'sorted'), plus(r, 'rest'), r.get('first_sleep', '-'), r.get('still', '-'), r.get('unsorted', '-'), r.get('spread', '-'),
                 '%s, %s, %s' % (r.get('over', '-'), r.get('holes', '-'), r.get('short', '-')), '%s, %s' % (r.get('fixed', '-'), r.get('books', '-')), r.get('live', '-')]
        if pit:
            cells += [r.get('pit', '-'), '%s, %s' % (r.get('flicker', '-'), r.get('motion', '-'))]
        if 'wanted' in r:
            cells += ['%s (%s)' % (r['wanted'], r['wanted_paced']), '%s (%s; %s)' % (r['made'], r['made_paced'], r['second']), r['nothing'], r['swapped'], r['dead']]
        else:
            cells += ['-', '-', '-', '-', '-']
        cells += [r.get('per', '-'), '%s, %s' % (r.get('steps_most', '-'), r.get('sum_most', '-'))]
        print('| ' + ' | '.join(cells) + ' |')
