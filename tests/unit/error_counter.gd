class_name ErrorCounter
extends Logger
## A test helper, not a suite (no test_ prefix): a Logger that keeps every
## error, warning and script error the engine logs while it is registered,
## so that a test can assert that the path it calls is silent. The suites
## must run pristine under -d, and without this a reader of the log would
## be the only one to see a push_error behind a neutral return value, a
## null call the run survived or a RID leaked when a device was freed. Use:
##   var counter := ErrorCounter.new()
##   OS.add_logger(counter)
##   ...the calls under test...
##   OS.remove_logger(counter)
##   counter.lines.is_empty()
## The engine still prints what it logs: the counter listens, it does not
## swallow. The engine may log from any thread, so the lines are kept
## under a lock; a test reads them after it has removed the counter.

## One line per logged error, "<the error text> (<function>, <file>:<line>)".
var lines := PackedStringArray()

var _lock := Mutex.new()


func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
	var text := code if rationale.is_empty() else rationale
	_lock.lock()
	lines.append("%s (%s, %s:%d)" % [text, function, file, line])
	_lock.unlock()
