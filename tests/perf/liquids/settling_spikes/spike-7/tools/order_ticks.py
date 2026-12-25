#!/usr/bin/env python3
"""Spike 7: the ticks on which a denser liquid is drawn over a lighter one (verdict.order_faults),
over every tick of every run, by scene, for two arms.
usage: order_ticks.py <logs A> <logs B>"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import verdict as V
A, B = V.parse_dir(sys.argv[1]), V.parse_dir(sys.argv[2])
rows = []
for n in A:
    if '#' in n or n not in B:
        continue
    a = sum(1 for t in A[n].ticks if V.order_faults(A[n], t['g']) > 0)
    b = sum(1 for t in B[n].ticks if V.order_faults(B[n], t['g']) > 0)
    rows.append((n, a, b))
print('scenes with a drawn order fault on some tick: A %d (%d scene-ticks), B %d (%d scene-ticks), of %d scenes' % (
    sum(1 for r in rows if r[1]), sum(r[1] for r in rows), sum(1 for r in rows if r[2]), sum(r[2] for r in rows), len(rows)))
print('| scene | ticks with a drawn order fault, A | B |')
print('| --- | --- | --- |')
for n, a, b in rows:
    if a or b:
        print('| %s | %d | %d |' % (n, a, b))
