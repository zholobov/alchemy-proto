"""The flows of each liquid across one face between two rows, by what carried them (the trace of energy.py):
the settle stage's vertical exchanges (loud or quiet pair), its single transfers (level in a quiet pair, relief in a loud one),
and the substep's own motion (advection). Positive is down, into the lower row. In cells per window of ticks.
Also: the vertical loud exchanges' amounts by the room the lower cell had.
usage: rowflow.py <trace.pkl> <lower row> [first tick] [last tick] [window]"""
import pickle, collections, sys
sys.path.insert(0, __import__('os').path.dirname(__import__('os').path.abspath(__file__)))
from load import *
NAME = {8: 'mercury', 4: 'water'}
def main():
    prt, prb, evs, evx, eva = pickle.load(open(sys.argv[1], 'rb'))
    row = int(sys.argv[2])
    t0 = int(sys.argv[3]) if len(sys.argv) > 3 else 15
    t1 = int(sys.argv[4]) if len(sys.argv) > 4 else 140
    win = int(sys.argv[5]) if len(sys.argv) > 5 else 10
    kind = {}
    for e in evx:
        if e['ax'] != 'v': continue
        base = 'exchange, ' + ('loud' if e['loud'] else 'quiet') + ' pair'
        for i in e['c1'] + e['c2'] + [e['g1'], e['r1'], e['g2'], e['r2']]:
            if i >= 0: kind[(e['t'], e['k'], e['ph'], i)] = base
    for e in evs:
        if e['ax'] != 'v': continue
        base = 'single transfer, ' + ('relief (loud pair)' if e['relief'] else 'level (quiet pair)')
        for i in e['c'] + [e['giver'], e['recv']]:
            if i >= 0: kind.setdefault((e['t'], e['k'], e['ph'], i), base)
    by = collections.defaultdict(list)
    for e in eva: by[(e['t'], e['k'], e['i'])].append(e)
    acc = collections.defaultdict(lambda: collections.defaultdict(float))
    room = collections.defaultdict(lambda: collections.defaultdict(float))
    for e in evx:
        if e['ax'] != 'v' or not (t0 <= e['t'] <= t1): continue
        w = (e['t'] // win) * win
        f = e['fb']
        cls = 'lower cell under half full' if f < F1 // 2 else ('lower cell half to 15/16 full' if f < F1 * 15 // 16 else 'lower cell 15/16 full or more')
        room[w][('loud: ' if e['loud'] else 'quiet: ') + cls] += e['v'] / F1
    def rowof(py): return py >> 16
    for (t, k) in sorted(prt):
        if not (t0 <= t <= t1): continue
        prev = prb.get(t - 1) if k == 0 else prt.get((t, k - 1))
        w = (t // win) * win
        for i, r in prt[(t, k)].items():
            es = sorted(by.get((t, k, i), []), key=lambda e: e['ph'])
            n = NAME[r['sub']]
            # advection: from prev to the state before the first order
            if prev and i in prev:
                b = prev[i]
                py1 = es[0]['py'] if es else r['py']
                if rowof(b['py']) == row - 1 and rowof(py1) == row: acc[w][n + ' | the substep\'s own motion'] += b['amount'] / F1
                if rowof(b['py']) == row and rowof(py1) == row - 1: acc[w][n + ' | the substep\'s own motion'] -= b['amount'] / F1
            for j, e in enumerate(es):
                if j + 1 < len(es): a1, py1 = es[j + 1]['amount'], es[j + 1]['py']
                else: a1, py1 = r['amount'], r['py']
                kd = kind.get((t, k, e['ph'], i))
                if kd is None: continue
                r0, r1 = rowof(e['py']), rowof(py1)
                # amount in the lower row before and after
                low0 = e['amount'] if r0 == row else 0
                low1 = a1 if r1 == row else 0
                if r0 in (row - 1, row) and r1 in (row - 1, row):
                    acc[w][n + ' | ' + kd] += (low1 - low0) / F1
    ws = sorted(acc)
    kinds = sorted({k for w in acc.values() for k in w})
    print('## flow down (+) or up (-) across the face between rows %d and %d, cells of liquid a window of %d ticks' % (row - 1, row, win))
    print('what'.ljust(52) + ' '.join('%7d' % w for w in ws) + '     all')
    for kd in kinds:
        print(kd.ljust(52) + ' '.join('%7.2f' % acc[w][kd] for w in ws) + ' %7.2f' % sum(acc[w][kd] for w in ws))
    print('## the vertical exchanges\' amounts (cells of each of the two liquids), by the pair\'s gate and the lower cell\'s fill before it')
    kinds = sorted({k for w in room.values() for k in w})
    ws = sorted(room)
    print('what'.ljust(52) + ' '.join('%7d' % w for w in ws) + '     all')
    for kd in kinds:
        print(kd.ljust(52) + ' '.join('%7.2f' % room[w][kd] for w in ws) + ' %7.2f' % sum(room[w][kd] for w in ws))
    print('## the lower row at the end of each window\'s first tick: mercury, water (cells)')
    for w in ws:
        recs = prt.get((max(w, t0), 11))
        if recs:
            print('tick %3d: mercury %.2f water %.2f' % (max(w, t0), sum(r['amount'] for r in recs.values() if r['sub'] == 8 and rowof(r['py']) == row) / F1, sum(r['amount'] for r in recs.values() if r['sub'] == 4 and rowof(r['py']) == row) / F1))
main()
