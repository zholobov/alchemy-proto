"""Spike 7 part 3: what each act of the flat settle stage does to the liquid's height and motion, from a trace
(settling_probe.gd with SPK_TRC3; lines PRT, EVA, EVS, EVX). usage: energy.py <trace.pkl made by load.py> [first tick] [last tick] [window]
For every order applied (an EVA line) the particle's state before the apply is on the line and its state after is the next
EVA of the same particle in the substep or the substep's PRT line. Each apply is put under the act that ordered it:
  X = an exchange (step 3), S = a single transfer (step 2); v/h = the pair's axis; L/q = the pair loud or quiet;
  cross = a whole particle crossing (with change included), share = an amount passed between two particles of one key.
Columns per window of ticks: applies; cells of liquid moved up (+) or down (-) a row-height (amount * rows, signed up);
the potential energy change (density * amount * height, in cell-heights of water); the kinetic energy removed or given
(density * amount * (vx^2 + vy^2) / 2 in units of QUIET_SPEED_Q^2 a cell of water)."""
import pickle, collections, sys
sys.path.insert(0, __import__('os').path.dirname(__import__('os').path.abspath(__file__)))
from load import *
RHO = {8: 13.5, 4: 1.0}
Q = 16384.0
def main():
    prt, prb, evs, evx, eva = pickle.load(open(sys.argv[1], 'rb'))
    t0 = int(sys.argv[2]) if len(sys.argv) > 2 else 14
    t1 = int(sys.argv[3]) if len(sys.argv) > 3 else 140
    win = int(sys.argv[4]) if len(sys.argv) > 4 else 10
    kind = {}
    for e in evx:
        base = 'X' + e['ax'] + ('L' if e['loud'] else 'q')
        for i in e['c1']: kind[(e['t'], e['k'], e['ph'], i)] = base + ' cross dn' if e['ax'] == 'v' else base + ' cross'
        for i in e['c2']: kind[(e['t'], e['k'], e['ph'], i)] = base + ' cross up' if e['ax'] == 'v' else base + ' cross'
        for g, r, ch in ((e['g1'], e['r1'], e['ch1']), (e['g2'], e['r2'], e['ch2'])):
            if g >= 0:
                kind[(e['t'], e['k'], e['ph'], g)] = base + (' change' if ch else ' share')
                kind[(e['t'], e['k'], e['ph'], r)] = base + (' change' if ch else ' share')
    for e in evs:
        base = 'S' + e['ax'] + ('L' if e['loud'] else 'q') + (' relief' if e['relief'] else ' level')
        for i in e['c']: kind.setdefault((e['t'], e['k'], e['ph'], i), base + ' cross')
        if e['giver'] >= 0:
            kind.setdefault((e['t'], e['k'], e['ph'], e['giver']), base + (' change' if e['change'] else ' share'))
            kind.setdefault((e['t'], e['k'], e['ph'], e['recv']), base + (' change' if e['change'] else ' share'))
    by = collections.defaultdict(list)
    for e in eva: by[(e['t'], e['k'], e['i'])].append(e)
    acc = collections.defaultdict(lambda: collections.defaultdict(lambda: [0, 0.0, 0.0, 0.0]))
    for (t, k, i), es in by.items():
        if t < t0 or t > t1: continue
        es.sort(key=lambda e: e['ph'])
        final = prt[(t, k)].get(i)
        for n, e in enumerate(es):
            if n + 1 < len(es):
                a = es[n + 1]; after = (a['amount'], a['px'], a['py'], a['vx'], a['vy'])
            elif final is not None:
                after = (final['amount'], final['px'], final['py'], final['vx'], final['vy'])
            else:
                after = (0, e['px'], e['py'], e['vx'], e['vy'])
            rho = RHO[e['sub']]
            h0, h1 = -e['py'] / P1, -after[2] / P1
            a0, a1 = e['amount'] / F1, after[0] / F1
            kd = kind.get((t, k, e['ph'], i), '?')
            w = acc[(t // win) * win][kd]
            w[0] += 1
            w[1] += a1 * h1 - a0 * h0
            w[2] += rho * (a1 * h1 - a0 * h0)
            w[3] += rho * (a1 * (after[3] ** 2 + after[4] ** 2) - a0 * (e['vx'] ** 2 + e['vy'] ** 2)) / 2 / Q / Q
    kinds = sorted({k for w in acc.values() for k in w})
    ws = sorted(acc)
    for col, title in ((0, 'applies'), (1, 'liquid moved up (+) or down (-), cells * rows'), (2, 'potential energy change (water cell-heights)'), (3, 'kinetic energy change (water cells at S5 speed)')):
        print('## ' + title)
        print('act'.ljust(20) + ' '.join('%8d' % w for w in ws) + '      all')
        for kd in kinds:
            vals = [acc[w][kd][col] for w in ws]
            fmt = '%8d' if col == 0 else '%8.2f'
            print(kd.ljust(20) + ' '.join(fmt % v for v in vals) + ' ' + (fmt % sum(vals)))
        print('all'.ljust(20) + ' '.join(('%8d' if col == 0 else '%8.2f') % sum(acc[w][kd][col] for kd in kinds) for w in ws))
    print('## the state at the end of each window\'s first tick: potential energy (over the floor of row 10\'s bottom), kinetic energy, liquid standing over a cell under 15/16 full (cells)')
    for w in ws:
        recs = prt.get((max(w, t0), 11))
        if not recs: continue
        pe = sum(RHO[r['sub']] * r['amount'] / F1 * (11 - r['py'] / P1) for r in recs.values())
        ke = sum(RHO[r['sub']] * r['amount'] / F1 * (r['vx'] ** 2 + r['vy'] ** 2) / 2 / Q / Q for r in recs.values())
        print('tick %3d: PE %8.2f KE %8.2f' % (max(w, t0), pe, ke))
main()
