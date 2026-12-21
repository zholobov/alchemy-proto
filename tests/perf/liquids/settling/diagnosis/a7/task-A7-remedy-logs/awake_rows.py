import sys, re, glob, json
rows = []
for f in sorted(glob.glob("*.log")):
    if f.startswith("gates"):
        continue
    for ln in open(f):
        if not ln.startswith("ROW {"):
            continue
        g = lambda k: (re.search(r'"%s": (-?\d+|"[^"]*"|true|false)' % k, ln) or [None, None])[1]
        rows.append((f, g("scene"), g("rest"), g("first_sleep"), g("ticks_run"), g("moving"), g("nonzero"), g("wakes"), g("last_wake"), g("stop")))
print(len(rows), "rows")
aw = [r for r in rows if r[2] == "-1"]
print(len(aw), "rows with rest -1:")
for r in aw:
    print("  %-34s %-34s rest %s first_sleep %s ticks %s moving %s nonzero %s wakes %s" % r[:8])
