import re, sys, collections, pickle, os
P1 = 65536
F1 = 1 << 20
W = 16
def load(path):
    prt = collections.defaultdict(dict)   # (tick, sub) -> i -> rec
    prb = collections.defaultdict(dict)   # tick -> i -> rec
    evs, evx, eva = [], [], []
    for line in open(path, errors='replace'):
        if line.startswith('PRT '):
            f = line.split()
            t, k = int(f[1]), int(f[2])
            prt[(t, k)][int(f[4])] = dict(sub=int(f[6]), amount=int(f[8]), px=int(f[10]), py=int(f[11]), vx=int(f[13]), vy=int(f[14]), credit=int(f[16]), type=int(f[18]), p=int(f[20]))
        elif line.startswith('PRB '):
            f = line.split()
            t = int(f[1])
            prb[t][int(f[3])] = dict(sub=int(f[5]), amount=int(f[7]), px=int(f[9]), py=int(f[10]), vx=int(f[12]), vy=int(f[13]), credit=int(f[15]), type=int(f[17]), p=int(f[19]))
        elif line.startswith('EVA '):
            f = line.split()
            eva.append(dict(t=int(f[1]), k=int(f[2]), ph=int(f[4]), i=int(f[6]), op=int(f[8]), sub=int(f[10]), amount=int(f[12]), d=int(f[14]), px=int(f[16]), py=int(f[17]), vx=int(f[19]), vy=int(f[20]), credit=int(f[22])))
        elif line.startswith('EVX '):
            m = re.match(r'EVX (\d+) (\d+) ph (\d+) pair (\d+) (\d+) (\w) loud (\d) fills (\d+) (\d+) down (\d+) up (\d+) v (\d+) pure (\d) paced (\d) \| down: crossers \[(.*?)\] giver (-?\d+) recv (-?\d+) share (\d+) change (\d) \| up: crossers \[(.*?)\] giver (-?\d+) recv (-?\d+) share (\d+) change (\d)', line)
            g = m.groups()
            ints = lambda s: [int(x) for x in s.split(',')] if s.strip() else []
            evx.append(dict(t=int(g[0]), k=int(g[1]), ph=int(g[2]), a=int(g[3]), b=int(g[4]), ax=g[5], loud=int(g[6]), fa=int(g[7]), fb=int(g[8]), down=int(g[9]), up=int(g[10]), v=int(g[11]), pure=int(g[12]), paced=int(g[13]),
                c1=ints(g[14]), g1=int(g[15]), r1=int(g[16]), s1=int(g[17]), ch1=int(g[18]), c2=ints(g[19]), g2=int(g[20]), r2=int(g[21]), s2=int(g[22]), ch2=int(g[23])))
        elif line.startswith('EVS '):
            m = re.match(r'EVS (\d+) (\d+) ph (\d+) pair (\d+) (\d+) (\w) loud (\d) grav (\d) relief (\d) fills (\d+) (\d+) classes (\d+) class (\d+) t (-?\d+) crossers \[(.*?)\] giver (-?\d+) recv (-?\d+) share (\d+) change (\d)', line)
            g = m.groups()
            ints = lambda s: [int(x) for x in s.split(',')] if s.strip() else []
            evs.append(dict(t=int(g[0]), k=int(g[1]), ph=int(g[2]), a=int(g[3]), b=int(g[4]), ax=g[5], loud=int(g[6]), grav=int(g[7]), relief=int(g[8]), fa=int(g[9]), fb=int(g[10]), n=int(g[11]), cls=int(g[12]), tt=int(g[13]),
                c=ints(g[14]), giver=int(g[15]), recv=int(g[16]), share=int(g[17]), change=int(g[18])))
    return prt, prb, evs, evx, eva
def cell(r):
    return (r['py'] >> 16) * W + (r['px'] >> 16)
if __name__ == '__main__':
    path = sys.argv[1]
    d = load(path)
    pickle.dump(d, open(path + '.pkl', 'wb'))
    print('loaded', len(d[0]), 'substep dumps', len(d[2]), 'EVS', len(d[3]), 'EVX', len(d[4]), 'EVA')
