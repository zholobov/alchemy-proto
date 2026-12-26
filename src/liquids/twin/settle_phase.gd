class_name LiqSettlePhase
extends RefCounted
## The settle stage's flat law whole, stage 14b (settling amendment 3 of
## 2026-12-26, 5.2's S26; its plan's Task F4, decisions 2 and 4, rulings
## R406 and R409): the four phases of a stage call, each a plan and an
## apply, static and without state. It stands alone for now: its law
## tests call it and no substep does; the plan's Task F6 moves its body
## into LiqSettle.run and run_phase and removes this class.
##
## The law is the measured code: LiqSettleFlat.run and run_phase of
## spike 7 (tests/perf/liquids/settling_spikes/spike-7/spike-4.diff).
##
## run, a stage call: S2's four phases in order, the per-cell lists
## rebuilt before each (LiqCellLists.run: the phase before may have
## moved particles between cells). With a tally the books
## (LiqSettle.books: amount and energy by substance, solute amount by
## solute) are taken before and after, and a call that did not keep
## them is counted in books_bad.
##
## run_phase, one phase (S26):
##   1. The order words are cleared, all of them (ruling R409; the
##      spike's `_op.fill(0)`): a plan ors its marks into them, so a
##      state saved, copied or woken with words left from another phase
##      plans as one whose words are clear.
##   2. The plan, one thread a pair of the phase (LiqSettlePlan.run),
##      over the pairs that run (LiqSettle.pairs_of) in the order the
##      flags name (pairs_walked). The pairs of a phase share no cell
##      and a plan writes order words of its own two cells' particles
##      alone, so every order of the threads leaves the same words.
##   3. The apply, one thread a particle (LiqSettleApply.run), in the
##      order the same flags name. It carries each order out on its own
##      particle's words and clears the slot, so the order words are all
##      zero again when the phase ends (ruling R406).
##
## The order of the threads (decision 4; the spike's run_phase). No
## flag: the pairs in walk order, the particles ascending. REVERSED
## alone: the pairs' list reversed (LiqSettle.pairs_of) and walked in
## order, the particles descending. SHUFFLED, with or without REVERSED:
## the pairs' list in walk order, walked in the seeded shuffle of the
## ascending order (LiqSettleOrders.order_of with the seed PAIR_SEED +
## phase), and the particles in theirs (LiqSettleApply.SEED + phase).
## The flags are the order test's (gate H6) and no law's.

## The seed of the pairs' walk in phase 0 (the spike's; a phase adds
## its number).
const PAIR_SEED := 7919


static func run(s: LiquidState, flags: int = 0, tally: LiqSettleTally = null) -> void:
	## A stage call (the header): the four phases in order, the per-cell
	## lists rebuilt before each; with a tally, the books compared.
	var before := LiqSettle.books(s) if tally != null else PackedInt64Array()
	for phase in range(LiqSettle.PHASES):
		LiqCellLists.run(s)
		run_phase(s, phase, flags, tally)
	if tally != null and LiqSettle.books(s) != before:
		tally.books_bad += 1


static func run_phase(s: LiquidState, phase: int, flags: int = 0, tally: LiqSettleTally = null) -> void:
	## One phase (the header): the order words cleared, the plan of each
	## pair that runs, in the flags' order, then the apply. The per-cell
	## lists must be current. No flag but REVERSED and SHUFFLED is taken
	## (asserted).
	assert((flags & ~(LiqSettle.REVERSED | LiqSettle.SHUFFLED)) == 0, "LiqSettlePhase.run_phase: a flag that is neither REVERSED nor SHUFFLED")
	s.settle_orders.fill(0)
	var pairs := pairs_walked(s, phase, flags)
	for at in range(0, pairs.size(), 2):
		LiqSettlePlan.new(s, pairs[at], pairs[at + 1], phase < LiqSettle.VERTICAL_FROM, tally).run()
	LiqSettleApply.run(s, phase, flags)


static func pair_walk(count: int, phase: int, flags: int) -> PackedInt32Array:
	## The order the plan's threads take a phase's list of count pairs
	## in, as indices into that list (the header): ascending, or under
	## SHUFFLED the seeded shuffle of the ascending order, with or
	## without REVERSED (which reverses the list and not this walk).
	return LiqSettleOrders.order_of(count, false, (flags & LiqSettle.SHUFFLED) != 0, PAIR_SEED + phase)


static func pairs_walked(s: LiquidState, phase: int, flags: int) -> PackedInt32Array:
	## The pairs of the phase that run, [a, b, a, b, ...], in the order
	## their plans are taken (the header): the list LiqSettle.pairs_of
	## gives, reversed under REVERSED alone, walked by pair_walk. The
	## per-cell lists must be current.
	var reversed := (flags & LiqSettle.REVERSED) != 0
	var shuffled := (flags & LiqSettle.SHUFFLED) != 0
	var listed := LiqSettle.pairs_of(s, phase, reversed and not shuffled)
	var walked := PackedInt32Array()
	for at in pair_walk(listed.size() / 2, phase, flags):
		walked.append(listed[2 * at])
		walked.append(listed[2 * at + 1])
	return walked
