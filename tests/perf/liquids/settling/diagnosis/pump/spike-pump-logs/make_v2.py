# usage: python3 make_v2.py <copy> <a|b>
import sys
root, mode = sys.argv[1], sys.argv[2]
tw = root + '/src/liquids/twin/'
def edit(path, old, new):
    t = open(path).read()
    assert t.count(old) == 1, (path, old)
    open(path, 'w').write(t.replace(old, new))

# The pair's face flow (V2): the face word between a and b in the field
# stage 13 read this substep, taken positive toward b.
edit(tw + 'settle_pair.gd', """var loud := false
""", """var loud := false
## Spike V2: the face word between a and b that stage 13 read this
## substep, positive toward b: u[u_index(xb, yb)] for a horizontal pair
## (u positive rightward), v[v_index(xb, yb)] for a vertical one (v
## positive downward); no phase writes u or v.
var flow := 0
""")
edit(tw + 'settle_pair.gd', """	hh_a = 0 if horizontal else FRAC_ONE
""", """	hh_a = 0 if horizontal else FRAC_ONE
	if horizontal:
		flow = s.u[s.u_index(b % s.width, b / s.width)]
	else:
		flow = s.v[s.v_index(b % s.width, b / s.width)]
""")
edit(tw + 'settle_pair.gd', """func cross(i: int) -> void:
""", """func against(t: int) -> bool:
	## Spike V2: whether a net amount t (positive from a to b) crosses the
	## face against its flow: the face flows from a to b when flow is at
	## least REST_SPEED_Q, from b to a when it is at most -REST_SPEED_Q; a
	## net of 0 is against nothing.
	return (flow >= LiquidConstants.REST_SPEED_Q and t < 0) or (flow <= -LiquidConstants.REST_SPEED_Q and t > 0)


func cross(i: int) -> void:
""")
cond = 'dcomp < 0 and ' if mode == 'a' else ''
edit(tw + 'settle_whole.gd', """			var dcomp := _compression(pair, a_i - a_j)
""", """			var dcomp := _compression(pair, a_i - a_j)
			if %spair.against(a_i - a_j):
				continue
""" % cond)
edit(tw + 'settle_whole.gd', """		var dcomp := _compression(pair, t)
""", """		var dcomp := _compression(pair, t)
		if %spair.against(t):
			continue
""" % cond)
edit(tw + 'settle_whole.gd', """	var dcomp := _compression(pair, net)
""", """	var dcomp := _compression(pair, net)
	if %spair.against(net):
		return
""" % cond)
edit(tw + 'settle_share.gd', """		var dcomp := _compression(pair, t)
""", """		var dcomp := _compression(pair, t)
		if %spair.against(t):
			continue
""" % cond)
print('ok', root, mode)
