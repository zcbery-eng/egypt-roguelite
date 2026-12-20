extends SceneTree
## Runs every test_*.gd file in this folder and reports the results.
##
## From the repository folder:
##   <godot console exe> --headless --path game --script res://tests/run_all.gd
## Add "-- dodge" to run only the files with "dodge" in their name.

const TEST_DIR: String = "res://tests/"
const LOG_DIR: String = "res://.godot/test_logs/"
const TIME_LIMIT_MSEC: int = 240_000
## Needs real time to pass. The others run as fast as the computer allows.
const REAL_TIME_FILES: Array[String] = ["test_effect_cleanup"]

var _waiting: Array[String] = []
## Process id to [test name, start time].
var _running: Dictionary[int, Array] = {}
var _passed: int = 0
var _failed_files: Array[String] = []


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(LOG_DIR))
	var filters: PackedStringArray = OS.get_cmdline_user_args()
	for file: String in DirAccess.get_files_at(TEST_DIR):
		var test: String = file.get_basename()
		if file.get_extension() != "gd" or not test.begins_with("test_") or test == "test_case":
			continue
		if filters.is_empty() or Array(filters).any(func(f: String) -> bool: return f in test):
			_waiting.append(test)
	if _waiting.is_empty():
		print("No matching tests.")
		quit(1)


func _process(_delta: float) -> bool:
	for pid: int in _running.keys():
		var has_timed_out: bool = Time.get_ticks_msec() - _running[pid][1] > TIME_LIMIT_MSEC
		if OS.is_process_running(pid) and not has_timed_out:
			continue
		if has_timed_out:
			OS.kill(pid)
		_report(_running[pid][0], OS.get_process_exit_code(pid), has_timed_out)
		_running.erase(pid)
	# Half the processor's threads, so the computer stays usable.
	while not _waiting.is_empty() and _running.size() < maxi(OS.get_processor_count() / 2, 1):
		_start(_waiting.pop_front())
	if _running.is_empty() and _waiting.is_empty():
		_finish()
	OS.delay_msec(20)
	return false


func _start(test: String) -> void:
	var log_path: String = _get_log_path(test)
	DirAccess.remove_absolute(log_path)
	var arguments: PackedStringArray = [
		"--headless", "--path", ProjectSettings.globalize_path("res://"),
		"--log-file", log_path, "--script", TEST_DIR + test + ".gd",
	]
	if test not in REAL_TIME_FILES:
		arguments.append_array(["--fixed-fps", "60"])
	var pid: int = OS.create_process(OS.get_executable_path(), arguments)
	if pid == -1:
		_failed_files.append(test)
		print("FAIL  %s: could not start" % test)
		return
	_running[pid] = [test, Time.get_ticks_msec()]


func _report(test: String, exit_code: int, has_timed_out: bool) -> void:
	var passed: int = 0
	var problems: Array[String] = []
	for line: String in FileAccess.get_file_as_string(_get_log_path(test)).split("\n"):
		if line.begins_with("PASS "):
			passed += 1
		elif line.begins_with("FAIL ") or "SCRIPT ERROR" in line or "Parse Error" in line:
			problems.append(line.strip_edges())
	if has_timed_out:
		problems.append("stopped after %d seconds" % (TIME_LIMIT_MSEC / 1000))
	elif exit_code != 0 and problems.is_empty():
		problems.append("ended with code %d" % exit_code)
	elif passed == 0 and problems.is_empty():
		problems.append("made no checks")
	_passed += passed
	print("%s  %s: %d passed" % ["ok  " if problems.is_empty() else "FAIL", test, passed])
	if not problems.is_empty():
		_failed_files.append(test)
		for problem: String in problems:
			print("        ", problem)
		print("        Full log: ", _get_log_path(test))


func _finish() -> void:
	if _failed_files.is_empty():
		print("\nAll %d checks passed." % _passed)
	else:
		print("\n%d checks passed. Problems in: %s" % [_passed, ", ".join(_failed_files)])
	quit(0 if _failed_files.is_empty() else 1)


func _get_log_path(test: String) -> String:
	return ProjectSettings.globalize_path(LOG_DIR + test + ".log")
