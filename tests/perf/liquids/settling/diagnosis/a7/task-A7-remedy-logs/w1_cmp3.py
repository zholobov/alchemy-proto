import re
S = "/private/tmp/claude-501/s/920716249564/scratchpad"
def rows(t):
    d = {}
    for ln in open("%s/w1_%s.log" % (S, t)):
        m = re.match(r"SCENE cols (\d+) rows (\d+) (\w+) p=(\w+): first rest at substep (-?\d+); substeps run (\d+) skipped (\d+); .*hash moved (\w+); hash (-?\d+);", ln)
        if m:
            d["%sx%s %s %s" % m.group(1, 2, 3, 4)] = (m.group(5), m.group(9))
    return d
a, b, c = rows("g0"), rows("g1"), rows("g2")
print("%-22s | %-10s | %-10s | %-10s | %s" % ("scene", "as it is", "remedy A", "remedy B", "end hashes equal"))
for k in a:
    print("%-22s | %-10s | %-10s | %-10s | %s" % (k, a[k][0], b[k][0], c.get(k, ("?", "?"))[0], a[k][1] == b[k][1] == c.get(k, ("?", "?"))[1]))
