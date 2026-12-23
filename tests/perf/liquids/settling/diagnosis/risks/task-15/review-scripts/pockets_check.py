import re
P = "/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling/logs/risks/pockets/pockets.log"
rows = []
for line in open(P):
    if line.startswith("ROW "):
        g = lambda k: int(re.search(r'"%s": (-?\d+)' % k, line).group(1))
        sc = re.search(r'"scene": "([^"]*)"', line).group(1)
        rows.append(dict(scene=sc, p=g("p_most"), f=g("face_most"), st=g("stopped"), rp=g("rest_p_most"), fs=g("first_sleep"), made=g("pocket_made"), el=g("error_lines")))
old = {("cold",6,1):(13594569,263505348),("cold",10,1):(14323198,597558576),("cold",6,2):(14123262,243721735),("cold",10,2):(14189977,211480291),
       ("rest",6,1):(11943723,172391876),("rest",6,2):(14989815,195485160),("rest",10,1):(11260819,248735067),("rest",10,2):(12367356,388398058)}
top = (1<<31)-1
ratios = []; lower = higher = 0
for kind, d, n in [("cold",6,1),("cold",10,1),("cold",6,2),("cold",10,2),("rest",6,1),("rest",6,2),("rest",10,1),("rest",10,2)]:
    sel = [r for r in rows if r["scene"].startswith("pockets:%s:%d:%d:" % (kind, d, n))]
    pm = max(r["p"] for r in sel); fm = max(r["f"] for r in sel)
    stopped = [(r["scene"], r["st"]) for r in sel if r["st"] >= 0]
    ratios.append(pm / old[(kind,d,n)][0])
    if fm < old[(kind,d,n)][1]: lower += 1
    else: higher += 1
    print(kind, d, n, len(sel), "stopped", stopped, "p_most", pm, "face", fm, "(%d %%)" % (fm*100//top), "old%%", old[(kind,d,n)][1]*100//top, "ratio p %.2f" % ratios[-1], "rest_p", sorted(set(r["rp"] for r in sel)))
print("ratio range %.2f to %.2f" % (min(ratios), max(ratios)), "faces lower", lower, "higher", higher)
cold = [r for r in rows if r["scene"].startswith("pockets:cold")]
sl = [r["fs"] for r in cold if r["fs"] >= 0]
print("cold with a first sleep:", len(sl), "range", min(sl), max(sl))
print("rest first sleeps", set(r["fs"] for r in rows if r["scene"].startswith("pockets:rest")))
print("errors total", sum(r["el"] for r in rows), "made", sorted(set(r["made"] for r in rows)))
print("now p range", min(max(r["p"] for r in rows if r["scene"].startswith("pockets:%s:%d:%d:"%k)) for k in old), max(r["p"] for r in rows), "old p range", min(v[0] for v in old.values()), max(v[0] for v in old.values()))
