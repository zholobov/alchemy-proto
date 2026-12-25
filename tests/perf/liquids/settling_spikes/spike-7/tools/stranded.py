#!/usr/bin/env python3
"""Spike 7 part 2: the stranded drawn cells at the end (verdict.py's A, check 6) summed
over the scenes two arms share, from verdict.py's own A table.
usage: stranded.py <logs A> <logs B> [set prefix filter, e.g. family]"""
import subprocess, sys, os
here = os.path.dirname(os.path.abspath(__file__))
out = subprocess.run([sys.executable, os.path.join(here, 'verdict.py'), sys.argv[1], sys.argv[2]], capture_output=True, text=True).stdout
rows = {}
head = None
for line in out.split('\n'):
    if line.startswith('## A.'):
        head = 'A'
        continue
    if line.startswith('## B.'):
        break
    if head == 'A' and line.startswith('| ') and not line.startswith('| scene') and not line.startswith('| ---'):
        c = [x.strip() for x in line.strip('|').split('|')]
        if head == 'A' and len(c) > 15:
            rows.setdefault(c[1], []).append((c[0], int(c[14]), int(c[15])))
for arm, r in rows.items():
    n = sum(x[1] for x in r)
    q = sum(x[2] for x in r)
    sc = [x for x in r if x[1] > 0]
    print('%s: %d scenes, stranded drawn cells %d in %d scenes, %d q: %s' % (arm, len(r), n, len(sc), q, ', '.join('%s %d' % (x[0], x[1]) for x in sc)))
