class_name LiquidSettlePack
extends RefCounted
## The device's road through the settle stage, in GDScript (liquid
## settling design 2026-11-23, sections 6.1 to 6.9, 7.3 and 9.1; the
## settling plan's decision 7 and Task 18): what the stage liq_settle
## will do to a state, an invocation a cell and function by function
## under the names the GLSL will take, so that the form can be held to
## the twin's stage (LiqSettle) without a device, before a line of the
## shader is written. Not a test and not the solver's code: no test_
## prefix, and nothing in src reads it. Task 19 transcribes it; from then
## on it is a second transcription by hand, as LiquidApplyPack is of the
## apply, and a change of the stage wants the same change here.
## tests/unit/test_liquid_settle_pack.gd holds it to the twin on the
## states laid for each law (LiquidSettleStates), on drawn pairs and on
## the scene of every kind.
##
## The dispatch. run_phase(s, phase, ascending) runs one invocation for
## every cell of the grid, in the order `ascending` names: a dispatch
## runs its invocations in no order the stage may lean on, and the two
## orders leave one state (S1), because an invocation reads and writes
## the particles of its own pair's two cells alone and the pairs of a
## phase share no cell. An invocation runs the pair when its cell is the
## pair's a (the left cell in phases 0 and 1, the upper one in 2 and 3,
## its x or y of the phase's parity, its neighbour on the grid) and
## returns otherwise (S2). run(s, ascending) is the stage: the cell lists
## rebuilt before every phase (LiqCellLists, as the substep's start runs
## them), then the phase.
##
## An object of this class is one invocation: its member variables are
## the shader's globals of an invocation and its methods the shader's
## functions. A two-word value is a PackedInt32Array [hi, lo] where the
## GLSL has an int and a uint (out parameters), a cursor of the walk a
## Vector2i where the GLSL has an ivec2, the read of a key a Vector3i.
##
## The forms, where they are not the twin's line for line:
##   - the walk is plain: every candidate is valued (the twin's PLAIN,
##     which its own law holds equal to its deduplicated walk); nothing
##     is remembered of the candidates seen;
##   - no list is kept. A cell's order (S3) is the merge of the pair's
##     two sorted runs of the cell lists filtered by each particle's
##     present cell (walk_start, walk_more, walk_head, walk_next), read
##     from the position words the invocation itself stores: a particle
##     that crossed is met in its new cell at its own index. The lists
##     are not rebuilt inside a phase and are read for the indexes
##     alone;
##   - a class is its density (class_of), never an index. The classes
##     densest first are walked by next_class, each the densest under the
##     one before by one scan of the two runs (next_class_walk); the class
##     sums of a slope (the amounts of the denser classes, the class's
##     own, the lighter ones' weights) are formed by one scan of the two
##     runs (slopes_walk); the fills, the largest amount and the densest
##     class by one scan at every pass (begin_pass); a class's amount over
##     the two cells and its viscosity by a scan when a gain is formed
##     (gain_of). The classes and each class's amount over the pair stand
##     for the pair's life (rulings R183 and R184), so a scan at any pass
##     reads what the twin read at the pair's start;
##   - a pass keeps what slopes_walk and next_class_walk formed: slopes
##     keeps the slopes of the first CLASS_MEMO classes the pass asks
##     for, next_class the answers to its first UNDER_MEMO askings, and
##     each reads a kept value again at every later asking of its class
##     or key in the pass. That is the twin's value: nothing either scan
##     reads (W_AMOUNT, the position words, W_SUBSTANCE and the density
##     table, the cell lists) is stored between begin_pass and apply_best.
##     The builders of a pass store the best candidate and, through due,
##     the scratch, which neither scan reads; the particles are stored in
##     apply_best and finish_pair alone; and begin_pass empties both
##     memos, so a value is read in the pass that formed it alone. A class
##     or an asking past a memo's room is formed by its scan at every
##     asking, so the result is the same for any count of classes: the
##     two figures bound the memo, never a result;
##   - the second transfer of a pair of transfers is valued on the class
##     sums as the first left them (S6). Here the first is not applied:
##     a slope of class k changes by 2 * min(rho_k, rho_first) * the
##     amount the first moved, less in the cell it left and more in the
##     one it entered, whichever of the two classes is the denser (the
##     amount is among the denser classes' when the first is denser, and
##     among the lifted weights when it is lighter): transfer_change;
##   - S15's g and h are in closed form (design 9.1): xshare_g, and h is
##     twice the difference of the two class densities;
##   - a group of an exchange is not listed: the walk keeps its count,
##     the sums before and at the last particle, the first particle (the
##     holder of an exchange from below) and the last (the giver of the
##     change); the crossing walks the group again by its count
##     (cross_group), and the change's receiver is found by two walks
##     (change_receiver);
##   - the holder of a paced candidate is kept with the best candidate
##     (best_holder) where the twin finds it again from the candidate;
##   - the keys that have shared at their pace are a fixed array of
##     PACED_KEYS particle indexes, a particle of each key (mark_paced,
##     is_paced: a key is its four words, compared word by word, and the
##     figure the twin folds them into is never formed);
##   - swaps are not walked in a pair of one class (every pair of
##     particles is then of one class, which the twin passes over one by
##     one).
##
## The arithmetic. Every value that can pass a signed word is two words
## through LiquidMath (add64, sub64, less64, mul64, mul64_32, shr64,
## mul_div_u, udiv64_32, div_oriented64), and no int here holds one: the
## weights (w_a, w_b), a compression change and its span (N2), the
## optimum's numerators (N3), a slope and its factor (N4), a gravity
## change (N5), g of S15 (N7), the guard's product and its m, a class's
## amount over the two cells (S18). The fill after a transfer is never
## formed: the excess after is formed from the excess (comp_change). No
## quotient is formed that could pass a word: N3's numerator is held to
## its limits before the division (optimum), the gravity optimum's
## quotient is a word by N4, and N7's comparison stands before its
## quotient (xshare_amount). The only
## products outside LiquidMath are of an index by a constant (WORDS,
## WORK_WORDS), and every shift is one of the stage's few forms. The
## test's text guard (settle_pack_text_guards) holds what a text can
## show of that: no shift of a word's width and no integer literal past
## a word; the sums are held by the asserts and the range rows
## (settle_pack_range_rows).
##
## The asserts are no GLSL and Task 19 drops them; here they stop a run
## where the twin stops. Beside the pack's own (a fill and a stored
## value a word, a net crossing of at most a particle, the gain's range,
## the paced keys' bound) it takes the twin's at the same reads: a stored
## sink credit in its range where a holder's is read (due; LiqSettleSink),
## a shared word of a giver not negative, an amount passed of 1 to the
## giver's and a live receiver (pass_word, pass_amount; LiqSettlePair).
##
## The scratch, settle_work (decision 7): two words a particle slot,
## that no state compares and that Task 19 gives the device as a buffer.
## Word 0 is a holder's credit as accrued (S18). Word 1 holds, in its low
## 16 bits, the holder's gain (1 to SINK_Q, so not 0 exactly when the
## particle has held a paced candidate in this pair), and two flags read
## once at the pair's start: WORK_OUT, the particle takes no part (S4:
## whether it is in flight is read from its cell and its amount, which a
## crossing and a share change, so it cannot be read again), and
## WORK_UPPER, it was a live particle of the upper cell (S18's reset
## takes those and no particle that came up). An invocation writes both
## words of every particle of its two runs before it reads either
## (begin_pair), so the buffer is never cleared: run_phase hands one
## filled with WORK_STALE, and a phase may be handed what the phase
## before left.
##
## The stores are the grid include's set_particle
## (LiquidApplyPack.set_particle: the word stored when it differs, the
## changed flag set for a motion word). The functions that store are
## written to the stages' rule of a value formed from a buffer read
## (ruling R165): each value is an operand of the store to its own word
## or is read again behind it; the swap's four reads are the arguments
## of exchange_words, whose parameters are passed by value.

const WORDS := LiquidConstants.PARTICLE_WORDS
const W_POS_X := LiquidConstants.W_POS_X
const W_POS_Y := LiquidConstants.W_POS_Y
const W_VEL_X := LiquidConstants.W_VEL_X
const W_VEL_Y := LiquidConstants.W_VEL_Y
const W_SUBSTANCE := LiquidConstants.W_SUBSTANCE
const W_KIND := LiquidConstants.W_KIND
const W_AMOUNT := LiquidConstants.W_AMOUNT
const W_ENERGY := LiquidConstants.W_ENERGY
const W_SOLUTE_A := LiquidConstants.W_SOLUTE_A
const W_SOLUTE_AMT_A := LiquidConstants.W_SOLUTE_AMT_A
const W_SOLUTE_B := LiquidConstants.W_SOLUTE_B
const W_SOLUTE_AMT_B := LiquidConstants.W_SOLUTE_AMT_B
const W_CARRY_X := LiquidConstants.W_CARRY_X
const W_CARRY_Y := LiquidConstants.W_CARRY_Y
const W_SINK_CREDIT := LiquidConstants.W_SINK_CREDIT
const KIND_LIQUID := LiquidConstants.KIND_LIQUID
const KIND_GAS := LiquidConstants.KIND_GAS
const KIND_SEDIMENT := LiquidConstants.KIND_SEDIMENT
const TYPE_AIR := LiquidConstants.TYPE_AIR
const TYPE_FLUID := LiquidConstants.TYPE_FLUID
const FRAC_ONE := FixedMath.FRAC_ONE
const POS_ONE := FixedMath.POS_ONE
const POS_SHIFT := FixedMath.POS_SHIFT
const SETTLE_PASS_CAP := LiquidConstants.SETTLE_PASS_CAP
const SETTLE_RHO_SHIFT := LiquidConstants.SETTLE_RHO_SHIFT
const SETTLE_PV_W := LiquidConstants.SETTLE_PV_W
const QUIET_SPEED_Q := LiquidConstants.QUIET_SPEED_Q
const SHARE_CEIL_Q := LiquidConstants.SHARE_CEIL_Q
const SHARE_MIN_Q := LiquidConstants.SHARE_MIN_Q
const SHARE_PACE_Q := LiquidConstants.SHARE_PACE_Q
const SINK_Q := LiquidConstants.SINK_Q

## The phases of the stage, and the first of the two vertical ones (S2).
const PHASES := 4
const VERTICAL_FROM := 2
## One past the largest class density (N8).
const RHO_END := 1 << 20
## N5's guard (LiqSettlePotential.GUARD_SHIFT and GUARD_LIMIT, the
## limit 2^40 as the high word of a two-word value whose low word is 0).
const GUARD_SHIFT := 20
const GUARD_LIMIT_HI := 256
## The exchange share's cap under the pace as a shift: FRAC_ONE * g /
## POS_ONE is g * 16 exactly (S18).
const CAP_SHIFT := FixedMath.FRAC_SHIFT - FixedMath.POS_SHIFT
## The candidates' kinds (LiqSettleChoice's).
const NONE := 0
const MOVE_AB := 1
const MOVE_BA := 2
const SWAP := 3
const EXCHANGE := 4
const SHARE := 5
const XSHARE := 6
const CHANGE := 7
## The keys that can be marked in a pair: a pass marks at most two (an
## exchange share's two keys; a share marks one, every other candidate
## none), a marked key shares no more in its pair, so no key is marked
## twice, and a pair has at most SETTLE_PASS_CAP = 32 passes: 64. The
## bound cannot bind; mark_paced asserts it.
const PACED_KEYS := 64
## The scratch: words a particle slot, the gain's bits and the two flags
## of word 1, and the figure run_phase fills a fresh scratch with (every
## flag set and a gain: a word read before it was written would show).
const WORK_WORDS := 2
const WORK_GAIN_MASK := 0xFFFF
const WORK_OUT := 1 << 16
const WORK_UPPER := 1 << 17
const WORK_STALE := 0x2D2D2D2D
## The pass's memo (the header): the classes whose slopes a pass keeps,
## and the askings of next_class it keeps (RHO_END and eight classes, so
## that a pair of eight classes is whole in both memos). A class or an
## asking past a memo's room is served by its walk.
const CLASS_MEMO := 8
const UNDER_MEMO := 9

## The state the invocation reads and stores to, and the scratch.
var s: LiquidState
var work: PackedInt32Array
## The pair, read once at its start.
var cell_a := 0
var cell_b := 0
var horizontal := false
var hh_a := 0
var w_a_hi := 0
var w_a_lo := 0
var w_b_hi := 0
var w_b_lo := 0
var loud := false
var classes_many := false
var paced_on := false
var row_even := false
## The pass, formed again at every pass.
var fill_a := 0
var fill_b := 0
var gravity := false
var relief_only := false
## The best candidate of the pass so far (S7).
var best_kind := NONE
var best_dcomp_hi := 0
var best_dcomp_lo := 0
var best_dgrav_hi := 0
var best_dgrav_lo := 0
var best_i := -1
var best_j := -1
var best_dir := 0
var best_rho := 0
var best_m := 0
var best_giver := -1
var best_receiver := -1
var best_giver_back := -1
var best_receiver_back := -1
var best_amount := 0
var best_holder := -1
## The keys that shared at their pace in this pair, a particle of each.
var paced_keys := PackedInt32Array()
var paced_count := 0
## The pass's memo, emptied by begin_pass: the classes kept (slope_rho)
## and their slopes, four words a class in the order slopes returns them
## (slope_words); the askings of next_class kept (under_key) and their
## answers (under_next).
var slope_count := 0
var slope_rho := PackedInt32Array()
var slope_words := PackedInt32Array()
var under_count := 0
var under_key := PackedInt32Array()
var under_next := PackedInt32Array()


static func run(p_s: LiquidState, ascending: bool) -> void:
	## The stage: four phases, the cell lists rebuilt before each, on one
	## scratch that is never cleared.
	var scratch := fresh_work(p_s)
	for phase in range(PHASES):
		LiqCellLists.run(p_s)
		run_phase_on(p_s, phase, ascending, scratch)


static func run_phase(p_s: LiquidState, phase: int, ascending: bool) -> void:
	## One phase on a fresh scratch, an invocation a cell in the order
	## `ascending` names. The cell lists must be current.
	run_phase_on(p_s, phase, ascending, fresh_work(p_s))


static func fresh_work(p_s: LiquidState) -> PackedInt32Array:
	## A scratch of the state's size, WORK_WORDS words a particle slot,
	## every word WORK_STALE.
	var scratch := PackedInt32Array()
	scratch.resize(p_s.capacity * WORK_WORDS)
	scratch.fill(WORK_STALE)
	return scratch


static func run_phase_on(p_s: LiquidState, phase: int, ascending: bool, scratch: PackedInt32Array) -> void:
	## One phase on the scratch handed, whatever it holds.
	assert(phase >= 0 and phase < PHASES, "LiquidSettlePack.run_phase_on: the phase is not 0 to 3")
	assert(scratch.size() == p_s.capacity * WORK_WORDS, "LiquidSettlePack.run_phase_on: the scratch is not two words a particle slot")
	assert(p_s.live <= p_s.capacity, "LiquidSettlePack.run_phase_on: more particles than slots")
	for n in range(p_s.cell_count):
		var cell := n if ascending else p_s.cell_count - 1 - n
		var stage := LiquidSettlePack.new(p_s, scratch)
		stage.invocation(cell, phase)


func _init(p_s: LiquidState, p_work: PackedInt32Array) -> void:
	s = p_s
	work = p_work
	paced_keys.resize(PACED_KEYS)
	slope_rho.resize(CLASS_MEMO)
	slope_words.resize(CLASS_MEMO << 2)
	under_key.resize(UNDER_MEMO)
	under_next.resize(UNDER_MEMO)


func invocation(cell: int, phase: int) -> void:
	## The stage's main: the pair of the phase whose a is `cell`, or
	## nothing (S2).
	var parity := phase & 1
	if phase < VERTICAL_FROM:
		var x := cell % s.width
		if (x & 1) != parity or x + 1 >= s.width:
			return
		horizontal = true
		cell_b = cell + 1
	else:
		var y := cell / s.width
		if (y & 1) != parity or y + 1 >= s.height:
			return
		horizontal = false
		cell_b = cell + s.width
	cell_a = cell
	if s.obstacle[cell_a] == 1 or s.obstacle[cell_b] == 1:
		return
	if not holds_live():
		return
	settle_pair()


func settle_pair() -> void:
	## The pair's passes (S7): at most SETTLE_PASS_CAP, each taking the
	## candidate of the lowest value strictly under (0, 0), the first in
	## the order of the builders among equals; then the credits (S18).
	begin_pair()
	var taken := 0
	while taken < SETTLE_PASS_CAP:
		begin_pass()
		moves_from(0)
		moves_from(1)
		swaps()
		exchanges_from(0)
		exchanges_from(1)
		shares()
		exchange_shares()
		if best_kind == NONE:
			break
		apply_best()
		taken += 1
	if paced_on:
		finish_pair()


func walk_start() -> Vector2i:
	## The cursor of a walk of the pair's two runs: a place in a's run
	## and one in b's.
	return Vector2i(s.cell_start[cell_a], s.cell_start[cell_b])


func walk_more(at: Vector2i) -> bool:
	return at.x < s.cell_start[cell_a + 1] or at.y < s.cell_start[cell_b + 1]


func walk_in_a(at: Vector2i) -> bool:
	## Whether the walk's next particle is a's run's: the smaller index
	## of the two heads (each run ascends, so the merge does).
	if at.x >= s.cell_start[cell_a + 1]:
		return false
	if at.y >= s.cell_start[cell_b + 1]:
		return true
	return s.cell_particles[at.x] < s.cell_particles[at.y]


func walk_head(at: Vector2i) -> int:
	return s.cell_particles[at.x] if walk_in_a(at) else s.cell_particles[at.y]


func walk_next(at: Vector2i) -> Vector2i:
	return Vector2i(at.x + 1, at.y) if walk_in_a(at) else Vector2i(at.x, at.y + 1)


func word_of(i: int, word: int) -> int:
	return s.particles[i * WORDS + word]


func set_particle(i: int, word: int, value: int) -> void:
	## The grid include's set_particle.
	assert(LiquidMath.fits_i32(value), "LiquidSettlePack.set_particle: the value is not a signed word")
	LiquidApplyPack.set_particle(s, i, word, value)


func amount_of(i: int) -> int:
	return word_of(i, W_AMOUNT)


func class_of(i: int) -> int:
	## The particle's class, its substance's density shifted (S3; N8: 2
	## to 2^20 - 1).
	return s.substance_density[word_of(i, W_SUBSTANCE)] >> SETTLE_RHO_SHIFT


func viscosity_of(i: int) -> int:
	return s.substance_viscosity[word_of(i, W_SUBSTANCE)]


func side_of(i: int) -> int:
	## 0 when the particle of the pair is in cell a now, 1 when in b.
	return 0 if s.cell_of_particle(i) == cell_a else 1


func member_of(i: int, side: int) -> bool:
	## Whether the particle is live and in the side's cell now.
	return amount_of(i) > 0 and side_of(i) == side


func takes_part(i: int) -> bool:
	return (work[i * WORK_WORDS + 1] & WORK_OUT) == 0


func same_key(i: int, j: int) -> bool:
	## One key: substance, kind and the two solutes (S3), word by word.
	return (word_of(i, W_SUBSTANCE) == word_of(j, W_SUBSTANCE) and word_of(i, W_KIND) == word_of(j, W_KIND)
		and word_of(i, W_SOLUTE_A) == word_of(j, W_SOLUTE_A) and word_of(i, W_SOLUTE_B) == word_of(j, W_SOLUTE_B))


func toward_b(side: int, v: int) -> int:
	## An amount leaving the side's cell as a transfer from a to b: v
	## from a, -v from b.
	return v if side == 0 else -v


func speeds(v: int) -> bool:
	## The quiet gate on a velocity word (S5), with no magnitude formed:
	## the most negative word has none.
	return v >= QUIET_SPEED_Q or v <= -QUIET_SPEED_Q


func holds_live() -> bool:
	## Whether either cell's run holds a live particle (S2).
	var at := walk_start()
	while walk_more(at):
		var i := walk_head(at)
		at = walk_next(at)
		if amount_of(i) > 0:
			return true
	return false


func in_flight(i: int) -> bool:
	## S4's flight: in a cell typed AIR, not carried from below, over a
	## cell that is not FLUID.
	var cell := s.cell_of_particle(i)
	if s.type[cell] != TYPE_AIR or LiqBuoyancy.carried_below(s, i):
		return false
	return s.type[cell + s.width] != TYPE_FLUID


func begin_pair() -> void:
	## What the pair reads once: the weights of the two pressures (S6),
	## the height of a over b, whether it is loud (S5; gas alone is, C11)
	## and holds more than one class, whether the pace acts (S18) and its
	## row's parity; and the scratch of every particle of the two runs,
	## written before any of it is read: no credit, no gain, the out flag
	## (S4) and the upper flag.
	hh_a = 0 if horizontal else FRAC_ONE
	var weight := LiquidMath.mul64(SETTLE_PV_W, maxi(0, s.p[cell_a]))
	w_a_hi = weight[0]
	w_a_lo = weight[1]
	weight = LiquidMath.mul64(SETTLE_PV_W, maxi(0, s.p[cell_b]))
	w_b_hi = weight[0]
	w_b_lo = weight[1]
	var gas_alone := true
	var fast := false
	var first_rho := 0
	var many := false
	var at := walk_start()
	while walk_more(at):
		var i := walk_head(at)
		at = walk_next(at)
		if amount_of(i) == 0:
			continue
		if word_of(i, W_KIND) == KIND_LIQUID or word_of(i, W_KIND) == KIND_SEDIMENT:
			gas_alone = false
		if speeds(word_of(i, W_VEL_X)) or speeds(word_of(i, W_VEL_Y)):
			fast = true
		if first_rho == 0:
			first_rho = class_of(i)
		elif class_of(i) != first_rho:
			many = true
	loud = fast or gas_alone
	classes_many = many
	paced_on = many and not horizontal
	row_even = ((cell_a / s.width) & 1) == 0
	paced_count = 0
	at = walk_start()
	while walk_more(at):
		var i := walk_head(at)
		at = walk_next(at)
		var flags := 0
		if amount_of(i) > 0:
			if (word_of(i, W_KIND) == KIND_GAS and not gas_alone) or in_flight(i):
				flags = flags | WORK_OUT
			if side_of(i) == 0:
				flags = flags | WORK_UPPER
		work[i * WORK_WORDS] = 0
		work[i * WORK_WORDS + 1] = flags


func begin_pass() -> void:
	## What a pass reads before its candidates: the two fills (N1: each a
	## signed word), the guard on the largest live amount, the densest
	## class and the larger fill (N5), an empty memo and no best
	## candidate.
	fill_a = 0
	fill_b = 0
	var x_hi := 0
	var rho_hi := 0
	var at := walk_start()
	while walk_more(at):
		var i := walk_head(at)
		at = walk_next(at)
		if amount_of(i) == 0:
			continue
		if side_of(i) == 0:
			fill_a += amount_of(i)
		else:
			fill_b += amount_of(i)
		x_hi = maxi(x_hi, amount_of(i))
		rho_hi = maxi(rho_hi, class_of(i))
	assert(LiquidMath.fits_i32(fill_a) and LiquidMath.fits_i32(fill_b), "LiquidSettlePack.begin_pass: a fill is not a signed word (N1)")
	gravity = guard_open(x_hi, rho_hi, maxi(fill_a, fill_b))
	relief_only = loud or not gravity
	slope_count = 0
	under_count = 0
	best_kind = NONE
	best_dcomp_hi = 0
	best_dcomp_lo = 0
	best_dgrav_hi = 0
	best_dgrav_lo = 0


func guard_open(x_hi: int, rho_hi: int, f_hi: int) -> bool:
	## N5's guard: ((rho_hi * x_hi >> 20) + 1) * (FRAC_ONE + f_hi + x_hi)
	## under 2^40. The product rho_hi * x_hi is under 2^40 and two words;
	## shifted it is under 2^20; m passes a signed word at a word fill
	## and is two words; their product is under 2^53.
	var p := LiquidMath.mul64(rho_hi, x_hi)
	var q := LiquidMath.shr64(p[0], p[1], GUARD_SHIFT) + 1
	var m := LiquidMath.add64(0, FRAC_ONE + x_hi, 0, f_hi)
	var product := LiquidMath.mul64_32(m[0], m[1], q)
	return LiquidMath.less64(product[0], product[1], GUARD_LIMIT_HI, 0)


func comp_change(fill: int, x: int, w_hi: int, w_lo: int) -> PackedInt32Array:
	## The compression change of a cell of fill `fill` that takes x (S6,
	## N2): (e' - e) * (e' + e + w), with the excess after formed from
	## the excess, e' = max(0, (fill - FRAC_ONE) + x), which is a word
	## where fill + x may not be; e' + e passes a signed word at a word
	## fill and the span is two words, under 2^40.
	assert(x >= -FRAC_ONE and x <= FRAC_ONE, "LiquidSettlePack.comp_change: more than a particle crosses (N2)")
	var e := maxi(0, fill - FRAC_ONE)
	var e_after := maxi(0, (fill - FRAC_ONE) + x)
	var span := LiquidMath.add64(0, e_after, 0, e)
	span = LiquidMath.add64(span[0], span[1], w_hi, w_lo)
	return LiquidMath.mul64_32(span[0], span[1], e_after - e)


func compression(t: int) -> PackedInt32Array:
	## dcomp of t passing from a to b (t negative: from b to a).
	var of_a := comp_change(fill_a, -t, w_a_hi, w_a_lo)
	var of_b := comp_change(fill_b, t, w_b_hi, w_b_lo)
	return LiquidMath.add64(of_a[0], of_a[1], of_b[0], of_b[1])


func slope_of(hh: int, below: int, own: int, lifted_hi: int, lifted_lo: int, rho_k: int) -> PackedInt32Array:
	## D = 2 * (rho_k * (hh + below + own) + lifted) (S6, N4): the factor
	## passes a signed word at a word fill and is two words, the product
	## by the class is formed in two words and doubled there.
	var factor := LiquidMath.add64(0, hh, 0, below)
	factor = LiquidMath.add64(factor[0], factor[1], 0, own)
	var weighed := LiquidMath.mul64_32(factor[0], factor[1], rho_k)
	weighed = LiquidMath.add64(weighed[0], weighed[1], lifted_hi, lifted_lo)
	return LiquidMath.add64(weighed[0], weighed[1], weighed[0], weighed[1])


func slopes_walk(rho_k: int) -> PackedInt32Array:
	## The slopes of class rho_k in the two cells as they stand, [a's hi,
	## a's lo, b's hi, b's lo], by one scan: in each cell the amounts of
	## the denser classes, the class's own, and the lighter classes'
	## weights rho * amount (each under 2^40, their sum under 2^51).
	var below_a := 0
	var own_a := 0
	var lifted_a_hi := 0
	var lifted_a_lo := 0
	var below_b := 0
	var own_b := 0
	var lifted_b_hi := 0
	var lifted_b_lo := 0
	var at := walk_start()
	while walk_more(at):
		var i := walk_head(at)
		at = walk_next(at)
		if amount_of(i) == 0:
			continue
		var in_a := side_of(i) == 0
		if class_of(i) > rho_k:
			if in_a:
				below_a += amount_of(i)
			else:
				below_b += amount_of(i)
		elif class_of(i) == rho_k:
			if in_a:
				own_a += amount_of(i)
			else:
				own_b += amount_of(i)
		else:
			var term := LiquidMath.mul64(class_of(i), amount_of(i))
			if in_a:
				term = LiquidMath.add64(lifted_a_hi, lifted_a_lo, term[0], term[1])
				lifted_a_hi = term[0]
				lifted_a_lo = term[1]
			else:
				term = LiquidMath.add64(lifted_b_hi, lifted_b_lo, term[0], term[1])
				lifted_b_hi = term[0]
				lifted_b_lo = term[1]
	var d_a := slope_of(hh_a, below_a, own_a, lifted_a_hi, lifted_a_lo, rho_k)
	var d_b := slope_of(0, below_b, own_b, lifted_b_hi, lifted_b_lo, rho_k)
	return PackedInt32Array([d_a[0], d_a[1], d_b[0], d_b[1]])


func slopes(rho_k: int) -> PackedInt32Array:
	## The slopes of class rho_k in the two cells as the pass found them:
	## the memo's four words when the class is kept, else the walk's
	## (slopes_walk), kept while the memo has room. Nothing a walk reads
	## is stored between begin_pass and apply_best (the header).
	for n in range(slope_count):
		if slope_rho[n] == rho_k:
			var kept := n << 2
			return PackedInt32Array([slope_words[kept], slope_words[kept + 1], slope_words[kept + 2], slope_words[kept + 3]])
	var d := slopes_walk(rho_k)
	if slope_count < CLASS_MEMO:
		var room := slope_count << 2
		slope_rho[slope_count] = rho_k
		slope_words[room] = d[0]
		slope_words[room + 1] = d[1]
		slope_words[room + 2] = d[2]
		slope_words[room + 3] = d[3]
		slope_count += 1
	return d


func cell_change(d_hi: int, d_lo: int, rho_k: int, x: int) -> PackedInt32Array:
	## The gravity change of a cell whose class of slope D takes x: x *
	## (D + rho_k * x) (S6; N5: under 2^62 where the guard is open).
	var term := LiquidMath.mul64(rho_k, x)
	var inner := LiquidMath.add64(d_hi, d_lo, term[0], term[1])
	return LiquidMath.mul64_32(inner[0], inner[1], x)


func transfer_change(rho_k: int, t: int, rho_first: int, t_first: int) -> PackedInt32Array:
	## dgrav of t of class rho_k passing from a to b, on the class sums as
	## a transfer of t_first of another class rho_first from a to b left
	## them (t_first 0: as they stand): the header's shift of the slopes.
	var d := slopes(rho_k)
	var shift := LiquidMath.mul64(mini(rho_k, rho_first) << 1, t_first)
	var d_a := LiquidMath.sub64(d[0], d[1], shift[0], shift[1])
	var d_b := LiquidMath.add64(d[2], d[3], shift[0], shift[1])
	var of_a := cell_change(d_a[0], d_a[1], rho_k, -t)
	var of_b := cell_change(d_b[0], d_b[1], rho_k, t)
	return LiquidMath.add64(of_a[0], of_a[1], of_b[0], of_b[1])


func pair_change(rho_1: int, t_1: int, rho_2: int, t_2: int) -> PackedInt32Array:
	## dgrav of two transfers of two classes, the second valued behind
	## the first (S6).
	var first := transfer_change(rho_1, t_1, rho_1, 0)
	var second := transfer_change(rho_2, t_2, rho_1, t_1)
	return LiquidMath.add64(first[0], first[1], second[0], second[1])


func value_under(d_hi: int, d_lo: int, g_hi: int, g_lo: int) -> bool:
	## Whether (dcomp, dgrav) is strictly under the best so far, dcomp
	## first (S6).
	if LiquidMath.less64(d_hi, d_lo, best_dcomp_hi, best_dcomp_lo):
		return true
	if d_hi != best_dcomp_hi or d_lo != best_dcomp_lo:
		return false
	return LiquidMath.less64(g_hi, g_lo, best_dgrav_hi, best_dgrav_lo)


func offer(kind: int, d_hi: int, d_lo: int, g_hi: int, g_lo: int) -> bool:
	## The candidate becomes the best when its value is strictly under
	## the best so far (ties to the first, S7); its fields are then the
	## caller's to set.
	if not value_under(d_hi, d_lo, g_hi, g_lo):
		return false
	best_kind = kind
	best_dcomp_hi = d_hi
	best_dcomp_lo = d_lo
	best_dgrav_hi = g_hi
	best_dgrav_lo = g_lo
	best_i = -1
	best_j = -1
	best_dir = 0
	best_rho = 0
	best_m = 0
	best_giver = -1
	best_receiver = -1
	best_giver_back = -1
	best_receiver_back = -1
	best_amount = 0
	best_holder = -1
	return true


func moves_from(side: int) -> void:
	## The whole moves out of the side's cell, in its order (S7).
	var at := walk_start()
	while walk_more(at):
		var i := walk_head(at)
		at = walk_next(at)
		if not member_of(i, side) or not takes_part(i):
			continue
		var t := toward_b(side, amount_of(i))
		var d := compression(t)
		if relief_only and d[0] >= 0:
			continue
		var g_hi := 0
		var g_lo := 0
		if gravity:
			var g := transfer_change(class_of(i), t, class_of(i), 0)
			g_hi = g[0]
			g_lo = g[1]
		if offer(MOVE_AB if side == 0 else MOVE_BA, d[0], d[1], g_hi, g_lo):
			best_i = i


func waits(d_hi: int, d_lo: int, g_hi: int, holder: int, rho_1: int, rho_2: int) -> bool:
	## Whether a candidate of a swap or an exchange waits for its pace
	## (S18): in a pair the pace acts in, while nothing lowers the
	## compression, a candidate of no compression change that lowers the
	## gravity is taken only when its holder is due.
	if not paced_on or best_dcomp_hi != 0 or best_dcomp_lo != 0 or d_hi != 0 or d_lo != 0 or g_hi >= 0:
		return false
	return not due(holder, rho_1, rho_2)


func swaps() -> void:
	## The swaps, a's order outer and b's inner (S7); the holder is the
	## upper particle.
	if not classes_many:
		return
	var at := walk_start()
	while walk_more(at):
		var i := walk_head(at)
		at = walk_next(at)
		if not member_of(i, 0) or not takes_part(i):
			continue
		var at_b := walk_start()
		while walk_more(at_b):
			var j := walk_head(at_b)
			at_b = walk_next(at_b)
			if not member_of(j, 1) or not takes_part(j) or class_of(j) == class_of(i):
				continue
			var d := compression(amount_of(i) - amount_of(j))
			if relief_only and d[0] >= 0:
				continue
			var g_hi := 0
			var g_lo := 0
			if gravity:
				var g := pair_change(class_of(i), amount_of(i), class_of(j), -amount_of(j))
				g_hi = g[0]
				g_lo = g[1]
			if waits(d[0], d[1], g_hi, i, class_of(i), class_of(j)):
				continue
			if offer(SWAP, d[0], d[1], g_hi, g_lo):
				best_i = i
				best_j = j
				best_holder = i


func next_class_walk(under: int) -> int:
	## The densest class of the pair's live particles under `under`, or 0:
	## the classes densest first, from RHO_END down.
	var found := 0
	var at := walk_start()
	while walk_more(at):
		var i := walk_head(at)
		at = walk_next(at)
		if amount_of(i) > 0 and class_of(i) < under:
			found = maxi(found, class_of(i))
	return found


func next_class(under: int) -> int:
	## The densest class under `under` as the pass found it: the memo's
	## answer when the asking is kept, else the walk's (next_class_walk),
	## kept while the memo has room.
	for n in range(under_count):
		if under_key[n] == under:
			return under_next[n]
	var found := next_class_walk(under)
	if under_count < UNDER_MEMO:
		under_key[under_count] = under
		under_next[under_count] = found
		under_count += 1
	return found


func exchanges_from(side: int) -> void:
	## The exchanges of one particle of the side's cell for a group of
	## another class across the face, and those with change (S8, S17):
	## in no loud pair, in no closed pass, in no pair of one class.
	if loud or not gravity or not classes_many:
		return
	var at := walk_start()
	while walk_more(at):
		var i := walk_head(at)
		at = walk_next(at)
		if not member_of(i, side) or not takes_part(i):
			continue
		var rho_c := next_class(RHO_END)
		while rho_c > 0:
			if rho_c != class_of(i):
				exchange_with(side, i, rho_c)
			rho_c = next_class(rho_c)


func exchange_with(side: int, i: int, rho_c: int) -> void:
	## The tries of particle i against class rho_c across the face (S8):
	## the walk of the other cell's taking-part particles of the class
	## stops at the first count whose amounts reach i's; the count one
	## short is tried when the reaching one passes the amount, then the
	## reaching count (or every particle, where they fall short), then
	## the exchange with change when it passes. The order of the two
	## tries is law: they can stand at one value, and S7 gives a tie to
	## the first. A tie was found side by side, in a pair of equal fills,
	## where it is the pass's best and the exchange with change has no
	## receiver (the state exchange_tries_tie of LiquidSettleStates, which
	## holds this order); none was found in a vertical pair, and no
	## condition a tie needs is proven.
	var amount := amount_of(i)
	var reached := 0
	var before := 0
	var m := 0
	var first := -1
	var last := -1
	var at := walk_start()
	while walk_more(at) and reached < amount:
		var j := walk_head(at)
		at = walk_next(at)
		if not member_of(j, 1 - side) or not takes_part(j) or class_of(j) != rho_c:
			continue
		before = reached
		reached += amount_of(j)
		m += 1
		if first < 0:
			first = j
		last = j
	if m == 0:
		return
	var holder := i if side == 0 else first
	if reached > amount and m > 1:
		try_exchange(side, i, rho_c, m - 1, before, holder)
	try_exchange(side, i, rho_c, m, reached, holder)
	if reached > amount:
		try_change(side, i, rho_c, m - 1, before, last, holder)


func try_exchange(side: int, i: int, rho_c: int, m: int, sum_group: int, holder: int) -> void:
	## One try: i against the first m particles of the class, whose
	## amounts sum to sum_group (under two particles, N5).
	var amount := amount_of(i)
	var d := compression(toward_b(side, amount - sum_group))
	var g := pair_change(class_of(i), toward_b(side, amount), rho_c, toward_b(side, -sum_group))
	if waits(d[0], d[1], g[0], holder, class_of(i), rho_c):
		return
	if offer(EXCHANGE, d[0], d[1], g[0], g[1]):
		best_i = i
		best_dir = side
		best_rho = rho_c
		best_m = m
		best_holder = holder


func try_change(side: int, i: int, rho_c: int, crossing: int, before: int, giver: int, holder: int) -> void:
	## The exchange with change (S17): the first `crossing` particles
	## cross, the next one, `giver`, stays and passes the remainder to a
	## receiver of its key on i's side; valued while nothing lowers the
	## compression, at no compression change.
	if best_dcomp_hi != 0 or best_dcomp_lo != 0:
		return
	var amount := amount_of(i)
	var need := amount - before
	var receiver := change_receiver(side, giver, need, rho_c, crossing)
	if receiver < 0:
		return
	var g := pair_change(class_of(i), toward_b(side, amount), rho_c, toward_b(side, -amount))
	if waits(0, 0, g[0], holder, class_of(i), rho_c):
		return
	if offer(CHANGE, 0, 0, g[0], g[1]):
		best_i = i
		best_dir = side
		best_rho = rho_c
		best_m = crossing
		best_giver = giver
		best_receiver = receiver
		best_amount = need
		best_holder = holder


func change_receiver(side: int, giver: int, need: int, rho_c: int, crossing: int) -> int:
	## S17's receiver, or -1: of the giver's key, taking part, with room
	## for the remainder under the ceiling (held <= SHARE_CEIL_Q - need:
	## a word either way), the smallest, the first among equals: the
	## side's cell in its order, then the group that crosses into it, in
	## the walk's order. i itself is of another class and so of another
	## key.
	var found := -1
	var least := 0
	var at := walk_start()
	while walk_more(at):
		var x := walk_head(at)
		at = walk_next(at)
		if not member_of(x, side) or not takes_part(x) or not same_key(x, giver):
			continue
		if amount_of(x) <= SHARE_CEIL_Q - need and (found < 0 or amount_of(x) < least):
			found = x
			least = amount_of(x)
	var counted := 0
	at = walk_start()
	while walk_more(at) and counted < crossing:
		var x := walk_head(at)
		at = walk_next(at)
		if not member_of(x, 1 - side) or not takes_part(x) or class_of(x) != rho_c:
			continue
		counted += 1
		if same_key(x, giver) and amount_of(x) <= SHARE_CEIL_Q - need and (found < 0 or amount_of(x) < least):
			found = x
			least = amount_of(x)
	return found


func first_of_key(i: int, side: int) -> bool:
	## Whether no live particle before i in the side's cell is of i's key
	## (taking part or not).
	var at := walk_start()
	while walk_more(at):
		var j := walk_head(at)
		at = walk_next(at)
		if j == i:
			return true
		if member_of(j, side) and same_key(j, i):
			return false
	return true


func is_paced(i: int) -> bool:
	## Whether i's key has shared at its pace in this pair (S12, S18).
	for n in range(paced_count):
		if same_key(paced_keys[n], i):
			return true
	return false


func mark_paced(i: int) -> void:
	assert(paced_count < PACED_KEYS, "LiquidSettlePack.mark_paced: more keys than two a pass (the bound's proof stands at PACED_KEYS)")
	paced_keys[paced_count] = i
	paced_count += 1


func read_key(side: int, of: int) -> Vector3i:
	## The side's cell read for the key of particle `of` (S10): (the
	## giver, the largest taking-part particle of the key, the first
	## among equals, or -1; the receiver, the smallest under the ceiling,
	## the first among equals, or -1; the least amount, FRAC_ONE + 1
	## where the cell holds none).
	var giver := -1
	var receiver := -1
	var most := 0
	var under := SHARE_CEIL_Q
	var least := FRAC_ONE + 1
	var at := walk_start()
	while walk_more(at):
		var i := walk_head(at)
		at = walk_next(at)
		if not member_of(i, side) or not takes_part(i) or not same_key(i, of):
			continue
		if amount_of(i) > most:
			most = amount_of(i)
			giver = i
		if amount_of(i) < under:
			under = amount_of(i)
			receiver = i
		least = mini(least, amount_of(i))
	return Vector3i(giver, receiver, least)


func share_limit(giver: int, receiver: int) -> int:
	## The most the giver may pass to the receiver (S11): its amount, or
	## the receiver's room under the ceiling; 0 with no receiver.
	if receiver < 0:
		return 0
	return mini(amount_of(giver), SHARE_CEIL_Q - amount_of(receiver))


func held_to(n: PackedInt32Array, low: PackedInt32Array, high: PackedInt32Array) -> PackedInt32Array:
	## A two-word value held to [low, high], low first (clampi's law).
	if LiquidMath.less64(n[0], n[1], low[0], low[1]):
		return low
	if LiquidMath.less64(high[0], high[1], n[0], n[1]):
		return high
	return n


func optimum(rho_k: int) -> int:
	## S13's optimum of a share of class rho_k from a to b. With A and B
	## the two excesses (negative: room), the compression's range is [A,
	## -B] when the two cells are not over together; when they are (A + B
	## > 0, tested as A > -B, the sum not formed) it is the one point
	## (2 * (A - B) + w_a - w_b) / 4, the numerator held to [-4B, 4A]
	## before the division (N3; R180: the weights reach 2^39 and the
	## plain quotient would not fit a word). Without gravity the optimum
	## is 0 held to the range; with it, the gravity optimum (D_a - D_b) /
	## (4 * rho_k) held to the range. That quotient is a word as it is
	## (N4): a slope is under 2 * rho_k * (hh + fill), the lighter
	## classes' weights being under rho_k times their amounts, so the
	## quotient is under (FRAC_ONE + fill_a) / 2 and above -fill_b / 2.
	var low := fill_a - FRAC_ONE
	var high := FRAC_ONE - fill_b
	if low > high:
		var n := LiquidMath.mul64(2, fill_a - fill_b)
		n = LiquidMath.add64(n[0], n[1], w_a_hi, w_a_lo)
		n = LiquidMath.sub64(n[0], n[1], w_b_hi, w_b_lo)
		n = held_to(n, LiquidMath.mul64(4, high), LiquidMath.mul64(4, low))
		low = LiquidMath.div_oriented64(n[0], n[1], 4)
		high = low
	if not gravity:
		return clampi(0, low, high)
	var d := slopes(rho_k)
	var by := rho_k << 2
	var n_g := LiquidMath.sub64(d[0], d[1], d[2], d[3])
	return clampi(LiquidMath.div_oriented64(n_g[0], n_g[1], by), low, high)


func paces(viscosity_q: int) -> bool:
	return maxi(1, viscosity_q) > SHARE_PACE_Q


func paced_amount(t: int, viscosity_q: int) -> int:
	## S12's pace: a share of a key more viscous than SHARE_PACE_Q is
	## t * SHARE_PACE_Q / viscosity toward zero, at least a quantum.
	if not paces(viscosity_q) or t == 0:
		return t
	var q := maxi(1, LiquidMath.mul_div_u(absi(t), SHARE_PACE_Q, viscosity_q))
	return -q if t < 0 else q


func shares() -> void:
	## The shares, a key at a time in the order of a's particles (S10 to
	## S14): the optimum, the remainder rule on it before it is held to
	## the limits (a whole particle's worth is a move's; in a loud pair
	## or a closed pass no move is of gravity, so the rule is off:
	## FRAC_ONE + 1), the dead band, the pace.
	var at := walk_start()
	while walk_more(at):
		var first := walk_head(at)
		at = walk_next(at)
		if not member_of(first, 0) or not first_of_key(first, 0) or is_paced(first):
			continue
		var of_a := read_key(0, first)
		var of_b := read_key(1, first)
		if of_a.x < 0 or of_b.x < 0:
			continue
		var t_hi := share_limit(of_a.x, of_b.y)
		var t_lo := -share_limit(of_b.x, of_a.y)
		if t_hi == 0 and t_lo == 0:
			continue
		var t_star := optimum(class_of(first))
		var least_a := FRAC_ONE + 1 if relief_only else of_a.z
		var least_b := FRAC_ONE + 1 if relief_only else of_b.z
		if (t_star > 0 and t_star >= least_a) or (t_star < 0 and -t_star >= least_b):
			continue
		var held := clampi(t_star, t_lo, t_hi)
		if absi(held) < SHARE_MIN_Q:
			continue
		var t := paced_amount(held, viscosity_of(first))
		var d := compression(t)
		if relief_only and d[0] >= 0:
			continue
		var g_hi := 0
		var g_lo := 0
		if gravity:
			var g := transfer_change(class_of(first), t, class_of(first), 0)
			g_hi = g[0]
			g_lo = g[1]
		if offer(SHARE, d[0], d[1], g_hi, g_lo):
			best_giver = of_a.x if t > 0 else of_b.x
			best_receiver = of_b.y if t > 0 else of_a.y
			best_amount = absi(t)


func xshare_g(rho_1: int, rho_2: int) -> PackedInt32Array:
	## S15's g in closed form: (D_b(1) - D_a(1)) - (D_b(2) - D_a(2)), the
	## slopes as they stand (N7: under 2^55).
	var d_1 := slopes(rho_1)
	var d_2 := slopes(rho_2)
	var of_1 := LiquidMath.sub64(d_1[2], d_1[3], d_1[0], d_1[1])
	var of_2 := LiquidMath.sub64(d_2[2], d_2[3], d_2[0], d_2[1])
	return LiquidMath.sub64(of_1[0], of_1[1], of_2[0], of_2[1])


func xshare_amount(g_hi: int, g_lo: int, h: int, t_max: int) -> int:
	## S15's amount: 0 when g is not negative; else -g / (2 * h), at most
	## t_max, the comparison -g >= 2 * h * t_max made before the quotient
	## so that the quotient formed is under t_max and a word (N7).
	if g_hi >= 0:
		return 0
	var rise := LiquidMath.sub64(0, 0, g_hi, g_lo)
	var twice := h << 1
	var full := LiquidMath.mul64(twice, t_max)
	if not LiquidMath.less64(rise[0], rise[1], full[0], full[1]):
		return t_max
	return LiquidMath.udiv64_32(rise[0], rise[1], twice)


func exchange_shares() -> void:
	## The exchange shares (S15): a share of one key from a to b against
	## a share of a key of another class from b to a, the first key's
	## walk outer; only while nothing lowers the compression, in no loud
	## pair, in no closed pass. Under the pace the amount is capped
	## (S18).
	if loud or not gravity or not classes_many or best_dcomp_hi != 0 or best_dcomp_lo != 0:
		return
	var at := walk_start()
	while walk_more(at):
		var first_a := walk_head(at)
		at = walk_next(at)
		if not member_of(first_a, 0) or not first_of_key(first_a, 0) or is_paced(first_a):
			continue
		var giver := read_key(0, first_a).x
		var of_b := read_key(1, first_a)
		if giver < 0 or of_b.x < 0:
			continue
		var at_b := walk_start()
		while walk_more(at_b):
			var first_b := walk_head(at_b)
			at_b = walk_next(at_b)
			if not member_of(first_b, 1) or not first_of_key(first_b, 1) or is_paced(first_b):
				continue
			var giver_back := read_key(1, first_b).x
			var of_a := read_key(0, first_b)
			if giver_back < 0 or of_a.x < 0:
				continue
			var rho_1 := class_of(giver)
			var rho_2 := class_of(giver_back)
			if rho_2 == rho_1:
				continue
			var t_max := mini(share_limit(giver, of_b.y), share_limit(giver_back, of_a.y))
			if t_max < maxi(2, SHARE_MIN_Q):
				continue
			var slope := xshare_g(rho_1, rho_2)
			var held := xshare_amount(slope[0], slope[1], absi(rho_1 - rho_2) << 1, t_max)
			if held < SHARE_MIN_Q:
				continue
			var t := paced_amount(held, maxi(viscosity_of(giver), viscosity_of(giver_back)))
			if paced_on:
				t = maxi(1, mini(t, share_cap(rho_1, rho_2)))
			var g := pair_change(rho_1, t, rho_2, -t)
			if offer(XSHARE, 0, 0, g[0], g[1]):
				best_giver = giver
				best_receiver = of_b.y
				best_giver_back = giver_back
				best_receiver_back = of_a.y
				best_amount = t


func gain(rho_h: int, rho_l: int, viscosity_q: int) -> int:
	## S18's gain of a holder a pair: SINK_Q * (rho_h - rho_l) / rho_h,
	## paced by a medium more viscous than SHARE_PACE_Q, at least 1 (N9:
	## the products under 2^34 and 2^32, the quotients words).
	var g := LiquidMath.mul_div_u(SINK_Q, rho_h - rho_l, rho_h)
	if paces(viscosity_q):
		g = LiquidMath.mul_div_u(g, SHARE_PACE_Q, viscosity_q)
	return maxi(1, g)


func gain_of(rho_1: int, rho_2: int) -> int:
	## The gain between two classes of the pair: the medium is the class
	## of the larger amount over the two cells, the more viscous of the
	## two at equal amounts (S18); a class's viscosity is its live
	## particles' largest. A class's amount over two cells can pass a
	## signed word: the two are compared in two words.
	var rho_h := maxi(rho_1, rho_2)
	var rho_l := mini(rho_1, rho_2)
	var in_a_h := 0
	var in_b_h := 0
	var thick_h := 0
	var in_a_l := 0
	var in_b_l := 0
	var thick_l := 0
	var at := walk_start()
	while walk_more(at):
		var i := walk_head(at)
		at = walk_next(at)
		if amount_of(i) == 0:
			continue
		if class_of(i) == rho_h:
			thick_h = maxi(thick_h, viscosity_of(i))
			if side_of(i) == 0:
				in_a_h += amount_of(i)
			else:
				in_b_h += amount_of(i)
		elif class_of(i) == rho_l:
			thick_l = maxi(thick_l, viscosity_of(i))
			if side_of(i) == 0:
				in_a_l += amount_of(i)
			else:
				in_b_l += amount_of(i)
	var total_h := LiquidMath.add64(0, in_a_h, 0, in_b_h)
	var total_l := LiquidMath.add64(0, in_a_l, 0, in_b_l)
	var medium := thick_l
	if LiquidMath.less64(total_l[0], total_l[1], total_h[0], total_h[1]):
		medium = thick_h
	elif not LiquidMath.less64(total_h[0], total_h[1], total_l[0], total_l[1]):
		medium = maxi(thick_h, thick_l)
	return gain(rho_h, rho_l, medium)


func share_cap(rho_1: int, rho_2: int) -> int:
	## The most an exchange share of the two classes passes under the
	## pace (S18): FRAC_ONE * g / POS_ONE, which is g * 16.
	return gain_of(rho_1, rho_2) << CAP_SHIFT


func due(holder: int, rho_1: int, rho_2: int) -> bool:
	## Whether the holder's credit lets its candidate pass (S18). At the
	## holder's first asking in the pair its credit accrues by the gain
	## of that candidate's two classes, and the gain is kept.
	if (work[holder * WORK_WORDS + 1] & WORK_GAIN_MASK) == 0:
		var g := gain_of(rho_1, rho_2)
		assert(g >= 1 and g <= WORK_GAIN_MASK, "LiquidSettlePack.due: the gain is not 1 to SINK_Q (N9)")
		assert(word_of(holder, W_SINK_CREDIT) >= -POS_ONE and word_of(holder, W_SINK_CREDIT) <= POS_ONE,
			"LiquidSettlePack.due: a stored sink credit is outside -POS_ONE to POS_ONE (N9)")
		work[holder * WORK_WORDS] = word_of(holder, W_SINK_CREDIT) + g
		work[holder * WORK_WORDS + 1] = work[holder * WORK_WORDS + 1] | g
	return work[holder * WORK_WORDS] >= POS_ONE


func pay(holder: int) -> void:
	## A holder whose paced candidate is taken pays a crossing, and in an
	## even row its gain beside (S18: the pair of the other parity has
	## the particle next and accrues for it again).
	if row_even:
		work[holder * WORK_WORDS] = work[holder * WORK_WORDS] - POS_ONE - (work[holder * WORK_WORDS + 1] & WORK_GAIN_MASK)
	else:
		work[holder * WORK_WORDS] = work[holder * WORK_WORDS] - POS_ONE


func finish_pair() -> void:
	## The credits stored at the pair's end (S18): a holder's as accrued,
	## held to -POS_ONE and POS_ONE; 0 for every other particle that was
	## live in the upper cell at the pair's start, wherever it is now and
	## whether it lives.
	var at := walk_start()
	while walk_more(at):
		var i := walk_head(at)
		at = walk_next(at)
		if (work[i * WORK_WORDS + 1] & WORK_GAIN_MASK) != 0:
			set_particle(i, W_SINK_CREDIT, clampi(work[i * WORK_WORDS], -POS_ONE, POS_ONE))
		elif (work[i * WORK_WORDS + 1] & WORK_UPPER) != 0:
			set_particle(i, W_SINK_CREDIT, 0)


func seat(i: int) -> void:
	## A particle that crossed keeps no velocity and no carry on the
	## crossed axis (S9).
	set_particle(i, W_VEL_X if horizontal else W_VEL_Y, 0)
	set_particle(i, W_CARRY_X if horizontal else W_CARRY_Y, 0)


func cross_over(i: int) -> void:
	## The particle crosses the pair's face to its mirror place (S9):
	## face + (face - 1 - pos) on the crossed axis.
	var axis := W_POS_X if horizontal else W_POS_Y
	var face := ((cell_b % s.width) if horizontal else (cell_b / s.width)) << POS_SHIFT
	set_particle(i, axis, face + (face - 1 - word_of(i, axis)))
	seat(i)


func cross_group(side: int, rho_c: int, m: int) -> void:
	## The first m taking-part particles of the class in the side's cell
	## cross, in its order. A particle that crossed is behind the walk.
	var crossed := 0
	var at := walk_start()
	while walk_more(at) and crossed < m:
		var j := walk_head(at)
		at = walk_next(at)
		if member_of(j, side) and takes_part(j) and class_of(j) == rho_c:
			cross_over(j)
			crossed += 1
	assert(crossed == m, "LiquidSettlePack.cross_group: the cell holds fewer particles of the class than the exchange's count")


func exchange_words(i: int, word: int, value_i: int, j: int, value_j: int) -> void:
	set_particle(i, word, value_i)
	set_particle(j, word, value_j)


func swap_places(i: int, j: int) -> void:
	## Two particles take each other's place (S9).
	exchange_words(i, W_POS_X, word_of(j, W_POS_X), j, word_of(i, W_POS_X))
	exchange_words(i, W_POS_Y, word_of(j, W_POS_Y), j, word_of(i, W_POS_Y))
	seat(i)
	seat(j)


func pass_word(giver: int, receiver: int, word: int, d: int, held: int) -> void:
	## The part of a shared word that rides with d of the giver's held
	## amount: word * d / held, down (S14).
	var whole := word_of(giver, word)
	assert(whole >= 0, "LiquidSettlePack.pass_word: a shared word of the giver is negative (N6)")
	var part := LiquidMath.mul_div_u(whole, d, held)
	set_particle(receiver, word, word_of(receiver, word) + part)
	set_particle(giver, word, whole - part)


func pass_amount(giver: int, receiver: int, d: int) -> void:
	## d of the giver's amount passes to the receiver with its part of
	## the energy and the two solute amounts (S14).
	var held := amount_of(giver)
	assert(d >= 1 and d <= held, "LiquidSettlePack.pass_amount: the amount passed is not 1 to the giver's amount")
	assert(amount_of(receiver) > 0, "LiquidSettlePack.pass_amount: a dead particle receives")
	pass_word(giver, receiver, W_ENERGY, d, held)
	pass_word(giver, receiver, W_SOLUTE_AMT_A, d, held)
	pass_word(giver, receiver, W_SOLUTE_AMT_B, d, held)
	set_particle(receiver, W_AMOUNT, amount_of(receiver) + d)
	set_particle(giver, W_AMOUNT, held - d)


func take_share() -> void:
	## The best share is applied; a key that shared at its pace shares no
	## more in this pair (S12).
	var marks := paces(viscosity_of(best_giver))
	pass_amount(best_giver, best_receiver, best_amount)
	if marks:
		mark_paced(best_giver)


func take_exchange_share() -> void:
	## The best exchange share is applied: its two shares, and its two
	## keys marked when the more viscous of them paces or the pace acts
	## (S15, S18).
	var marks := paced_on or paces(maxi(viscosity_of(best_giver), viscosity_of(best_giver_back)))
	pass_amount(best_giver, best_receiver, best_amount)
	pass_amount(best_giver_back, best_receiver_back, best_amount)
	if marks:
		mark_paced(best_giver)
		mark_paced(best_giver_back)


func apply_best() -> void:
	## The pass's best candidate is taken. A swap, an exchange or an
	## exchange with change of no compression change in a pair the pace
	## acts in was let through by its holder's credit, which pays first.
	if paced_on and best_dcomp_hi == 0 and best_dcomp_lo == 0 and (best_kind == SWAP or best_kind == EXCHANGE or best_kind == CHANGE):
		pay(best_holder)
	if best_kind == XSHARE:
		take_exchange_share()
	elif best_kind == SHARE:
		take_share()
	elif best_kind == SWAP:
		swap_places(best_i, best_j)
	elif best_kind == EXCHANGE or best_kind == CHANGE:
		cross_group(1 - best_dir, best_rho, best_m)
		cross_over(best_i)
		if best_kind == CHANGE:
			pass_amount(best_giver, best_receiver, best_amount)
	else:
		cross_over(best_i)
