import re, sys, os
L = "/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling/logs"
R = "/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling/REPORT.md"
def row(path, scene):
    for line in open(path):
        if line.startswith("ROW ") and ('"scene": "%s"' % scene) in line:
            return line
    return None
def g(line, key):
    m = re.search(r'"%s": (-?\d+)' % key, line)
    return int(m.group(1)) if m else None
def fmt(n):
    s = str(abs(n)); out = ""
    while len(s) > 3:
        out = " " + s[-3:] + out; s = s[:-3]
    return ("-" if n < 0 else "") + s + out
rep = open(R).read()
sec = rep[rep.index("## The risk probes (2026-12-22)"):]
bad = 0; checked = 0
for liq in ["Water", "Oil", "Acid", "Mercury"]:
    for w in [16, 33, 64, 90]:
        sc = "width:%d:%s" % (w, liq)
        f = "width__width_%d_%s.log" % (w, liq)
        a = row(os.path.join(L, "record_width", f), sc)
        b = row(os.path.join(L, "record", f), sc)
        bs = g(b, "first_sleep")
        bare = str(bs) if bs >= 0 else "not asleep (%d)" % g(b, "ticks_run")
        exp = "| `%s` | %s | %s | %s | %s | %s | %s | %s |" % (sc, fmt(g(a,"first_sleep")), fmt(g(a,"rest")), g(a,"flat_from"), fmt(g(a,"spread_q")), fmt(g(a,"top_largest_q")), bare, g(b,"flat_from"))
        checked += 7
        if exp not in sec:
            bad += 1; print("MISMATCH", exp)
for w in [16, 33, 64, 90]:
    sc = "width:half:%d" % w; f = "width__width_half_%d.log" % w
    a = row(os.path.join(L, "record_width", f), sc); b = row(os.path.join(L, "record", f), sc)
    exp = "| `%s` | %s | %s | %s | %s | %s |" % (sc, g(a,"first_sleep"), g(a,"flat_from"), fmt(g(a,"spread_q")), g(b,"first_sleep"), g(b,"flat_from"))
    checked += 5
    if exp not in sec:
        bad += 1; print("MISMATCH", exp)
print("width rows checked, figures", checked, "mismatched rows", bad)
# derived arithmetic
import math
ws = {}
for liq in ["Water", "Oil", "Acid", "Mercury"]:
    t = {w: g(row(os.path.join(L,"record_width","width__width_%d_%s.log"%(w,liq)),"width:%d:%s"%(w,liq)),"first_sleep") for w in [16,33,64,90]}
    ws[liq] = t
    print(liq, t, "33->90 ratio %.2f" % (t[90]/t[33]), "exp33-90 %.2f" % (math.log(t[90]/t[33])/math.log(90/33)), "exp16-90 %.2f" % (math.log(t[90]/t[16])/math.log(90/16)), "90 / (t33*(90/33)^2) %.2f" % (t[90]/(t[33]*(90/33)**2)))
print("square 33->90 %.2f" % ((90/33)**2), "30*(90/33)^2 = %.1f" % (30*(90/33)**2))
print("oil/water", {w: round(ws["Oil"][w]/ws["Water"][w],2) for w in [16,33,64,90]})
# spread per column
for liq in ws:
    for w in [16,33,64,90]:
        a = row(os.path.join(L,"record_width","width__width_%d_%s.log"%(w,liq)),"width:%d:%s"%(w,liq))
        print(liq, w, "spread/col %.0f" % (g(a,"spread_q")/w), "spread/(w-1) %.0f" % (g(a,"spread_q")/(w-1)), "flat->sleep", g(a,"first_sleep")-g(a,"flat_from") if g(a,"flat_from")>=0 else "-", "ratio spread/top %.2f" % (g(a,"spread_q")/g(a,"top_largest_q")))
print("(90-1)*2047 =", 89*2047)
