class_name LiqSettleDelivery
extends RefCounted
## One planned delivery of the settle stage's flat law, stage 14b
## (settling amendment 3 of 2026-12-26, 5.4's S28; its plan's Task F3,
## decision 2): what LiqSettleDeliver.plan found for one side of a
## transfer, at most `target` of one class out of one cell of a pair
## into the other. Data alone: the planner fills it, the pair's plan
## (LiqSettlePlan) holds the share to the dead band and the pace, and
## LiqSettleDeliver.write turns it into order words. It is the spike's
## array of D_* fields with its static list of crossers made a field,
## so that no delivery lives outside the object that planned it.
##
##   whole     the amount that crosses whole by the prefix rule, the
##             sum of the crossers' amounts;
##   giver     the particle that gives the share, or, in a crossing
##             with change, the stopper, which crosses and gives its
##             change; -1 for none;
##   receiver  the particle of the other cell that receives the share,
##             or, in a crossing with change, the taker of the change,
##             which stands in the giver's own cell; -1 for none;
##   share     the share's amount before the dead band and the pace;
##             in a crossing with change the remainder, which is what
##             arrives across the face with the stopper (the change is
##             the stopper's amount less it); 0 for none;
##   change    whether the remainder passes as a crossing with change;
##   due       whether a particle that may cross whole stopped the
##             prefix and is the giver (in a paced delivery: a holder
##             that is due); true in every crossing with change;
##   crossers  the particles that cross whole, in the walk's order; the
##             stopper of a crossing with change is not among them
##             (write marks it);
##   steps     the list entries the delivery's walks visited (N16);
##   way_skips the particles the giving cell's walk passed over for
##             their motion against the delivery's way (S31's second
##             clause), a count for the tally and no law's input.

var whole: int = 0
var giver: int = -1
var receiver: int = -1
var share: int = 0
var change: bool = false
var due: bool = false
var crossers: PackedInt32Array = PackedInt32Array()
var steps: int = 0
var way_skips: int = 0
