import re, subprocess
REPO = "/Users/zholobov/src/gd-alchemy-proto"
brief = open(REPO + "/.superpowers/sdd/2026-11-23-liquid-settling/task-B1-brief.md").read()
m = re.search(r'after its last bullet: "(Amended 2026-12-21 .*?\(section 10\.2\)\.)"', brief)
want = m.group(1).replace("the width boxes do from this day", "the width boxes do from 2026-12-22")
design = subprocess.run(["git", "-C", REPO, "show", "d0342c5:docs/superpowers/specs/2026-11-23-liquid-settling-design.md"], capture_output=True, text=True).stdout
print("6.11 paragraph verbatim (with R279):", want in design)
# position: line before is the last bullet of 6.11, line after blank then '## 7.'
lines = design.splitlines()
i = [k for k, l in enumerate(lines) if l == want][0]
print("before:", lines[i - 2][:60], "| after:", lines[i + 2][:30])
gates = open(REPO + "/tests/perf/liquids/settling/logs/record_width/gates.log").read().splitlines()
rep = open(REPO + "/tests/perf/liquids/settling/REPORT.md").read()
print("gate lines verbatim in REPORT:", all(g in rep for g in gates if g.startswith("GATE")))
