import json,sys
from fractions import Fraction
d=json.load(open(sys.argv[1])); W=d['w'];H=d['h']
p=d['p'];inv=d['inv_rho'];div=d['div'];ty=d['type'];pa=d['p_air']
FLUID=None
# discover type codes
print("types grid:")
for y in range(H): print(' '.join(str(ty[y*W+x]) for x in range(W)))
print("inv_rho grid:")
for y in range(H): print(' '.join('%6d'%(inv[y*W+x]) for x in range(W)))
print("div grid:")
for y in range(H): print(' '.join('%6d'%(div[y*W+x]) for x in range(W)))
print("p_air grid:")
for y in range(H): print(' '.join('%6d'%(pa[y*W+x]) for x in range(W)))
print("p grid:")
for y in range(H): print(' '.join('%6d'%(p[y*W+x]) for x in range(W)))

SCALE=1<<16
def fluid(x,y): return 0<=x<W and 0<=y<H and ty[y*W+x]==1
def side(x,y):
    if x<0 or y<0 or x>=W or y>=H: return 2
    return ty[y*W+x]
def terms(src,x,y,exact=False):
    c=y*W+x; ic=inv[c]; ws=0; wp=0
    for dx,dy in ((-1,0),(1,0),(0,-1),(0,1)):
        nx,ny=x+dx,y+dy; t=side(nx,ny)
        if t==2: continue
        n=ny*W+nx; w=ic; pn=pa[n]
        if t==1:
            if ny>y: w=inv[n]
            elif ny==y: w=(ic+inv[n])//2
            pn=src[n]
        ws+=w; wp+=w*pn
    return ws,wp
def sweep_int(src):
    dst=[0]*(W*H); flips=[]
    for y in range(H):
        for x in range(W):
            c=y*W+x; cur=src[c]; out=0
            if ty[c]==1:
                ws,wp=terms(src,x,y)
                if ws:
                    num=wp-div[c]*SCALE
                    q=abs(num)//ws; pn=-q if num<0 else q
                    out = cur if abs(pn-cur)<=1 else pn
            if out!=cur: flips.append((x,y,cur,out))
            dst[c]=out
    return dst,flips
def sweep_exact(src):
    dst=[0.0]*(W*H)
    for y in range(H):
        for x in range(W):
            c=y*W+x
            if ty[c]==1:
                ws,wp=terms(src,x,y)
                if ws: dst[c]=(wp-div[c]*SCALE)/ws
    return dst
cells=[(x,y) for y in range(H) for x in range(W) if ty[y*W+x]==1]
# integer: 4 sweeps
src=list(p)
for k in range(4):
    dst,fl=sweep_int(src)
    print("int sweep",k,"flips",len(fl),"max|d|",max((abs(o-c) for _,_,c,o in fl),default=0))
    src=dst
print("int after 4 sweeps == start:", src==p)
# exact from same start
src=[float(v) for v in p]
for k in range(4000):
    src=sweep_exact(src)
    if k in (0,1,39,399,3999):
        dev=max(abs(src[y*W+x]-p[y*W+x]) for x,y in cells)
        print("exact sweep",k+1,"max |p - p_start|", float(dev))
fix=src
print("exact fixed point (rounded) grid rows 4..10:")
for y in range(4,11): print(' '.join('%9.2f'%float(fix[y*W+x]) for x in range(1,7)))
print("start minus fixed point:")
for y in range(4,11): print(' '.join('%7.2f'%float(p[y*W+x]-fix[y*W+x]) for x in range(1,7)))
# Jacobi iteration matrix eigenvalues
import numpy as np
idx={c:i for i,c in enumerate(cells)}; N=len(cells); M=np.zeros((N,N))
for (x,y),i in idx.items():
    c=y*W+x; ic=inv[c]; ws=0; row={}
    for dx,dy in ((-1,0),(1,0),(0,-1),(0,1)):
        nx,ny=x+dx,y+dy; t=side(nx,ny)
        if t==2: continue
        n=ny*W+nx; w=ic
        if t==1:
            if ny>y: w=inv[n]
            elif ny==y: w=(ic+inv[n])//2
            row[(nx,ny)]=w
        ws+=w
    for k2,w in row.items(): M[i,idx[k2]]=w/ws
ev=np.linalg.eigvals(M); ev=sorted(ev,key=lambda z:z.real)
print("Jacobi matrix: most negative eigenvalue %.5f, largest %.5f; per-40-iteration factor %.4f"%(ev[0].real,ev[-1].real,abs(ev[0].real)**40))
