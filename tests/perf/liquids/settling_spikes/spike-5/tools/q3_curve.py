import re, sys
def curve(p):
    out={}; stop=None
    for line in open(p,errors='replace'):
        m=re.match(r'T (\d+) live (\d+) moving (\d+) nonzero (\d+) top (-?\d+) skipped (\d+) \| fill_most (\d+) over (\d+) holes (\d+) short (\d+) spread (-?\d+) unsorted (\d+)',line)
        if m: out[int(m.group(1))]=dict(live=int(m.group(2)),moving=int(m.group(3)),holes=int(m.group(9)),short=int(m.group(10)),spread=int(m.group(11)),uns=int(m.group(12)),most=int(m.group(7)))
        m=re.match(r'SCENE \S+ \| stop (-?\d+)',line)
        if m: stop=int(m.group(1))
    return out,stop
arms=[(a.split('=')[0],)+curve(a.split('=')[1]) for a in sys.argv[1:]]
print('after the stop | '+' | '.join('%s (stop %s): unsorted q, moving, holes'%(n,st) for n,_,st in arms))
for d in range(-3,64,3):
    cells=[]
    for n,c,st in arms:
        r=c.get(st+d) if st is not None else None
        cells.append('%8d %5d %4d'%(r['uns'],r['moving'],r['holes']) if r else '       -     -    -')
    print('%+4d | %s'%(d,' | '.join(cells)))
for n,c,st in arms:
    last_holes=max([t for t in c if c[t]['holes']>0 and t>=st] or [st])-st
    peak=max(c[t]['spread'] for t in c if t>=st-5)
    big=max(c[t]['most'] for t in c if st-6<=t<=st+6)
    first_low=min([t for t in c if t>=st and all(c[u]['uns']<1000000 for u in c if u>=t)] or [0])-st
    print('%s: last tick with a hole +%d; greatest spread from the stop on %d q; fullest cell within 6 ticks of the stop %d q; unsorted under a cell for good from +%d'%(n,last_holes,peak,big,first_low))
