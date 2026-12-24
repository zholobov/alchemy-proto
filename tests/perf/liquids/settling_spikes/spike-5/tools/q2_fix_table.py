import re, sys
def read(p):
    out={}
    for line in open(p,errors='replace'):
        if line.startswith('FIXT '):
            name=line.split(' | ')[0][5:]
            g=lambda pat: re.search(pat,line).group(1)
            out[name]=dict(rest=g(r'at rest (-?\d+)'),sorted=g(r'sorted from (-?\d+)'),uns=g(r'unsorted (\d+) q'),spread=g(r'spread (\d+) q'),ohs=g(r'over (\d+) holes (\d+) short (\d+)'),live=g(r'live (\d+)'),books=g(r'equal to the start (\w+)'),bad=g(r'stage books bad (\d+)'),fixed=g(r'fixed point (-?\d+)'),ticks=g(r'ticks run (\d+)'),hash=g(r'hash (-?\d+)'))
    return out
def ohs(line): return line
arms=[(a.split('=')[0],read(a.split('=')[1])) for a in sys.argv[1:] if '=' in a]
only=[a for a in sys.argv[1:] if '=' not in a]
names=list(arms[0][1])
print('| fixture | '+' | '.join('%s: at rest, sorted from, unsorted q, spread q, books'%n for n,_ in arms)+' |')
print('| --- |'+' --- |'*len(arms))
for k in names:
    if only and not any(k.startswith(o) for o in only): continue
    cells=[]
    for n,rows in arms:
        r=rows.get(k)
        if not r: cells.append('-'); continue
        m=re.match(r'(\d+) holes (\d+) short (\d+)', r['ohs'])
        extra=''
        cells.append('%s, %s, %s, %s, %s%s'%(r['rest'],r['sorted'],r['uns'],r['spread'],'kept' if r['books']=='true' and r['bad']=='0' else 'BROKEN', extra))
    print('| %s | %s |'%(k,' | '.join(cells)))
