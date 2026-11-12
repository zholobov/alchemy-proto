class_name LiqMerge
extends RefCounted
## The boundary's merge (liquids design 2026-11-02, 3 step 1, 7.2; bounds
## B1, B3 and B5; exact P3, S1, S4; rulings R9 and R10 of 2026-11-02): the
## readback the bridge builds the cell world from. Four parts over a
## LiquidState, returned as one BridgeReadback. (1) The scatter: the
## scratch of LiquidState (merge_amount, the energy pair, merge_count and
## the solute sums, per (cell, substance, kind) at merge_index) is zeroed,
## then every live particle (amount above 0; a dead one is absent, R10,
## and cell_particles is not read: the scatter goes by cell_of_particle)
## adds its amount, its energy as a two-word sum (LiquidMath.add64, the
## GPU's atomic adds with the carry, B3) and 1 to the count of its key's
## entry, and each of its non-empty solute slots (id above 0) adds its
## amount to the entry's solute sum of the same id, the entry's two sums
## keyed by the first two ids met in index order; integer sums per id, so
## the sums are order-free (S4), and the compaction ranks the two (id,
## amount) pairs by id ascending, so the slot's solute columns are
## order-free too for a key of up to two solute ids (ruling R29's review
## of plan Task 10). The GPU road is order-free throughout: a sum per
## (key, solute id) by atomic add, the non-zero ids ranked at the
## compaction; the twin's two-sum scratch with the ranking is its
## equivalent for two ids. A particle whose solute ids fit neither of its
## entry's two ids (both taken by other ids: a third solute in one key)
## is not scattered but logged to overflow as its own entry, {cell,
## substance, kind, amount, energy, solute_a, solute_amt_a, solute_b,
## solute_amt_b}, nothing dropped (the fifth-key rule of 7.2 read on the
## solutes); which particle that is depends on the index order, a case the
## chemistry design defines (on the per-(key, id) road the third id's sum
## would be logged instead), as it owns the shape. (2) The compaction, per
## cell: the keys with a count above 0, walked in substance-id order then
## kind order (ids 1 to sub_cap - 1, the kinds 0 to 2), take the cell's
## MERGE_SLOTS slots in that order, each with its amount, energy (joined by
## LiquidMath.to_i64), count and solute sums ranked by id (the lower id in
## solute_a; one id alone in solute_a); the fifth and later keys go
## to overflow as {cell, substance, kind, amount, energy}, nothing dropped
## (the build step logs it and MERGE_SLOTS is raised at the next commit,
## 7.2); an unused slot keeps substance 0. The overflow list is in the
## order the parts append to it, the scatter's solute entries in particle
## index order, then the compaction's fifth keys in cell order then id
## order. (3) The velocity field: per
## cell vel_x = div_oriented_i64(u_left + u_right, 2) and vel_y =
## div_oriented_i64(v_above + v_below, 2), each pair's sum of two capped
## face velocities (one word) divided by orientation (B5), the faces as
## the last substep's stage 12 left them, the field stage 13 sampled. (4)
## The escaped list from the escaped sums: one entry per (cell,
## substance) whose amount or energy words are not 0, cell ascending then
## substance ascending, the energy joined; the spigot sums and the
## spigot's substance; live; and changed, the previous substep's verdict,
## changed[1 - flag] (the driver flipped flag after reading it), which
## tells the bridge whether the substeps moved anything (6.4). The sums
## are not cleared here: LiquidTwinSolver.readback copies them out through
## this stage and then calls LiquidState.clear_escaped (R9). The scratch
## is zeroed at this stage's start and not at its end, since a readback
## may follow a readback with no substep between (6.4: an energy edit
## does not wake the solver but the merge changed); the GPU's dispatch
## order is the same, a clear then the scatter. Every stored word goes
## through LiquidState.store (B1): an amount sum is a liquid portion, one
## key of one cell, whose stated bound is CellWorld.PORTION_MAX_Q, 2^25
## quanta (rulings R65 and R135 of 2026-11-12); nothing holds a sum under
## it here and nothing is cut: a sum above the bound goes to its slot
## whole and the bridge's build, which hands every slot and entry on,
## reports it in the tick's messages; the store's assert is the word's,
## 2^31. A count is under live; a velocity mean is under the cap.

const KINDS := LiquidState.MERGE_KINDS
const SLOTS := LiquidConstants.MERGE_SLOTS


static func run(s: LiquidState) -> BridgeReadback:
	## Builds the readback of the state as it stands.
	var r := _fresh(s)
	_scatter(s, r)
	_compact(s, r)
	_velocity(s, r)
	_escaped(s, r)
	r.spigot_substance = s.spigot["substance"]
	r.spigot_amount = s.spigot_amount
	r.spigot_energy = s.spigot_energy
	r.changed = s.changed[1 - s.flag] != 0
	return r


static func _fresh(s: LiquidState) -> BridgeReadback:
	## A readback sized for the state: cell_count * MERGE_SLOTS slot
	## entries per column, cell_count velocity entries per axis, the lists
	## empty.
	var r := BridgeReadback.new()
	r.width = s.width
	r.height = s.height
	r.live = s.live
	var n := s.cell_count * SLOTS
	r.slot_substance.resize(n)
	r.slot_kind.resize(n)
	r.slot_count.resize(n)
	r.slot_amount.resize(n)
	r.slot_energy.resize(n)
	r.slot_solute_a.resize(n)
	r.slot_solute_amt_a.resize(n)
	r.slot_solute_b.resize(n)
	r.slot_solute_amt_b.resize(n)
	r.vel_x.resize(s.cell_count)
	r.vel_y.resize(s.cell_count)
	return r


static func _scatter(s: LiquidState, r: BridgeReadback) -> void:
	## Part (1): the scratch zeroed, then every live particle added to its
	## key's entry, or logged when its solutes fit no entry slot.
	s.merge_amount.fill(0)
	s.merge_energy_lo.fill(0)
	s.merge_energy_hi.fill(0)
	s.merge_count.fill(0)
	s.merge_solute_a.fill(0)
	s.merge_solute_amt_a.fill(0)
	s.merge_solute_b.fill(0)
	s.merge_solute_amt_b.fill(0)
	for i in range(s.live):
		var amount := s.particle(i, LiquidConstants.W_AMOUNT)
		if amount == 0:
			continue
		var substance := s.particle(i, LiquidConstants.W_SUBSTANCE)
		var kind := s.particle(i, LiquidConstants.W_KIND)
		assert(substance > 0 and substance < s.sub_cap, "LiqMerge: a live particle's substance is not in the table")
		assert(kind >= 0 and kind < KINDS, "LiqMerge: a live particle's kind is not a kind")
		var cell := s.cell_of_particle(i)
		var at := s.merge_index(cell, substance, kind)
		var energy := s.particle(i, LiquidConstants.W_ENERGY)
		assert(energy >= 0, "LiqMerge: a particle's energy is negative")
		var id_a := s.particle(i, LiquidConstants.W_SOLUTE_A)
		var id_b := s.particle(i, LiquidConstants.W_SOLUTE_B)
		var places := _solute_places(s, at, id_a, id_b)
		if places.is_empty():
			r.overflow.append({"cell": cell, "substance": substance, "kind": kind, "amount": amount, "energy": energy,
				"solute_a": id_a, "solute_amt_a": s.particle(i, LiquidConstants.W_SOLUTE_AMT_A),
				"solute_b": id_b, "solute_amt_b": s.particle(i, LiquidConstants.W_SOLUTE_AMT_B)})
			continue
		LiquidState.store(s.merge_amount, at, s.merge_amount[at] + amount)
		var e := LiquidMath.add64(s.merge_energy_hi[at], s.merge_energy_lo[at], 0, energy)
		s.merge_energy_hi[at] = e[0]
		s.merge_energy_lo[at] = e[1]
		s.merge_count[at] += 1
		_add_solute(s, at, places[0], id_a, s.particle(i, LiquidConstants.W_SOLUTE_AMT_A))
		_add_solute(s, at, places[1], id_b, s.particle(i, LiquidConstants.W_SOLUTE_AMT_B))


static func _solute_places(s: LiquidState, at: int, id_a: int, id_b: int) -> PackedInt32Array:
	## Where the particle's two solute slots go in the entry at: per slot
	## -1 for an empty one (id 0), 0 for the entry's first solute sum and 1
	## for its second, the first sum whose id matches or, failing that, the
	## first whose id is still 0 (which the slot then claims); an empty
	## array when a slot fits neither.
	var first := s.merge_solute_a[at]
	var second := s.merge_solute_b[at]
	var places := PackedInt32Array([-1, -1])
	var ids := PackedInt32Array([id_a, id_b])
	for k in range(2):
		var id := ids[k]
		if id == 0:
			continue
		if first == id:
			places[k] = 0
		elif second == id:
			places[k] = 1
		elif first == 0:
			first = id
			places[k] = 0
		elif second == 0:
			second = id
			places[k] = 1
		else:
			return PackedInt32Array()
	return places


static func _add_solute(s: LiquidState, at: int, place: int, id: int, amount: int) -> void:
	## Adds a solute slot's amount to the entry's sum at place, claiming
	## the sum's id when it is still 0.
	if place == 0:
		s.merge_solute_a[at] = id
		LiquidState.store(s.merge_solute_amt_a, at, s.merge_solute_amt_a[at] + amount)
	elif place == 1:
		s.merge_solute_b[at] = id
		LiquidState.store(s.merge_solute_amt_b, at, s.merge_solute_amt_b[at] + amount)


static func _compact(s: LiquidState, r: BridgeReadback) -> void:
	## Part (2): each cell's non-empty keys into its slots in id order
	## then kind order, the fifth and later into overflow.
	for cell in range(s.cell_count):
		var n := 0
		for substance in range(1, s.sub_cap):
			for kind in range(KINDS):
				var at := s.merge_index(cell, substance, kind)
				if s.merge_count[at] == 0:
					continue
				var energy := LiquidMath.to_i64(s.merge_energy_hi[at], s.merge_energy_lo[at])
				if n >= SLOTS:
					r.overflow.append({"cell": cell, "substance": substance, "kind": kind,
						"amount": s.merge_amount[at], "energy": energy})
					continue
				var slot := cell * SLOTS + n
				LiquidState.store(r.slot_substance, slot, substance)
				LiquidState.store(r.slot_kind, slot, kind)
				LiquidState.store(r.slot_count, slot, s.merge_count[at])
				r.slot_amount[slot] = s.merge_amount[at]
				r.slot_energy[slot] = energy
				var id_a := s.merge_solute_a[at]
				var amt_a := s.merge_solute_amt_a[at]
				var id_b := s.merge_solute_b[at]
				var amt_b := s.merge_solute_amt_b[at]
				if id_b != 0 and (id_a == 0 or id_b < id_a):
					var id_low := id_b
					var amt_low := amt_b
					id_b = id_a
					amt_b = amt_a
					id_a = id_low
					amt_a = amt_low
				r.slot_solute_a[slot] = id_a
				r.slot_solute_amt_a[slot] = amt_a
				r.slot_solute_b[slot] = id_b
				r.slot_solute_amt_b[slot] = amt_b
				n += 1


static func _velocity(s: LiquidState, r: BridgeReadback) -> void:
	## Part (3): the oriented mean of each cell's two faces per axis.
	for y in range(s.height):
		for x in range(s.width):
			var cell := y * s.width + x
			var sum_u := s.u[s.u_index(x, y)] + s.u[s.u_index(x + 1, y)]
			var sum_v := s.v[s.v_index(x, y)] + s.v[s.v_index(x, y + 1)]
			LiquidState.store(r.vel_x, cell, LiquidMath.div_oriented_i64(sum_u, 2))
			LiquidState.store(r.vel_y, cell, LiquidMath.div_oriented_i64(sum_v, 2))


static func _escaped(s: LiquidState, r: BridgeReadback) -> void:
	## Part (4): the non-zero escaped entries, cell ascending then
	## substance ascending, the energy joined from its two words.
	for cell in range(s.cell_count):
		for substance in range(s.sub_cap):
			var at := cell * s.sub_cap + substance
			var amount := s.escaped_amount[at]
			var hi := s.escaped_energy_hi[at]
			var lo := s.escaped_energy_lo[at]
			if amount == 0 and hi == 0 and lo == 0:
				continue
			r.escaped_cell.append(cell)
			r.escaped_substance.append(substance)
			r.escaped_amount.append(amount)
			r.escaped_energy.append(LiquidMath.to_i64(hi, lo))
