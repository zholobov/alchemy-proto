class_name TestLiquidApplyRest
extends RefCounted
## Unit tests for LiquidApplyRest, what the GPU solver knows of whether an
## apply would change its state (liquids design 2026-11-02, section 6.4:
## "a pool at rest costs nothing"; ruling R120 (3); plan Task 21b): the
## rule under which an apply that hands nothing is not dispatched, term by
## term, and the events that make and unmake what it stands on. Pure
## bookkeeping, no device: the counts of dispatches and reads through
## whole ticks are the windowed boundary parity's
## (tests/integration/liquids/test_liquid_parity_boundary.gd). Every
## expected value is a bool or an integer compared by equality, derived in
## its test's comment (exact T1).

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")


static func run_tests() -> Array:
	return [
		_test_rule_terms(),
		_test_rest_by_event(),
		_test_rest_ends_at_a_failed_read(),
	]


static func _words(woken: int, fault: int, run: int) -> PackedInt32Array:
	## The driver's eight words as a read brings them, asleep, with the
	## wake and the fault given and `run` substeps run.
	var words := PackedInt32Array()
	words.resize(LiquidSubstepDriver.WORDS)
	words.fill(0)
	words[LiquidSubstepDriver.D_ASLEEP] = 1
	words[LiquidSubstepDriver.D_WOKEN] = woken
	words[LiquidSubstepDriver.D_FAULT] = fault
	words[LiquidSubstepDriver.D_RUN_LO] = run
	return words


static func _rested() -> LiquidApplyRest:
	## A rest that holds: the words read at 40 substeps run, an apply
	## dispatched, and the words read again, not woken, no fault, 40 run.
	var rest := LiquidApplyRest.new()
	rest.words_read(_words(0, 0, 40))
	rest.applied()
	rest.words_read(_words(0, 0, 40))
	return rest


static func _test_rule_terms() -> Dictionary:
	## The rule (ruling R120 (3)): an apply is not dispatched when the pool
	## is known to rest on an apply's fixed point (rested) and the apply
	## hands no edit and no spawn request. Each term alone decides: on a
	## rest that holds, nothing handed skips; one edit, an energy edit that
	## changes no motion word too, does not (the energy words change); one
	## spawn request does not; and with nothing handed a rest that does not
	## hold (a fresh one) does not. The spigot's event is no term: its
	## words are written by the CPU either way, and an event that is on
	## wakes the device, whose substeps are then recorded. Break: drop a
	## term (an energy edit on a pool at rest is lost, or a spawn, or a
	## pool that moved is not compacted).
	var none: Array[Dictionary] = []
	var one: Array[Dictionary] = [{"cell": 5, "substance": H.WATER, "kind": LiquidConstants.KIND_LIQUID, "amount": 7, "energy": 2}]
	var energy := LiquidEdits.new()
	energy.add_set_energy(5, 700)
	var got: Array[bool] = [_rested().skips(LiquidEdits.new(), none), _rested().skips(energy, none), _rested().skips(LiquidEdits.new(), one),
		LiquidApplyRest.new().skips(LiquidEdits.new(), none), _rested().rested, LiquidApplyRest.new().rested]
	var ok := got == [true, false, false, false, true, false]
	var msg := "expected skips of [a rest that holds with nothing handed, with an energy edit, with a spawn request, a fresh rest with nothing handed] and rested of the two = [true, false, false, false, true, false]; got %s" % str(got)
	return H.result("apply_rest_rule_terms", ok, msg)


static func _test_rest_by_event() -> Dictionary:
	## What makes the rest hold and what ends it (LiquidApplyRest's header:
	## the proof). An apply that was dispatched leaves a fixed point of an
	## empty apply exactly when it neither merged nor split, and it stays
	## one while no substep runs and nothing else touches the particles.
	## The CPU reads that off the driver's words: the device's count of
	## substeps run is the count read before the apply, the wake word is
	## clear (a merge or a split sets it, and only a substep's turn or an
	## upload clears it) and no fault was read since the apply (line 5: a
	## fault that was read and cleared ends the candidate too). By event,
	## each from the state
	## the line names, `rested` after it:
	##   1. a fresh rest: false; the words read alone: false (no apply);
	##   2. read at 40, an apply dispatched: false until the words are
	##      read; read not woken, no fault, 40 run: true;
	##   3. the same with the wake set at the read: false (the apply
	##      merged or split, or the CPU woke the device);
	##   4. the same with the count at 41: false (a substep ran);
	##   5. the same with a fault at the read: false, and the candidate is
	##      dropped: the words read again with the fault cleared, 40 run:
	##      false still (a call of substeps that a fault halted ran nothing,
	##      but an apply that its own opening check halted ran not at all,
	##      and the words cannot tell the two apart: no fixed point stands
	##      behind a fault); a new apply dispatched: false until the words
	##      are read; read not woken, no fault, 40 run: true;
	##   6. an apply dispatched when the count is not current (a call of
	##      substeps was recorded after the last read): false at the read
	##      that follows, whatever the words; an apply dispatched after
	##      that read and the words read again: true;
	##   7. a rest that holds, then a call of substeps recorded: false;
	##      the words read with the count as it was: true again (the device
	##      slept through the call); with the count moved: false;
	##   8. a rest that holds, then a state uploaded or loaded (replaced):
	##      false, and false at the next read: the state is another;
	##   9. a rest that holds, then a stage run alone (stage_recorded):
	##      false, and false at the next read: a stage alone runs with no
	##      turn to count it;
	##   10. a rest that holds, then an apply dispatched: false until the
	##      words are read again.
	## Break: take the rest from the words without an apply before them,
	## keep it through a recorded call, an upload or a stage alone, take it
	## while the wake is set, or keep the candidate through the read of a
	## fault (the next read rests the pool on an apply that never ran, and
	## every apply that hands nothing is skipped from then on).
	var got: Array[bool] = []
	var rest := LiquidApplyRest.new()
	got.append(rest.rested)
	rest.words_read(_words(0, 0, 40))
	got.append(rest.rested)
	rest.applied()
	got.append(rest.rested)
	rest.words_read(_words(0, 0, 40))
	got.append(rest.rested)
	for words: PackedInt32Array in [_words(1, 0, 40), _words(0, 0, 41)]:
		rest = LiquidApplyRest.new()
		rest.words_read(_words(0, 0, 40))
		rest.applied()
		rest.words_read(words)
		got.append(rest.rested)
	rest = LiquidApplyRest.new()
	rest.words_read(_words(0, 0, 40))
	rest.applied()
	rest.words_read(_words(0, LiquidSubstepDriver.FAULT_LIVE, 40))
	got.append(rest.rested)
	rest.words_read(_words(0, 0, 40))
	got.append(rest.rested)
	rest.applied()
	got.append(rest.rested)
	rest.words_read(_words(0, 0, 40))
	got.append(rest.rested)
	rest = LiquidApplyRest.new()
	rest.words_read(_words(0, 0, 40))
	rest.substeps_recorded()
	rest.applied()
	rest.words_read(_words(0, 0, 40))
	got.append(rest.rested)
	rest.applied()
	rest.words_read(_words(0, 0, 40))
	got.append(rest.rested)
	rest = _rested()
	rest.substeps_recorded()
	got.append(rest.rested)
	rest.words_read(_words(0, 0, 40))
	got.append(rest.rested)
	rest.substeps_recorded()
	rest.words_read(_words(0, 0, 41))
	got.append(rest.rested)
	rest = _rested()
	rest.replaced()
	got.append(rest.rested)
	rest.words_read(_words(0, 0, 40))
	got.append(rest.rested)
	rest = _rested()
	rest.stage_recorded()
	got.append(rest.rested)
	rest.words_read(_words(0, 0, 40))
	got.append(rest.rested)
	rest = _rested()
	rest.applied()
	got.append(rest.rested)
	rest.words_read(_words(0, 0, 40))
	got.append(rest.rested)
	var expected: Array[bool] = [false, false, false, true, false, false, false, false, false, true, false, true, false, true, false, false,
		false, false, false, false, true]
	var ok := got == expected
	var msg := "expected rested after each event of the ten lines = %s; got %s" % [str(expected), str(got)]
	return H.result("apply_rest_by_event", ok, msg)


static func _test_rest_ends_at_a_failed_read() -> Dictionary:
	## A read the device failed ends the rest and confirms nothing (ruling
	## R140 of 2026-11-12; the re-review of Task 21b's fix round, its
	## second observation). The words of such a read are never handed to
	## words_read: the solver is lost and tells the rest so (lost). By
	## event, `rested` after it:
	##   1. a rest that holds, then lost: false, and an apply that hands
	##      nothing is not skipped (skips false);
	##   2. the words then read as they stood, asleep, no wake, no fault,
	##      40 run: false still. No candidate is left for a later read to
	##      confirm: the solver runs nothing until a state goes up, and
	##      what the device then holds is another state;
	##   3. a candidate (the words read at 40, an apply dispatched), then
	##      lost before the read that would have taken the rest, then that
	##      read: false. This is the apply a fault halted whose fault the
	##      failed read would have brought: as zeros the read said "no
	##      fault" at a count of 0;
	##   4. lost, then an apply dispatched at once, then the words read:
	##      false, the count the apply was noted at being no longer the
	##      device's (a read must stand between the loss and the apply);
	##   5. lost, the words read, an apply dispatched, the words read:
	##      true, the rest taken anew as any rest is.
	## And what the zeros of a failed read would say, were they handed on:
	## a rest whose apply was noted at a count of 0 (a pool no substep ran
	## on yet) reads them as its fixed point (true). The solver hands no
	## such read on; the line is here to say why. Break: keep the rest
	## through the loss, or keep the candidate (the read behind the loss
	## rests the pool on an apply that never ran).
	var got: Array[bool] = []
	var none: Array[Dictionary] = []
	var rest := _rested()
	rest.lost()
	got.append_array([rest.rested, rest.skips(LiquidEdits.new(), none)])
	rest.words_read(_words(0, 0, 40))
	got.append(rest.rested)
	rest = LiquidApplyRest.new()
	rest.words_read(_words(0, 0, 40))
	rest.applied()
	rest.lost()
	rest.words_read(_words(0, 0, 40))
	got.append(rest.rested)
	rest = _rested()
	rest.lost()
	rest.applied()
	rest.words_read(_words(0, 0, 40))
	got.append(rest.rested)
	rest = _rested()
	rest.lost()
	rest.words_read(_words(0, 0, 40))
	rest.applied()
	rest.words_read(_words(0, 0, 40))
	got.append(rest.rested)
	var zeros := PackedInt32Array()
	zeros.resize(LiquidSubstepDriver.WORDS)
	rest = LiquidApplyRest.new()
	rest.words_read(_words(0, 0, 0))
	rest.applied()
	rest.words_read(zeros)
	got.append(rest.rested)
	var expected: Array[bool] = [false, false, false, false, false, true, true]
	var ok := got == expected
	var msg := "expected rested (and skips, second) after each event of the five lines and after a read of zeros at a count of 0 = %s; got %s" % [
		str(expected), str(got)]
	return H.result("apply_rest_ends_at_a_failed_read", ok, msg)
