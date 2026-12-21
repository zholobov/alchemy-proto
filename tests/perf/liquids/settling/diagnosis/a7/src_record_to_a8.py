import sys, os
def strip(path):
    out = []
    with open(path, encoding="utf-8") as f:
        for line in f:
            t = line.strip()
            if not t or t.startswith("#"):
                continue
            out.append(line.rstrip("\n"))
    return out
a, b = sys.argv[1], sys.argv[2]
names = set()
for root in (a, b):
    for d, _, files in os.walk(root):
        for n in files:
            if n.endswith(".gd") or n.endswith(".glsl"):
                names.add(os.path.relpath(os.path.join(d, n), root))
import difflib
changed = 0
for n in sorted(names):
    pa, pb = os.path.join(a, n), os.path.join(b, n)
    if not os.path.exists(pa) or not os.path.exists(pb):
        print("ONLY IN ONE:", n); changed += 1; continue
    la, lb = strip(pa), strip(pb)
    if la != lb:
        changed += 1
        print("=== " + n)
        for l in difflib.unified_diff(la, lb, lineterm="", n=0):
            if l.startswith(("---", "+++")): continue
            print(l[:260])
print("files compared", len(names), "files whose code differs", changed)
