#!/usr/bin/env python3
"""Spike 7: the failure seen once (the brief's "What to run", item 1).

usage: selftest.py <scratch folder>

Writes two arms' logs by hand into <scratch folder>/clean and <scratch folder>/faulty,
one scene "fake:box" each (a 6 x 5 grid, a ring of wall, water id 4 and mercury id 8
with the palette's colours), runs verdict.py's own measures on them and checks that
the faulty arm's floating cell, wrong order (mercury drawn over water) and flicker
(one cell A, B, A forty ticks after the stop) are each counted, and that the clean
arm counts none. Prints PASS or FAIL a check, then verdict.py's tables.
"""
import os, sys, subprocess
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import verdict as V

W, H = 6, 5
WATER, MERC = 4 * 2, 8 * 2   # full tone codes


def rle(a):
    out = []
    k = 0
    while k < len(a):
        j = k
        while j < len(a) and a[j] == a[k]:
            j += 1
        out.append('%d*%d' % (a[k], j - k))
        k = j
    return ','.join(out)


def grid(cells):
    g = [0] * (W * H)
    for (x, y), c in cells.items():
        g[y * W + x] = c
    return g


def write(path, grids, unsorted_end):
    walls = [1 if x in (0, W - 1) or y in (0, H - 1) else 0 for y in range(H) for x in range(W)]
    with open(path, 'w') as f:
        f.write('CRSH fake:box | w %d | h %d | pal 4:3380e6:2459a1 8:c7ccd9:8b8f98\n' % (W, H))
        for t, g in enumerate(grids):
            n = sum(1 for c in g if c)
            f.write('CRS fake:box | t %d | live %d | unsorted %d | spread 0 | over 0 | holes 0 | nonzero 0 | mom 0,0 | subs 4:%d:0:0 | g %s\n'
                    % (t, n, unsorted_end if t == len(grids) - 1 else 0, n * V.ONE, rle(g)))
        f.write('CRSW fake:box | %s\n' % rle(walls))
        f.write('CRSE fake:box | cells | subs 4:%d\n' % (8 * V.ONE))
        f.write('CRSR fake:box | stop 0 | rest 5 | sorted_from 0 | books 0 | first_sleep 5 | ticks_run %d | hash 1 | over 0 | holes 0 | short 0 | spread 0 | unsorted %d | live 8\n'
                % (len(grids) - 1, unsorted_end))


def main(root):
    clean = {(x, 3): WATER for x in range(1, 5)}
    clean.update({(x, 2): WATER for x in range(1, 5)})
    faulty = dict(clean)
    faulty[(2, 2)] = MERC          # wrong order: mercury drawn over water at (2, 3)
    faulty[(3, 1)] = WATER         # floating: (3, 2) emptied under it
    faulty[(3, 2)] = 0
    a = [grid(clean)] * 61
    b = [grid(faulty)] * 61
    flick = dict(faulty)
    flick[(4, 2)] = 0              # the flicker: (4, 2) empty at ticks 40 to 42, back at 43
    b = b[:40] + [grid(flick)] * 3 + b[43:]
    for d in ('clean', 'faulty'):
        os.makedirs(os.path.join(root, d), exist_ok=True)
    write(os.path.join(root, 'clean', 'fake.log'), a, 0)
    write(os.path.join(root, 'faulty', 'fake.log'), b, V.ONE)
    A = V.parse_dir(os.path.join(root, 'clean'))['fake:box']
    B = V.parse_dir(os.path.join(root, 'faulty'))['fake:box']
    ea, eb = V.end_state(A), V.end_state(B)
    sa, sb = V.stillness(A), V.stillness(B)
    checks = [('clean: no order fault', ea['order'] == 0), ('clean: no floating cell', ea['floating'] == 0),
              ('clean: no flicker', sa['flicker'] == 0 and sa['churn_late'] == 0),
              ('faulty: the wrong order counted (1)', eb['order'] == 1), ('faulty: the floating cell counted (1)', eb['floating'] == 1),
              ('faulty: the flicker counted (2 changes, 1 churn)', sb['flicker'] == 2 and sb['churn_late'] == 1),
              ('faulty: A judged worse, visibly', V.judge_a(ea, eb)[0] == 'worse'), ('faulty: B judged worse', V.judge_b(sa, sb)[0] == 'worse')]
    ok = True
    for text, good in checks:
        print('%s %s' % ('PASS' if good else 'FAIL', text))
        ok = ok and good
    print('faulty end state: order %d floating %d; stillness: quiet from %s, flicker %d, churn %d' % (eb['order'], eb['floating'], sb['quiet_from'],
          sb['flicker'], sb['churn_late']))
    subprocess.call([sys.executable, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'verdict.py'),
                     os.path.join(root, 'clean'), os.path.join(root, 'faulty')])
    return 0 if ok else 1


if __name__ == '__main__':
    sys.exit(main(sys.argv[1]))
