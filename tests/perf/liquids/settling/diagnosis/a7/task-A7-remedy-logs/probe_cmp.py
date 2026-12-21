import re, glob, os
R = "/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling/logs/record"
N = "/private/tmp/claude-501/s/920716249564/scratchpad/g1_probe/remedy"
def row(path):
    out = {}
    for ln in open(path):
        if ln.startswith("ROW {"):
            g = lambda k: (re.search(r'"%s": (-?\d+|"[^"]*"|true|false)' % k, ln) or [None, None])[1]
            out[g("scene")] = dict((k, g(k)) for k in ("rest", "first_sleep", "ticks_run", "hash", "moving", "nonzero", "ms", "arrived", "sorted_from", "spread_q", "wakes", "top_reached", "pool_columns"))
            out[g("scene")]["line"] = re.sub(r'"ms": \d+, ', "", ln)
    return out
for f in sorted(glob.glob(N + "/*.log")):
    b = os.path.basename(f)
    rec, new = row(R + "/" + b), row(f)
    for sc in new:
        r, n = rec.get(sc), new[sc]
        same = r is not None and all(r[k] == n[k] for k in r if k not in ("rest", "first_sleep", "ms", "line"))
        print("%s\n   record: rest %s first_sleep %s ticks %s moving %s ms %s\n   remedy: rest %s first_sleep %s ticks %s moving %s ms %s\n   end hash equal: %s; every other field read equal: %s; whole row equal but the time: %s" % (
            sc, r["rest"], r["first_sleep"], r["ticks_run"], r["moving"], r["ms"], n["rest"], n["first_sleep"], n["ticks_run"], n["moving"], n["ms"], r["hash"] == n["hash"], same, r["line"] == n["line"]))
