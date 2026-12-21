class_name LiqSettleTally
extends RefCounted
## Counters of the settle stage, stage 14b, that a probe or a test may
## hand in (settling design 2026-11-23, sections 10.2, 10.3 and 12; plan
## Task 4). They never feed the stage: a stage handed no tally counts
## nothing, and one handed a tally leaves the same particle words as one
## handed none. No count is a law's input, so the stage stays a function
## of the state (the stateless guard of tests/unit/test_static_guards.gd
## holds every source of the solver to it).
##
##   taken            the candidates taken, by their kind
##                    (LiqSettleChoice's kinds; index NONE stays 0);
##   passes_closed    the passes the gravity guard of N5 closed, taken
##                    or not (the gate H2 holds it at 0 over the
##                    acceptance sets);
##   pairs_capped     the pairs that took a candidate in every one of
##                    their SETTLE_PASS_CAP passes in a phase (S7; no
##                    pair reached the cap in the design's evidence);
##   waits            the pairs in which a paced candidate waited (S18);
##   no_receiver      the passages an exchange with change was refused
##                    for want of a receiver: those that found none and
##                    whose value would have stood under the best so far
##                    (S17, risk 16; LiqSettleWhole's header);
##   valuations_most  the most candidates one pair valued in one phase,
##                    over all its passes (risk 12);
##   books_bad        the runs of the stage after which the books
##                    (LiqSettle.books) differed from before.
##
## The watch (rulings R187, R192 and R201b of the settling plan's
## ledger; plan Task 14). watched is one particle's index, -1 for none;
## while it names a particle the stage counts, of the pairs that run
## (LiqSettle.pair_runs) and hold that particle live in one of their two
## cells at their start, each such pair in each phase once:
##   watch_pairs      those pair-phases;
##   watch_loud       those of them whose pair was loud (S5, as read at
##                    the pair's start: LiqSettlePair.loud);
##   watch_paced      those in which the particle changed cell by a
##                    candidate the sink pace held (LiqSettleSink.
##                    holder_of names a holder for it, S18);
##   watch_unpaced    those in which it changed cell by a candidate that
##                    is not paced (a move, a relief, any candidate of a
##                    pair without a pace).
## A probe that follows a particle across a tick boundary sets watched
## again after the boundary (the compaction renumbers the particles);
## the counts run on.

var taken := PackedInt64Array()
var passes_closed := 0
var pairs_capped := 0
var waits := 0
var no_receiver := 0
var valuations_most := 0
var books_bad := 0
var watched := -1
var watch_pairs := 0
var watch_loud := 0
var watch_paced := 0
var watch_unpaced := 0


func _init() -> void:
	taken.resize(LiqSettleChoice.KINDS)
