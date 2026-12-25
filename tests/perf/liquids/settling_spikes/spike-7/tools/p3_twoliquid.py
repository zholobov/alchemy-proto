#!/usr/bin/env python3
"""Spike 7 part 3 (1b): how wide the motion loudx feeds is, over the scenes that hold two liquids or more.

usage: p3_twoliquid.py [--only=<scene prefix,...>] <arm>=<dir>[+<dir>...],<dir of the second sample>[+<dir>...] ...
       (the last arm is the one judged)

A sample's scenes are read from every directory joined by "+" (the first that holds a scene wins).
A scene is listed when two substances or more stand in it at some tick. For each arm and sample:
  sorted from, in ticks from the stop (verdict.times; "never" when unsorted at the run's end);
  the ticks with a denser liquid drawn over a lighter one (verdict.order_faults), over the run and after the stop;
  the stage's count of loud pairs of two classes over the ticks after the stop (the probe's CNT lines with
  SPK_COUNT=1; "-" where the log has none: the runner's scenes and the logs made without the count).
The last arm's pair of samples "lies beyond" another arm's when its sooner sample is more than 10 ticks after the
other's later sample (the two-sample rule), for sorted from; for the drawn order ticks after the stop, when its
smaller count is more than 10 over the other's larger. A scene is flagged when that holds against every other arm.
"""
import os
import re
import sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import verdict as V

INF = 10 ** 6


def read_sample(dirs):
    scenes, cnt = {}, {}
    for d in dirs.split('+'):
        for n, sc in V.parse_dir(d).items():
            if '#' not in n and n not in scenes:
                scenes[n] = sc
        for f in sorted(os.listdir(d)):
            if not f.endswith('.log'):
                continue
            for line in open(os.path.join(d, f), errors='replace'):
                if line.startswith('CNT '):
                    m = re.match(r'CNT (\S+) tick (\d+) .*pairs of two classes (\d+), loud (\d+)', line)
                    if m:
                        cnt.setdefault(m.group(1), {}).setdefault(int(m.group(2)), (int(m.group(3)), int(m.group(4))))
    return scenes, cnt


def measures(sc, cnt):
    stop = V.stop_of(sc)
    t = V.times(sc)
    od_all = sum(1 for k in sc.ticks if V.order_faults(sc, k['g']) > 0)
    od_after = sum(1 for k in sc.ticks if k['t'] > stop and V.order_faults(sc, k['g']) > 0)
    loud = None
    if cnt is not None:
        loud = sum(v[1] for tick, v in cnt.items() if tick > stop)
    return {'sorted': t['sorted'], 'od_all': od_all, 'od_after': od_after, 'loud': loud, 'stop': stop}


def main(argv):
    arms = []
    only = None
    for a in argv[1:]:
        if a.startswith('--only='):
            only = a[7:].split(',')
            continue
        name, _, rest = a.partition('=')
        arms.append((name, [read_sample(d) for d in rest.split(',') if d]))
    if len(arms) < 2:
        print(__doc__)
        return 2
    names = []
    for n, sc in arms[-1][1][0][0].items():
        if only is not None and not any(n.startswith(p) for p in only):
            continue
        if max(len(k['subs']) for k in sc.ticks) >= 2:
            names.append(n)
    print('# two liquids or more: %d scenes of %s\'s first sample; arms %s' % (len(names), arms[-1][0], ', '.join(a[0] for a in arms)))
    print('\n| scene | ' + ' | '.join('%s: sorted from (a sample); drawn order ticks, run / after the stop; loud pairs of two classes after the stop' % a[0] for a in arms) + ' | %s beyond every other arm |' % arms[-1][0])
    print('|' + ' --- |' * (len(arms) + 2))
    flagged = []
    for n in names:
        cells = []
        vals = []
        for name, samples in arms:
            ms = []
            for scenes, cnt in samples:
                if n in scenes:
                    ms.append(measures(scenes[n], cnt.get(n)))
            vals.append(ms)
            if not ms:
                cells.append('not run')
                continue
            cells.append('%s; %s; %s' % ('/'.join('never' if m['sorted'] is None else str(m['sorted']) for m in ms),
                                         ' '.join('%d/%d' % (m['od_all'], m['od_after']) for m in ms),
                                         '/'.join('-' if m['loud'] is None else str(m['loud']) for m in ms)))
        mine = vals[-1]
        why = []
        if mine and all(v for v in vals[:-1]):
            s_mine = min(INF if m['sorted'] is None else m['sorted'] for m in mine)
            if all(s_mine > max(INF if m['sorted'] is None else m['sorted'] for m in v) + 10 for v in vals[:-1]):
                why.append('sorted from')
            o_mine = min(m['od_after'] for m in mine)
            if all(o_mine > max(m['od_after'] for m in v) + 10 for v in vals[:-1]):
                why.append('drawn order ticks')
        if why:
            flagged.append(n)
        print('| %s | %s | %s |' % (n, ' | '.join(cells), ', '.join(why)))
    print('\n%s beyond every other arm in %d of %d scenes%s' % (arms[-1][0], len(flagged), len(names), ': ' + ', '.join(flagged) if flagged else ''))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
