class_name GasLedgerF
extends RefCounted
## Per-tick totals of gas that left the world through the sky and of ambient
## air that entered to fill a sky body's deficits (gas design 4.2), per
## substance and as energy, so the tick's conservation test can close its
## books. GasPoolingF writes it by key, the pass clears it every tick, and
## nothing iterates its dictionaries.

## Quantity that left through the sky this tick, by substance id.
var left: Dictionary = {}
## Quantity that entered from outside this tick, by substance id.
var entered: Dictionary = {}
## Energy that left with the gas in left.
var energy_left := 0.0
## Energy that entered with the gas in entered.
var energy_entered := 0.0


func clear() -> void:
	## Forgets the tick's totals.
	left.clear()
	entered.clear()
	energy_left = 0.0
	energy_entered = 0.0


func add_left(sub: int, q: float, e: float) -> void:
	## Records q of sub leaving the world with energy e.
	left[sub] = _total(left, sub) + q
	energy_left += e


func add_entered(sub: int, q: float, e: float) -> void:
	## Records q of sub entering the world with energy e.
	entered[sub] = _total(entered, sub) + q
	energy_entered += e


func net(sub: int) -> float:
	## What the world lost of sub this tick: left minus entered.
	return _total(left, sub) - _total(entered, sub)


func energy_net() -> float:
	## Energy the world lost this tick: left minus entered.
	return energy_left - energy_entered


static func _total(totals: Dictionary, sub: int) -> float:
	## The entry for sub, 0 when there is none.
	return float(totals.get(sub, 0.0))
