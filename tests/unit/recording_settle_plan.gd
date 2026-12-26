class_name RecordingSettlePlan
extends LiqSettlePlan
## A pair's plan of the flat settle law that keeps, for a test, every
## delivery it writes (settling amendment 3 of 2026-12-26, 5.2's S26;
## Task F4's review, fix round 1). The law is LiqSettlePlan's, untouched:
## the two methods overridden here call the plan's own and add a record.
## The order words alone cannot tell the giver of a crossing with change
## (CROSS and GIVE, one order) from a share's giver that a later walk
## crossed (the same two bits, two orders): the deliveries can.
##
## written holds one row a delivery whose orders the plan wrote, in the
## order written: [in an exchange, the class, the crossers (an Array of
## particle indices), the giver, the receiver, the share as the plan held
## it, whether it is a crossing with change, the amount that crossed
## whole]. The giver and the receiver are -1 where the share is 0 (no
## order of a share is written then). The rows of one exchange are two,
## one after the other: the class that passes a to b, then the class
## that passes b to a.
const IN_EXCHANGE := 0
const CLASS := 1
const CROSSERS := 2
const GIVER := 3
const RECEIVER := 4
const SHARE := 5
const CHANGE := 6
const WHOLE := 7

var written: Array = []
var _in_exchanges := false


func _init(s: LiquidState, a: int, b: int, horizontal: bool, tally: LiqSettleTally = null) -> void:
	super(s, a, b, horizontal, tally)


func _exchanges() -> void:
	_in_exchanges = true
	super()
	_in_exchanges = false


func _write(d: LiqSettleDelivery, share: int) -> void:
	var shared := share > 0
	var of := -1
	if not d.crossers.is_empty():
		of = pair.class_at(d.crossers[0])
	elif d.giver >= 0:
		of = pair.class_at(d.giver)
	written.append([_in_exchanges, of, Array(d.crossers), d.giver if shared else -1, d.receiver if shared else -1, share, d.change and shared, d.whole])
	super(d, share)
