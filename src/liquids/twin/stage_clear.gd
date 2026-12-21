class_name LiqClear
extends RefCounted
## Stage 1 of the substep (liquids design 2026-11-02, 6.1): zeroes the
## per-substep scratch that stages 2 and 3b accumulate into and stages 3,
## 3c and 11 read, the six face accumulators, the nine per-cell sum words
## (the two amounts, the energy pair, the viscosity pair and its weight,
## stage 2's, and the mass pair, stage 3b's since ruling R24), the
## per-substance amount scratch cell_sub_amount (ruling R23 of
## 2026-11-09) and its sum over liquid and sediment alone,
## cell_sub_condensed (S19 of the settling design's amendment 1,
## 2026-12-14), the liquid at rest rest_liquid (S21 of the same
## amendment), the slab bank cell_slab_amount that stage 3b lays and
## stage 3c gathers (S25 of the same amendment, its call C23), and the
## changed flag this substep writes, changed[flag]
## (design 6.4; the other flag holds the previous substep's verdict,
## which the driver, LiquidTwinSolver.run_substeps, read before this
## substep began; ruling R17 of 2026-11-02 says where the stages set
## it). The
## escaped sums are not scratch: they accumulate over the tick's substeps
## for the boundary's readback, and LiquidState.clear_escaped zeroes them
## there once the readback has copied them (design 7.2; ruling R9 of
## 2026-11-02). A dispatch over faces and cells that share no writes
## (exact S1); zero fits every word, so no store here needs the guard of
## B1.


static func run(s: LiquidState) -> void:
	s.acc_u_lo.fill(0)
	s.acc_u_hi.fill(0)
	s.acc_u_w.fill(0)
	s.acc_v_lo.fill(0)
	s.acc_v_hi.fill(0)
	s.acc_v_w.fill(0)
	s.cell_amount_liquid.fill(0)
	s.cell_amount_all.fill(0)
	s.cell_mass_lo.fill(0)
	s.cell_mass_hi.fill(0)
	s.cell_energy_lo.fill(0)
	s.cell_energy_hi.fill(0)
	s.cell_visc_lo.fill(0)
	s.cell_visc_hi.fill(0)
	s.cell_visc_w.fill(0)
	s.cell_sub_amount.fill(0)
	s.cell_sub_condensed.fill(0)
	s.rest_liquid.fill(0)
	s.cell_slab_amount.fill(0)
	s.changed[s.flag] = 0
