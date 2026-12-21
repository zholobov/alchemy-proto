## The Jacobi iteration matrix's ends for a uniform pool (walls on sides and floor, AIR above), by shape.
import numpy as np
for cols, rows in [(6,2),(6,3),(6,4),(6,5),(6,7),(5,7),(9,7),(16,7)]:
    cells=[(x,y) for y in range(rows) for x in range(cols)]; idx={c:i for i,c in enumerate(cells)}
    M=np.zeros((len(cells),)*2)
    for (x,y),i in idx.items():
        nb=[(x+dx,y+dy) for dx,dy in ((-1,0),(1,0),(0,-1),(0,1))]
        ws=0
        for nx,ny in nb:
            if ny<0: ws+=1; continue
            if 0<=nx<cols and ny<rows: ws+=1; M[i,idx[(nx,ny)]]=1
        M[i]/=ws
    ev=np.sort(np.linalg.eigvals(M).real)
    print("%2dx%d: most negative %.5f; decay of the checkerboard per sweep %.4f; per 40 sweeps %.3f"%(cols,rows,ev[0],1+ev[0],abs(ev[0])**40))
