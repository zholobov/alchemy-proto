class_name HandoffPass
extends RefCounted
## The handoffs between the cell world and the liquid solver at the tick
## (liquids design 2026-11-02, 7.5): sediment rest and erosion, run after
## the gas pass and before the bridge's apply, which takes the removes it
## queues on the bridge and the spawn requests it makes. A stub whose run
## does nothing, created by plan Task 13 so the tick's order holds the
## pass in its place; plan Task 14 fills it. The parameters carry a leading
## underscore because the stub reads none of them.


func run(_world: CellWorld, _props: CellProps, _bridge: LiquidBridge, _sleep: ChunkSleep) -> void:
	## Nothing yet (plan Task 14).
	pass
