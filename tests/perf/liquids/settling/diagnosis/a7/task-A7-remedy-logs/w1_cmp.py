import re, sys
S = "/private/tmp/claude-501/s/920716249564/scratchpad"
def rows(t):
    d = {}
    for ln in open("%s/w1_%s.log" % (S, t)):
        m = re.match(r"SCENE cols (\d+) rows (\d+) (\w+) p=(\w+): first rest at substep (-?\d+); substeps run (\d+) skipped (\d+); .*hash moved (\w+); hash (-?\d+); live (\d+); special particle row (-?\d+); changed at the end (\d+)", ln)
        if m:
            d["%sx%s %s %s" % m.group(1, 2, 3, 4)] = (m.group(5), m.group(6), m.group(9), m.group(12))
    return d
a, b = rows("g0"), rows("g1")
print("%-22s | %-22s | %-22s | %s" % ("scene", "as it is: rest, run", "remedy: rest, run", "end hash equal"))
for k in b:
    if k in a:
        print("%-22s | %-22s | %-22s | %s" % (k, a[k][0] + ", " + a[k][1], b[k][0] + ", " + b[k][1], a[k][2] == b[k][2]))
    else:
        print("%-22s | %-22s | %-22s | %s" % (k, "(running)", b[k][0] + ", " + b[k][1], "-"))
