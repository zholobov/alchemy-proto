# Compares each job's ROW / CRSR lines with the reference's, the wall
# time fields left out, and prints one table line a job.
import re, sys, os, glob
REF = sys.argv[2]
OUT = sys.argv[1]
REFARM = REF
def rows(path):
    got = []
    for line in open(path, errors="replace"):
        line = line.rstrip("\n")
        if line.startswith("ROW "):
            got.append(re.sub(r'"ms": \d+', '"ms": -', line))
        elif line.startswith("CRSR"):
            got.append(line)
    return got
def check(path):
    lines = [l.rstrip("\n") for l in open(path, errors="replace") if l.startswith("A3CHECK")]
    return lines
tot = dict(calls=0, differing=0)
names = ["steps", "transfers", "exchanges_wanted", "exchanges_made", "round4", "seats", "fall_pairs", "way_skips", "waits", "passes_closed", "books_bad"]
sums = {n: 0 for n in names}
for path in sorted(glob.glob(os.path.join(OUT, "*.log"))):
    job = os.path.basename(path)[:-4]
    ref = os.path.join(REFARM, job + ".log")
    mine = rows(path)
    verdict = "no reference log"
    if os.path.exists(ref):
        theirs = rows(ref)
        verdict = "equal (%d)" % len(mine) if mine == theirs and mine else "DIFFER (%d mine, %d reference)" % (len(mine), len(theirs))
    c = check(path)
    closing = [l for l in c if l.startswith("A3CHECK calls")]
    firsts = [l for l in c if not l.startswith("A3CHECK calls")]
    if not closing:
        print("| %s | no closing line | | | %s |" % (job, verdict)); continue
    l = closing[-1]
    calls = int(re.search(r"calls (\d+)", l).group(1))
    rev = re.search(r"\(reversed (\d+), shuffled (\d+)\)", l)
    differing = int(re.search(r"differing (\d+)", l).group(1))
    sd = int(re.search(r"steps_differing (\d+)", l).group(1))
    cd = int(re.search(r"counts_differing (\d+)", l).group(1))
    build = l.split("build: ")[1].split("; spike:")[0]
    vals = {}
    for n in names:
        vals[n] = int(re.search(r"(?<![a-z_])%s (-?\d+)" % n, build).group(1))
        sums[n] += vals[n]
    tot["calls"] += calls; tot["differing"] += differing + sd + cd
    print("| %s | %d%s | %d | %d / %d | %s | %s |" % (job, calls, (" (reversed %s, shuffled %s)" % rev.groups()) if rev else "", differing, sd, cd,
        " ".join("%s %d" % (n, vals[n]) for n in names[1:]), verdict))
    for f in firsts:
        print("   " + f[:300])
print("TOTAL calls %d, differing (states + steps + counts) %d; sums: %s" % (tot["calls"], tot["differing"], " ".join("%s %d" % (n, sums[n]) for n in names)))
