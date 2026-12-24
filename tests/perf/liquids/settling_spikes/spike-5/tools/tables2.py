#!/usr/bin/env python3
"""Spike 5: the sink and width tables of the report.
usage: tables2.py <record logs dir> <arm logs dir> [<arm name>]
Reads the SCENE, SPK and GATE K9 lines of the sink and width logs.
The width boxes are compared with the record made after the probe's
boxes took the tick's boundary (the directory record_width beside the
record, commit d0342c5), not with the older rows of the record itself."""
import re, sys, glob, os

def rows(d, prefix):
    out = {}
    for path in sorted(glob.glob(os.path.join(d, prefix + '*.log')) + glob.glob(os.path.join(d, prefix + '*.log.part'))):
        for line in open(path, errors='replace'):
            if line.startswith('SCENE '):
                name = line.split(' | ')[0][6:].strip()
                r = out.setdefault(name, {})
                def g(pat, default='-'):
                    m = re.search(pat, line)
                    return m.group(1) if m else default
                r['rest'] = g(r'\| at rest (-?\d+)')
                r['spread'] = g(r'spread (-?\d+) q')
                r['cols'] = g(r'over (\d+) columns')
                r['reached'] = g(r'\((\d+) reached\)')
                r['above'] = g(r' above (\d+)')
                r['under'] = g(r' under (\d+) above')
                r['sorted'] = g(r'sorted from (-?\d+)')
                r['arrived'] = g(r'arrived (-?\d+)')
                r['whole'] = g(r'whole (\w+)')
                r['first_move'] = g(r'first_move (-?\d+)')
                r['risen'] = g(r'risen (-?\d+)')
                r['hash'] = g(r'\| hash (-?\d+)')
                r['fixed'] = g(r'fixed point (-?\d+)')
                r['books'] = g(r'\| books (\d+)')
                r['over'] = g(r'\| over (\d+)')
                r['holes'] = g(r'holes (\d+)')
                r['short'] = g(r'short (\d+)')
            if line.startswith('SPK '):
                name = line.split(' | ')[0][4:].strip()
                r = out.setdefault(name, {})
                def g(pat, default='-'):
                    m = re.search(pat, line)
                    return m.group(1) if m else default
                r['still'] = g(r'still at (-?\d+)')
                r['flicker'] = g(r'\| flicker (\d+)')
                r['motion'] = g(r'fill motion (\d+)')
                r['sleep'] = g(r'first sleep (-?\d+)')
                r['ticks'] = g(r'\| ticks (\d+)')
            if line.startswith('GATE K9'):
                m = re.search(r'rows given read (\w+); (sink:\S+) (.*?); not met', line)
                if m:
                    out.setdefault(m.group(2), {})['k9'] = m.group(1) + ': ' + m.group(3)
    return out

rec, arm = sys.argv[1], sys.argv[2]
name = sys.argv[3] if len(sys.argv) > 3 else 'F9'
print('### The sink set (K9: the substeps a tracer takes for its passage, against the count the pace derives)\n')
print('| scene | the record | %s | tracer whole (%s) | sorted from, record / %s | first asleep (%s) | flicker, fill motion q (%s) | books (%s) | end hash equal to the record |' % (name, name, name, name, name, name))
print('| --- | --- | --- | --- | --- | --- | --- | --- | --- |')
a, b = rows(rec, 'sink__'), rows(arm, 'sink__')
for k in sorted(a):
    x, y = a[k], b.get(k, {})
    print('| %s | %s | %s | %s | %s / %s | %s | %s, %s | %s | %s |' % (k, x.get('k9', '-'), y.get('k9', 'not run'), y.get('whole', '-'), x.get('sorted', '-'), y.get('sorted', '-'),
        y.get('sleep', '-'), y.get('flicker', '-'), y.get('motion', '-'), y.get('books', '-'), 'yes' if x.get('hash') == y.get('hash') and y else 'no'))
print('\n### The width boxes (a film or a layer laid across a floor of the named width; the record is `tests/perf/liquids/settling/logs/record_width`, the tree under the probe as it stands)\n')
print('| scene | at rest, record / %s | spread q, record / %s | columns reached of all, record / %s | particles above the size ceiling, record / %s | over, holes, short (%s) | fixed point, books (%s) | still at, flicker, fill motion q (%s) |' % (name, name, name, name, name, name, name))
print('| --- | --- | --- | --- | --- | --- | --- | --- |')
rec_w = os.path.join(os.path.dirname(rec.rstrip('/')), 'record_width')
a, b = rows(rec_w if os.path.isdir(rec_w) else rec, 'width__'), rows(arm, 'width__')
for k in sorted(a, key=lambda s: (s.split(':')[1] == 'half', s.split(':')[-1] if s.split(':')[1] != 'half' else '', -int(re.sub(r'\D', '', s) or 0))):
    x, y = a[k], b.get(k)
    if not y:
        print('| %s | %s / not run | %s / - | %s of %s / - | %s / - | - | - | - |' % (k, x['rest'], x['spread'], x['reached'], x['cols'], x['above']))
        continue
    print('| %s | %s / %s | %s / %s | %s of %s / %s of %s | %s / %s | %s, %s, %s | %s, %s | %s, %s, %s |' % (k, x['rest'], y['rest'], x['spread'], y['spread'], x['reached'], x['cols'],
        y['reached'], y['cols'], x['above'], y['above'], y['over'], y['holes'], y['short'], y['fixed'], y['books'], y.get('still', '-'), y.get('flicker', '-'), y.get('motion', '-')))
