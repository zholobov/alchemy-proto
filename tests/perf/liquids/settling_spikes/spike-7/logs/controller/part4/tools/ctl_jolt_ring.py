#!/usr/bin/env python3
"""Controller's check (2026-12-25): the jolt detector over every scene two arms both hold. A scene's figure is
its largest one-tick change of net momentum (x and y apart, the CRS line's "mom", in 1e9) after its first 12
ticks. Listed: the scenes where the candidate's figure is over twice the reference's and over <floor> (default
100), and the reverse; then the counts.
usage: ctl_jolt_ring.py [--floor N] <ref>=<dir>[+dir] <cand>=<dir>[+dir]"""
import sys
sys.dont_write_bytecode = True
sys.path.insert(0, '/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling_spikes/spike-7/tools')
import verdict as V
args = sys.argv[1:]
floor = 100.0
if args[0] == '--floor':
    floor = float(args[1]); args = args[2:]


def load(spec):
    name, d = spec.split('=', 1)
    out = {}
    for dd in d.split('+'):
        for k, v in V.parse_dir(dd).items():
            out.setdefault(k, v)
    return name, out


def fig(sc):
    T = [t for t in sc.ticks if t['t'] >= 12]
    bx = (0.0, -1); by = (0.0, -1)
    for p, q in zip(T, T[1:]):
        ax = abs(q['px'] - p['px']) / 1e9; ay = abs(q['py'] - p['py']) / 1e9
        if ax > bx[0]: bx = (ax, q['t'])
        if ay > by[0]: by = (ay, q['t'])
    return bx, by


rn, R = load(args[0]); cn, Cc = load(args[1])
both = sorted(set(R) & set(Cc))
more = []; less = []
for s in both:
    rx, ry = fig(R[s]); cx, cy = fig(Cc[s])
    for axis, r, c in (('x', rx, cx), ('y', ry, cy)):
        if c[0] > floor and c[0] > 2 * r[0]:
            more.append((c[0] / max(r[0], 1.0), s, axis, r, c))
        if r[0] > floor and r[0] > 2 * c[0]:
            less.append((r[0] / max(c[0], 1.0), s, axis, r, c))
print('%d scenes in both; floor %.0f' % (len(both), floor))
print('## %s over twice %s (%d rows)' % (cn, rn, len(more)))
for k, s, axis, r, c in sorted(more, reverse=True):
    print('  %-28s %s: %s %.0f at tick %d, %s %.0f at tick %d' % (s, axis, cn, c[0], c[1], rn, r[0], r[1]))
print('## %s over twice %s (%d rows)' % (rn, cn, len(less)))
for k, s, axis, r, c in sorted(less, reverse=True):
    print('  %-28s %s: %s %.0f at tick %d, %s %.0f at tick %d' % (s, axis, rn, r[0], r[1], cn, c[0], c[1]))
