# usage: python3 make_trace.py <copy of v2a or v2b>: passive trace prints,
# active only while Engine meta "spike_trace" is true.
import sys, re
root = sys.argv[1]
tw = root + '/src/liquids/twin/'
def edit(path, old, new, count=1):
    t = open(path).read()
    assert t.count(old) == count, (path, old, t.count(old))
    open(path, 'w').write(t.replace(old, new))

edit(tw + 'settle_pair.gd', """func cross(i: int) -> void:
""", """var traced := false


func refuse(t: int, dcomp: int, what: String) -> bool:
	## Trace copy: against(t), printing a refusal while tracing.
	var r := against(t)
	if r and Engine.get_meta("spike_trace", false):
		traced = true
		print("  REFUSED %s pair a(%d,%d) b(%d,%d) flow %d net %d dcomp %d" % [what, a % _s.width, a / _s.width, b % _s.width, b / _s.width, flow, t, dcomp])
	return r


func cross(i: int) -> void:
""")
for f, kinds in (('settle_whole.gd', [('a_i - a_j', 'SWAP'), ('t', 'MOVE'), ('net', 'EXCHANGE')]), ('settle_share.gd', [('t', 'SHARE')])):
    for arg, kind in kinds:
        edit(tw + f, 'pair.against(%s)' % arg, 'pair.refuse(%s, dcomp, "%s")' % (arg, kind))

edit(tw + 'stage_settle.gd', """	var pair := LiqSettlePair.new(s, a, b, horizontal)
""", """	var pair := LiqSettlePair.new(s, a, b, horizontal)
	var tr: bool = Engine.get_meta("spike_trace", false)
	if tr:
		var front := horizontal and a / s.width == 4 and a % s.width >= 27 and a % s.width <= 32
		if front or absi(pair.flow) >= LiquidConstants.REST_SPEED_Q:
			var mem := PackedStringArray()
			for side in range(2):
				for i in pair.members(side):
					mem.append("%s p%d q%d x%d y%d vx%d vy%d" % ["a" if side == 0 else "b", i, s.particle(i, LiquidConstants.W_AMOUNT),
						s.particle(i, LiquidConstants.W_POS_X), s.particle(i, LiquidConstants.W_POS_Y), s.particle(i, LiquidConstants.W_VEL_X),
						s.particle(i, LiquidConstants.W_VEL_Y)])
			print("PAIR sub %d %s a(%d,%d) b(%d,%d) flow %d loud %s fills %d %d | %s" % [int(Engine.get_meta("spike_sub", -1)), "H" if horizontal else "V",
				a % s.width, a / s.width, b % s.width, b / s.width, pair.flow, str(pair.loud), pair.fill_a, pair.fill_b, "; ".join(mem)])
			pair.traced = true
""")
edit(tw + 'stage_settle.gd', """		if best.kind == LiqSettleChoice.NONE:
			break
""", """		if tr and (pair.traced or absi(pair.flow) >= LiquidConstants.REST_SPEED_Q):
			print("  TAKEN sub %d a(%d,%d) b(%d,%d) flow %d kind %d i %d j %d dcomp %d dgrav %d amount %d" % [int(Engine.get_meta("spike_sub", -1)),
				a % s.width, a / s.width, b % s.width, b / s.width, pair.flow, best.kind, best.i, best.j, best.dcomp, best.dgrav, best.amount])
		if best.kind == LiqSettleChoice.NONE:
			break
""")
print('ok', root)
