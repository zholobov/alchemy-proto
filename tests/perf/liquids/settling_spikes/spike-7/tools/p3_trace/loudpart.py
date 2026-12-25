#!/usr/bin/env python3
"""Spike 7 part 3 (1a): the loud vertical pairs' exchanges by the speed of the particles that take part.
For every exchange written in a loud vertical pair (an EVX line of the trace): the volume of the exchange (the EVX line's v) on its side down and its side up,
split by whether every particle named in the order (crossers, giver, receiver) stood under S5's speed
(QUIET_SPEED_Q = 16384 on both axes, read from the particle's own EVA line of the same phase).
usage: loudpart.py <trace pickle of load.py> [first tick] [last tick]"""
import sys, pickle, collections
QUIET = 16384
prt, prb, evs, evx, eva = pickle.load(open(sys.argv[1], 'rb'))
t0 = int(sys.argv[2]) if len(sys.argv) > 2 else 0
t1 = int(sys.argv[3]) if len(sys.argv) > 3 else 10 ** 9
vel = {}
for e in eva:
    vel[(e['t'], e['k'], e['ph'], e['i'])] = max(abs(e['vx']), abs(e['vy']))
tot = collections.Counter()
for x in evx:
    if not (t0 <= x['t'] <= t1) or not x['loud'] or x['ax'] != 'v':
        continue
    for side, c, g, r, moved in (('down', x['c1'], x['g1'], x['r1'], x['v']), ('up', x['c2'], x['g2'], x['r2'], x['v'])):
        who = [i for i in c + [g, r] if i >= 0]
        sp = [vel.get((x['t'], x['k'], x['ph'], i)) for i in who]
        if not who:
            continue
        known = [s for s in sp if s is not None]
        cls = 'all under S5' if known and all(s < QUIET for s in known) else ('some at S5 or over' if known else 'not read')
        tot[(side, cls)] += moved
        tot[(side, 'all')] += moved
        tot[(side, 'orders')] += 1
        if known and all(s < QUIET for s in known):
            tot[(side, 'orders under S5')] += 1
F1 = 1 << 20
for side in ('down', 'up'):
    a = tot[(side, 'all')]
    print('%s: %d orders, %.2f cells asked; by orders whose particles all stood under S5\'s speed: %d orders, %.2f cells (%.0f %%); some at S5 or over: %.2f cells; not read: %.2f cells' % (
        side, tot[(side, 'orders')], a / F1, tot[(side, 'orders under S5')], tot[(side, 'all under S5')] / F1, 100.0 * tot[(side, 'all under S5')] / max(a, 1),
        tot[(side, 'some at S5 or over')] / F1, tot[(side, 'not read')] / F1))
