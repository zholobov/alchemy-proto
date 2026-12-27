#!/usr/bin/env python3
"""Reads the CELL lines of a runner's log (SPK_CELLS: the end state's cells,
each particle as <first letter of its substance>:<amount>) and prints

  - the drawn picture by the layer's rule (spk_seen.gd): a cell is not drawn
    under a sixteenth of a cell, else it shows its dominant substance (the
    largest summed amount), lower case when the cell is under three quarters
    full (the shader's pale cell);
  - by column, the unsorted amount as the probe's measure has it
    (settling_measure.gd, _unsorted): over the column's particles, the lesser
    of the particle's amount and the lighter particles' amount in the rows
    strictly below it, summed; the columns above 0 listed with what sits
    above what;
  - by row, each substance's amount in cells where it is not the dominant.

usage: cells.py <log> [<log> ...]
"""
import re
import sys

FRAC_ONE = 1 << 20
# Lightest first, by the game's substance densities (oil, water, acid, mercury).
ORDER = "OWAM"
NAMES = {"O": "oil", "W": "water", "A": "acid", "M": "mercury"}
CELL = re.compile(r"^CELL (\S+) \((\d+), (\d+)\) #\d+ fill (\d+) \| (.*)$")


def read(path):
    cells = {}
    scene = ""
    with open(path, encoding="utf-8", errors="replace") as f:
        for line in f:
            m = CELL.match(line.rstrip("\n"))
            if not m:
                continue
            scene = m.group(1)
            x, y = int(m.group(2)), int(m.group(3))
            parts = []
            for e in m.group(5).split():
                k, a = e.split(":")
                parts.append((k, int(a)))
            cells[(x, y)] = parts
    return scene, cells


def sums(parts):
    out = {}
    for k, a in parts:
        out[k] = out.get(k, 0) + a
    return out


def drawn(parts):
    s = sums(parts)
    fill = sum(s.values())
    if fill < FRAC_ONE // 16:
        return "."
    # The largest summed amount; on a tie the lighter (a tie is not expected).
    dom = max(s, key=lambda k: (s[k], -ORDER.index(k)))
    g = min(255, fill * 255 // FRAC_ONE)
    return dom.lower() if g <= 191 else dom


def report(path):
    scene, cells = read(path)
    if not cells:
        print("%s: no CELL line" % path)
        return
    xs = [x for x, _ in cells]
    ys = [y for _, y in cells]
    x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys)
    print("== %s (%s): %d cells with liquid, columns %d to %d, rows %d to %d" % (path.split("/")[-2], scene, len(cells), x0, x1, y0, y1))
    print("the picture (a letter a cell: its dominant liquid; lower case = under three quarters full, drawn pale; '.' = not drawn):")
    for y in range(y0, y1 + 1):
        print("  row %2d  %s" % (y, "".join(drawn(cells[(x, y)]) if (x, y) in cells else " " for x in range(x0, x1 + 1))))
    # The probe's unsorted amount, a column.
    worst = (0, -1)
    columns = []
    for x in range(x0, x1 + 1):
        parts = []
        for y in range(y0, y1 + 1):
            for k, a in cells.get((x, y), []):
                parts.append((y, ORDER.index(k), a, k))
        amount = 0
        detail = []
        for (y, d, a, k) in parts:
            lighter_below = sum(r[2] for r in parts if r[0] > y and r[1] < d)
            got = min(a, lighter_below)
            if got > 0:
                amount += got
                detail.append("%s %d q in row %d over %d q lighter below" % (NAMES[k], a, y, lighter_below))
        if amount > 0:
            columns.append((x, amount, detail))
        if amount > worst[0]:
            worst = (amount, x)
    print("unsorted (the probe's measure): worst column %d with %d q; columns above 0: %d" % (worst[1], worst[0], len(columns)))
    for x, amount, detail in columns:
        print("  column %d: %d q: %s" % (x, amount, "; ".join(detail)))
    # By row: amounts in cells where the substance is not the dominant.
    print("amounts in cells where the liquid is not the dominant one, by row (cells, total q, largest in one cell):")
    for y in range(y0, y1 + 1):
        per = {}
        for x in range(x0, x1 + 1):
            if (x, y) not in cells:
                continue
            s = sums(cells[(x, y)])
            dom = max(s, key=lambda k: (s[k], -ORDER.index(k)))
            for k, a in s.items():
                if k != dom:
                    n, t, big = per.get(k, (0, 0, 0))
                    per[k] = (n + 1, t + a, max(big, a))
        if per:
            print("  row %2d  %s" % (y, "; ".join("%s: %d cells, %d q, largest %d q" % (NAMES[k], per[k][0], per[k][1], per[k][2]) for k in ORDER if k in per)))


for p in sys.argv[1:]:
    report(p)
    print()
