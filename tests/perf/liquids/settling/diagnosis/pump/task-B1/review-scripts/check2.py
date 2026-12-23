import os, re, glob

REPO = "/Users/zholobov/src/gd-alchemy-proto"
S = os.path.join(REPO, "tests/perf/liquids/settling")
REC = os.path.join(S, "logs/record")
ARM = os.path.join(S, "logs/record_width")
D = os.path.join(S, "diagnosis")

def rows(path):
    return [l for l in open(path) if l.startswith("ROW ")]

def key(row, k, inm=False):
    if inm:
        row = row[row.find('"m": {'):]
    m = re.search(r'"%s": (-?\d+)' % k, row)
    return int(m.group(1)) if m else None

print("bare above_max, live, largest by box (logs/record):")
cnt = 0
vals = []
for p in sorted(glob.glob(os.path.join(REC, "width__width_*.log"))):
    if "vessel" in p:
        continue
    r = rows(p)[0]
    am = key(r, "above_max", True)
    vals.append((os.path.basename(p), am))
    if am and am > 0:
        cnt += 1
print(vals)
print("bare boxes with above_max > 0:", cnt, "range", min(v for _, v in vals if v), max(v for _, v in vals))

v = rows(os.path.join(ARM, "width__width_vessel.log"))[0]
print("vessel rest", key(v, "rest"), "hash", key(v, "hash"))

for g in [os.path.join(REC, "gates.log")]:
    t = open(g).read()
    print("record gates lines", len([l for l in t.splitlines() if l.startswith("GATE")]))
    print([l for l in t.splitlines() if l.startswith("GATE H") and " width:" in l])
