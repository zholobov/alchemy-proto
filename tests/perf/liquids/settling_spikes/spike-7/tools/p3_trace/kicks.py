"""Where the substep's own motion gives a particle upward speed (the trace of energy.py). For every particle and substep:
dv = its vertical velocity before this substep's settle stage less its velocity after the last one's (up is negative).
A particle in free flight gains +3276 (gravity); one at rest in a pool 0. An upward gain (dv < 0) is counted with the
particle's place in its cell, the cell's type and fill, what stands in the cell, and the last order of the settle
stage that moved the particle or its amount.  usage: kicks.py <trace.pkl> [first tick] [last tick]"""
import pickle, collections, sys
sys.path.insert(0, __import__('os').path.dirname(__import__('os').path.abspath(__file__)))
from load import *
from follow import ident_maps
RHO = {8: 13.5, 4: 1.0}
NAME = {8: 'mercury', 4: 'water'}
def main():
    prt, prb, evs, evx, eva = pickle.load(open(sys.argv[1], 'rb'))
    t0 = int(sys.argv[2]) if len(sys.argv) > 2 else 20
    t1 = int(sys.argv[3]) if len(sys.argv) > 3 else 125
    maps = ident_maps(prt, prb)
    kind = {}
    for e in evx:
        base = 'exchange ' + e['ax'] + (' loud' if e['loud'] else ' quiet')
        for i in e['c1'] + e['c2']: kind[(e['t'], e['k'], e['ph'], i)] = base + ': crossed'
        for g, r, ch in ((e['g1'], e['r1'], e['ch1']), (e['g2'], e['r2'], e['ch2'])):
            if g >= 0:
                kind[(e['t'], e['k'], e['ph'], g)] = base + (': crossed with change' if ch else ': gave a share')
                kind[(e['t'], e['k'], e['ph'], r)] = base + ': received'
    for e in evs:
        base = 'single ' + e['ax'] + (' relief' if e['relief'] else ' level')
        for i in e['c']: kind.setdefault((e['t'], e['k'], e['ph'], i), base + ': crossed')
        if e['giver'] >= 0:
            kind.setdefault((e['t'], e['k'], e['ph'], e['giver']), base + (': crossed with change' if e['change'] else ': gave a share'))
            kind.setdefault((e['t'], e['k'], e['ph'], e['recv']), base + ': received')
    by = collections.defaultdict(list)
    for e in eva: by[(e['t'], e['k'], e['i'])].append(e)
    last = {}   # particle index (current tick's) -> (kind of the last order that crossed it or gave it amount, substeps ago)
    gain = collections.defaultdict(lambda: collections.Counter())
    for (t, k) in sorted(prt):
        prev = prb.get(t - 1) if k == 0 else prt.get((t, k - 1))
        if k == 0 and (t - 1) in maps:
            m = maps[t - 1]
            last = {m[i]: v for i, v in last.items() if m.get(i) is not None}
        cur = prt[(t, k)]
        fill = collections.Counter(); merc = collections.Counter()
        if prev:
            for r in prev.values():
                fill[cell(r)] += r['amount']
                if r['sub'] == 8: merc[cell(r)] += r['amount']
        for i, r in cur.items():
            es = sorted(by.get((t, k, i), []), key=lambda e: e['ph'])
            if prev and i in prev and t0 <= t <= t1:
                b = prev[i]
                vy = es[0]['vy'] if es else r['vy']
                dv = vy - b['vy']
                if dv < 0:
                    fy = (b['py'] & 65535) / 65536.0
                    c = cell(b)
                    where = 'top half of its cell' if fy < 0.5 else 'bottom half'
                    typ = 'FLUID' if b['type'] == 1 else 'AIR'
                    # how much of the cell's liquid lies above this particle's place if the cell were stratified and settled: fill from the bottom
                    high = 'over the cell\'s own liquid (place above the fill line)' if (1 - fy) * F1 > fill[c] else 'inside the fill'
                    lk = last.get(i, ('none in the trace', 0))
                    ago = t * 12 + k - lk[1]
                    age = 'within 12 substeps' if ago <= 12 else 'earlier'
                    n = NAME[b['sub']]
                    imp = RHO[b['sub']] * b['amount'] / F1 * (-dv) / 3276.0
                    gain[n + ' | by place'][where + ', ' + typ + ' cell, ' + high] += imp
                    gain[n + ' | by the last order that set it down or fed it'][lk[0] + ' (' + age + ')'] += imp
                    gain[n + ' | count'][where] += 1
            for e in es:
                kd = kind.get((t, k, e['ph'], i), '?')
                if 'crossed' in kd or 'received' in kd:
                    last[i] = (kd, t * 12 + k)
    for title in sorted(gain):
        print('## upward speed given by the substep\'s own motion, as impulse (density * amount in cells * speed gained, in substeps of gravity): ' + title)
        tot = sum(gain[title].values())
        for kd, v in gain[title].most_common():
            print('  %10.1f  %5.1f %%  %s' % (v, 100 * v / tot, kd))
main()
