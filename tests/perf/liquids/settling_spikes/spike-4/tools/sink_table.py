#!/usr/bin/env python3
"""Phase 1's table from logs/sink/<arm>/*.log. usage: sink_table.py arm [arm ...]"""
import re, sys, os, glob
W = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
arms = sys.argv[1:]
scenes = ['1_pin', '1_rested', '2_mercury_in_water', '3_mercury_in_oil', '3_mercury_in_acid', '4_sand_eighth_in_water', '4_sand_grain_in_water', '5_water_in_mercury', '5_oil_in_water', '6_cell_of_mercury_in_water']
def cell(arm, scene):
    p = os.path.join(W, 'logs', 'sink', arm, scene + '.log')
    if not os.path.exists(p): return '-'
    txt = open(p, errors='replace').read()
    m = re.search(r'^RESULT .*?\((\d+) rows\) \| first move at substep (-?\d+) \| first of it in the target row at substep (\w+) \(([-\d.]+) ticks; ([-\d.]+) cells a tick\) \| all of it there at substep (\w+) \(([-\d.]+) ticks\) \| at the end (.*?) \| particles (\d+), least (\d+), largest (\d+)', txt, re.M)
    if not m:
        t = re.findall(r'^TICK (\d+) \| lead row (\d+)', txt, re.M)
        return 'running (tick %s, lead row %s)' % t[-1] if t else 'running'
    rows, first, lead, lt, rate, allat, at, end, n, least, largest = m.groups()
    if lead == 'never':
        return 'never: at the end %s' % end
    out = '%s substeps (%s ticks), %s cells a tick' % (lead, lt, rate)
    if allat != lead:
        out += '; all of it: %s' % ('never; at the end %s (particles %s to %s q)' % (end, least, largest) if allat == 'never' else '%s substeps (%s ticks)' % (allat, at))
    return out
print('| scene | ' + ' | '.join(arms) + ' |')
print('| --- |' + ' --- |' * len(arms))
for s in scenes:
    print('| %s | %s |' % (s, ' | '.join(cell(a, s) for a in arms)))
