"""Hold logs/record_width/rows.md to the arm's own ROW lines and the record's
bare rows, and print the report's table (scratch, task B1 part 2)."""
import re
import sys

base = sys.argv[1]
arm = base + "/logs/record_width"
rec = base + "/logs/record"


def row_of(path):
    for line in open(path):
        if line.startswith("ROW "):
            return line
    raise SystemExit("no ROW in " + path)


def field(row, key):
    m = re.search(r'"%s": (-?[0-9]+)' % key, row)
    return int(m.group(1)) if m else None


def num(n):
    s = str(abs(n))
    if abs(n) >= 1000:
        parts = []
        while s:
            parts.insert(0, s[-3:])
            s = s[:-3]
        s = " ".join(parts)
    return ("-" if n < 0 else "") + s


lines = [l for l in open(arm + "/rows.md") if l.startswith("| width:")]
bad = 0
out = []
for l in lines:
    c = [x.strip() for x in l.strip().strip("|").split("|")]
    box = c[0]
    fname = "width__" + box.replace(":", "_") + ".log"
    r = row_of(arm + "/" + fname)
    b = row_of(rec + "/" + fname)
    w = int(box.split(":")[2] if box.split(":")[1] == "half" else box.split(":")[1])
    got = {
        "bare": "%d, %d of %d" % (field(b, "first_sleep"), field(b, "top_reached"), w),
        "first": str(field(r, "first_sleep")),
        "rest": str(field(r, "rest")),
        "ticks": str(field(r, "ticks_run")),
        "fixed": str(field(r, "fixed")),
        "wakes": str(field(r, "wakes")),
        "books": str(field(r, "books")),
        "reach": "%d of %d" % (field(r, "top_reached"), w),
        "above": str(field(r, "above_max")),
        "largest": str(field(r, "largest_q")),
        "spread": str(field(r, "spread_q")),
        "live": str(field(r, "live")),
        "rises": str(field(r, "live_rises")),
        "falls": str(field(r, "live_falls")),
        "hash": str(field(r, "hash")),
        "boundary": field(r, "boundary"),
    }
    want = [got["bare"], got["first"], got["rest"], got["ticks"], got["fixed"], got["wakes"], got["books"], got["reach"],
            got["above"], got["largest"], got["spread"], got["live"], got["rises"], got["falls"]]
    if c[1:15] != want or c[16] != got["hash"] or got["boundary"] != 1 or (w - 1) * 2047 <= int(got["spread"]):
        bad += 1
        print("DIFF", box, c, want, got)
    bare_first = field(b, "first_sleep")
    out.append("| `%s` | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % (
        box, "not asleep (-1)" if bare_first < 0 else num(bare_first), num(int(got["first"])), num(int(got["rest"])),
        num(int(got["ticks"])), got["reach"], got["above"], num(int(got["largest"])), num(int(got["spread"])),
        num(int(got["live"])), got["rises"], got["hash"]))
print("rows", len(lines), "differing", bad)
for o in out:
    print(o)
