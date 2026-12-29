class_name Content
extends RefCounted
## Validated, read-only game content. Load it once and share it between matches.

const DATA_DIR := "res://data"
const FILES: Array[String] = [
	"rules", "towers", "enemies", "statuses", "zones", "reactions", "runes", "bindrunes", "rafts", "villagers",
]

var rules: Dictionary
var towers: Dictionary
var enemies: Dictionary
var statuses: Dictionary
var zones: Dictionary
var reactions: Dictionary
var runes: Dictionary
var bindrunes: Dictionary
var rafts: Dictionary
var villagers: Array
var levels: Dictionary

## Human readable problems. The content is usable only when this is empty.
var errors: PackedStringArray


static func load_default() -> Content:
	return load_dir(DATA_DIR)


static func load_dir(dir: String) -> Content:
	var read_errors: PackedStringArray = []
	var raw: Dictionary = read_raw(dir, read_errors)
	if read_errors.is_empty():
		return build(raw)
	var content := Content.new()
	content.errors = read_errors
	return content


## Parsed but unchecked JSON: file name -> value, with "levels" -> {id: value}.
static func read_raw(dir: String, read_errors: PackedStringArray) -> Dictionary:
	var raw: Dictionary = {"levels": {}}
	for file: String in FILES:
		raw[file] = _read_json("%s/%s.json" % [dir, file], read_errors)
	var names: PackedStringArray = DirAccess.get_files_at(dir + "/levels")
	names.sort()
	for file: String in names:
		if file.get_extension() == "json":
			raw["levels"][file.get_basename()] = _read_json("%s/levels/%s" % [dir, file], read_errors)
	return raw


static func build(raw: Dictionary) -> Content:
	var content := Content.new()
	var checked: Dictionary = {}
	var specs: Dictionary = ContentSpecs.all()
	for key: String in specs:
		checked[key] = DataSchema.check(raw.get(key), specs[key], key, content.errors)
	if content.errors.is_empty():
		for key: String in checked:
			content.set(key, checked[key])
		ContentChecks.run(content, content.errors)
	return content


func is_valid() -> bool:
	return errors.is_empty()


static func _read_json(path: String, read_errors: PackedStringArray) -> Variant:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		read_errors.append("%s: cannot open (%s)" % [path, error_string(FileAccess.get_open_error())])
		return null
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK:
		read_errors.append("%s:%d: invalid JSON, %s" % [path, json.get_error_line() + 1, json.get_error_message()])
		return null
	return json.data
