class_name LiquidStateRange
extends RefCounted
## The range check of a LiquidState for the GPU solver (liquids design
## 2026-11-02, section 4's ranges and bound B1; plan Task 20, the review
## of Task 18's M1 and ruling R100): whether every word a GLSL stage
## indexes a buffer by, or bounds a loop by, is in range. The twin stops
## on such a word with an index error or an assert; a shader writes where
## the word says, so a state out of range must reach no stage. The words:
##   - the flag, 0 or 1: liq_clear, liq_jacobi, the particle stages and
##     the substep's turn index the two words of `changed` by it;
##   - every word of slab_order, an id of the table, 0 to sub_cap - 1:
##     stage 3c (liq_normalise part 1) walks the cell's slabs in that
##     order and indexes cell_slab_amount and substance_density by it
##     (the settling plan's Task 16b). Its range alone is checked, not
##     that each id occurs once: a repeated id gives a wrong sum and no
##     read outside a buffer, and the check is of indices;
##   - a particle's position, inside the grid, for every slot under
##     `live`, dead ones too: its cell indexes the cell lists (which list
##     every slot), every per-cell sum and the fields a stage reads at it;
##   - a particle's substance, an id of the table, 0 to sub_cap - 1: it
##     indexes the per-substance sums, the escaped sums and the three
##     substance columns; and above 0 for a live particle (one whose
##     amount is not 0): the twin's merge stops on a live particle of the
##     empty id (LiqMerge._scatter), where the device's would scatter it
##     to an entry of the scratch that neither a slot nor an overflow
##     entry reports (Task 21a's fix round 1); a dead slot may hold any
##     id of the table, the empty one too;
##   - a particle's kind, 0 to MERGE_KINDS - 1: with the cell and the
##     substance it indexes the boundary's merge scratch (plan Task 21);
##   - and, while the spigot is on, the words its stage asserts in the
##     twin before it spawns (LiqSpigot): the substance an id of the table
##     above 0 (it indexes the density and the heat capacity), the nozzle
##     inside the grid (a spawned particle lies there), the rate not
##     negative and the carry 0 to SUBSTEPS_PER_TICK - 1 (the two give the
##     count of particles a substep appends, the stage's loop). A spigot
##     that is off is not read: its stage returns before any of them.
## Nothing else is checked here. The sizes of the arrays and the live
## count are LiquidGpuSolver.upload_refusal's, which this check does not
## replace (it reads the particles the buffer holds, under `live`); the
## scratch a substep rebuilds before it reads it (the cell lists, the
## dominant substance, the types) is bounded by the stage that writes it;
## and the ranges of the words no stage indexes by (an amount, a velocity,
## an energy, a pressure) are the twin's asserts where a stage stores
## them. The solver keeps the fault of the state it was last given and
## refuses every stage while there is one (LiquidGpuSolver.upload_state,
## range_fault); the frame, the state going up and coming back, takes any
## state upload_refusal takes, which is what lets the parity harness's
## round-trip fixture, hash draws in every word, through.


static func fault(s: LiquidState) -> String:
	## "" when every word of s that a stage indexes or bounds a loop by is
	## in range, else the first fault, looked for in this order: the flag,
	## then slab_order place by place, then slot by slot under `live` the
	## position, the substance (the empty id under a live particle after
	## the id's own range) and the kind, then the spigot's words when it is
	## on.
	if s.flag != 0 and s.flag != 1:
		return "the flag is %d, neither 0 nor 1" % s.flag
	for r in range(s.slab_order.size()):
		var id := s.slab_order[r]
		if id < 0 or id >= s.sub_cap:
			return "slab_order[%d] is %d, no id of the table's %d" % [r, id, s.sub_cap]
	var words := LiquidConstants.PARTICLE_WORDS
	var span_x := s.width * FixedMath.POS_ONE
	var span_y := s.height * FixedMath.POS_ONE
	for i in range(mini(s.live, s.particles.size() / words)):
		var base := i * words
		var x := s.particles[base + LiquidConstants.W_POS_X]
		var y := s.particles[base + LiquidConstants.W_POS_Y]
		if x < 0 or y < 0 or x >= span_x or y >= span_y:
			return "particle %d lies at (%d, %d), outside the grid's %d by %d cells" % [i, x, y, s.width, s.height]
		var sub := s.particles[base + LiquidConstants.W_SUBSTANCE]
		if sub < 0 or sub >= s.sub_cap:
			return "particle %d's substance is %d, no id of the table's %d" % [i, sub, s.sub_cap]
		if sub == 0 and s.particles[base + LiquidConstants.W_AMOUNT] != 0:
			return "particle %d is live with the substance 0, the empty id" % i
		var kind := s.particles[base + LiquidConstants.W_KIND]
		if kind < 0 or kind >= LiquidState.MERGE_KINDS:
			return "particle %d's kind is %d, none of the %d kinds" % [i, kind, LiquidState.MERGE_KINDS]
	return spigot_fault(s)


static func spigot_fault(s: LiquidState) -> String:
	## "" when the spigot of s is off or its words are in the ranges the
	## twin's stage asserts (LiqSpigot.run and _spawn), else the first that
	## is not: the substance, the nozzle, the rate (spigot_words_fault),
	## then the carry. A spigot that lacks a key is upload_refusal's fault
	## and reads as off here.
	for key: String in ["on", "substance", "x_q", "y_q", "rate_q", "carry"]:
		if not s.spigot.has(key):
			return ""
	var found := spigot_words_fault(s.spigot, s.width, s.height, s.sub_cap)
	if found != "":
		return found
	var on: bool = s.spigot["on"]
	var carry: int = s.spigot["carry"]
	if on and (carry < 0 or carry >= LiquidConstants.SUBSTEPS_PER_TICK):
		return "the spigot is on with the carry %d, outside 0 to %d" % [carry, LiquidConstants.SUBSTEPS_PER_TICK - 1]
	return ""


static func spigot_words_fault(spigot: Dictionary, width: int, height: int, sub_cap: int) -> String:
	## "" when the spigot words an event carries (on, substance, x_q, y_q,
	## rate_q: the caller has seen that none is missing) are off or in the
	## ranges the twin's stage asserts on a width by height grid with a
	## table of sub_cap ids, else the first that is not: the substance, the
	## nozzle, the rate. The carry is no word of an event: it is the
	## solver's own, and spigot_fault checks it on a state. The apply's
	## event goes through here too (LiquidApplyLayout.event_fault; plan
	## Task 21b), so an event is held to the ranges an uploaded spigot is.
	var on: bool = spigot["on"]
	if not on:
		return ""
	var sub: int = spigot["substance"]
	if sub <= 0 or sub >= sub_cap:
		return "the spigot is on with the substance %d, no substance of the table's %d" % [sub, sub_cap]
	var x: int = spigot["x_q"]
	var y: int = spigot["y_q"]
	if x < 0 or y < 0 or x >= width * FixedMath.POS_ONE or y >= height * FixedMath.POS_ONE:
		return "the spigot is on with its nozzle at (%d, %d), outside the grid's %d by %d cells" % [x, y, width, height]
	var rate: int = spigot["rate_q"]
	if rate < 0:
		return "the spigot is on with the rate %d, a negative rate" % rate
	return ""
