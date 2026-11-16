class_name ProbeLines
extends RefCounted
## What the headless probes of the tick's CPU side print with (plan Task
## 22b; tests/perf/liquids/bridge_probe.gd and idle_probe.gd): the spans'
## means and maxima, the machine's load, and the three timed passes' parts
## (TimedHeatPass, TimedPowderPass, TimedGasPass) as one line a pass. Not
## a test. Display code: the integers are divided here for printing.


static func load_average() -> String:
	## The machine's load averages as `uptime` prints them, "unknown" where
	## the command or its line is not there.
	var output: Array = []
	if OS.execute("uptime", [], output) != 0 or output.is_empty():
		return "unknown"
	var line := str(output[0]).strip_edges()
	var at := line.find("load average")
	return line.substr(line.find(":", at) + 1).strip_edges() if at >= 0 else "unknown"


static func environment() -> String:
	## The engine, the build, the system and the processor, with the load.
	var version := Engine.get_version_info()
	return "Godot %s | debug build %s | %s %s | %s | load %s" % [version["string"], str(OS.is_debug_build()), OS.get_name(), OS.get_version(),
		OS.get_processor_name(), load_average()]


static func ms(us: int) -> float:
	## Integer microseconds as milliseconds.
	return float(us) / 1000.0


static func sum(values: PackedInt64Array) -> int:
	var total := 0
	for value in values:
		total += value
	return total


static func most(values: PackedInt64Array) -> int:
	var largest := 0
	for value in values:
		largest = maxi(largest, value)
	return largest


static func mean(values: PackedInt64Array) -> float:
	## The mean of the values, 0 for none.
	return 0.0 if values.is_empty() else float(sum(values)) / float(values.size())


static func time(values: PackedInt64Array) -> String:
	## "mean a ms, max b ms" for spans of microseconds.
	if values.is_empty():
		return "no sample"
	return "mean %.3f ms, max %.3f ms" % [mean(values) / 1000.0, ms(most(values))]


static func count(values: PackedInt64Array) -> String:
	## "mean a, max b" for counts.
	if values.is_empty():
		return "no sample"
	return "mean %.1f, max %d" % [mean(values), most(values)]


static func note(spans: Dictionary[String, PackedInt64Array], span: String, value: int) -> void:
	## Keeps one value under the span's name.
	var held: PackedInt64Array = spans.get(span, PackedInt64Array())
	held.append(value)
	spans[span] = held


static func of(spans: Dictionary[String, PackedInt64Array], span: String) -> PackedInt64Array:
	## The values kept under the span's name, none when there is no such
	## span.
	return spans.get(span, PackedInt64Array())


static func print_parts(heat: Dictionary[String, PackedInt64Array], powder: Dictionary[String, PackedInt64Array],
		gas: Dictionary[String, PackedInt64Array]) -> void:
	## The three timed passes' parts over the runs kept, one line a pass,
	## each with what it walked and what a cell of the walk costs.
	var heat_cells := float(sum(of(heat, "cells")))
	print("  heat by its parts: the pairs' walk %s (%s chunks visited, %s cells prepared: %.2f us a cell); the fluxes applied %s (%s cells changed); the burner %s; the boundary %s" % [
		time(of(heat, "conduct")), count(of(heat, "chunks")), count(of(heat, "cells")), float(sum(of(heat, "conduct"))) / maxf(1.0, heat_cells),
		time(of(heat, "apply")), count(of(heat, "moved")), time(of(heat, "burner")), time(of(heat, "boundary"))])
	var powder_cells := float(sum(of(powder, "chunks"))) * float(CellWorld.CHUNK * CellWorld.CHUNK)
	var phases := sum(of(powder, "fall")) + sum(of(powder, "roll")) + sum(of(powder, "rest")) + sum(of(powder, "settle"))
	print("  powder by its parts: the vertical phase %s; the diagonal phase %s; the rest rule %s; settle %s; the requests' sort %s (%s chunks active, %s cells of them hold powder: %.2f us a cell of an active chunk a tick, the three substeps together)" % [
		time(of(powder, "fall")), time(of(powder, "roll")), time(of(powder, "rest")), time(of(powder, "settle")), time(of(powder, "sort")),
		count(of(powder, "chunks")), count(of(powder, "powder_cells")), float(phases) / maxf(1.0, powder_cells)])
	var refreshed := float(sum(of(gas, "refreshed")))
	print("  gas by its steps: the snapshot %s (%s cells refreshed: %.2f us a cell; a kind changed and the bodies were rebuilt in %d of %d ticks); links %s; advection %s; diffusion %s; the trap %s (%s closed cells read); the touched cells' refresh %s; pooling %s; the sky %s; the requests' sort %s (%s cells listed for the sweeps)" % [
		time(of(gas, "snapshot")), count(of(gas, "refreshed")), float(sum(of(gas, "snapshot"))) / maxf(1.0, refreshed), sum(of(gas, "rebuilt")),
		of(gas, "rebuilt").size(), time(of(gas, "links")), time(of(gas, "advection")), time(of(gas, "diffusion")), time(of(gas, "trap")),
		count(of(gas, "closed")), time(of(gas, "refresh")), time(of(gas, "pooling")), time(of(gas, "sky")), time(of(gas, "sort")),
		count(of(gas, "active_cells"))])
