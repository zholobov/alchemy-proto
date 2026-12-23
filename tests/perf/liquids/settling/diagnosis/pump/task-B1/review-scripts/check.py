import os, re, sys, glob, filecmp

REPO = "/Users/zholobov/src/gd-alchemy-proto"
ARM = os.path.join(REPO, "tests/perf/liquids/settling/logs/record_width")
REC = os.path.join(REPO, "tests/perf/liquids/settling/logs/record")
DIAG = os.path.join(REPO, "tests/perf/liquids/settling/diagnosis")

def row_of(path):
    rows = [l for l in open(path) if l.startswith("ROW ")]
    return rows

def key(row, k):
    m = re.search(r'"%s": (-?\d+)' % k, row)
    return int(m.group(1)) if m else None

def mkey(row, k):
    # inside "m": { ... }
    i = row.find('"m": {')
    sub = row[i:]
    m = re.search(r'"%s": (-?\d+)' % k, sub)
    return int(m.group(1)) if m else None

logs = sorted(glob.glob(os.path.join(ARM, "width__*.log")))
print("logs", len(logs))
bad = 0
for p in logs:
    txt = open(p).read()
    rows = row_of(p)
    errs = [l for l in txt.splitlines() if "SCRIPT ERROR" in l or "ERROR:" in l or "WARNING" in l]
    if len(rows) != 1 or errs:
        print("BAD", os.path.basename(p), len(rows), errs[:2]); bad += 1
print("bad logs", bad)

# vessel byte-identical
src = os.path.join(DIAG, "a7/task-A7-remedy-logs/record_a/width__width_vessel.log")
print("vessel identical", filecmp.cmp(src, os.path.join(ARM, "width__width_vessel.log"), shallow=False))

# rows.md vs logs
table = {}
for l in open(os.path.join(ARM, "rows.md")):
    if l.startswith("| width:"):
        c = [x.strip() for x in l.strip().strip("|").split("|")]
        table[c[0]] = c
print("rows.md rows", len(table))
diffs = 0
for name, c in table.items():
    fn = "width__" + name.replace(":", "_") + ".log"
    r = row_of(os.path.join(ARM, fn))[0]
    rb = row_of(os.path.join(REC, fn))[0]
    got = [
        name,
        "%d" % key(rb, "first_sleep"),
        str(key(r, "first_sleep")), str(key(r, "rest")), str(key(r, "ticks_run")),
        str(key(r, "fixed")), str(key(r, "wakes")), str(key(r, "books")),
        None, str(mkey(r, "above_max")), str(mkey(r, "largest_q")), str(mkey(r, "spread_q")),
        str(mkey(r, "live")), str(key(r, "live_rises")), str(key(r, "live_falls")), None, str(key(r, "hash")),
    ]
    want = [c[0], c[1].split(",")[0], c[2], c[3], c[4], c[5], c[6], c[7], None, c[9], c[10], c[11], c[12], c[13], c[14], None, c[16]]
    for i, (g, w) in enumerate(zip(got, want)):
        if g is not None and g != w:
            print("DIFF", name, i, "log", g, "rows.md", w); diffs += 1
    if key(r, "boundary") != 1:
        print("no boundary", name); diffs += 1
print("rows.md vs logs diffs", diffs)

# rehearsal identical
reh = os.path.join(DIAG, "pump/rehearsal/rows.md")
print("rows.md == rehearsal", open(reh).read() == open(os.path.join(ARM, "rows.md")).read())

# REPORT table vs rows.md
rep = open(os.path.join(REPO, "tests/perf/liquids/settling/REPORT.md")).read()
sec = rep[rep.find("## The width boxes as the game runs a tick"):]
rd = 0
n = 0
for l in sec.splitlines():
    if l.startswith("| `width:"):
        n += 1
        c = [x.strip().replace("`", "") for x in l.strip().strip("|").split("|")]
        t = table[c[0]]
        nb = lambda s: s.replace(" ", "")
        bare = t[1].split(",")[0]
        exp_bare = "not asleep (-1)" if bare == "-1" else bare
        pairs = [(c[1], exp_bare), (nb(c[2]), t[2]), (nb(c[3]), t[3]), (nb(c[4]), t[4]), (c[5], t[8]), (c[6], t[9]),
                 (nb(c[7]), t[10]), (nb(c[8]), t[11]), (nb(c[9]), t[12]), (c[10], t[13]), (c[11], t[16])]
        for i, (a, b) in enumerate(pairs):
            if a != b:
                print("REPORT DIFF", c[0], i, a, b); rd += 1
print("report rows", n, "diffs", rd)
