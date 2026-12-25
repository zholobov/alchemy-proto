#!/usr/bin/env python3
"""controller, 2026-12-25: pale cells inside a body of liquid, over every scene two arms both hold.
A tick's figure: the drawn cells in their partial tone (a fill of at most 191/255) that have a drawn cell over, under,
left and right of them (enclosed in the body: not the surface, not a stream in the air, not a film).
A scene's figure: the sum over its ticks (cell-ticks), with the ticks that hold any and the most in a tick.
Listed: the scenes where the candidate's sum is over twice the reference's and over <floor> (default 40), and the
reverse; then the totals.
usage: ctl_plume_ring.py <tools dir> [--floor N] <ref>=<dir>[+dir] <cand>=<dir>[+dir]"""
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, sys.argv[1])
import verdict as V  # noqa: E402

args = sys.argv[2:]
floor = 40
if args[0] == '--floor':
    floor = int(args[1])
    args = args[2:]


def load(spec):
    name, d = spec.split('=', 1)
    out = {}
    for dd in d.split('+'):
        for k, v in V.parse_dir(dd).items():
            out.setdefault(k, v)
    return name, out


def fig(sc):
    w = sc.w
    tot = ticks = 0
    most = (0, -1)
    for t in sc.ticks:
        g = t['g']
        n = 0
        for i, c in enumerate(g):
            if c % 2 == 0:
                continue
            x = i % w
            if i < w or i + w >= len(g) or x == 0 or x == w - 1:
                continue
            if g[i - w] and g[i + w] and g[i - 1] and g[i + 1]:
                n += 1
        tot += n
        if n:
            ticks += 1
        if n > most[0]:
            most = (n, t['t'])
    return tot, ticks, most, len(sc.ticks)


rn, R = load(args[0])
cn, Cc = load(args[1])
both = sorted(set(R) & set(Cc))
more = []
less = []
tr = tc = 0
for s in both:
    r = fig(R[s])
    c = fig(Cc[s])
    tr += r[0]
    tc += c[0]
    if c[0] > floor and c[0] > 2 * r[0]:
        more.append((c[0] - r[0], s, r, c))
    if r[0] > floor and r[0] > 2 * c[0]:
        less.append((r[0] - c[0], s, r, c))
print('%d scenes in both; floor %d cell-ticks; totals: %s %d, %s %d' % (len(both), floor, rn, tr, cn, tc))
row = lambda f: '%d cell-ticks in %d of %d ticks, most %d at tick %d' % (f[0], f[1], f[3], f[2][0], f[2][1])
print('## %s over twice %s (%d scenes)' % (cn, rn, len(more)))
for k, s, r, c in sorted(more, reverse=True):
    print('  %-26s %s: %s | %s: %s' % (s, cn, row(c), rn, row(r)))
print('## %s over twice %s (%d scenes)' % (rn, cn, len(less)))
for k, s, r, c in sorted(less, reverse=True):
    print('  %-26s %s: %s | %s: %s' % (s, rn, row(r), cn, row(c)))
