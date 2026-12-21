## Instruments a scratch tree: the flag's setters log what they set (passive).
import re, sys
root = sys.argv[1]
def patch(path, pairs):
    t = open(path).read()
    for old, new in pairs:
        assert old in t, (path, old[:60])
        t = t.replace(old, new, 1)
    open(path, 'w').write(t)
patch(root + '/src/liquids/liquid_state.gd', [
    ("var changed := PackedInt32Array([0, 0])", "var changed := PackedInt32Array([0, 0])\nvar trace_on := false\nvar dump_on := false\nvar trace: Array = []\nvar stage := \"\"\nvar jac_iter := -1"),
    ("""	if particles[at] != value:
		particles[at] = value""", """	if particles[at] != value:
		if trace_on and (MOTION_WORD_MASK >> word) & 1 == 1:
			trace.append(["sp", stage, i, word, particles[at], value, changed[flag]])
		particles[at] = value"""),
])
patch(root + '/src/liquids/twin/stage_jacobi.gd', [
    ("""	var dst := s.p_next
	for _k in range(iterations):
""", """	var dst := s.p_next
	if s.trace_on and s.dump_on:
		print("JDUMP ", JSON.stringify({"w": s.width, "h": s.height, "p": Array(s.p), "inv_rho": Array(s.inv_rho), "div": Array(s.div), "type": Array(s.type), "p_air": Array(s.p_air) if "p_air" in s else []}))
	for _k in range(iterations):
		s.jac_iter = _k
"""),
    ("""			if out != cur:
""", """			if out != cur:
				if s.trace_on:
					s.trace.append(["jac", s.jac_iter, x, y, cur, out, s.type[c], s.changed[s.flag]])
"""),
])
p = root + '/src/liquids/twin/liquid_twin_solver.gd'
t = open(p).read(); out = []
for ln in t.split('\n'):
    m = re.match(r'^(\t+)(?:var \w+ := |_\w+ = )?(Liq\w+)\.run\(', ln)
    if m:
        out.append('%sstate.stage = "%s"' % (m.group(1), m.group(2)))
    out.append(ln)
open(p, 'w').write('\n'.join(out))
print("instrumented", root)
