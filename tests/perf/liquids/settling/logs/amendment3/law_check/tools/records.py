# Writes Task F4's records of the scratch check: for each job of an arm
# its rows (ROW / CRSR lines), its check lines (A3CHECK) and the probe's
# closing line, one file a job.
import sys, os, glob
OUT, DEST = sys.argv[1], sys.argv[2]
os.makedirs(DEST, exist_ok=True)
for path in sorted(glob.glob(os.path.join(OUT, "*.log"))):
    job = os.path.basename(path)[:-4]
    keep = []
    for line in open(path, errors="replace"):
        if line.startswith(("ROW ", "CRSR", "A3CHECK", "=== set", "=== settling probe", "RUN96", "GATE ")):
            keep.append(line)
    open(os.path.join(DEST, job + ".txt"), "w").writelines(keep)
    print(job, len(keep))
for name in ("arm.txt", "queue.txt"):
    p = os.path.join(OUT, name)
    if os.path.exists(p):
        open(os.path.join(DEST, name), "w").write(open(p).read())
