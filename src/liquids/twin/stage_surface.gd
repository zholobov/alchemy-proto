class_name LiqSurface
extends RefCounted
## Stage 15 of the substep (liquids design 2026-11-02, 6.1 stage 15, 7.2,
## 7.5; bounds B1 and B3; rulings R9, R10 and R17 of 2026-11-02): the
## free-surface conversion of bubbles. Every live KIND_GAS particle whose
## cell's fill_liquid, stage 3's sum of the liquid and sediment amounts
## of this substep, is under CellWorld.LIQ_MIN_Q (an eighth of a cell, the
## cell world's constant: a bubble under less than that much liquid has
## surfaced) adds its amount to escaped_amount[cell * sub_cap + substance]
## and its energy to the two words escaped_energy_lo/hi of the same entry
## (LiquidMath.add64, the GPU's atomic adds) and dies: its amount and
## energy are set to 0 through set_particle, which sets the changed flag
## (R17: the particle buffer changed); its kind, substance, position and
## velocity stay, and compaction at the tick boundary drops the slot
## (design 5). The conversion happens in the cell the particle is in at
## the end of stage 14, so no bubble is removed from a cell it has left,
## and a bubble under an eighth of liquid or more rises through the
## projection and converts above (7.5). The escaped sums accumulate over
## the tick's substeps for the boundary's readback, which credits them to
## the atmosphere (7.4) and clears them through LiquidState.clear_escaped
## (R9); LiqClear leaves them. A dead particle (amount 0) is skipped
## (R10), so a converted bubble is converted once and a consumed one
## never. A dispatch over particles whose only shared writes are the
## sums, integer atomic adds (exact S1, S4); an entry's amount sum is a
## word (a tick of one cell's gas, under 2^25) and asserted through
## LiquidState.store (B1); the energy sum takes two words (B3), since a
## cell's energy may pass 2^32 for a tick of overfill.


static func run(s: LiquidState) -> void:
	## Converts every surfaced bubble.
	for i in range(s.live):
		var amount := s.particle(i, LiquidConstants.W_AMOUNT)
		if amount == 0 or s.particle(i, LiquidConstants.W_KIND) != LiquidConstants.KIND_GAS:
			continue
		var c := s.cell_of_particle(i)
		if s.fill_liquid[c] >= CellWorld.LIQ_MIN_Q:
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
