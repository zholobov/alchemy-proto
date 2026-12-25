#!/usr/bin/env python3
"""Controller's check (2026-12-25): a jolt detector over a scene's course lines. A tick's net momentum (the CRS
line's "mom x,y", the log's sum) changes smoothly in a pour; a jolt is a tick whose change of momentum from the
tick before is large. Printed an arm: the largest |x momentum|, the largest one-tick change of x and of y momentum
(in 1e9, with their ticks), the ticks whose one-tick change of either exceeds <limit> (default 400e9), and the
largest one-tick rise of the count of particles with a velocity ("nonzero").
usage: ctl_jolt.py <scene> [--limit N] <name>=<logs dir> [...]"""
import sys
sys.dont_write_bytecode = True
sys.path.insert(0, '/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling_spikes/spike-7/tools')
import verdict as V
args = sys.argv[1:]
scene = args.pop(0)
limit = 400
if args and args[0] == '--limit':
    limit = int(args[1]); args = args[2:]
print('| arm | ticks | largest abs x momentum (tick) | largest one-tick change of x (tick) | of y (tick) | ticks with a change over %d | largest one-tick rise of moving particles (tick) |' % limit)
print('| --- | --- | --- | --- | --- | --- | --- |')
for a in args:
    name, d = a.split('=', 1)
    scs = V.parse_dir(d)
    if scene not in scs:
        print('| %s | no such scene | | | | | |' % name); continue
    sc = scs[scene]
    T = sc.ticks
    mx = max(T, key=lambda t: abs(t['px']))
    dx = (0, -1); dy = (0, -1); dn = (0, -1); big = []
    for p, q in zip(T, T[1:]):
        ax = abs(q['px'] - p['px']) / 1e9; ay = abs(q['py'] - p['py']) / 1e9
        if ax > dx[0]: dx = (ax, q['t'])
        if ay > dy[0]: dy = (ay, q['t'])
        if ax > limit or ay > limit: big.append(q['t'])
        r = q['nonzero'] - p['nonzero']
        if r > dn[0]: dn = (r, q['t'])
    print('| %s | %d | %.0f (%d) | %.0f (%d) | %.0f (%d) | %d: %s | %d (%d) |' % (name, len(T), abs(mx['px']) / 1e9, mx['t'], dx[0], dx[1], dy[0], dy[1], len(big), ' '.join(str(b) for b in big[:24]), dn[0], dn[1]))
