class_name LiqSurface
extends RefCounted
## Stage 15 of the substep (liquids design 2026-11-02, 6.1 stage 15, 7.2,
## 7.5 as amended 2026-11-08 and 2026-11-09; bounds B1 and B3; rulings R9,
## R10 and R17 of 2026-11-02, R19 of 2026-11-08 and R21 of 2026-11-09): the
## free-surface conversion of
## bubbles. Every live KIND_GAS particle that has surfaced, meaning its
## cell's fill_liquid, stage 3's sum of the liquid and sediment amounts of
## this substep, is under CellWorld.LIQ_MIN_Q (an eighth of a cell, the
## cell world's constant) and no liquid lies over it: the cell directly
## above its own is open, not an obstacle (the mask of 6.8, the vessel's
## wall and the settled powder, read as stage 14 reads it), with
## fill_liquid under LIQ_MIN_Q too, or it is an obstacle and the particle's
## own cell holds under FLUID_FILL_Q of matter in all (fill_all, stage
## 3's sum of every kind), a particle in the top row counting the cell
## above as open air (R19), adds its amount to escaped_amount[cell *
## sub_cap + substance] and its energy to the two words
## escaped_energy_lo/hi of the
## same entry (LiquidMath.add64, the GPU's atomic adds) and dies: its
## amount and energy are set to 0 through set_particle, which sets the
## changed flag (R17: the amount is a motion word); its kind, substance,
## position and velocity stay, and compaction at the tick boundary drops
## the slot (design 5). The conversion happens in the cell the particle
## is in at the end of stage 14, so no bubble is removed from a cell it
## has left, and a bubble under an eighth of liquid or more rises through
## stage 13b and the projection and converts above (7.5). The clause on
## the cell above (R19, from Task 9's probe, which found a cell of pure
## steam converting in place wherever it was, its own fill_liquid being
## 0): a whole-cell bubble deep in the pool stays a bubble; a bubble at
## the real surface converts as before; the price is that a bubble under
## a thin film of liquid waits one row more. The branch under an obstacle
## (R21, refining R19's reading that any pocket under a plate stayed):
## thin gas under an overhang, a plate or a settled pile, its cell under
## half full, is atmosphere and converts, while a packed pocket there,
## fill_all at or above FLUID_FILL_Q, stays a pocket (core 6.5.6) and
## bubbles out through the liquid around it. The escaped sums accumulate over
## the tick's substeps for the boundary's readback, which credits them to
## the atmosphere (7.4) and clears them through LiquidState.clear_escaped
## (R9); LiqClear leaves them. A dead particle (amount 0) is skipped
## (R10), so a converted bubble is converted once and a consumed one
## never. A dispatch over particles whose only shared writes are the
## sums, integer atomic adds (exact S1, S4); an entry's amount sum is a
## word (the bubbles that surfaced in one cell in a tick: they stood in
## the liquid as portions of gas, whose stated bound is
## CellWorld.PORTION_MAX_Q, 2^25 quanta; nothing holds a portion under
## it, the bridge's build reports one above; the sum itself is not
## measured against it and leaves as the cell world's gas, whose range
## is the word's) and asserted
## through LiquidState.store (B1); the energy sum takes two words (B3),
## since a cell's energy may pass 2^32 for a tick of overfill.


static func run(s: LiquidState) -> void:
	## Converts every surfaced bubble.
	for i in range(s.live):
		var amount := s.particle(i, LiquidConstants.W_AMOUNT)
		if amount == 0 or s.particle(i, LiquidConstants.W_KIND) != LiquidConstants.KIND_GAS:
			continue
		var c := s.cell_of_particle(i)
		if s.fill_liquid[c] >= CellWorld.LIQ_MIN_Q or _covered(s, c):
			continue
		var at := c * s.sub_cap + s.particle(i, LiquidConstants.W_SUBSTANCE)
		var energy := s.particle(i, LiquidConstants.W_ENERGY)
		assert(energy >= 0, "LiqSurface: a bubble's energy is negative")
		LiquidState.store(s.escaped_amount, at, s.escaped_amount[at] + amount)
		var e := LiquidMath.add64(s.escaped_energy_hi[at], s.escaped_energy_lo[at], 0, energy)
		s.escaped_energy_hi[at] = e[0]
		s.escaped_energy_lo[at] = e[1]
		s.set_particle(i, LiquidConstants.W_AMOUNT, 0)
		s.set_particle(i, LiquidConstants.W_ENERGY, 0)


static func _covered(s: LiquidState, c: int) -> bool:
	## Whether cell c is covered (R19, R21): the cell directly above it is
	## open and holds LIQ_MIN_Q of liquid or more, or it is an obstacle (a
	## plate, a settled pile: the mask) and c itself is at least half full,
	## fill_all at or above FLUID_FILL_Q, a packed pocket; a cell in the top
	## row is open to the sky.
	if c < s.width:
		return false
	var above := c - s.width
	if s.obstacle[above] == 1:
		return s.fill_all[c] >= LiquidConstants.FLUID_FILL_Q
	return s.fill_liquid[above] >= CellWorld.LIQ_MIN_Q
