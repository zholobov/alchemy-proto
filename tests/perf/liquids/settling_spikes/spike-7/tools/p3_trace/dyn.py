"""What the substep's own motion (stages 1 to 14: the pressure solve, gravity, advection) does to the liquid's height between
two runs of the settle stage, from the same trace as energy.py. For a particle: height before this substep's settle stage
(its first EVA line of the substep, else its PRT line) less its height after the last substep's settle stage.
usage: dyn.py <trace.pkl> [first tick] [last tick] [window]"""
import pickle, collections, sys
sys.path.insert(0, __import__('os').path.dirname(__import__('os').path.abspath(__file__)))
from load import *
from follow import ident_maps
RHO = {8: 13.5, 4: 1.0}
NAME = {8: 'mercury', 4: 'water'}
def main():
    prt, prb, evs, evx, eva = pickle.load(open(sys.argv[1], 'rb'))
    t0 = int(sys.argv[2]) if len(sys.argv) > 2 else 15
    t1 = int(sys.argv[3]) if len(sys.argv) > 3 else 140
    win = int(sys.argv[4]) if len(sys.argv) > 4 else 10
    maps = ident_maps(prt, prb)
    first = {}
    for e in eva:
        key = (e['t'], e['k'], e['i'])
        if key not in first or e['ph'] < first[key]['ph']: first[key] = e
    acc = collections.defaultdict(lambda: collections.defaultdict(float))
    for (t, k) in sorted(prt):
        if t < t0 or t > t1: continue
        if k == 0:
            prev = prb.get(t - 1)
        else:
            prev = prt.get((t, k - 1))
        if prev is None: continue
        for i, r in prt[(t, k)].items():
            if i not in prev: continue
            b = prev[i]
            e = first.get((t, k, i))
            py = e['py'] if e else r['py']
            vy = e['vy'] if e else r['vy']
            vx = e['vx'] if e else r['vx']
            dh = -(py - b['py']) / P1
            a = b['amount'] / F1
            w = acc[(t // win) * win]
            n = NAME[b['sub']]
            w[n + (' rises' if dh > 0 else ' falls') + (' in a FLUID cell' if b['type'] == 1 else ' in an AIR cell')] += RHO[b['sub']] * a * dh
            w[n + ' KE change'] += RHO[b['sub']] * a * ((vx * vx + vy * vy) - (b['vx'] ** 2 + b['vy'] ** 2)) / 2 / 16384.0 / 16384.0
    kinds = sorted({k for w in acc.values() for k in w})
    ws = sorted(acc)
    print('potential energy change by the substep\'s own motion (water cell-heights), by what moved and the type of the cell it stood in; and its kinetic energy change')
    print('what'.ljust(34) + ' '.join('%8d' % w for w in ws) + '      all')
    for kd in kinds:
        print(kd.ljust(34) + ' '.join('%8.2f' % acc[w][kd] for w in ws) + ' %8.2f' % sum(acc[w][kd] for w in ws))
main()
