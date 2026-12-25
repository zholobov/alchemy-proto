#!/usr/bin/env python3
"""Spike 7 part 2: the books of every run of the given arms, from the logs alone.
A probe ROW carries "books" (the ticks whose amounts by substance differ from the start plus
the inputs) and "books_bad" (the substeps whose settle stage changed a class sum); a runner
CRSR line carries "books"; a fixture FIXT line "amounts by substance equal to the start" and
"stage books bad". usage: books.py <logs dir> [...]  and/or  <fixtures file.txt> [...]"""
import sys, os, glob, re
for a in sys.argv[1:]:
    rows = bad = 0
    files = sorted(glob.glob(os.path.join(a, '*.log'))) if os.path.isdir(a) else [a]
    for f in files:
        for line in open(f, errors='replace'):
            if line.startswith('ROW '):
                rows += 1
                m, n = re.search(r'"books": (-?\d+)', line), re.search(r'"books_bad": (-?\d+)', line)
                if not m or int(m.group(1)) != 0 or (n and int(n.group(1)) != 0):
                    bad += 1
                    print('  BAD', f, line[:120])
            elif line.startswith('CRSR '):
                rows += 1
                m = re.search(r'\| books (-?\d+)', line)
                if not m or int(m.group(1)) != 0:
                    bad += 1
                    print('  BAD', f, line[:120])
            elif line.startswith('FIXT '):
                rows += 1
                if 'equal to the start true' not in line or 'stage books bad 0' not in line:
                    bad += 1
                    print('  BAD', f, line[:120])
    print('%s: %d runs, books not exact in %d' % (a, rows, bad))
