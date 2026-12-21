import sys, runpy
sys.argv=[sys.argv[0], sys.argv[1]]
# reuse definitions from jemu.py without its prints: exec selectively
src=open(sys.argv[0].replace('jemu2.py','jemu.py')).read().split('# integer: 4 sweeps')[0]
import io, contextlib
g={}
with contextlib.redirect_stdout(io.StringIO()):
    exec(src, g)
sweep_int=g['sweep_int']; sweep_exact=g['sweep_exact']; p=g['p']; W=g['W']; H=g['H']; cells=g['cells']
st=[list(p)]
s=list(p); flipsets=[]
for k in range(40):
    s,fl=sweep_int(s); st.append(s); flipsets.append(frozenset((x,y) for x,y,_,_ in fl))
print("40 sweeps: same flipping cell set every sweep:", len(set(flipsets))==1, "cells:", sorted(flipsets[0]))
print("even states all equal:", all(st[i]==st[0] for i in range(0,41,2)), "odd states all equal:", all(st[i]==st[1] for i in range(1,41,2)))
print("cycle table (x,y): even, odd")
for y in range(4,11):
    print(' '.join('%5d/%5d'%(st[0][y*W+x],st[1][y*W+x]) for x in range(1,7)))
def run_to(s0,n=4000):
    s=list(s0)
    for k in range(n):
        s2,fl=sweep_int(s)
        if not fl: return ("fixed point after %d sweeps"%k, s)
        s=s2
    # check cycle period
    hist=[]
    for k in range(10):
        s,fl=sweep_int(s); hist.append(tuple(s))
    per=next((d for d in range(1,10) if hist[-1]==hist[-1-d]),None)
    return ("no fixed point in %d sweeps; period %s, flips per sweep %d"%(n,per,len(fl)), s)
fx=list(p)
for k in range(4000): fx=sweep_exact(fx)
r=[int(round(v)) for v in fx]
print("from the exact fixed point rounded:", run_to(r)[0])
avg=[(a+b)//2 for a,b in zip(st[0],st[1])]
print("from the mean of the two cycle states:", run_to(avg)[0])
res,s_end=run_to(avg)
print("from rounded fixed point: end minus exact fixed point max", max(abs(run_to(r)[1][y*W+x]-fx[y*W+x]) for x,y in cells))
