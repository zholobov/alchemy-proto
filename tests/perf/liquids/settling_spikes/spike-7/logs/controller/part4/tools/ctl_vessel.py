#!/usr/bin/env python3
"""controller, 2026-12-25: the full-width vessel's runs side by side.
usage: ctl_vessel.py <tools dir> name=dir:scene ...
For each run: the stop, drawn-still from (the last drawn change, after the stop), motion 0 from, the drawn changes after
the stop, the run's first tick asleep (the end line's first_sleep),
the ticks the run went on after the stop, the late drawn changes by row, and the ticks whose net momentum jumps."""
import sys

sys.path.insert(0, sys.argv[1])
import verdict  # noqa: E402

JOLT = 400 * 10 ** 9


def main(argv):
    print('| run | stop | drawn-still from | motion 0 from | drawn changes after the stop | first asleep (the end line first_sleep) | ran after the stop | jolts after tick 12 (ticks) | late changes by row (row:cells, after stop+20) |')
    print('| --- | --- | --- | --- | --- | --- | --- | --- | --- |')
    for arg in argv:
        name, _, rest = arg.partition('=')
        # a scene name itself holds colons: the dir ends at the first ':' after the last '/'
        cut = rest.find(':', rest.rfind('/'))
        d, scene = rest[:cut], rest[cut + 1:]
        scs = verdict.parse_dir(d)
        if scene not in scs:
            print('| %s | scene %s not in %s (%s) |' % (name, scene, d, ', '.join(sorted(scs))))
            continue
        sc = scs[scene]
        tm = verdict.times(sc)
        st = verdict.stillness(sc)
        stop = tm['stop']
        ts = [t['t'] for t in sc.ticks]
        fs = sc.res.get('first_sleep', -1)
        first_asleep = (fs - stop) if fs >= 0 else None
        jolts = []
        for a, b in zip(sc.ticks, sc.ticks[1:]):
            if b['t'] <= 12:
                continue
            if max(abs(b['px'] - a['px']), abs(b['py'] - a['py'])) > JOLT:
                jolts.append(b['t'])
        rows = {}
        for a, b in zip(sc.ticks, sc.ticks[1:]):
            if b['t'] <= stop + 20:
                continue
            for i, (x, y) in enumerate(zip(a['g'], b['g'])):
                if x != y:
                    rows[i // sc.w] = rows.get(i // sc.w, 0) + 1
        rowtxt = ' '.join('%d:%d' % (r, n) for r, n in sorted(rows.items())) or '-'
        fmt = lambda v: '-' if v is None else ('+%d' % v if isinstance(v, int) else str(v))
        print('| %s | %d | %s | %s | %d | %s | %d | %d (%s) | %s |' % (
            name, stop, fmt(tm['still']), fmt(tm['motion0']), st['changes_after_stop'], fmt(first_asleep),
            ts[-1] - stop, len(jolts), ' '.join(str(j) for j in jolts[:12]) + (' ...' if len(jolts) > 12 else ''), rowtxt))


if __name__ == '__main__':
    main(sys.argv[2:])
