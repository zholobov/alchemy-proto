# usage: python3 trace_sum.py <trace log> : refusals and reliefs grouped by pair, with first/last substep and face words.
import sys, re, collections
ref = collections.defaultdict(list); rel = collections.defaultdict(list)
for l in open(sys.argv[1]):
    m = re.match(r'\s+(?:REFUSED|WOULD-REFUSE\(V2a\)) (\w+) pair (\S+ \S+) flow (-?\d+) net (-?\d+) dcomp (-?\d+)', l)
    if m:
        ref[(m.group(2), m.group(1), int(m.group(5)) < 0)].append(int(m.group(3)))
    m = re.match(r'\s+RELIEF sub (\d+) (\w) (\S+ \S+) flow (-?\d+) kind (\d+)', l)
    if m:
        rel[(m.group(3), m.group(2), m.group(5))].append((int(m.group(1)), int(m.group(4))))
print('refusals by (pair, kind, dcomp<0): count, face words min..max')
for k, v in sorted(ref.items(), key=lambda kv: -len(kv[1])):
    print('  ', k, len(v), min(v), max(v))
print('reliefs by (pair, H/V, kind): count, first sub (tick), last sub (tick), face words min..max')
for k, v in sorted(rel.items(), key=lambda kv: kv[1][0][0]):
    subs = [x[0] for x in v]; fl = [x[1] for x in v]
    print('  ', k, len(v), subs[0], '(%d)' % (subs[0] // 12 + 1), subs[-1], '(%d)' % (subs[-1] // 12 + 1), min(fl), max(fl))
