class_name BridgeLedger
extends RefCounted
## The bridge's books (liquids design 2026-11-02, 7.4: the ledger of the
## conservation identity, "GasLedger today, extended to a bridge ledger";
## plan Task 12), per tick: what entered the world through the spigot and
## the liquid paint, and what is handed to the solver and not yet back
## through the merge (the tick's spawn requests, and the portions a cell
## without a free slot refused at the build), per substance in FRAC quanta
## and as ENERGY quanta, so the T2 identity closes to the quantum at the
## hash point of every tick, per substance and for the energy:
##   Σ world + handed == start + paint_in + spigot_in - sky
## (the sky figures are GasLedger's and the heat pass keeps its own four).
## Every total is an int and sums of ints have no rounding; the bridge
## writes it by key and nothing iterates its dictionaries (P3). The
## bridge's build clears the previous tick's handed figures (its requests
## and refused portions are presented by the merge again, or refused again
## and booked again), books spigot_in from the readback and books the
## portions it carries; the apply books the tick's requests and the tick's
## liquid paint books paint_in (Task 15); clear() is the tick's, before its
## build and its inputs (CellTick.run_tick calls it first, then the build,
## then the input events, ruling R71, so the identity is chained between
## hash points, ruling R34).

## FRAC: what the spigot spawned this tick, by substance id.
var spigot_in: Dictionary[int, int] = {}
## ENERGY: the energy that entered with it.
var spigot_energy_in := 0
## FRAC: matter on the solver's side and not yet back through the merge,
## by substance id: the tick's spawn requests and the portions a full cell
## refused at the build.
var handed: Dictionary[int, int] = {}
## ENERGY: the energy handed with it.
var handed_energy := 0
## FRAC: liquid painted in this tick (a spawn request at ambient), by
## substance id.
var paint_in: Dictionary[int, int] = {}
## ENERGY: the energy that entered with the paint.
var paint_energy_in := 0


func clear() -> void:
	## Forgets every figure: the start of a tick, before its build and its
	## inputs.
	spigot_in.clear()
	spigot_energy_in = 0
	clear_handed()
	paint_in.clear()
	paint_energy_in = 0


func clear_handed() -> void:
	## Forgets the handed figures: the build's first act, the previous
	## tick's requests and refused portions being presented by the merge
	## again (what is still refused is booked again by the build).
	handed.clear()
	handed_energy = 0


func book_spigot(sub: int, amount: int, energy: int) -> void:
	## Records amount of sub entering through the spigot with energy.
	spigot_in[sub] = _total(spigot_in, sub) + amount
	spigot_energy_in += energy


func book_handed(requests: Array[Dictionary]) -> void:
	## Records every entry's amount and energy ({"substance", "amount",
	## "energy", ...}: a spawn request or a refused portion) as handed. The
	## build's clear_handed precedes every booking of a tick, so a tick's
	## figures replace the previous tick's; each caller books once.
	for r in requests:
		var sub: int = r["substance"]
		var amount: int = r["amount"]
		var energy: int = r["energy"]
		handed[sub] = _total(handed, sub) + amount
		handed_energy += energy


func book_paint(sub: int, amount: int, energy: int) -> void:
	## Records amount of sub painted in with energy.
	paint_in[sub] = _total(paint_in, sub) + amount
	paint_energy_in += energy


static func _total(totals: Dictionary[int, int], sub: int) -> int:
	## The entry for sub, 0 when there is none.
	return int(totals.get(sub, 0))
