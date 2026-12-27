extends SceneTree
## The settling probe (settling design 2026-11-23, 10.2 and 10.3; the
## settling plan's Tasks 12 and 13; rulings R185, R192, R193, R196 and
## R198): runs a scene set of SettlingScenes on the tree's own twin and
## prints, per scene, its line and a ROW line (the row the gates read, as
## var_to_str), per set a table and its gates (SettlingGates), each as
## "GATE <name> <set>: PASS|FAIL (...)". Not part of the unit suite (the
## twin at 96x72 takes seconds a tick); its record is
## tests/perf/liquids/settling/REPORT.md, its logs beside it.
##
## Usage (no -d: a run of record carries no debugger):
##   timeout 3600 godot --path . --headless --script
##     tests/perf/liquids/settling/settling_probe.gd -- --set=<name>
##     [--scene=<name>] [--ticks=<n>] [--boundary=on|off]
##     [--trace=flips|push|fills] [--past=<n>] [--shift=<n>]
##     < /dev/null > logs/<run>/<set>.log
##   ... -- --gates=<dir>   the gates over every ROW line of the logs in
##     <dir> (a path under the project), K3 among them when the family's
##     or the outside's log is there (FAIL, incomplete, without the
##     other); each row carries the count
##     of lines of its log that begin with Godot's script error mark (H2's
##     assert half: an assert of 7.3 that fires is a script error).
## A gate passes only over its sets seen whole (SettlingGates, ruling
## R199): a --scene run's gate lines read FAIL, "incomplete".
##   ... -- --compare=<dir> --against=<dir>   H9 (amendment 3, 8.4): the
##     rows of the build's logs in the first held to the reference's in
##     the second (SettlingCompare.compare_dirs): a line a reference scene,
##     "H9 <scene>: EQUAL" or "... DIFFERS <field>: <build> for
##     <reference>", a line for each reference scene the build lacks and
##     for each scene met twice with unequal rows, and "GATE H9: PASS|FAIL
##     (<n> scenes, <m> differ, <k> missing)"; exit status 0 on PASS, 1 on
##     FAIL.
## --gates and --compare read no log above SettlingCompare.LOG_MOST_BYTES
## (200 MB; ruling R352): such a log is refused by its length, before it
## is opened, with one line and exit status 2, and nothing is judged.
## A set or a scene that is not SettlingScenes' is refused with one line
## and exit status 2. --ticks cuts every scene to that many ticks (a
## trace's or a smoke run's; a run of record leaves it off). A set that
## outlasts its timeout is run scene by scene with --scene (run_arm.sh
## beside this file runs a whole arm as a queue of such jobs).
## A tick boundary on a bare twin is, after every twelfth substep, the
## twin's apply with no edit, no spawn and the spigot off, so that the
## boundary's walk (the size rule) acts on the pool. --boundary takes on
## or off, and unset each set runs in its own form (SettlingScenes'
## header): the width boxes with a tick boundary (SettlingScenes.
## takes_boundary; amendment 2 of the design, 2026-12-21, C25) and the
## sink set bare. --boundary=on gives the sink set's bare twins one as
## well, so that the walk acts on the pool the tracer passes through; the
## tracer is then followed by its substance and kind (the settling plan's
## Task 14: the passage time against K9's 2 percent with the rule in
## motion). --boundary=off gives no bare twin one: the form of the record
## of 2026-12-20, and the way to see the film-front pump again. Any
## other value is refused with one line and exit status 2. A run of
## record leaves it unset.
##
## How a scene is run, by its form (SettlingScenes' header):
##   FORM_TICK  as the sandbox runs a tick and as the spikes' c3.gd ran
##              it: at tick i (from 0) the substeps the tick before owed,
##              a substep at a time (none at tick 0), then SettlingScenes.
##              step, then the boundary with the T2 identity read
##              (LiquidTestHelpers.tick_booked, chained from scene_point).
##              Tick i is asleep when its twelve substeps were all skipped
##              and i is after the stop; the tick's end is the state after
##              its substeps (the per-tick series and the pours' over at
##              every tick's end), the run's end the last hash point (the
##              end measure, the hashes, the fixed point). A scene stops at
##              a rest held REST_HOLD ticks (SettlingMeasure.rest_tick),
##              but for the game set, which runs its judges' ticks whole.
##   FORM_TWIN  a bare twin a substep at a time, a tick being twelve of
##              them; the escaped sums read and cleared every substep (no
##              readback clears them). The well's sink scenes first run
##              to their first sleep (at most SINK_REST_CAP substeps),
##              then the tracer is made and the substeps are counted from
##              it, the first SINK_DETAIL with the skip off (spike_sink.
##              gd); a sink run ends six ticks after the tracer arrived
##              whole, or at a tick that ran nothing after it. A rows
##              scene runs its ROWS_TICKS whole and does not stop at a
##              held rest (amendment 1, C20: K10 reads the last sleep).
##              The scenes SettlingScenes.takes_boundary names (the
##              twenty width boxes) take the tick boundary after every
##              twelfth substep, once the tick's figures are read; the
##              others take none (but the sink set's under --boundary=
##              on). A bare twin is a measuring form: it keeps what the
##              boundary's walk would divide, so a new bare scene with a
##              film's front and a long share tail may pump as the boxes
##              did (amendment 2, risk 43). A row run with the boundary
##              carries "boundary": 1, "live_falls" (the boundaries at
##              which the live count fell) and "live_rises" (those at
##              which it rose: the division at work).
##   FORM_STATE the settle stage alone, both walks (SettlingMeasure.
##              settle_alone) to SLIVER_TICKS * 12 substeps.
##   FORM_ROW   EruptionScene.row (SettlingScenes.eruption_row).
## The order set runs each scene twice, with the walk in force and
## reversed, and compares the hashes (H6).
##
## The stage's counts (the waiting count, the most valuations of a pair
## in a phase, the pair-phases at the pass cap, the passes closed, the
## exchanges with change refused, the candidates taken by kind, the
## stage's books) are a LiqSettleTally's, handed to the scene's twin with
## the walk's flags in _hand_in and read at the run's end in _counts
## (ruling R192; the settling plan's Task 14). The tally's watch follows
## one particle (rulings R187, R192): in the sink set the tracer (the
## first particle made one; with --boundary=on the lowest-index live
## particle of its substance and kind), counted from its making; in the
## two-liquid pours the lowest-index live particle of the second pour's
## liquid, named again after every boundary (the compaction renumbers
## the particles, so the counts are of whichever particle held that
## place then). The row's "watch" is [pair-phases, those loud, those in
## which the particle changed cell by a paced candidate, by one not
## paced].
##
## The size rule in motion (the settling plan's Task 14; FORM_TICK): at
## every boundary the live particles by cell before and after it
## (SettlingMeasure.live_by_cell): "live_falls" the boundaries at which
## the live count fell, "live_fall_most" [the largest fall of the live
## count, its tick], "cell_fall_most" [the largest fall of one cell's
## count, its tick, the cell, its count before, after], "live_moves_
## asleep" the boundaries after the first sleep at which the live count
## changed (a saw there means a sliver is re-made every tick), "after_
## mend" [fill_most, top_speed, over] at the end of the tick whose
## boundary made the largest fall, "momentum_lost" [the sum over the
## boundaries at which the live count fell of |the change of the sum of
## amount * vel_x|, of vel_y, and the largest sum of amount * |vel|
## a boundary met, for scale], and "last_wake", the last tick after the
## first sleep that ran a substep after a tick asleep (-1 for none).
## "interface" is SettlingMeasure.interface_row at the end.
##
## The books (H1): FORM_TICK reads the tick's ledger identity at every
## tick (tick_booked); FORM_TWIN each substance's live amount plus what
## escaped less what the spigot made, against the start, at every tick's
## end (from the tracer's placement in the sink; LiquidTestHelpers.
## books_off); FORM_STATE the stage's own books (amount, energy and
## solute by substance) before and after every run, books_bad, both
## walks; FORM_ROW the same identity as FORM_TWIN, formed inside
## EruptionScene.row at each tick's end of its rest and after its
## substep (ruling R200). A row whose books could not be formed says so
## (books_checked false, books_why), and H1 fails it.
##
## The boundary wakes after the first sleep: the ticks after the first
## tick asleep past the stop that ran a substep after a tick asleep
## (design 12, risk 5).
##
## The traces (the settling plan's Task 15, the design's risk probes;
## --trace, unset by default: a run of record leaves it unset, and a
## traced run's rows are the untraced run's but for the trace's own
## fields and the time). Each reads the state and writes nothing to it.
##   flips  FORM_TICK: after every substep run, the cells whose type
##          turned between AIR and FLUID since the last substep run and
##          those of them in the top row (SettlingMeasure.type_flips;
##          risk 4), a FLIPS line a tick that had one, and in the row
##          "flips" [all, in the top row, in the top row after the stop,
##          the cells with one, the last tick with one] and "flips_most"
##          [x, y, count] of the cell with the most in the top row.
##   push   FORM_TICK: for every live particle that is not gas and whose
##          velocity is (0, 0) when a substep begins, in a FLUID cell of
##          that substep's types, the push stage 13 gave it
##          (SettlingMeasure.rest_push at its place then; risk 7, spike
##          3's slack probe's figure read without an instrumented
##          stage), a PUSH line a tick, and in the row "push" [the
##          largest x, the largest y, the pushes at or over REST_SPEED_Q
##          on an axis (the particle set moving), the last tick of one,
##          the particles whose velocity after the substep is not the
##          push as the rest rule and the cap leave it (the reading's
##          check), the readings], "push_kept" [the largest x and y of
##          the pushes the rest rule zeroed] and "push_late" [the
##          largest x, y and the count set moving after tick 10, the
##          spike's window].
##   fills  FORM_TWIN: at the run's end, END FILL lines, each interior
##          row's fill by column (every live particle, in q).
## Any other value is refused with one line and exit status 2.
##
## The run rule, the picture and the course (amendment 3 of the design,
## 2026-12-26, C31 and C38; decision 7 of its plan; taken from spike 7's
## probe, tests/perf/liquids/settling_spikes/spike-7/spike-4.diff):
##   --past=<n>   a FORM_TICK or FORM_TWIN scene that comes to a held rest
##                runs on until n ticks past the rest's first tick (default
##                100; 0 gives the form of the records before amendment 3:
##                the run ends at the held rest); a scene that runs whole
##                (the game set, rows) or ends on its own rule (sink) is as
##                it was;
##   --shift=<n>  every queued input of a FORM_TICK scene n ticks later
##                (default 0; the spike's yardstick);
##   the picture  SettlingSeen, at every tick's end of a FORM_TICK or
##                FORM_TWIN scene: the row's "still_from" (the tick of the
##                last drawn change, the stop when none follows it) and
##                "motion0_from" (the first tick from which no live particle
##                has a velocity word not 0 to the run's end, -1 when one
##                has at the end), C31's readings;
##   the course   SettlingCourse's lines, a CRS line at every tick's end of
##                those scenes (after CRSH), CRSW and CRSE at the run's end,
##                and a CRSR line for every scene of every form after its
##                run: spike 7's form, which its tools read;
##   C33          a FORM_TICK row's "fill_most_tick": [the fullest open
##                cell's fill at any tick's end, from the start, its tick];
##   past         every row's "past", the run's --past (the gates read no
##                C31 clause on a run that went on fewer than 100 ticks past
##                its rest; --gates takes it from each log's header).
## The 96 by 72 scenes are settling_run96.gd's, beside this file.
##
## The set pockets (SettlingScenes: ruling R152's fixtures; the design's
## risk 9): a pocket made at rest is made once its pool has run
## SettlingScenes.POCKET_REST_SUBSTEPS substeps; the substeps are
## counted from there, the twin's skip as the builder left it. An
## ErrorCounter listens through each such scene: the first substep after
## which it holds a line more than before ends the run (the fixtures'
## own stop), and the row carries "pocket_made" (the particles made or
## laid steam), "rest_p_most" and "rest_errors" (the pool's largest
## pressure word and its error lines at the making; -1 for a pool laid
## cold), "p_most" and "face_most" (the largest pressure word and face
## velocity after any substep run), "stopped" (the index from 0 of the
## substep that logged the first error line, -1 for none),
## "error_lines" and "stop_line" (the first line, when one was logged).
##
## The readings of amendment 1 of the design (2026-12-14; the plan
## amendment's Task A2), each in the row: for a rows scene "asleep_from"
## (SettlingMeasure.asleep_from over the ticks asleep, a tick counted as
## this probe counts a bare twin's, the tick that ends at substep 12t
## being t: one more than the diagnosis scripts' count) and "above_q"
## (SettlingMeasure.amount_above of the lower substance over the
## interface row, SettlingScenes.rows_interface_row), at the run's end,
## and "record": true on the two records, whose end rows are printed (END
## ROW lines: each interior row's lower and upper amounts by column); for
## a pours2 scene "last_nonzero", the last tick at whose end (after its
## substeps) a live particle has a velocity word not 0, -1 for none; for
## odd:sealed "sealed_spreads" (each interior row's largest fill less its
## least) and "sealed_least_q" (the least fill of an open cell), and for
## the trap "corridor_most_q" (the fullest corridor cell), at the end
## (SettlingMeasure.row_fill_bounds).

const L := preload("res://tests/unit/liquid_test_helpers.gd")
const H := preload("res://tests/unit/cell_test_helpers.gd")
const C := preload("res://tests/integration/liquids/liquid_scenarios_96.gd")

const ONE := FixedMath.FRAC_ONE
const SUBSTEPS := LiquidConstants.SUBSTEPS_PER_TICK
## The pours' pit cell, (48, 70), and the cell above it (K5).
const PIT_X := 48
const PIT_Y := 70
## The ticks a T line is printed every, for a scene at the sandbox's
## width; none for the smaller grids.
const WIDE := 96
## The sink's tracer crossings printed at most.
const CROSSINGS := 400
## The candidates' kinds by LiqSettleChoice's index, for the sliver's
## table.
const KIND_NAMES: PackedStringArray = ["NONE", "MOVE_AB", "MOVE_BA", "SWAP", "EXCHANGE", "SHARE", "XSHARE", "CHANGE"]


## --boundary (the header): "" unset (each set's own form: the width
## boxes with a boundary a tick, the sink set bare), "on" (the sink set's
## twins take one as well) or "off" (no bare twin takes one).
var _boundary_mode := ""
## --trace (the header): "" unset, "flips", "push" or "fills".
var _trace := ""
## --past and --shift (the header; decision 7 of amendment 3's plan).
var _past := 100
var _shift := 0


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh (CLAUDE.md, Key Commands): under a debugger (-d) a script error with no terminal aborts the engine.")
		quit(2)
		return
	var opts := {}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			opts[arg.substr(2, arg.find("=") - 2)] = arg.substr(arg.find("=") + 1)
	if opts.has("compare") or opts.has("against"):
		if not (opts.has("compare") and opts.has("against")):
			print("settling_probe: --compare=<the build's logs> and --against=<the reference's> go together")
			quit(2)
			return
		var compared := SettlingCompare.compare_dirs(str(opts["compare"]), str(opts["against"]))
		for text in compared["lines"]:
			print(text)
		quit(int(compared["status"]))
		return
	if opts.has("gates"):
		quit(_gates_of_logs(str(opts["gates"])))
		return
	var set_name := str(opts.get("set", ""))
	if not SettlingScenes.SETS.has(set_name):
		print("settling_probe: no set '%s' (the sets: %s)" % [set_name, ", ".join(SettlingScenes.SETS)])
		quit(2)
		return
	var scenes := SettlingScenes.names(set_name)
	if opts.has("scene"):
		var only := str(opts["scene"])
		if not scenes.has(only):
			print("settling_probe: no scene '%s' in the set %s" % [only, set_name])
			quit(2)
			return
		scenes = PackedStringArray([only])
	var cut := int(opts.get("ticks", "0"))
	_boundary_mode = str(opts.get("boundary", ""))
	if opts.has("boundary") and not (_boundary_mode in ["on", "off"]):
		print("settling_probe: --boundary takes on or off, not '%s'" % _boundary_mode)
		quit(2)
		return
	_trace = str(opts.get("trace", ""))
	if opts.has("trace") and not (_trace in ["flips", "push", "fills"]):
		print("settling_probe: --trace takes flips, push or fills, not '%s'" % _trace)
		quit(2)
		return
	for key in ["past", "shift"]:
		var text := str(opts.get(key, "0"))
		if not text.is_valid_int() or text.begins_with("-") or text.begins_with("+"):
			print("settling_probe: --%s takes a count of ticks, 0 or more, not '%s'" % [key, text])
			quit(2)
			return
	_past = int(opts.get("past", "100"))
	_shift = int(opts.get("shift", "0"))
	var mode_said := {"": "", "on": ", a boundary a tick", "off": ", no boundary"}
	print("=== settling probe: set %s, %d scenes%s%s%s, past %d ticks%s ===" % [set_name, scenes.size(), (", cut to %d ticks" % cut) if cut > 0 else "",
		mode_said[_boundary_mode], (", traced: " + _trace) if not _trace.is_empty() else "", _past,
		(", inputs %d ticks later" % _shift) if _shift > 0 else ""])
	var began := Time.get_ticks_msec()
	var rows := []
	for scene in scenes:
		var started := Time.get_ticks_msec()
		var row := _run(set_name, scene, cut)
		row["ms"] = Time.get_ticks_msec() - started
		print(_line(row))
		print("ROW " + var_to_str(row).replace("\n", " "))
		rows.append(row)
	_table(set_name, rows)
	for text in SettlingGates.gates_of(set_name, rows):
		print(text)
	if set_name == "family" or set_name == "outside":
		print("K3 reads the family and the outside together: run --gates on the run's logs")
	print("=== set %s: %d scenes in %d s ===" % [set_name, rows.size(), (Time.get_ticks_msec() - began) / 1000])
	quit(0)


func _gates_of_logs(dir_path: String) -> int:
	## The gates over every ROW line of the .log files in dir_path, read by
	## SettlingCompare.read_logs (none above LOG_MOST_BYTES: refused, status
	## 2) and SettlingCompare.rows_of (each row given its log's script
	## errors and the header's "past N ticks": a C31 clause on a log whose
	## run did not go on 100 ticks past the rest reads "not read").
	var read := SettlingCompare.read_logs(dir_path)
	var path: String = read["path"]
	if not str(read["refused"]).is_empty():
		print(read["refused"])
		return 2
	var rows := SettlingCompare.rows_of(read["logs"])
	print("=== settling probe: the gates over %d rows of %s ===" % [rows.size(), path])
	for text in SettlingGates.gates_of_run(rows):
		print(text)
	return 0


func _run(set_name: String, scene: String, cut: int) -> Dictionary:
	## One scene by its form; the row the gates read.
	var ticks := cut if cut > 0 else SettlingScenes.ticks(scene)
	var row: Dictionary
	match SettlingScenes.form(scene):
		SettlingScenes.FORM_TICK:
			row = _run_tick(scene, ticks, 0)
			if set_name == "order":
				var reversed := _run_tick(scene, ticks, LiqSettle.REVERSED)
				row["hash_reversed"] = reversed["hash"]
		SettlingScenes.FORM_TWIN:
			row = _run_twin(scene, ticks)
		SettlingScenes.FORM_STATE:
			row = _run_sliver(scene, ticks)
		_:
			row = _run_row(scene)
	row["set"] = set_name
	row["scene"] = scene
	row["past"] = _past
	SettlingCourse.result(row)
	return row


func _hand_in(twin: LiquidTwinSolver, tally: LiqSettleTally, flags: int) -> void:
	## THE HAND-OFF (ruling R192; the settling plan's Task 14): the scene's
	## twin is handed the tally and the walk's flags; its substep hands
	## them to the settle stage.
	twin.settle_tally = tally
	twin.settle_flags = flags


func _counts(tally: LiqSettleTally, flags: int) -> Dictionary:
	## The tally's counts at the run's end, the row's start: the walk's
	## flags, the waiting count, the most valuations of a pair in a phase,
	## the passes closed, the exchanges with change refused, the stage's
	## books, the pair-phases at the pass cap, the candidates taken by
	## kind and, when a particle was watched, the watch's four counts.
	var row := {"flags": flags, "waits": tally.waits, "valuations_most": tally.valuations_most, "passes_closed": tally.passes_closed,
		"no_receiver": tally.no_receiver, "books_bad": tally.books_bad, "pairs_capped": tally.pairs_capped, "taken": Array(tally.taken)}
	if tally.watch_pairs > 0 or tally.watched >= 0:
		row["watch"] = [tally.watch_pairs, tally.watch_loud, tally.watch_paced, tally.watch_unpaced]
	return row


func _lowest_of(s: LiquidState, sub: int, kind: int) -> int:
	## The lowest-index live particle of the substance (and the kind, when
	## kind is 0 or more); -1 for none.
	for i in range(s.live):
		if (s.particle(i, LiquidConstants.W_AMOUNT) > 0 and s.particle(i, LiquidConstants.W_SUBSTANCE) == sub
				and (kind < 0 or s.particle(i, LiquidConstants.W_KIND) == kind)):
			return i
	return -1


func _abs_momentum(s: LiquidState) -> int:
	## The sum of amount * (|vel_x| + |vel_y|) over the particles: the
	## scale a boundary's momentum change is read against.
	var n := 0
	for i in range(s.live):
		n += s.particle(i, LiquidConstants.W_AMOUNT) * (absi(s.particle(i, LiquidConstants.W_VEL_X)) + absi(s.particle(i, LiquidConstants.W_VEL_Y)))
	return n


func _run_tick(scene: String, ticks: int, flags: int) -> Dictionary:
	## A FORM_TICK scene (the header).
	var t := SettlingScenes.build(scene)
	if _shift > 0:
		SettlingCourse.shift_inputs(t, _shift)
	var twin := t.solver as LiquidTwinSolver
	var tally := LiqSettleTally.new()
	_hand_in(twin, tally, flags)
	var second_sub := t.props.id_of(SettlingScenes.POURS2[scene][2]) if scene.begins_with("pour2:") else -1
	var live_falls := 0
	var live_fall_most: Array[int] = [0, -1]
	var cell_fall_most: Array[int] = [0, -1, -1, 0, 0]
	var live_moves_asleep := 0
	var after_mend: Array[int] = []
	var mend_tick := -1
	var momentum_lost: Array[int] = [0, 0, 0]
	var last_wake := -1
	var game := scene.begins_with("game:")
	var wide := t.world.width >= WIDE
	var run := {}
	var books := PackedStringArray()
	var point := L.scene_point(t)
	var asleep: Array[bool] = [false]
	var first := SettlingMeasure.measure(t)
	var seen := SettlingSeen.new()
	seen.tick(twin.state, first["nonzero"])
	var course := SettlingCourse.new(scene)
	course.header(twin.state, t.props)
	course.tick(0, twin.state, first)
	var fill_most_tick := [int(first["fill_most"]), 0]
	var unsorted := PackedInt64Array([first["unsorted_q"]])
	var flat: Array[bool] = [first["spread_q"] <= first["top_largest_q"]]
	var over_ticks := 0
	var first_sleep := -1
	var wakes := 0
	var f := {"rows": [], "moving": [], "handed": [], "gas": []}
	var credit := -1
	var landing := 0
	var ran_ticks := 0
	var last_nonzero := -1
	var traced := {"flips": {"have": false, "before": PackedInt32Array(), "by_cell": {}, "all": 0, "by_tick": {}},
		"push": {"most": [0, 0], "kept": [0, 0], "late": [0, 0, 0], "moving": 0, "last": -1, "odd": 0, "read": 0, "by_tick": {}}}
	for tick in range(ticks):
		var sk := 0
		var ran := 0
		if tick > 0:
			var run0 := twin.substeps_run()
			var skip0 := twin.substeps_skipped()
			for k in range(SUBSTEPS):
				if _trace.is_empty():
					t.run_substeps(k, 1)
				else:
					_traced_substep(t, twin, k, tick, traced)
			if _trace == "flips" and int(traced["flips"]["by_tick"].get(tick, 0)) > 0:
				print("FLIPS %s tick %d | in the top row %d" % [scene, tick, int(traced["flips"]["by_tick"][tick])])
			if _trace == "push" and traced["push"]["by_tick"].has(tick):
				var pt: Array = traced["push"]["by_tick"][tick]
				print("PUSH %s tick %d | particles at rest read %d | largest (%d, %d) | set moving %d" % [scene, tick, int(pt[3]), int(pt[0]),
					int(pt[1]), int(pt[2])])
			ran = twin.substeps_run() - run0
			sk = twin.substeps_skipped() - skip0
			var m := SettlingMeasure.measure(t)
			seen.tick(twin.state, m["nonzero"])
			course.tick(tick, twin.state, m)
			if m["fill_most"] > fill_most_tick[0]:
				fill_most_tick = [int(m["fill_most"]), tick]
			unsorted.append(m["unsorted_q"])
			flat.append(m["spread_q"] <= m["top_largest_q"])
			if m["over"] > 0:
				over_ticks += 1
			if m["nonzero"] > 0:
				last_nonzero = tick
			var stop := _stop(scene, run)
			var slept := stop >= 0 and tick > stop and sk == SUBSTEPS
			if first_sleep >= 0 and ran > 0 and asleep[tick - 1]:
				wakes += 1
				last_wake = tick
			if tick - 1 == mend_tick:
				after_mend = [m["fill_most"], m["top_speed"], m["over"]]
			if slept and first_sleep < 0:
				first_sleep = tick
			asleep.append(slept)
			if wide:
				print("T %d live %d moving %d nonzero %d top %d skipped %d | fill_most %d over %d holes %d short %d spread %d unsorted %d | pit %d" % [
					tick, m["live"], m["moving"], m["nonzero"], m["top_speed"], sk, m["fill_most"], m["over"], m["holes"], m["short"],
					m["spread_q"], m["unsorted_q"], _pit(twin.state)[0]])
		SettlingScenes.step(t, scene, tick, run)
		var cells_before := SettlingMeasure.live_by_cell(twin.state)
		var live_before := twin.live_count()
		var momentum_before := SettlingMeasure.momentum(twin.state)
		var scale := _abs_momentum(twin.state)
		point = L.tick_booked(t, point, books)
		var live_after := twin.live_count()
		if live_after < live_before:
			live_falls += 1
			var momentum_after := SettlingMeasure.momentum(twin.state)
			momentum_lost[0] += absi(momentum_after[0] - momentum_before[0])
			momentum_lost[1] += absi(momentum_after[1] - momentum_before[1])
			momentum_lost[2] = maxi(momentum_lost[2], scale)
			if live_before - live_after > live_fall_most[0]:
				live_fall_most = [live_before - live_after, tick]
				mend_tick = tick
				after_mend = []
		var fall := SettlingMeasure.largest_drop(cells_before, SettlingMeasure.live_by_cell(twin.state))
		if fall[0] > cell_fall_most[0]:
			cell_fall_most = [fall[0], tick, fall[1], fall[2], fall[3]]
		if first_sleep >= 0 and live_after != live_before:
			live_moves_asleep += 1
		if second_sub >= 0:
			tally.watched = _lowest_of(twin.state, second_sub, -1) if run.has("second_start") else -1
		ran_ticks = tick + 1
		if game:
			var s := twin.state
			var hm := SettlingMeasure.measure_state(s)
			f["rows"].append([ran, sk])
			f["moving"].append(hm["nonzero"])
			var on: bool = s.spigot["on"]
			f["handed"].append(int(s.spigot["rate_q"]) if on else 0)
			f["gas"].append(hm["gas"])
		if scene.begins_with("motion:"):
			var reading := SettlingScenes.motion_reading(t, scene)
			if scene == "motion:bubble" and reading > 0 and credit < 0:
				credit = tick
			if scene == "motion:wash" and reading > 0 and landing == 0:
				landing = reading
		var held := SettlingMeasure.rest_tick(asleep)
		if not game and held >= 0 and tick >= held + _past:
			break
	var rest := SettlingMeasure.rest_tick(asleep)
	course.walls_of_world(t.world)
	course.end(twin.state)
	var row := _counts(tally, flags)
	row.merge({"live_falls": live_falls, "live_fall_most": live_fall_most, "cell_fall_most": cell_fall_most, "live_moves_asleep": live_moves_asleep,
		"after_mend": after_mend, "momentum_lost": momentum_lost, "last_wake": last_wake, "interface": SettlingMeasure.interface_row(twin.state)})
	row.merge({"form": SettlingScenes.FORM_TICK, "stop": _stop(scene, run), "ticks_run": ran_ticks, "rest": rest,
		"sorted_from": SettlingMeasure.sorted_from(unsorted), "flat_from": _from(flat), "m": SettlingMeasure.measure(t),
		"hash": t.state_hash(), "twin_hash": twin.state_hash(), "fixed": (1 if SettlingMeasure.fixed_point(t) else 0) if rest >= 0 else -1, "books": books.size(),
		"over_ticks": over_ticks, "wakes": wakes, "first_sleep": first_sleep, "pit": _pit(twin.state), "fill_most_tick": fill_most_tick})
	row.merge(seen.row(int(row["stop"])))
	if not books.is_empty():
		row["books_first"] = books[0]
	if scene.begins_with("pour2:"):
		row["second_start"] = int(run.get("second_start", -1))
		row["last_nonzero"] = last_nonzero
	if game:
		var judged := scene.substr(5)
		f["readings"] = C.rest_readings(twin.state)
		row["readings"] = f["readings"]
		if judged in ["fill", "fill_10", "laid_scaled", "poured"]:
			row["clauses"] = C.rest_clauses(judged, f)
	if scene == "motion:bubble":
		row["credit_tick"] = credit
	if scene == "motion:wash":
		row["landing_speed"] = landing
	if _trace == "flips":
		row.merge(_flips_row(traced["flips"], _stop(scene, run), twin.state.width))
	if _trace == "push":
		var pd: Dictionary = traced["push"]
		row.merge({"push": [pd["most"][0], pd["most"][1], pd["moving"], pd["last"], pd["odd"], pd["read"]], "push_kept": pd["kept"],
			"push_late": pd["late"]})
	return row


func _traced_substep(t: CellTick, twin: LiquidTwinSolver, k: int, tick: int, traced: Dictionary) -> void:
	## One substep of a FORM_TICK scene under --trace (the header): the
	## particles at rest read before it (push), the substep, and when it
	## ran, the trace's reading of the state it left.
	var s := twin.state
	var resting: Array = []
	if _trace == "push":
		for i in range(s.live):
			if (s.particle(i, LiquidConstants.W_AMOUNT) > 0 and s.particle(i, LiquidConstants.W_KIND) != LiquidConstants.KIND_GAS
					and s.particle(i, LiquidConstants.W_VEL_X) == 0 and s.particle(i, LiquidConstants.W_VEL_Y) == 0):
				resting.append([i, s.particle(i, LiquidConstants.W_POS_X), s.particle(i, LiquidConstants.W_POS_Y)])
	var ran0 := twin.substeps_run()
	t.run_substeps(k, 1)
	if twin.substeps_run() == ran0:
		return
	if _trace == "flips":
		var f: Dictionary = traced["flips"]
		if f["have"]:
			var got := SettlingMeasure.type_flips(f["before"], s.type, s.width)
			f["all"] = int(f["all"]) + (got[0] as PackedInt32Array).size()
			for c: int in got[1]:
				f["by_cell"][c] = int(f["by_cell"].get(c, 0)) + 1
				f["by_tick"][tick] = int(f["by_tick"].get(tick, 0)) + 1
		f["before"] = s.type.duplicate()
		f["have"] = true
	if _trace == "push":
		_read_pushes(s, resting, traced["push"], tick)


func _read_pushes(s: LiquidState, resting: Array, pd: Dictionary, tick: int) -> void:
	## The pushes of the particles at rest when the substep began (the
	## header's push trace), read from the state the substep left, and the
	## tick's own figures for its PUSH line (_run_tick prints it).
	var tick_most := [0, 0]
	var tick_moving := 0
	for entry: Array in resting:
		var i: int = entry[0]
		var x: int = entry[1]
		var y: int = entry[2]
		if s.type[(y / FixedMath.POS_ONE) * s.width + x / FixedMath.POS_ONE] != LiquidConstants.TYPE_FLUID:
			continue
		var push := SettlingMeasure.rest_push(s, x, y)
		var ax := absi(int(push[0]))
		var ay := absi(int(push[1]))
		pd["read"] = int(pd["read"]) + 1
		pd["most"] = [maxi(int(pd["most"][0]), ax), maxi(int(pd["most"][1]), ay)]
		tick_most = [maxi(int(tick_most[0]), ax), maxi(int(tick_most[1]), ay)]
		var moving := ax >= LiquidConstants.REST_SPEED_Q or ay >= LiquidConstants.REST_SPEED_Q
		var want_x := clampi(int(push[0]), -LiquidConstants.VEL_CAP_Q, LiquidConstants.VEL_CAP_Q) if moving else 0
		var want_y := clampi(int(push[1]), -LiquidConstants.VEL_CAP_Q, LiquidConstants.VEL_CAP_Q) if moving else 0
		if s.particle(i, LiquidConstants.W_VEL_X) != want_x or s.particle(i, LiquidConstants.W_VEL_Y) != want_y:
			pd["odd"] = int(pd["odd"]) + 1
		if moving:
			pd["moving"] = int(pd["moving"]) + 1
			pd["last"] = tick
			tick_moving += 1
		else:
			pd["kept"] = [maxi(int(pd["kept"][0]), ax), maxi(int(pd["kept"][1]), ay)]
		if tick > 10:
			pd["late"] = [maxi(int(pd["late"][0]), ax), maxi(int(pd["late"][1]), ay), int(pd["late"][2]) + (1 if moving else 0)]
	var was: Array = pd["by_tick"].get(tick, [0, 0, 0, 0])
	pd["by_tick"][tick] = [maxi(int(was[0]), int(tick_most[0])), maxi(int(was[1]), int(tick_most[1])), int(was[2]) + tick_moving,
		int(was[3]) + resting.size()]


func _flips_row(f: Dictionary, stop: int, width: int) -> Dictionary:
	## The flips trace's fields of the row (the header).
	var top := 0
	var after := 0
	var last := -1
	for tick: int in f["by_tick"]:
		var n := int(f["by_tick"][tick])
		top += n
		if tick > stop:
			after += n
		last = maxi(last, tick)
	var most := [-1, -1, 0]
	var cells: Array = f["by_cell"].keys()
	cells.sort()
	for c: int in cells:
		if int(f["by_cell"][c]) > int(most[2]):
			most = [c % width, c / width, int(f["by_cell"][c])]
	return {"flips": [int(f["all"]), top, after, cells.size(), last], "flips_most": most}


func _stop(scene: String, run: Dictionary) -> int:
	## The scene's stop; the two-liquid pours' once the second pour is
	## queued (-1 before).
	var stop := SettlingScenes.stop_tick(scene)
	if stop < 0 and scene.begins_with("pour2:"):
		return int(run.get("second_stop", -1))
	return stop


func _from(series: Array[bool]) -> int:
	## The first index from which every entry is true to the end; -1 when
	## the last is false.
	var from := series.size()
	while from > 0 and series[from - 1]:
		from -= 1
	return from if from < series.size() else -1


func _pit(s: LiquidState) -> Array:
	## [the pit cell's fill, 1 when the cell above it is a hole] (K5;
	## SettlingMeasure's hole: under a sixteenth with a cell of a sixteenth
	## or more above it in the column); [0, 0] on a grid without the pit.
	if s.width <= PIT_X or s.height <= PIT_Y:
		return [0, 0]
	var column := PackedInt64Array()
	column.resize(s.height)
	for i in range(s.live):
		var a := s.particle(i, LiquidConstants.W_AMOUNT)
		var c := s.cell_of_particle(i)
		if a > 0 and c % s.width == PIT_X:
			column[c / s.width] += a
	var above := 0
	var seen := false
	for y in range(PIT_Y - 1):
		if s.obstacle[y * s.width + PIT_X] == 0 and column[y] >= SettlingMeasure.SIXTEENTH_Q:
			seen = true
	if seen and column[PIT_Y - 1] < SettlingMeasure.SIXTEENTH_Q:
		above = 1
	return [column[PIT_Y], above]


func _gas_amount(s: LiquidState) -> int:
	var n := 0
	for i in range(s.live):
		if s.particle(i, LiquidConstants.W_KIND) == LiquidConstants.KIND_GAS:
			n += s.particle(i, LiquidConstants.W_AMOUNT)
	return n


func _rest_twin(solver: LiquidTwinSolver) -> int:
	## The well's pool run to its first substep whose verdict is asleep (at
	## most SINK_REST_CAP substeps); that substep's count, -1 at the cap.
	for k in range(SettlingScenes.SINK_REST_CAP):
		var skipped := solver.substeps_skipped()
		solver.run_substeps(k % SUBSTEPS, 1)
		if solver.substeps_skipped() == skipped and solver.state.changed[1 - solver.state.flag] == 0:
			return k + 1
	return -1


func _tracer_rows(s: LiquidState, sub: int, kind: int) -> Dictionary:
	## The tracer's substance and kind by row: {row: amount}, and "count",
	## "total".
	var by_row := {}
	var count := 0
	var total := 0
	for i in range(s.live):
		var a := s.particle(i, LiquidConstants.W_AMOUNT)
		if a == 0 or s.particle(i, LiquidConstants.W_SUBSTANCE) != sub or s.particle(i, LiquidConstants.W_KIND) != kind:
			continue
		var y := s.cell_of_particle(i) / s.width
		by_row[y] = int(by_row.get(y, 0)) + a
		count += 1
		total += a
	return {"rows": by_row, "count": count, "total": total}


func _with_boundary(scene: String, sink: bool) -> bool:
	## Whether a FORM_TWIN scene takes the tick boundary after every
	## twelfth substep (the header's --boundary): none under off; else the
	## scenes SettlingScenes.takes_boundary names, and the sink set's
	## under on.
	if _boundary_mode == "off":
		return false
	return SettlingScenes.takes_boundary(scene) or (sink and _boundary_mode == "on")


func _run_twin(scene: String, ticks: int) -> Dictionary:
	## A FORM_TWIN scene (the header).
	var solver := SettlingScenes.build_twin(scene)
	var s := solver.state
	var tally := LiqSettleTally.new()
	var sink := scene.begins_with("sink:")
	var rested := -1
	var tracer := {}
	var whole_run := scene.begins_with("rows:")
	if sink:
		if scene != "sink:1":
			rested = _rest_twin(solver)
		tracer = SettlingScenes.tracer(solver, scene)
	var pockets := scene.begins_with("pockets:")
	var counter: ErrorCounter = null
	var pocket := {}
	if pockets:
		counter = ErrorCounter.new()
		OS.add_logger(counter)
		pocket = _pocket_start(solver, scene, counter)
	# The books (R199): each substance's live amount plus what escaped less
	# what the spigot made, against the start, at every tick's end. The
	# start is taken here, after the tracer or a pocket is made (each turns
	# particles of the pool into another substance, an input); the sums the
	# rest phase left are cleared first (no stage reads them).
	s.clear_escaped()
	var books_start := L.amounts_by_substance(s)
	var carried := PackedInt64Array()
	carried.resize(s.sub_cap)
	var books := 0
	var books_first := ""
	var gas_start := _gas_amount(s)
	var escaped := 0
	var asleep: Array[bool] = [false]
	var first := SettlingMeasure.measure_state(s)
	var seen := SettlingSeen.new()
	seen.tick(s, first["nonzero"])
	var course := SettlingCourse.new(scene)
	course.header(s, null)
	course.tick(0, s, first)
	var unsorted := PackedInt64Array([first["unsorted_q"]])
	var flat: Array[bool] = [first["spread_q"] <= first["top_largest_q"]]
	var first_sleep := -1
	var wakes := 0
	var last_wake := -1
	var bounded := _with_boundary(scene, sink)
	var live_falls := 0
	var live_rises := 0
	var no_spawns: Array[Dictionary] = []
	_hand_in(solver, tally, 0)
	var sub := int(tracer.get("substance", 0))
	var kind := int(tracer.get("kind", 0))
	var target := int(tracer.get("target_row", -1))
	var placed := 0
	var start_row := -1
	var prev := {}
	if sink:
		var at_start := _tracer_rows(s, sub, kind)
		placed = at_start["total"]
		var made: Array = tracer["particles"]
		start_row = s.cell_of_particle(int(made[0])) / s.width
		tally.watched = int(made[0])
		for i: int in made:
			prev[i] = s.cell_of_particle(i) / s.width
	var first_move := -1
	var all_at := -1
	var done_ticks := 0
	var crossings := 0
	var ran_ticks := 0
	var tick_run := solver.substeps_run()
	var tick_skipped := solver.substeps_skipped()
	for n in range(ticks * SUBSTEPS):
		if sink:
			solver.skip_enabled = n >= SettlingScenes.SINK_DETAIL
		solver.run_substeps(n % SUBSTEPS, 1)
		if pockets:
			_pocket_watch(s, pocket)
			if counter.count() > int(pocket["errors_before"]):
				pocket["stopped"] = n
				pocket["stop_line"] = counter.logged(int(pocket["errors_before"]))[0]
				break
		for e in s.escaped_amount:
			escaped += e
		var out := L.outflow_by_substance(s)
		for k in range(s.sub_cap):
			carried[k] += out[k]
		s.clear_escaped()
		var k := n + 1
		if sink:
			for i: int in prev:
				var r := s.cell_of_particle(i) / s.width
				if r != int(prev[i]):
					if first_move < 0:
						first_move = k
					if crossings < CROSSINGS:
						print("CROSS %s substep %d p%d row %d -> %d" % [scene, k, i, prev[i], r])
					crossings += 1
				prev[i] = r
			if all_at < 0:
				var now := _tracer_rows(s, sub, kind)
				var by_row: Dictionary = now["rows"]
				if by_row.size() == 1 and by_row.has(target):
					all_at = k
		if k % SUBSTEPS != 0:
			continue
		var tick := k / SUBSTEPS
		var ran := solver.substeps_run() - tick_run
		var sk := solver.substeps_skipped() - tick_skipped
		tick_run = solver.substeps_run()
		tick_skipped = solver.substeps_skipped()
		ran_ticks = tick
		var off := L.books_off(s, carried, books_start)
		if off >= 0:
			if books_first.is_empty():
				books_first = "tick %d substance %d: live %d + escaped less poured %d against %d at the start" % [tick, off,
					L.amounts_by_substance(s)[off], carried[off], books_start[off]]
			books += 1
		var m := SettlingMeasure.measure_state(s)
		seen.tick(s, m["nonzero"])
		course.tick(tick, s, m)
		unsorted.append(m["unsorted_q"])
		flat.append(m["spread_q"] <= m["top_largest_q"])
		var slept := sk == SUBSTEPS
		if first_sleep >= 0 and ran > 0 and asleep[tick - 1]:
			wakes += 1
			last_wake = tick
		if slept and first_sleep < 0:
			first_sleep = tick
		asleep.append(slept)
		if bounded:
			# The boundary a tick (the header): the walk acts on the pool.
			var live_before := solver.live_count()
			solver.apply(LiquidEdits.new(), no_spawns, s.spigot.duplicate(), tick)
			if solver.live_count() < live_before:
				live_falls += 1
			if solver.live_count() > live_before:
				live_rises += 1
			if sink:
				# The tracer is followed by its substance and kind from
				# here (the compaction renumbers the particles).
				prev.clear()
				for i in range(s.live):
					if (s.particle(i, LiquidConstants.W_AMOUNT) > 0 and s.particle(i, LiquidConstants.W_SUBSTANCE) == sub
							and s.particle(i, LiquidConstants.W_KIND) == kind):
						prev[i] = s.cell_of_particle(i) / s.width
				tally.watched = _lowest_of(s, sub, kind)
		if sink:
			var rows_now: Dictionary = _tracer_rows(s, sub, kind)["rows"]
			if s.width >= WIDE or tick % 10 == 0:
				print("TICK %s %d | the tracer by row %s | substeps run %d" % [scene, tick, str(rows_now), ran])
			if all_at >= 0:
				done_ticks += 1
				if n >= SettlingScenes.SINK_DETAIL and (done_ticks >= 6 or ran == 0):
					break
		elif not whole_run and SettlingMeasure.rest_tick(asleep) >= 0 and tick >= SettlingMeasure.rest_tick(asleep) + _past:
			break
	var rest := SettlingMeasure.rest_tick(asleep)
	course.walls_of_state(s)
	course.end(s)
	var row := _counts(tally, 0)
	row.merge({"last_wake": last_wake, "interface": SettlingMeasure.interface_row(s)})
	if bounded:
		row.merge({"boundary": 1, "live_falls": live_falls, "live_rises": live_rises})
	row.merge({"form": SettlingScenes.FORM_TWIN, "stop": 0, "ticks_run": ran_ticks, "rest": rest, "sorted_from": SettlingMeasure.sorted_from(unsorted),
		"flat_from": _from(flat), "m": SettlingMeasure.measure_state(s), "hash": solver.state_hash(),
		"fixed": (1 if SettlingMeasure.fixed_point_of(solver) else 0) if rest >= 0 else -1, "books": books, "books_checked": true,
		"wakes": wakes, "first_sleep": first_sleep})
	row.merge(seen.row(0))
	if not books_first.is_empty():
		row["books_first"] = books_first
	if scene == "trap":
		var gas_end := _gas_amount(s)
		var corridor := 0
		for bounds: Array in SettlingMeasure.row_fill_bounds(s):
			corridor = maxi(corridor, int(bounds[2]))
		row.merge({"escaped": escaped, "gas_start": gas_start, "gas_end": gas_end, "conserved": gas_end + escaped == gas_start,
			"gas_particles": SettlingMeasure.measure_state(s)["gas"], "corridor_most_q": corridor})
	if pockets:
		OS.remove_logger(counter)
		row.merge({"pocket_made": pocket["made"], "rest_p_most": pocket["rest_p_most"], "rest_errors": pocket["rest_errors"], "p_most": pocket["p_most"],
			"face_most": pocket["face_most"], "stopped": pocket["stopped"], "error_lines": counter.count()})
		if pocket.has("stop_line"):
			row["stop_line"] = pocket["stop_line"]
	if _trace == "fills":
		_end_fills(scene, s)
	if scene == "odd:sealed":
		var spreads := []
		var least := -1
		for bounds: Array in SettlingMeasure.row_fill_bounds(s):
			spreads.append(int(bounds[2]) - int(bounds[1]))
			least = int(bounds[1]) if least < 0 else mini(least, int(bounds[1]))
		row.merge({"sealed_spreads": spreads, "sealed_least_q": least})
	if whole_run:
		var lower := SettlingScenes.rows_lower(scene)
		var laid := SettlingScenes.rows_interface_row(scene)
		row.merge({"asleep_from": SettlingMeasure.asleep_from(asleep), "above_q": SettlingMeasure.amount_above(s, lower, laid),
			"interface_laid": laid})
		if SettlingScenes.rows_record(scene):
			row["record"] = true
			_end_rows(scene, s, lower)
	if sink:
		var end := _tracer_rows(s, sub, kind)
		var by_row: Dictionary = end["rows"]
		var lead := -1
		for y: int in by_row:
			if lead < 0 or absi(y - target) < absi(lead - target):
				lead = y
		var whole: bool = int(end["count"]) == 1 and int(end["total"]) == placed
		if scene == "sink:cell_of_mercury_in_water":
			whole = by_row.size() == 1 and int(by_row.get(target, 0)) == placed
		row.merge({"rested": rested, "start_row": start_row, "target_row": target, "placed": placed, "first_move": first_move, "arrived": all_at,
			"whole": whole, "risen": absi(lead - start_row) if lead >= 0 else 0, "tracer_end": str(by_row), "tracer_count": end["count"],
			"crossings": crossings})
	return row


func _pocket_start(solver: LiquidTwinSolver, scene: String, counter: ErrorCounter) -> Dictionary:
	## A `pockets` scene's start (the header): a pocket made at rest is made
	## after its pool has run SettlingScenes.POCKET_REST_SUBSTEPS substeps
	## (g7: the largest pressure word and the error lines at the making
	## read); a pool laid cold starts as laid. The figures the run fills.
	var s := solver.state
	var start := {"rest_p_most": -1, "rest_errors": -1, "p_most": 0, "face_most": 0, "stopped": -1}
	if SettlingScenes.pockets_made_at_rest(scene):
		solver.run_substeps(0, SettlingScenes.POCKET_REST_SUBSTEPS)
		var most := 0
		for q in s.p:
			most = maxi(most, absi(q))
		start["rest_p_most"] = most
		start["rest_errors"] = counter.count()
		start["made"] = SettlingScenes.make_pockets(solver, scene)
	else:
		var laid := 0
		for i in range(s.live):
			if s.particle(i, LiquidConstants.W_AMOUNT) > 0 and s.particle(i, LiquidConstants.W_SUBSTANCE) == H.STEAM:
				laid += 1
		start["made"] = laid
	start["errors_before"] = counter.count()
	return start


func _pocket_watch(s: LiquidState, pocket: Dictionary) -> void:
	## The largest pressure word and face velocity after a substep (the
	## fixtures' two figures).
	var p_most := int(pocket["p_most"])
	for q in s.p:
		p_most = maxi(p_most, absi(q))
	var face := int(pocket["face_most"])
	for f in s.u:
		face = maxi(face, absi(f))
	for f in s.v:
		face = maxi(face, absi(f))
	pocket["p_most"] = p_most
	pocket["face_most"] = face


func _end_fills(scene: String, s: LiquidState) -> void:
	## The fills trace (the header): each interior row's fill by column, x
	## 1 to the width less 2, every live particle, in q.
	var fill := PackedInt64Array()
	fill.resize(s.cell_count)
	for i in range(s.live):
		fill[s.cell_of_particle(i)] += s.particle(i, LiquidConstants.W_AMOUNT)
	for y in range(1, s.height - 1):
		var cols := PackedStringArray()
		for x in range(1, s.width - 1):
			cols.append(str(fill[y * s.width + x]) if s.obstacle[y * s.width + x] == 0 else "wall")
		print("END FILL %s y %d | %s" % [scene, y, " ".join(cols)])


func _end_rows(scene: String, s: LiquidState, lower: int) -> void:
	## A record's end rows (amendment 1, 8.7: the rows set's records, risk
	## 27): for each interior row, the lower substance's amount and every
	## other's by column (x 1 to the interior's width), in q.
	for y in range(1, s.height - 1):
		var low := PackedStringArray()
		var other := PackedStringArray()
		for x in range(1, s.width - 1):
			var c := y * s.width + x
			var a := 0
			var b := 0
			for i in range(s.live):
				if s.cell_of_particle(i) != c:
					continue
				if s.particle(i, LiquidConstants.W_SUBSTANCE) == lower:
					a += s.particle(i, LiquidConstants.W_AMOUNT)
				else:
					b += s.particle(i, LiquidConstants.W_AMOUNT)
			low.append(str(a))
			other.append(str(b))
		print("END ROW %s y %d | lower %s | other %s" % [scene, y, " ".join(low), " ".join(other)])


func _run_sliver(scene: String, ticks: int) -> Dictionary:
	## A FORM_STATE scene: the stage alone, both walks (R185).
	## Beside the stage's figures, the row's own (ruling R200), read from
	## the state at the start and the end and, for the grain's trail,
	## after every substep of the walk in force: grain_end, the grain's
	## place in the row at the end (0 the leftmost cell, where it is laid,
	## n - 1 the rightmost); grain_trail, [place, substep] for each place
	## the grain enters for the first time (its start at substep 0);
	## grain_places, how many places it entered; and the mercury by place,
	## SettlingMeasure.row_steps: mercury_spread_start and _end (the
	## largest place less the smallest), mercury_step_least_end and
	## _most_end (between neighbours), mercury_steps_changed (of the n - 1
	## faces) and mercury_steps_end (the n - 1 signed steps at the end,
	## face x between places x and x + 1).
	var s := SettlingScenes.build_sliver(scene)
	var start := SettlingMeasure.column_amounts(s, H.MERCURY)
	var trail := [[_grain_place(s), 0]]
	var seen := {trail[0][0]: true}
	var follow := func(state: LiquidState, k: int) -> void:
		var place := _grain_place(state)
		if not seen.has(place):
			seen[place] = true
			trail.append([place, k])
	var r := SettlingMeasure.settle_alone(s, ticks * SUBSTEPS, follow)
	var walk: Dictionary = r["walk"]
	var fixed: int = walk["fixed"]
	var steps := SettlingMeasure.row_steps(start, SettlingMeasure.column_amounts(s, H.MERCURY))
	return {"form": SettlingScenes.FORM_STATE, "stop": 0, "rest": 0 if fixed == 1 else -1, "fixed": fixed, "books": 0,
		"books_bad": walk["books_bad"], "passes_closed": walk["passes_closed"], "waits": walk["waits"], "valuations_most": walk["valuations_most"],
		"no_receiver": walk["no_receiver"], "pairs_capped": walk["pairs_capped"], "m": SettlingMeasure.measure_state(s), "walk": walk,
		"plain": r["plain"], "equal": r["equal"], "grain_end": _grain_place(s), "grain_trail": trail, "grain_places": trail.size(),
		"mercury_spread_start": steps["spread_start"], "mercury_spread_end": steps["spread_end"], "mercury_step_least_end": steps["step_least_end"],
		"mercury_step_most_end": steps["step_most_end"], "mercury_steps_changed": steps["steps_changed"], "mercury_steps_end": Array(steps["steps_end"])}


func _grain_place(s: LiquidState) -> int:
	## The sliver's grain's place in the row (SettlingMeasure.cells_of the
	## sand), -1 unless exactly one live sand particle holds an amount.
	var places := SettlingMeasure.cells_of(s, H.SAND)
	return places[0] if places.size() == 1 else -1


func _run_row(scene: String) -> Dictionary:
	## A FORM_ROW scene: the eruption's row (H7).
	var r := SettlingScenes.eruption_row(scene)
	var row := {"form": SettlingScenes.FORM_ROW, "stop": 0, "rest": -1, "fixed": -1}
	for key in ["slept", "rest_substeps", "kept_q", "air_q", "type", "fill", "dominant", "rho", "inv_rho", "fastest", "capped", "alive", "books",
			"books_ticks", "books_checked"]:
		row[key] = r[key]
	return row


func _line(row: Dictionary) -> String:
	## The scene's line.
	var m: Dictionary = row.get("m", {})
	var head := "SCENE %s | stop %d | at rest %d | sorted from %d" % [row["scene"], int(row.get("stop", 0)), int(row.get("rest", -1)),
		int(row.get("sorted_from", -1))]
	var body := ""
	if not m.is_empty():
		body = " | over %d holes %d short %d | spread %d q over %d columns (%d reached), top row %d, top largest %d q | beads %d q | unsorted %d q in %d columns | live %d dead %d least %d largest %d under %d above %d | moving %d nonzero %d gas %d" % [
			m["over"], m["holes"], m["short"], m["spread_q"], m["pool_columns"], m["top_reached"], m["top_row"], m["top_largest_q"], m["beads_q"],
			m["unsorted_q"], m["unsorted_columns"], m["live"], m["dead"], m["least_q"], m["largest_q"], m["under_min"], m["above_max"],
			m["moving"], m["nonzero"], m["gas"]]
	var tail := " | hash %d | fixed point %d | books %s | waiting %d, valuations most %d, passes closed %d, changes refused %d, stage books %d | wakes after the first sleep %d | %d ms" % [
		int(row.get("hash", 0)), int(row.get("fixed", -1)), str(int(row.get("books", 0))) if bool(row.get("books_checked", true)) else "not checked",
		int(row.get("waits", 0)), int(row.get("valuations_most", 0)),
		int(row.get("passes_closed", 0)), int(row.get("no_receiver", 0)), int(row.get("books_bad", 0)), int(row.get("wakes", 0)), int(row.get("ms", 0))]
	var extra := PackedStringArray()
	for key in ["twin_hash", "ticks_run", "over_ticks", "pit", "flat_from", "second_start", "clauses", "credit_tick", "landing_speed", "escaped", "gas_start",
			"gas_end", "conserved", "gas_particles", "rested", "first_move", "arrived", "whole", "risen", "tracer_end", "hash_reversed", "capped", "fastest", "walk", "equal", "books_first", "books_why",
			"grain_end", "grain_places", "grain_trail", "mercury_spread_start", "mercury_spread_end", "mercury_step_least_end", "mercury_step_most_end",
			"mercury_steps_changed", "mercury_steps_end", "pairs_capped", "taken", "watch", "first_sleep", "last_wake", "live_falls", "live_rises", "live_fall_most",
			"cell_fall_most", "live_moves_asleep", "after_mend", "momentum_lost", "interface", "boundary", "last_nonzero", "corridor_most_q",
			"sealed_spreads", "sealed_least_q", "asleep_from", "above_q", "interface_laid", "record", "pocket_made", "rest_p_most", "rest_errors",
			"p_most", "face_most", "stopped", "error_lines", "stop_line", "flips", "flips_most", "push", "push_kept", "push_late", "still_from",
			"motion0_from", "fill_most_tick"]:
		if row.has(key):
			extra.append("%s %s" % [key, str(row[key])])
	return head + body + tail + ((" | " + " | ".join(extra)) if not extra.is_empty() else "")


func _sliver_table(rows: Array) -> void:
	## The sliver's own table (ruling R198d), the walk's figures and
	## whether PLAIN left the same words: the substeps with a take, the
	## takes by kind, the last take's substep (and as the whole ticks of 12
	## before it and the substeps past them), the pair-phases at the pass
	## cap, the most valuations of a pair in a phase, the fixed point.
	print("SLIVER TABLE")
	print("| scene | substeps with a take | takes by kind | last take: substep (whole ticks + substeps) | pairs capped | valuations most | fixed point | PLAIN equal |")
	print("| --- | --- | --- | --- | --- | --- | --- | --- |")
	for row: Dictionary in rows:
		var walk: Dictionary = row["walk"]
		var kinds := PackedStringArray()
		var taken: Array = walk["taken"]
		for k in range(taken.size()):
			if int(taken[k]) > 0:
				kinds.append("%s %d" % [KIND_NAMES[k], int(taken[k])])
		var last := int(walk["last_take"])
		print("| %s | %d | %s | %d (%d, %d) | %d | %d | %d | %s |" % [row["scene"], int(walk["taking"]), ", ".join(kinds), last, (last - 1) / SUBSTEPS,
			(last - 1) % SUBSTEPS + 1, int(walk["pairs_capped"]), int(walk["valuations_most"]), int(walk["fixed"]),
			str(row["equal"] and row["plain"] == walk)])
	_sliver_row_table(rows)


func _sliver_row_table(rows: Array) -> void:
	## The sliver row's own readings (ruling R200; _run_sliver's header):
	## where the grain went (each place it entered first, with the substep,
	## place 0 the leftmost) and where it ended, and the mercury across the
	## row at the start and the end.
	print("SLIVER ROW TABLE")
	print("| scene | the grain: place @ substep first entered | the grain's place at the end (of 0 to n - 1) | mercury spread: start, end (q) "
		+ "| step between neighbours at the end: least, most (q) | faces whose step changed (of n - 1) |")
	print("| --- | --- | --- | --- | --- | --- |")
	for row: Dictionary in rows:
		var trail := PackedStringArray()
		for entry: Array in row["grain_trail"]:
			trail.append("%d@%d" % [int(entry[0]), int(entry[1])])
		var n := int(str(row["scene"]).split(":")[1])
		print("| %s | %s | %d of 0 to %d | %d, %d | %d, %d | %d of %d |" % [row["scene"], " ".join(trail), int(row["grain_end"]), n - 1,
			int(row["mercury_spread_start"]), int(row["mercury_spread_end"]), int(row["mercury_step_least_end"]), int(row["mercury_step_most_end"]),
			int(row["mercury_steps_changed"]), n - 1])


func _tally_table(set_name: String, rows: Array) -> void:
	## The stage's counts and the size rule's readings, a row a scene, in
	## Markdown (the header: the tally, the watch, the size rule in
	## motion); a cell reads "-" where the scene's form has no such
	## figure.
	print("TALLY TABLE %s" % set_name)
	print("| scene | waiting | valuations most | pairs capped | passes closed | changes refused | taken by kind | watch: pair-phases, loud, paced, unpaced "
		+ "| first sleep | wakes | last wake | boundaries the live count fell | largest fall (tick) | a cell's largest fall: tick, cell, from, to "
		+ "| after it: fill most, top speed, over | live moved asleep | interface |")
	print("| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |")
	for row: Dictionary in rows:
		var kinds := PackedStringArray()
		var taken: Array = row.get("taken", [])
		for k in range(taken.size()):
			if int(taken[k]) > 0:
				kinds.append("%s %d" % [KIND_NAMES[k], int(taken[k])])
		var fall: Array = row.get("live_fall_most", [])
		var cell_fall: Array = row.get("cell_fall_most", [])
		print("| %s | %d | %d | %d | %d | %d | %s | %s | %d | %d | %d | %s | %s | %s | %s | %s | %s |" % [row["scene"], int(row.get("waits", 0)),
			int(row.get("valuations_most", 0)), int(row.get("pairs_capped", 0)), int(row.get("passes_closed", 0)), int(row.get("no_receiver", 0)),
			", ".join(kinds) if not kinds.is_empty() else "-", str(row["watch"]) if row.has("watch") else "-", int(row.get("first_sleep", -1)),
			int(row.get("wakes", 0)), int(row.get("last_wake", -1)), str(row.get("live_falls", "-")),
			("%d (%d)" % [int(fall[0]), int(fall[1])]) if fall.size() == 2 else "-",
			("%d, %d, %d, %d" % [int(cell_fall[1]), int(cell_fall[2]), int(cell_fall[3]), int(cell_fall[4])]) if cell_fall.size() == 5 and int(cell_fall[0]) > 0 else "-",
			str(row["after_mend"]) if row.has("after_mend") and not (row["after_mend"] as Array).is_empty() else "-",
			str(row.get("live_moves_asleep", "-")), str(row.get("interface", "-"))])


func _table(set_name: String, rows: Array) -> void:
	## The set's table, a row a scene, in Markdown, and the tally's table
	## after it.
	if set_name == "sliver":
		_sliver_table(rows)
	if set_name == "rows":
		_rows_table(rows)
	if set_name == "pockets":
		_pockets_table(rows)
	_plain_table(set_name, rows)
	if set_name != "eruption":
		_tally_table(set_name, rows)


func _pockets_table(rows: Array) -> void:
	## The set pockets' own table (the header): a row a scene, the stop
	## (the substep that logged the first error line, from 0) or "-".
	print("POCKETS TABLE")
	print("| scene | steam particles | at the making: largest pressure, error lines | largest pressure | largest face | stopped at substep | error lines |")
	print("| --- | --- | --- | --- | --- | --- | --- |")
	for row: Dictionary in rows:
		var making := "laid cold" if int(row.get("rest_p_most", -1)) < 0 else "%d, %d" % [int(row["rest_p_most"]), int(row["rest_errors"])]
		var stopped := int(row.get("stopped", -1))
		print("| %s | %d | %s | %d | %d | %s | %d |" % [row["scene"], int(row.get("pocket_made", 0)), making, int(row.get("p_most", 0)),
			int(row.get("face_most", 0)), str(stopped) if stopped >= 0 else "-", int(row.get("error_lines", 0))])


func _rows_table(rows: Array) -> void:
	## The set rows' own table (amendment 1, 8.7): each scene's sleep and
	## its lower substance above the interface row, K10's two readings.
	print("ROWS TABLE")
	print("| scene | asleep from | above the interface row q | interface row | record |")
	print("| --- | --- | --- | --- | --- |")
	for row: Dictionary in rows:
		print("| %s | %d | %d | %d | %s |" % [row["scene"], int(row.get("asleep_from", -1)), int(row.get("above_q", -1)),
			int(row.get("interface_laid", -1)), "yes" if bool(row.get("record", false)) else "-"])


func _plain_table(set_name: String, rows: Array) -> void:
	## The set's table, a row a scene, in Markdown.
	print("TABLE %s" % set_name)
	print("| scene | stop | at rest | +ticks | sorted from | over | holes | short | spread q | n | beads q | unsorted q (columns) | live | nonzero | fixed | books | wakes | s |")
	print("| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |")
	for row: Dictionary in rows:
		var m: Dictionary = row.get("m", {})
		var rest := int(row.get("rest", -1))
		print("| %s | %d | %d | %s | %d | %s | %s | %s | %s | %s | %s | %s | %s | %s | %d | %d | %d | %d |" % [row["scene"], int(row.get("stop", 0)), rest,
			str(rest - int(row.get("stop", 0))) if rest >= 0 else "-", int(row.get("sorted_from", -1)), m.get("over", "-"), m.get("holes", "-"),
			m.get("short", "-"), m.get("spread_q", "-"), m.get("pool_columns", "-"), m.get("beads_q", "-"),
			("%d (%d)" % [m["unsorted_q"], m["unsorted_columns"]]) if m.has("unsorted_q") else "-", m.get("live", "-"), m.get("nonzero", "-"),
			int(row.get("fixed", -1)), int(row.get("books", 0)), int(row.get("wakes", 0)), int(row.get("ms", 0)) / 1000])
