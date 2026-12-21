import re, sys, glob, os
def rows(d):
    out = {}
    for f in sorted(glob.glob(os.path.join(d, "*.log"))):
        if os.path.basename(f).startswith("gates"):
            continue
        for line in open(f, errors="replace"):
            if line.startswith("ROW "):
                m = re.search(r'"scene": "([^"]*)"', line)
                st = re.search(r'"set": "([^"]*)"', line)
                key = (st.group(1) if st else "?") + "|" + (m.group(1) if m else "?")
                out[key] = re.sub(r'"ms": -?\d+(, )?', "", line.strip())
    return out
a, b = rows(sys.argv[1]), rows(sys.argv[2])
same = [k for k in a if k in b and a[k] == b[k]]
diff = [k for k in a if k in b and a[k] != b[k]]
print("rows %d and %d; identical as text but for the time field: %d; differing: %d %s" % (len(a), len(b), len(same), len(diff), sorted(diff)))
# other line kinds: TABLE / TALLY TABLE / GATE lines compared by job log
kinds = {}
for f in sorted(glob.glob(os.path.join(sys.argv[1], "*.log"))):
    g = os.path.join(sys.argv[2], os.path.basename(f))
    if os.path.basename(f).startswith("gates") or not os.path.exists(g):
        continue
    for kind in ("TABLE", "TALLY TABLE", "GATE", "TALLY"):
        la = [l for l in open(f, errors="replace") if l.startswith(kind + " ")]
        lb = [l for l in open(g, errors="replace") if l.startswith(kind + " ")]
        if la != lb:
            kinds.setdefault(kind, []).append(os.path.basename(f))
print("job logs whose lines of a kind differ:", kinds)
