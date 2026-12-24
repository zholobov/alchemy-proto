#!/usr/bin/env python3
"""Spike 5, part 2: the family set of one arm against F9's and the tree's,
scene by scene. usage: fam_cmp.py <R0 family.log> <F9 family.log> name=<family.log> ..."""
import re, sys, statistics
def read(p):
    out = {}
    for line in open(p, errors='replace'):
        if line.startswith('SCENE '):
            n = line.split(' | ')[0][6:]
            g = lambda pat: re.search(pat, line).group(1)
            out[n] = (g(r'\| hash (-?\d+)'), int(g(r'\| stop (-?\d+)')), int(g(r'at rest (-?\d+)')), int(g(r'sorted from (-?\d+)')), int(g(r'spread (-?\d+) q')), int(g(r'live (\d+) dead')))
    return out
r = read(sys.argv[1]); a = read(sys.argv[2])
arms = [('the tree', r), ('F9', a)] + [(x.split('=')[0], read(x.split('=')[1])) for x in sys.argv[3:]]
two = [k for k in a if a[k][3] > 0]
print('| arm | scenes on F9\'s end hash | scenes that are not sorted at once (sorted from a tick over 0): median sorted after the stop | latest sorted | all scenes: median at rest after the stop | latest | rest against F9, scene by scene: earlier, same, later; mean ticks | live particles, the 58 scenes | mean spread q |')
print('| --- | --- | --- | --- | --- | --- | --- | --- | --- |')
for name, b in arms:
    same = sum(1 for k in a if a[k][0] == b[k][0])
    d = [b[k][2] - a[k][2] for k in a]
    print('| %s | %d of %d | +%d (%d scenes) | +%d | +%d | +%d | %d, %d, %d; %+.2f | %d | %d |' % (name, same, len(a),
        statistics.median(b[k][3] - b[k][1] for k in two), len(two), max(b[k][3] - b[k][1] for k in two),
        statistics.median(b[k][2] - b[k][1] for k in b), max(b[k][2] - b[k][1] for k in b),
        sum(1 for x in d if x < 0), sum(1 for x in d if x == 0), sum(1 for x in d if x > 0), sum(d) / len(d),
        sum(b[k][5] for k in b), sum(b[k][4] for k in b) / len(b)))
