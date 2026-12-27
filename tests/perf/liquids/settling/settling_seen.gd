class_name SettlingSeen
extends RefCounted
## The settling probe's drawn picture (amendment 3 of the settling design,
## 2026-12-26: C31 and C38; taken from spike 5's and spike 7's spk_seen.gd
## and spk_course.gd, tests/perf/liquids/settling_spikes/spike-7/
## spike-4.diff). What the player sees of the liquid, read from the twin's
## state at a tick's end by the layer's own rule (LiquidLayer.sums_of and
## encode, the compose shader's liquid branch), without a readback:
## a cell's fill is the sum of its live particles' amounts, every kind; its
## dominant the substance of the largest summed amount (the lower id on a
## tie; over every substance of the cell, where the readback keeps four
## slots); and its drawn state (codes) is
##   0                          when fill < FRAC_ONE / 16;
##   2 * dominant + partial     else, partial 1 when the layer's G byte,
##                              min(255, fill * 255 / FRAC_ONE), is at most
##                              PARTIAL_MOST (the shader's l.g < 0.75).
## The shader reads neither the layer's B (gas or sediment) nor its A.
##
## A run's series, indexed by tick from 0 (tick is called once a tick's
## end, the first call the run's start): changed, the cells whose drawn
## state differs from the tick before (0 at the first), and nonzero, the
## live particles with a velocity word not 0 (the probe's measure). Its
## two readings (spike 7's judge's, tools/verdict.py: stillness and
## times), the row's keys:
##   still_from    the tick of the last drawn change, the stop when none
##                 follows it (a stop below 0 read as 0): the first tick
##                 whose picture every later tick of the run repeats;
##   motion0_from  the first tick from which nonzero is 0 to the run's
##                 end, -1 when it is not 0 at the end.

const DRAW_FROM_Q := FixedMath.FRAC_ONE / 16
## The largest G byte drawn as a partial cell (the shader's l.g < 0.75).
const PARTIAL_MOST := 191

var changed: Array[int] = []
var nonzero: Array[int] = []
var _code := PackedInt32Array()
var _have := false


static func codes(s: LiquidState) -> Array:
	## [the drawn state a cell (PackedInt32Array), the fill a cell
	## (PackedInt64Array), the substances a cell (PackedInt32Array)].
	var n := s.cell_count
	var fill := PackedInt64Array()
	fill.resize(n)
	var by := {}
	for i in range(s.live):
		var amount := s.particle(i, LiquidConstants.W_AMOUNT)
		if amount <= 0:
			continue
		var cell := s.cell_of_particle(i)
		fill[cell] += amount
		var key := cell * s.sub_cap + s.particle(i, LiquidConstants.W_SUBSTANCE)
		by[key] = int(by.get(key, 0)) + amount
	var best := PackedInt64Array()
	best.resize(n)
	var dominant := PackedInt32Array()
	dominant.resize(n)
	var kinds := PackedInt32Array()
	kinds.resize(n)
	for key: int in by:
		var cell := key / s.sub_cap
		var sub := key % s.sub_cap
		var total: int = by[key]
		kinds[cell] += 1
		if total > best[cell] or (total == best[cell] and dominant[cell] != 0 and sub < dominant[cell]):
			best[cell] = total
			dominant[cell] = sub
	var code := PackedInt32Array()
	code.resize(n)
	for cell in range(n):
		if fill[cell] >= DRAW_FROM_Q:
			var g := mini(fill[cell] * 255 / FixedMath.FRAC_ONE, 255)
			code[cell] = 2 * dominant[cell] + (1 if g <= PARTIAL_MOST else 0)
	return [code, fill, kinds]


func tick(s: LiquidState, moving: int) -> void:
	## A tick's end: the cells whose drawn state changed since the call
	## before (0 at the first call) and `moving`, the measure's nonzero.
	var code: PackedInt32Array = codes(s)[0]
	var differ := 0
	if _have:
		for cell in range(code.size()):
			if code[cell] != _code[cell]:
				differ += 1
	changed.append(differ)
	nonzero.append(moving)
	_code = code
	_have = true


static func still_from(changes: Array[int], stop: int) -> int:
	## The tick of the last drawn change, the stop (0 when below 0) when
	## none follows it.
	var last := 0
	for t in range(changes.size()):
		if changes[t] > 0:
			last = t
	return maxi(maxi(stop, 0), last)


static func motion0_from(counts: Array[int]) -> int:
	## The first index from which every count is 0 to the end; -1 when the
	## last is not 0, or for no series.
	var from := counts.size()
	while from > 0 and counts[from - 1] == 0:
		from -= 1
	return from if from < counts.size() else -1


func row(stop: int) -> Dictionary:
	## The row's keys (the header) over the series so far.
	return {"still_from": still_from(changed, stop), "motion0_from": motion0_from(nonzero)}
