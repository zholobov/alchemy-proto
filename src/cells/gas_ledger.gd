class_name GasLedger
extends RefCounted
## Per-tick totals of gas that left the world through the sky and of ambient
## air that entered to fill a sky body's deficits (gas design 4.2), per
## substance in FRAC quanta and as ENERGY quanta, so the tick's conservation
## test can close its books exactly: every total is an int, and sums of ints
## have no rounding. GasPooling writes it by key, the pass clears it every
## tick, and nothing iterates its dictionaries.

## FRAC: quantity that left through the sky this tick, by substance id.
var left: Dictionary[int, int] = {}
## FRAC: quantity that entered from outside this tick, by substance id.
var entered: Dictionary[int, int] = {}
## ENERGY: energy that left with the gas in left.
var energy_left := 0
## ENERGY: energy that entered with the gas in entered.
var energy_entered := 0


func clear() -> void:
	## Forgets the tick's totals.
	left.clear()
	entered.clear()
	energy_left = 0
	energy_entered = 0


func add_left(sub: int, q: int, e: int) -> void:
	## Records q of sub leaving the world with energy e.
	left[sub] = _total(left, sub) + q
	energy_left += e


func add_entered(sub: int, q: int, e: int) -> void:
	## Records q of sub entering the world with energy e.
	entered[sub] = _total(entered, sub) + q
	energy_entered += e


func net(sub: int) -> int:
	## What the world lost of sub this tick: left minus entered.
	return _total(left, sub) - _total(entered, sub)


func energy_net() -> int:
	## Energy the world lost this tick: left minus entered.
	return energy_left - energy_entered


static func _total(totals: Dictionary[int, int], sub: int) -> int:
	## The entry for sub, 0 when there is none.
	return int(totals.get(sub, 0))
