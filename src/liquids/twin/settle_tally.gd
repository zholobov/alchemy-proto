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
##   passes_closed    the pairs whose gravity guard of N5 was closed,
##                    once a pair a phase (the gate H2 holds it at 0
##                    over the acceptance sets);
##   waits            the pairs in which a holder that is not due was
##                    made (S30), once a pair a phase;
##   books_bad        the calls of the stage after which the books
##                    (LiqSettle.books) differed from before.
## The counts of the stage's first law (the candidates taken by kind,
## the pairs at the pass cap, the passages refused for want of a
## receiver, the most valuations of a pair) and its watch of one
## particle left with that law (settling amendment 3 of 2026-12-26, Task
## F6): nothing fed them.
##
## The counts of the flat law (settling amendment 3 of 2026-12-26; its
## plan's decision 5), which a pair's plan feeds (LiqSettlePlan; the
## plan's Tasks F3 and F4):
##   steps             the list entries the plans visited (N16's work),
##                     summed over the pairs that ran;
##   steps_most        the most one pair's plan visited;
##   transfers         the single transfers that passed an amount
##                     (S27): one for a class of a pair whose delivery
##                     wrote an order;
##   exchanges_wanted  the class pairs whose exchange amount (S29's t)
##                     was above 0; in a paced pair, those whose holders
##                     were made (S30);
##   exchanges_made    the exchanges whose orders were written;
##   round4            those of them whose two deliveries came equal in
##                     the fourth round (SETTLE_ROUNDS);
##   seats             the orders with SEAT written (S32): one for each
##                     share that crossed a pair's face, of a single
##                     transfer or of an exchange; counted where the
##                     plan writes the order, whatever the receiver's
##                     velocity is when the apply carries it out;
##   fall_pairs        the pairs that asked their single transfers with
##                     gravity by S31's third clause, once a pair a
##                     phase;
##   way_skips         the particles a delivery's giving walk passed
##                     over for their motion against its way (S31's
##                     second clause), counted in every delivery of
##                     every round of an exchange.
## The boundary's counts of S33 (amendment 3, 5.9; the plan's Task F6),
## which LiqMergeSplit.run feeds when it is handed the tally:
##   lone_splits       the divisions S33 made (a lone liquid particle
##                     halved);
##   lone_flight       the particles S33's flight test alone refused:
##                     every other condition of S33 met, inside the
##                     split pass's cap and with a free slot.
## A plan counts passes_closed and waits as said above; the stage
## (LiqSettle.run) counts books_bad.

var passes_closed := 0
var waits := 0
var books_bad := 0
var steps := 0
var steps_most := 0
var transfers := 0
var exchanges_wanted := 0
var exchanges_made := 0
var round4 := 0
var seats := 0
var fall_pairs := 0
var way_skips := 0
var lone_splits := 0
var lone_flight := 0
