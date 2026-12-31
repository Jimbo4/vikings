extends SceneTree
## Measures every set of runes on every attacking tower, in the laboratory, and
## checks the sum rule of docs/vision.md (G-05) and the limits of the chains (G-08).

const HELP := """Usage: godot --headless --path game --script res://tests/qa/rune_lab.gd -- [options]

  --max=N          Largest set of runes, 1 to 3 (default 3: one for each grade).
  --tower=ID       Only this tower: all of them take minutes, so run some side by side.
  --grade=N        Grade of the towers, 1 to 4 (default 1).
  --set=PATH=JSON  Change one value of the data, repeatable, as in play.gd.
  --out=FILE       Also write one JSON line for each tower and set.

Prints damage per second of each tower with single runes and pairs, then the sets
that break the sum rule. Exit code 1 when there are any."""

const RuneMeasure := preload("res://tests/qa/rune_measure.gd")


func _initialize() -> void:
	quit(_run())


func _run() -> int:
	var largest: int = 3
	var grade: int = 1
	var chosen: String = ""
	var out: String = ""
	var errors: PackedStringArray = []
	var raw: Dictionary = Content.read_raw(Content.DATA_DIR, errors)
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--max="):
			largest = int(argument.trim_prefix("--max="))
		elif argument.begins_with("--grade="):
			grade = clampi(int(argument.trim_prefix("--grade=")), 1, 4)
		elif argument.begins_with("--tower="):
			chosen = argument.trim_prefix("--tower=")
		elif argument.begins_with("--out="):
			out = argument.trim_prefix("--out=")
		elif argument.begins_with("--set="):
			var parts: PackedStringArray = argument.trim_prefix("--set=").split("=", true, 1)
			if parts.size() != 2 or not Content.set_raw(raw, parts[0], JSON.parse_string(parts[1])):
				printerr("Cannot apply ", argument)
				return 1
		else:
			print(HELP)
			return 0 if argument == "--help" else 1
	var content: Content = Content.build(raw)
	if not content.is_valid():
		printerr("\n".join(content.errors))
		return 1
	var towers: Array[String] = RuneMeasure.attackers(content).filter(func(tower: String) -> bool: return chosen in ["", tower])
	if towers.is_empty():
		printerr("Unknown tower ", chosen)
		return 1
	var measure := RuneMeasure.new(content, grade)
	measure.run(largest, towers)
	_print_table(content, measure, towers)
	if out != "":
		var file := FileAccess.open(out, FileAccess.WRITE)
		for key: String in measure.results:
			file.store_line(JSON.stringify(measure.results[key]))
	var problems: PackedStringArray = measure.problems()
	print("\n%d sets measured, %d problems" % [measure.results.size(), problems.size()])
	print("\n".join(problems))
	return 1 if not problems.is_empty() else 0


## Damage per second on a group.
func _print_table(content: Content, measure: RuneMeasure, towers: Array[String]) -> void:
	print("| Runes | " + " | ".join(towers) + " |\n|" + "---|".repeat(towers.size() + 1))
	for runes: Array in RuneMeasure.sets(content, 2):
		var cells: PackedStringArray = []
		for tower: String in towers:
			cells.append("%.0f" % (measure.results[RuneMeasure.key(tower, runes)]["scenes"]["group"]["damage"] / RuneMeasure.SECONDS))
		print("| %s | %s |" % ["+".join(runes) if not runes.is_empty() else "none", " | ".join(cells)])
