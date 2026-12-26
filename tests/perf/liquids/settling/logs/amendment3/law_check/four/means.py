# The mean height of each substance at a run's last tick, from the last
# CRS line of a spk_run96 log: its subs field is <sub>:<amount>:<sum x>:
# <sum y>, the sums over the particles of amount * (position >> 8), so
# sum y / amount / 256 is the amount-weighted mean height in rows from
# the top. Usage: python3 -B means.py <log>
import sys
NAMES = {5: "Water", 6: "Hot Water", 7: "Mercury", 12: "Oil", 13: "Acid"}
last = None
for line in open(sys.argv[1], errors="replace"):
    if line.startswith("CRS "):
        last = line
f = [p.strip() for p in last.split("|")]
subs = [p for p in f if p.startswith("subs ")][0].split()[1:]
rows = []
for e in subs:
    sub, amount, _sx, sy = [int(v) for v in e.split(":")]
    rows.append((sy / amount / 256.0, NAMES.get(sub, str(sub)), amount))
rows.sort()
print("MEAN %s | %s | %s (rows from the top, lightest first where the layers are in order)" % (
    f[0][4:], f[1], ", ".join("%s %.3f (%d q)" % (n, y, a) for y, n, a in rows)))
