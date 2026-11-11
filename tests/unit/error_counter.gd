class_name ErrorCounter
extends Logger
## A test helper, not a suite (no test_ prefix): a Logger that keeps every
## error, warning and script error the engine logs while it is registered,
## so that a test can assert that the path it calls is silent, or loud in
## exactly the way it should be. The suites must run pristine under -d,
## and without this a reader of the log would be the only one to see a
## push_error behind a neutral return value, a null call the run survived
## or a RID leaked when a device was freed. Use:
##   var counter := ErrorCounter.new()
##   OS.add_logger(counter)
##   ...the calls under test...
##   counter.count() == 0
##   OS.remove_logger(counter)
## The engine still prints what it logs: the counter listens, it does not
## swallow. The engine may log from any thread, so the lines are kept
## under a lock and read under it too: a test reads them through logged,
## count, warnings and script_errors, each of which takes the lock and
## hands back a copy or a number, whether the counter is still registered
## or not; nothing outside this class touches the arrays.

## One line per logged error, "<the error text> (<function>, <file>:<line>)".
var _lines := PackedStringArray()
## The kind of each line, a Logger.ERROR_TYPE_* value: ERROR_TYPE_ERROR for
## a push_error or an engine error, ERROR_TYPE_WARNING, ERROR_TYPE_SCRIPT
## for a script error the run went on after.
var _kinds := PackedInt32Array()

var _lock := Mutex.new()


func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
	var text := code if rationale.is_empty() else rationale
	_lock.lock()
	_lines.append("%s (%s, %s:%d)" % [text, function, file, line])
	_kinds.append(error_type)
	_lock.unlock()


func logged(from: int = 0) -> PackedStringArray:
	## A copy of the lines kept so far from the line of index `from` on, all
	## of them by default, taken under the lock.
	_lock.lock()
	var copy := _lines.slice(from)
	_lock.unlock()
	return copy


func count() -> int:
	## The number of lines kept so far, read under the lock.
	_lock.lock()
	var n := _lines.size()
	_lock.unlock()
	return n


func warnings() -> int:
	## The number of lines that are warnings (a RID left on a device that
	## is freed is one), read under the lock.
	return _of_kind(Logger.ERROR_TYPE_WARNING)


func script_errors() -> int:
	## The number of lines that are script errors, read under the lock.
	return _of_kind(Logger.ERROR_TYPE_SCRIPT)


func _of_kind(kind: int) -> int:
	## The number of lines of the kind, read under the lock.
	_lock.lock()
	var n := _kinds.count(kind)
	_lock.unlock()
	return n
