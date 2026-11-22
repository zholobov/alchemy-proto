class_name LiquidChoice
extends RefCounted
## The sandbox's choice of liquid (plan Task 23a, ruling R167): KEY_M
## steps the liquid the spigot pours and the L paint lays through the
## table's substances whose phase is LIQUID, by the substance's own phase
## data and in id order, wrapping; no substance is named here (the
## sandbox names its starting choice, Water). Pure: it reads the props
## and nothing else.


static func liquids_of(props: CellProps) -> PackedInt32Array:
	## The ids above 0 whose phase is LIQUID, ascending.
	var ids := PackedInt32Array()
	for id in range(1, props.size()):
		if props.phase[id] == SubstanceDef.Phase.LIQUID:
			ids.append(id)
	return ids


static func next_of(liquids: PackedInt32Array, current: int) -> int:
	## The id after current in liquids, the first after the last; the
	## first when current is not among them; 0 when there are none.
	if liquids.is_empty():
		return 0
	var at := liquids.find(current)
	if at < 0:
		return liquids[0]
	return liquids[(at + 1) % liquids.size()]
