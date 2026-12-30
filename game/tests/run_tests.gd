extends SceneTree
## Runs the tests and exits with 1 when something fails. Errors and warnings
## printed by the engine count as failures.

const HELP := """Usage: godot --headless --path game --script res://tests/run_tests.gd -- [options]

  --only=TEXT   Run only the files whose path contains TEXT.
  --list        Print the test files and exit.

`game/tests/run.sh` runs all the files in parallel."""
## Language of every test, whatever the computer speaks: here and on GitHub alike.
const LOCALE := "it"
const FOLDERS: Array[String] = ["res://tests/unit", "res://tests/qa"]


class ErrorCatcher extends Logger:
	var messages: PackedStringArray = []

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool,
			_error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		messages.append("%s:%d: %s" % [file, line, rationale if rationale != "" else code])


var _catcher := ErrorCatcher.new()


func _initialize() -> void:
	OS.add_logger(_catcher)
	# Deferred: nodes enter the tree and receive input only after the start.
	_run_and_quit.call_deferred()


func _run_and_quit() -> void:
	var code: int = _run()
	await SoundPlayer.let_go(self)
	quit(code)


func _run() -> int:
	var only: String = ""
	var list_only := false
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--only="):
			only = argument.trim_prefix("--only=")
		elif argument == "--list":
			list_only = true
		else:
			print(HELP)
			return 0 if argument == "--help" else 1
	var files: PackedStringArray = _find_files(only)
	if list_only:
		print("\n".join(files))
		return 0
	if files.is_empty():
		printerr("No test file matches \"%s\"" % only)
		return 1
	var failed: int = 0
	var count: int = 0
	for path: String in files:
		var script: GDScript = load(path)
		if script == null or not script.can_instantiate():
			printerr("FAIL %s: cannot be loaded" % path)
			failed += 1
			continue
		for method: Dictionary in script.get_script_method_list():
			if method["name"].begins_with("test_"):
				count += 1
				failed += 0 if _run_one(script, path, method["name"]) else 1
	print("%s: %d tests, %d failed" % [", ".join(files) if files.size() == 1 else "%d files" % files.size(), count, failed])
	return 1 if failed > 0 or count == 0 else 0


func _run_one(script: GDScript, path: String, method: String) -> bool:
	_catcher.messages.clear()
	TranslationServer.set_locale(LOCALE)
	var test: TestCase = script.new()
	test.call(method)
	test.failures.append_array(_catcher.messages)
	for failure: String in test.failures:
		printerr("FAIL %s %s: %s" % [path.get_file(), method, failure])
	return test.failures.is_empty()


static func _find_files(only: String) -> PackedStringArray:
	var files: PackedStringArray = []
	for folder: String in FOLDERS:
		if not DirAccess.dir_exists_absolute(folder):
			continue
		for file: String in DirAccess.get_files_at(folder):
			var path: String = folder.path_join(file)
			if file.begins_with("test_") and file.ends_with(".gd") and (only == "" or path.contains(only)):
				files.append(path)
	return files
