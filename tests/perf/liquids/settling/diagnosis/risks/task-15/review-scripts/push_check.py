import re, sys
for path in sys.argv[1:]:
    rows = []
    for line in open(path):
        m = re.match(r'PUSH (\S+) tick (\d+) \| particles at rest read (\d+) \| largest \((\d+), (\d+)\) \| set moving (\d+)', line)
        if m:
            rows.append(tuple(int(v) for v in m.groups()[1:]))
    print("==", path.split("/")[-1], "PUSH lines", len(rows))
    tx = max(rows, key=lambda r: r[2]); ty = max(rows, key=lambda r: r[3])
    print(" largest x at tick", tx[0], tx[2], "; largest y at tick", ty[0], ty[3])
    print(" total read", sum(r[1] for r in rows), "set moving", sum(r[4] for r in rows), "last tick moving", max([r[0] for r in rows if r[4] > 0], default=-1))
    for frm in [11, 42, 43, 51, 61, 121, 122]:
        sub = [r for r in rows if r[0] >= frm]
        if sub:
            print(" from tick %d: largest x %d y %d, set moving %d, max(x,y) %d" % (frm, max(r[2] for r in sub), max(r[3] for r in sub), sum(r[4] for r in sub), max(max(r[2], r[3]) for r in sub)))
    for lo, hi in [(42, 57)]:
        sub = [r for r in rows if lo <= r[0] < hi]
        print(" ticks %d..%d set moving %d" % (lo, hi - 1, sum(r[4] for r in sub)))
    print(" last tick with a PUSH line", rows[-1][0] if rows else None)
