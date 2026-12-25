#!/usr/bin/env python3
"""Spike 7 part 4: the crossers of each law's stage on one state (the P4X lines of spk_stage4.gd), summed over windows.

usage: p4_cross.py <log> [<stop tick, default: the log's own>]
Per window of ticks from the stop and per law: the particles that crossed down, up and sideways (count, cells),
those of them that were moving on the crossing's axis at S5's speed or more (count, cells), the motion the
crossings took out on x and on y (amount * |velocity| >> 16), and beside it the stage's whole effect on the sum of
|momentum| (the P4S lines: before less after), so that the part of the damping that is the crossings' is seen.
"""
import sys, re, os
path = sys.argv[1]
if os.path.getsize(path) > 200 * 1048576:
    sys.exit('refused: over 200 MB')
stop = int(sys.argv[2]) if len(sys.argv) > 2 else 0
x, s = {}, {}
for line in open(path, errors='replace'):
    if line.startswith('RUN96 bowl') and len(sys.argv) <= 2:
        stop = int(re.search(r'pour until tick (\d+)', line).group(1))
    elif line.startswith('P4X ') or line.startswith('P4S '):
        f = [p.strip() for p in line.split('|')]
        t = int(f[1].split()[1])
        n = [int(v) for p in f[3:] for v in re.findall(r'-?\d+', p)]
        (x if line.startswith('P4X ') else s).setdefault(t, {})[f[2]] = n
print('| window (ticks from the stop) | states | law | down n | down cells | up n | up cells | side n | side cells | fast n | fast cells | took x | took y | stage lowered absmom x by | y by |')
print('| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |')
for lo, hi in ((-1000, -41), (-40, 0), (1, 20), (21, 1000)):
    tt = [t for t in sorted(x) if lo <= t - stop <= hi]
    if not tt:
        continue
    for law in ('tree', 'flat', 'flat2'):
        if any(law not in x[t] for t in tt):
            continue
        a = [sum(x[t][law][k] for t in tt) for k in range(10)]
        # P4S fields: before: h(4) v(4) absmom(2) ...; a law: moved(1) crossed(3) shared(1) h(4) v(4) absmom(2)
        dx = sum(s[t]['before'][8] - s[t][law][13] for t in tt if t in s)
        dy = sum(s[t]['before'][9] - s[t][law][14] for t in tt if t in s)
        print('| %+d to %+d | %d | %s | %d | %.2f | %d | %.2f | %d | %.2f | %d | %.2f | %d | %d | %d | %d |' % (min(tt) - stop, max(tt) - stop, len(tt), law,
              a[0], a[1] / 1048576, a[2], a[3] / 1048576, a[4], a[5] / 1048576, a[6], a[7] / 1048576, a[8], a[9], dx, dy))
