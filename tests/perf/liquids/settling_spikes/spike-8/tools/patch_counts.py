# Spike 8, Step 4: the twin's counters of the five cures (no law changed).
import sys
root = sys.argv[1]
p = root + '/src/liquids/twin/settle_flat.gd'
t = open(p).read()
reps = [
('''	if LiqSpike.on("liqfall") and pair.loud and gravity and not horizontal and s.type[a] == LiquidConstants.TYPE_FLUID and _classes_no_gas(s, pair, mem) >= 2:
		sink_level = true
''', '''	if LiqSpike.on("liqfall") and pair.loud and gravity and not horizontal and s.type[a] == LiquidConstants.TYPE_FLUID and _classes_no_gas(s, pair, mem) >= 2:
		sink_level = true
		LiqSpike.fall_pairs += 1
'''),
('''			for i in mem[side]:
				if pair.takes_part(i) and not _passed(i) and not _moving_against(i):
					avail[side][pair.class_at(i)] += pair.amount_of(i)
''', '''			for i in mem[side]:
				if pair.takes_part(i) and not _passed(i) and not _moving_against(i):
					avail[side][pair.class_at(i)] += pair.amount_of(i)
				elif pair.takes_part(i) and not _passed(i):
					LiqSpike.way_avail += 1
'''),
('''			var even := false
''', '''			var even := false
			var at_four := false
'''),
('''				var x1: int = d1[D_WHOLE] + d1[D_SHARE]
				var x2: int = d2[D_WHOLE] + d2[D_SHARE]
				if x1 == x2:
					even = true
					v = x1
					break
''', '''				var x1: int = d1[D_WHOLE] + d1[D_SHARE]
				var x2: int = d2[D_WHOLE] + d2[D_SHARE]
				if turn == 3:
					LiqSpike.turn4 += 1
				if x1 == x2:
					even = true
					v = x1
					at_four = turn == 3
					break
'''),
('''			_crossers = cross_2
			_write(s, d2, share_2)
''', '''			_crossers = cross_2
			_write(s, d2, share_2)
			if at_four:
				LiqSpike.round4 += 1
'''),
('''		if _against != 0 and _moving_against(i):
			continue
''', '''		if _against != 0 and _moving_against(i):
			LiqSpike.way_skips += 1
			continue
'''),
('''		var v_was := s.particle(i, axis_word)
		if v_was != 0:
''', '''		var v_was := s.particle(i, axis_word)
		LiqSpike.seat_orders += 1
		if v_was != 0:
			LiqSpike.seats += 1
'''),
]
for a, b in reps:
    assert t.count(a) == 1, a
    t = t.replace(a, b)
open(p, 'w').write(t)

p = root + '/src/liquids/twin/stage_merge_split.gd'
t = open(p).read()
a = '''		elif (LiqSpike.on("lone") and amount >= 2 * LiquidConstants.SIZE_MIN_Q and count + made < SLOTS_ABOVE
				and s.particle(i, LiquidConstants.W_KIND) == LiquidConstants.KIND_LIQUID and _alone_of_key(s, i, first, last)
				and (LiqSpike.on("loneair") or not LiqSettlePair.in_flight(s, i))):
'''
b = '''		elif (LiqSpike.on("lone") and amount >= 2 * LiquidConstants.SIZE_MIN_Q and count + made < SLOTS_ABOVE
				and s.particle(i, LiquidConstants.W_KIND) == LiquidConstants.KIND_LIQUID and _alone_of_key(s, i, first, last)
				and not LiqSpike.on("loneair") and LiqSettlePair.in_flight(s, i)):
			## Spike 8's count (no law): every other condition of "lone" met,
			## the flight test refuses the division.
			LiqSpike.lone_flight += 1
		elif (LiqSpike.on("lone") and amount >= 2 * LiquidConstants.SIZE_MIN_Q and count + made < SLOTS_ABOVE
				and s.particle(i, LiquidConstants.W_KIND) == LiquidConstants.KIND_LIQUID and _alone_of_key(s, i, first, last)
				and (LiqSpike.on("loneair") or not LiqSettlePair.in_flight(s, i))):
'''
assert t.count(a) == 1
t = t.replace(a, b)
open(p, 'w').write(t)
print("patched")
