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

var taken := PackedInt64Array()
var passes_closed := 0
var pairs_capped := 0
var waits := 0
var no_receiver := 0
var valuations_most := 0
var books_bad := 0


func _init() -> void:
	taken.resize(LiqSettleChoice.KINDS)
