import pickle,collections,sys
sys.path.insert(0, __import__('os').path.dirname(__import__('os').path.abspath(__file__)))
from load import *
def ident_maps(prt, prb):
    """index after tick t's boundary for a particle index at the end of tick t's last substep (matched on substance and the five motion words; amounts may change by a mend/merge/split)."""
    maps = {}
    for t in sorted(prb):
        if (t, 11) not in prt: continue
        before, after = prt[(t, 11)], prb[t]
        key = lambda r: (r['sub'], r['px'], r['py'], r['vx'], r['vy'])
        idx = collections.defaultdict(list)
        for i, r in after.items(): idx[key(r)].append(i)
        m = {}
        for i, r in before.items():
            c = idx.get(key(r), [])
            same = [j for j in c if after[j]['amount'] == r['amount']]
            if len(same) == 1: m[i] = same[0]
            elif len(c) == 1: m[i] = c[0]
            elif len(same) > 1: m[i] = same[0]
            else: m[i] = None
        maps[t] = m
    return maps
def follow(prt, prb, eva, maps, t0, k0, i0, t1):
    """rows (t, k, i, rec, [events]) of particle i0 (its index in tick t0) from (t0,k0) to tick t1."""
    ev = collections.defaultdict(list)
    for e in eva: ev[(e['t'], e['k'], e['i'])].append(e)
    out = []
    i = i0
    t, k = t0, k0
    while t <= t1 and i is not None:
        if (t, k) not in prt or i not in prt[(t, k)]:
            out.append((t, k, i, None, ev.get((t, k, i), [])))
        else:
            out.append((t, k, i, prt[(t, k)][i], ev.get((t, k, i), [])))
        k += 1
        if k == 12:
            ni = maps.get(t, {}).get(i)
            if ni is None:
                out.append((t, 'B', i, None, []))
            elif prb[t][ni]['amount'] != prt[(t, 11)][i]['amount'] if i in prt[(t,11)] else False:
                out.append((t, 'B', ni, prb[t][ni], []))
            i = ni
            k = 0; t += 1
    return out
OPS = {1: 'CROSS', 2: 'GIVE', 4: 'RECV', 8: 'HOLDER', 16: 'UPPER', 32: 'EVEN', 64: 'PAY'}
def opname(op): return '+'.join(n for b, n in OPS.items() if op & b and b in (1, 2, 4, 64))
def show(rows, name):
    print('--- %s' % name)
    print('tick sub idx | cell(x,y) in-cell x,y (1/100) | vel x,y | amount | cell type, p | the settle stage\'s orders this substep (phase: order, amount passed; position and velocity before the apply)')
    for t, k, i, r, es in rows:
        if r is None:
            print('%3d %2s %3d | gone (merged or emptied)' % (t, str(k), i)); continue
        cx, cy = r['px'] >> 16, r['py'] >> 16
        fx, fy = (r['px'] & 65535) * 100 // 65536, (r['py'] & 65535) * 100 // 65536
        evtxt = '; '.join('ph%d %s d %d from (%d,%d)+%02d,%02d v %d,%d' % (e['ph'], opname(e['op']), e['d'], e['px'] >> 16, e['py'] >> 16, (e['px'] & 65535) * 100 // 65536, (e['py'] & 65535) * 100 // 65536, e['vx'], e['vy']) for e in es)
        print('%3d %2s %3d | (%2d,%2d) %02d,%02d | %7d %7d | %7d | %d %6d | %s' % (t, str(k), i, cx, cy, fx, fy, r['vx'], r['vy'], r['amount'], r['type'], r['p'], evtxt))
if __name__ == '__main__':
    prt, prb, evs, evx, eva = pickle.load(open(sys.argv[1], 'rb'))
    maps = ident_maps(prt, prb)
    t0, k0, i0, t1 = int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4]), int(sys.argv[5])
    show(follow(prt, prb, eva, maps, t0, k0, i0, t1), 'particle %d of tick %d' % (i0, t0))
