#!/usr/bin/env python3
"""Spike 7 part 3: a3:5 alone, every sample of every arm: sorted from / at rest, in ticks of the run
(the pour stops at tick 13, a tick later with each tick the inputs are delayed), and the unsorted
amount at the run's end where it is not 0. From the probe's ROW line of the scene.

usage: p3_a35_table.py      (reads this spike's logs/)"""
import os
import re
import sys

LOGS = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'logs')
ROWS = [
    ('R0 (the tree)', ['R0c', 'R0'], ['R0cs', 'R0s'], ['R0s2'], ['R0s3'], ['R0s4']),
    ('F9 (FX without loudx)', ['F9c'], ['F9cs', 'F9s'], ['F9s2'], ['F9s3'], ['F9s4']),
    ('FX', ['FXc', 'FX'], ['FXcs', 'FXs'], ['FXs2'], ['FXs3'], ['FXs4']),
    ('FX + loudroom', ['LR'], ['LRs'], ['LRs2'], ['LRs3'], ['LRs4']),
    ('FX + loudroom + loudroomh', ['LRH'], ['LRHs1'], ['LRHs2'], ['LRHs3'], ['LRHs4']),
    ('FX + loudfluid', ['LF'], ['LFs'], ['LFs2'], ['LFs3'], ['LFs4']),
    ('FX + loudfluid + uplight', ['LFU'], ['LFUs'], ['LFUs2'], ['LFUs3'], ['LFUs4']),
    ('FX + loudlow', ['LL'], ['LLs1'], ['LLs2'], ['LLs3'], ['LLs4']),
    ('FX + loudsink (the change as first built)', ['LS'], ['LSs', 'LSs1'], ['LSs2'], ['LSs3'], ['LSs4']),
    ('FX + loudsink + loudfluid', ['LSF'], ['LSFs1'], ['LSFs2'], ['LSFs3'], ['LSFs4']),
    ('LT = FX + loudfall', ['LT'], ['LTs'], ['LTs2'], ['LTs3'], ['LTs4']),
    ('LU = LT + lone + loudway', ['LU'], ['LUs'], ['LUs2'], ['LUs3'], ['LUs4']),
    ('LT + uplight', ['LTU'], ['LTUs1'], ['LTUs2'], ['LTUs3'], ['LTUs4']),
    ('LUU = LU + uplight', ['LUU'], ['LUUs', 'LUUs1'], ['LUUs2'], ['LUUs3'], ['LUUs4']),
    ('FX + uplight', ['FXU'], ['FXUs1'], ['FXUs2'], ['FXUs3'], ['FXUs4']),
]


def cell(dirs):
    for d in dirs:
        for f in ('family__a3_5.log', 'family.log'):
            p = os.path.join(LOGS, d, f)
            if not os.path.isfile(p):
                continue
            for line in open(p, errors='replace'):
                if line.startswith('ROW ') and '"scene": "a3:5"' in line:
                    g = lambda k: int(re.search(r'"%s": (-?\d+)' % k, line).group(1))
                    s, r, u = g('sorted_from'), g('rest'), g('unsorted_q')
                    return '%s / %s%s' % ('never' if s < 0 else s, 'never' if r < 0 else r, '' if u == 0 else ' (%d q unsorted)' % u)
    return 'not run'


print('| arm | plain | inputs 1 tick later | 2 later | 3 later | 4 later |')
print('| --- | --- | --- | --- | --- | --- |')
for label, *cols in ROWS:
    print('| %s | %s |' % (label, ' | '.join(cell(c) for c in cols)))
sys.exit(0)
