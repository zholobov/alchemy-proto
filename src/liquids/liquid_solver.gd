class_name LiquidSolver
extends RefCounted
## The liquid solver's interface (liquids design 2026-11-02, sections 3,
## 6.4, 7 and 8): what the bridge drives at the tick boundary and between
## boundaries, implemented twice, by the twin (LiquidTwinSolver,
## src/liquids/twin, GDScript, the reference) and by the GPU solver
## (LiquidGpuSolver, src/liquids/liquid_gpu_solver.gd, its stages under
## src/shaders/liquids), which must match it bit for bit (exact S6, T8).
## Both implement every method below. The
## boundary's order (design 3): readback, the build, the cell tick, then
## apply (edits, compaction, spawns, the mask, the spigot), then the
## substeps of the next tick in calls of run_substeps; the hash and the
## save read the solver between the apply and the first substep (P6,
## P7). Every method here pushes an error: the base is the contract, and
## a solver that leaves a method out fails loudly instead of returning a
## silent default. The
## parameters are named with a leading underscore here because the base
## reads none of them.


func setup(_width: int, _height: int, _props: CellProps, _run_seed: int) -> void:
	## Builds the solver's state over a width by height grid with the
	## substance table of props (density_q, viscosity_q, heat_capacity_q
	## per id) and the run seed of every hash draw (P2); no obstacle until
	## set_obstacles uploads the mask. A table out of range
	## (LiquidTableRange) is refused with an error that names the
	## substance and the figure: the solver is then not set up
	## (table_fault says why).
	push_error("LiquidSolver.setup: not implemented")


func table_fault() -> String:
	## "" when setup took the substance table, else why it was refused
	## (LiquidTableRange.fault: a substance the arithmetic of a liquid
	## portion cannot carry, by its name and its figure; rulings R65, R109
	## and R135 of 2026-11-12). A solver that refused its table is not set
	## up and runs nothing; the caller that attaches a solver reads this
	## first.
	push_error("LiquidSolver.table_fault: not implemented")
	return ""


func lost() -> String:
	## "" while the solver believes what it holds; else why it is lost
	## (ruling R140 of 2026-11-12): a read of its graphics device failed,
	## by the buffer, the word the read was to bring and the word it
	## brought, and the method that made it. Nothing was taken from that
	## read and nothing written back from it, and a lost solver runs
	## nothing and hands out no readback until a whole state goes up to it
	## (a load). The twin reads no device and is never lost.
	push_error("LiquidSolver.lost: not implemented")
	return ""


func unusable() -> String:
	## "" when the solver can be used; else why not, in words: it was not
	## set up (its substance table was refused at setup, by the fault's
	## text: table_fault; or it has no device), or it is lost (lost), or
	## the state it holds is out of the range its stages index by (the GPU
	## solver's: a state uploaded so, or one its device's own scalars name;
	## ruling R154 (5) of 2026-11-15). The one answer to "can this solver
	## be used": the tick asks it before it takes the readback, again
	## behind a readback that was not handed out, and once behind the
	## apply of a tick that ran; a tick whose solver cannot be used does
	## not run and says why by these words, and a tick that lost its
	## solver in its apply says so in its own messages (CellTick.run_tick);
	## each solver's own refusals are worded by it.
	push_error("LiquidSolver.unusable: not implemented")
	return ""


func set_obstacles(_mask: PackedInt32Array) -> void:
	## Uploads the obstacle mask, 1 per wall cell (design 6.8); a change
	## wakes the solver (6.4).
	push_error("LiquidSolver.set_obstacles: not implemented")


func apply(_edits: LiquidEdits, _spawns: Array[Dictionary], _spigot: Dictionary, _tick_index: int) -> void:
	## The boundary's apply (design 7.3): the edits, then compaction, then
	## the spawns, then the spigot state for tick tick_index; a remove, a
	## spawn or a spigot that is on wakes the solver (6.4). A solver reads
	## the edits within the call and keeps no reference to them: the bridge
	## clears the object at its next apply and queues on it again.
	push_error("LiquidSolver.apply: not implemented")


func run_substeps(_first: int, _count: int) -> void:
	## Runs the substeps first to first + count - 1 of the current tick
	## (design 6.1), or skips them when the solver is asleep (6.4).
	push_error("LiquidSolver.run_substeps: not implemented")


func readback() -> BridgeReadback:
	## The readback of design 7.2 after the tick's substeps; null from a
	## solver that cannot be used (unusable), and from one that is lost by
	## this very call: a read of the device failed in it. A readback that
	## is built is a new object. The same object handed again is the held
	## readback of design 6.4 (the solver did nothing since it was built,
	## so it is not built again): its merge, its overflow list and its
	## velocity field are as they were built, word for word, its flows are
	## emptied (ruling R31) and its live count and its count of spawn
	## entries taken are refreshed. The bridge leans on that word: on a
	## readback it is handed twice it makes no build where the world
	## already holds the merge (LiquidBridge._build_is_identity; plan Task
	## 22b). Both solvers keep it, each by its hold's rule.
	push_error("LiquidSolver.readback: not implemented")
	return null


func state_hash() -> int:
	## The replay signature of P7: the particle buffer, the pressure and
	## the spigot state folded by FixedMath.fnv1a64. 0, which is no hash,
	## from a solver that cannot be read: one that is lost or was refused
	## its table (with an error line), one with no device (in silence).
	push_error("LiquidSolver.state_hash: not implemented")
	return 0


func save() -> Dictionary:
	## The save of P6: integer arrays and ints alone. Empty, which is no
	## save, from a solver that cannot be read: one that is lost (rulings
	## R153 (2) and R154 (3): its state is not persisted as if it were
	## whole) or was refused its table, each with an error line, and one
	## with no device, in silence. A caller that persists a save asks
	## unusable() first and writes nothing for an empty one.
	push_error("LiquidSolver.save: not implemented")
	return {}


func load(_data: Dictionary) -> void:
	## Restores a save (P6) and marks the solver awake. A load is the road
	## out of a loss: a lost solver takes one, and it ends the loss. An
	## empty save, what a solver that could not save hands out, is refused
	## with an error by the GPU solver and loads nothing.
	push_error("LiquidSolver.load: not implemented")


func live_count() -> int:
	## The number of particle slots in use, dead ones included until
	## compaction (design 5).
	push_error("LiquidSolver.live_count: not implemented")
	return 0


func substeps_run() -> int:
	## The number of substeps run since setup.
	push_error("LiquidSolver.substeps_run: not implemented")
	return 0


func substeps_skipped() -> int:
	## The number of substeps skipped asleep since setup (6.4).
	push_error("LiquidSolver.substeps_skipped: not implemented")
	return 0


func readbacks_run() -> int:
	## The number of readbacks built since setup (the across-tick skip of
	## 6.4 reuses the held one instead).
	push_error("LiquidSolver.readbacks_run: not implemented")
	return 0


func prepare_layer() -> bool:
	## Fixes the liquid layer of design 7.6 of the state as it stands, for
	## layer_bytes to hand (plan Task 23b; the pair's first call): the
	## bytes LiquidLayer.bytes_of gives on the readback a merge of the
	## state builds. True when a layer was prepared; false when the solver
	## prepared none, the layer last prepared standing (a solver that
	## knows nothing ran since: a pool at rest, whose layer is the one
	## already drawn) or the solver being unable to. Asking moves no word
	## of the state but the merge's scratch, which it leaves as a
	## readback's merge would (the twin's and the device's alike): the
	## hash, the save and a readback's flows are as they were.
	push_error("LiquidSolver.prepare_layer: not implemented")
	return false


func layer_bytes() -> PackedByteArray:
	## The layer the last prepare_layer fixed, width * height * 4 bytes
	## (LiquidLayer's RGBA8 a cell); empty before any prepare since setup
	## and since a state was loaded or uploaded, and from a solver that
	## cannot be used.
	push_error("LiquidSolver.layer_bytes: not implemented")
	return PackedByteArray()
