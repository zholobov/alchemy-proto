import subprocess

REPO = "/Users/zholobov/src/gd-alchemy-proto"
files = ["tests/perf/liquids/settling/REPORT.md", "docs/superpowers/specs/2026-11-23-liquid-settling-design.md",
         "docs/superpowers/specs/2026-12-14-liquid-settling-amendment-1-design.md", "tests/COVERAGE.md"]
for f in files:
    out = subprocess.run(["git", "-C", REPO, "diff", "-U0", "1625393", "d0342c5", "--", f], capture_output=True, text=True).stdout
    hunks = out.split("\n@@")
    for h in hunks[1:]:
        lines = h.split("\n")[1:]
        minus = [l[1:] for l in lines if l.startswith("-")]
        plus = [l[1:] for l in lines if l.startswith("+")]
        for m in minus:
            ok = any(p.startswith(m) for p in plus)
            print(f, "removed line kept as prefix:", ok, "| appended:", [p[len(m):][:90] for p in plus if p.startswith(m)])
