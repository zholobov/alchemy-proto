import re, sys
# Compare ROW lines (by scene) of two logs, ignoring "ms" and the given extra keys (top-level).
def rows(path):
    out = {}
    for line in open(path, encoding="utf-8", errors="replace"):
        if not line.startswith("ROW "):
            continue
        body = line[4:].strip()
        m = re.search(r'"scene": "([^"]*)"', body)
        out[m.group(1)] = body
    return out

def strip(body, keys):
    body = re.sub(r'"ms": \d+', '"ms": X', body)
    for k in keys:
        # remove '"k": <value>' where value is a number, string, or [ ... ] without nested brackets beyond one level
        body = re.sub(r'"%s": (\[[^\[\]]*(\[[^\[\]]*\][^\[\]]*)*\]|"[^"]*"|-?\d+|true|false), ' % re.escape(k), '', body)
        body = re.sub(r', "%s": (\[[^\[\]]*(\[[^\[\]]*\][^\[\]]*)*\]|"[^"]*"|-?\d+|true|false)' % re.escape(k), '', body)
    return body

a, b = rows(sys.argv[1]), rows(sys.argv[2])
keys = sys.argv[3].split(",") if len(sys.argv) > 3 and sys.argv[3] else []
for scene in b:
    if scene not in a:
        print(scene, "MISSING in first"); continue
    sa, sb = strip(a[scene], keys), strip(b[scene], keys)
    if sa == sb:
        print(scene, "EQUAL")
    else:
        # show first differing position
        i = next(i for i in range(min(len(sa), len(sb))) if sa[i] != sb[i]) if any(x != y for x, y in zip(sa, sb)) else min(len(sa), len(sb))
        print(scene, "DIFF at", i, "|", sa[max(0,i-80):i+80], "||", sb[max(0,i-80):i+80])
