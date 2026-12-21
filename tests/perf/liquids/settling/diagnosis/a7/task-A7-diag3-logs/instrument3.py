## Diagnosis 3: instruments a scratch tree passively. Every store of a
## motion word that differs is counted by stage (and by the settle stage's
## candidate kind, or its sink finish) and word; with dbg_trace_on each is
## also listed, with the settle pair and candidate that made it; the
## Jacobi sweep counts its flips (out != cur) and their largest size.
## No value the solver computes is changed.
import re, sys
root = sys.argv[1]
def patch(path, pairs):
    t = open(path).read()
    for old, new in pairs:
        assert t.count(old) == 1, (path, old[:70], t.count(old))
        t = t.replace(old, new, 1)
    open(path, 'w').write(t)
patch(root + '/src/liquids/liquid_state.gd', [
    ("var changed := PackedInt32Array([0, 0])",
     "var changed := PackedInt32Array([0, 0])\nvar dbg_stage := \"\"\nvar dbg_counts := {}\nvar dbg_trace_on := false\nvar dbg_trace: Array = []\nvar dbg_jac := 0\nvar dbg_jac_max := 0\nvar dbg_jac_cells := {}"),
    ("""	if particles[at] != value:
		particles[at] = value""",
     """	if particles[at] != value:
		if (MOTION_WORD_MASK >> word) & 1 == 1:
			var dbg_key := dbg_stage + "/" + str(word)
			dbg_counts[dbg_key] = int(dbg_counts.get(dbg_key, 0)) + 1
			if dbg_trace_on:
				dbg_trace.append(["sp", dbg_stage, i, word, particles[at], value, changed[flag]])
		particles[at] = value"""),
])
patch(root + '/src/liquids/twin/stage_jacobi.gd', [
    ("""			if out != cur:
				s.changed[s.flag] = 1""",
     """			if out != cur:
				s.dbg_jac += 1
				s.dbg_jac_max = maxi(s.dbg_jac_max, absi(out - cur))
				if s.dbg_trace_on:
					s.dbg_jac_cells[c] = 1
				s.changed[s.flag] = 1"""),
])
patch(root + '/src/liquids/twin/stage_settle.gd', [
    ("""	var kind := best.kind
	assert(kind >= LiqSettleChoice.MOVE_AB""",
     """	var kind := best.kind
	s.dbg_stage = "Settle:" + ["NONE", "MOVE_AB", "MOVE_BA", "SWAP", "EXCHANGE", "SHARE", "XSHARE", "CHANGE"][kind]
	if s.dbg_trace_on:
		s.dbg_trace.append(["cand", kind, pair.a, pair.b, best.i, best.j, best.giver, best.receiver, best.giver_back, best.receiver_back, best.amount, best.dcomp, best.dgrav])
	_dbg_apply(pair, s, best)
	s.dbg_stage = "LiqSettle"


static func _dbg_apply(pair: LiqSettlePair, s: LiquidState, best: LiqSettleChoice) -> void:
	var kind := best.kind
	assert(kind >= LiqSettleChoice.MOVE_AB"""),
    ("""	if pair.sink != null:
		pair.sink.finish()""",
     """	if pair.sink != null:
		s.dbg_stage = "Settle:finish"
		pair.sink.finish()
		s.dbg_stage = "LiqSettle\""""),
])
p = root + '/src/liquids/twin/liquid_twin_solver.gd'
t = open(p).read(); out = []; n = 0
for ln in t.split('\n'):
    m = re.match(r'^(\t+)(?:var \w+ := |_\w+ = )?(Liq\w+)\.run\(', ln)
    if m:
        out.append('%sstate.dbg_stage = "%s"' % (m.group(1), m.group(2))); n += 1
    out.append(ln)
open(p, 'w').write('\n'.join(out))
print("instrumented", root, "solver tags", n)
