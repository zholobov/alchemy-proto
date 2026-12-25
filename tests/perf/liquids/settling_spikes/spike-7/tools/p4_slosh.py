#!/usr/bin/env python3
"""Spike 7 part 4: the pool's motion as a whole after the stop, from the CRS lines alone.

usage: p4_slosh.py <scene>[,<scene of the next log>...] <stop tick> name=log [name=log ...] [--step n]
A row a tick (every <step> ticks from 16 before the stop, default 8): for each arm the particles whose velocity is
not 0 ("nonzero") and the scene's net momentum on x in thousands of millions (the sum over the particles of
amount * velocity: a pool that swings from wall to wall shows as a figure that changes sign). Under the table: the
largest |net momentum x| after the stop and the tick it falls under a tenth of that for good. No log over 200 MB is read.
"""
import sys, os
args = [a for a in sys.argv[1:] if not a.startswith('--')]
step = int(sys.argv[sys.argv.index('--step') + 1]) if '--step' in sys.argv else 8
if '--step' in sys.argv:
    args.remove(sys.argv[sys.argv.index('--step') + 1])
scenes = args[0].split(',')
stop = int(args[1])
arms = []
for k, a in enumerate(args[2:]):
    name, path = a.split('=', 1)
    scene = scenes[min(k, len(scenes) - 1)]
    if os.path.getsize(path) > 200 * 1048576:
        sys.exit('refused: over 200 MB')
    rows = {}
    for line in open(path, errors='replace'):
        if line.startswith('CRS ' + scene + ' '):
            f = [x.strip() for x in line.split('|')]
            rows[int(f[1].split()[1])] = (int(f[7].split()[1]), int(f[8].split()[1].split(',')[0]))
    arms.append((name, rows))
print('| tick (from the stop) | ' + ' | '.join('%s nonzero | %s net momentum x' % (n, n) for n, _ in arms) + ' |')
print('| --- | ' + ' | '.join('--- | ---' for _ in arms) + ' |')
last = max(max(r) for _, r in arms)
for t in range(stop - 16, last + 1, step):
    cells = []
    for _, r in arms:
        cells.append('%d | %.1f' % (r[t][0], r[t][1] / 1e9) if t in r else '- | -')
    if all(c == '- | -' or c.startswith('0 | ') for c in cells) and t > stop + 16:
        break
    print('| %d (%+d) | %s |' % (t, t - stop, ' | '.join(cells)))
print()
for n, r in arms:
    after = {t: abs(v[1]) for t, v in r.items() if t >= stop}
    if not after:
        continue
    peak = max(after.values())
    tp = min(t for t in after if after[t] == peak)
    low = [t for t in sorted(after) if all(after[u] < peak / 10 for u in after if u >= t)]
    nz = [t for t in sorted(r) if t >= stop and all(r[u][0] == 0 for u in r if u >= t)]
    print('- %s: largest |net momentum x| after the stop %.1f at +%d; under a tenth of it for good from %s; no particle moves from %s' % (
        n, peak / 1e9, tp - stop, '+%d' % (low[0] - stop) if low else 'never', '+%d' % (nz[0] - stop) if nz else 'never (to +%d)' % (max(r) - stop)))
