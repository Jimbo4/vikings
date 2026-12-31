class_name Content
extends RefCounted
## Validated, read-only game content. Load it once and share it between matches.

const DATA_DIR := "res://data"
## What is still to come out, as path -> value (see `set_raw`): only for who asks for it.
const NEXT_FILE := "next"
const FILES: Array[String] = [
	"rules", "towers", "enemies", "statuses", "zones", "reactions", "runes", "bindrunes", "elites", "potions", "rafts", "vikings", "voyage", "yggdrasil", "shapes",
]

static var has_next: bool = OS.get_cmdline_user_args().has("--next")

var rules: Dictionary
var towers: Dictionary
var enemies: Dictionary
var statuses: Dictionary
var zones: Dictionary
var reactions: Dictionary
var runes: Dictionary
var bindrunes: Dictionary
## Rune -> what the enemy that carries it does.
var elites: Dictionary
var rafts: Dictionary
var potions: Dictionary
var vikings: Array
var levels: Dictionary
## Ids in the order of the map; a level that is not in `levels` is still to come.
var voyage: Array

## Nodes of the tree of permanent growth, the first one first.
var yggdrasil: Dictionary

## How hard the waves are, shared by the levels: see Difficulty.
var shapes: Dictionary

## "tower" or "rune" -> id -> node that gives it. The others are there from the start.
var _givers: Dictionary[String, Dictionary] = {"tower": {}, "rune": {}}
## Level id -> difficulty -> the level as it is played.
var _played: Dictionary[String, Dictionary] = {}

## Reactions by element, each with its "id": those that need an enemy status and
## those that need a kind of ground.
var status_reactions: Dictionary[String, Array] = {}
var ground_reactions: Dictionary[String, Array] = {}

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
	if not DirAccess.dir_exists_absolute(dir + "/levels"):
		read_errors.append("%s/levels: missing folder" % dir)
		return raw
	var names: PackedStringArray = DirAccess.get_files_at(dir + "/levels")
	names.sort()
	for file: String in names:
		if file.get_extension() == "json":
			raw["levels"][file.get_basename()] = _read_json("%s/levels/%s" % [dir, file], read_errors)
	if has_next:
		var changes: Variant = _read_json("%s/%s.json" % [dir, NEXT_FILE], read_errors)
		for path: String in changes if changes is Dictionary else {}:
			if not set_raw(raw, path, changes[path]):
				read_errors.append("%s.json: nothing at %s" % [NEXT_FILE, path])
	return raw


## Replaces a value of the raw data, with a path like "towers.spearman.grades.0.damage".
## Returns false when the path does not exist.
static func set_raw(raw: Dictionary, path: String, value: Variant) -> bool:
	var keys: PackedStringArray = path.split(".")
	var node: Variant = raw
	for i: int in keys.size():
		var key: Variant = keys[i]
		if node is Array and keys[i].is_valid_int() and int(keys[i]) >= 0 and int(keys[i]) < node.size():
			key = int(keys[i])
		elif not node is Dictionary or not node.has(key):
			return false
		if i == keys.size() - 1:
			node[key] = value
		else:
			node = node[key]
	return true


static func build(raw: Dictionary) -> Content:
	var content := Content.new()
	var checked: Dictionary = {}
	var specs: Dictionary = ContentSpecs.all()
	for key: String in specs:
		checked[key] = DataSchema.check(raw.get(key), specs[key], key, content.errors)
	if content.errors.is_empty():
		for key: String in checked:
			content.set(key, checked[key])
		for id: String in content.levels:
			content._played[id] = {}
			for difficulty: String in Difficulty.ALL:
				content._played[id][difficulty] = Difficulty.apply(content.levels[id], difficulty, content.shapes)
		for id: String in content.yggdrasil:
			var node: Dictionary = content.yggdrasil[id]
			if content._givers.has(node["effect"]):
				content._givers[node["effect"]][node[node["effect"]]] = id
		ContentChecks.run(content, content.errors)
		content._index_reactions()
	return content


func is_valid() -> bool:
	return errors.is_empty()


## The level as it is played at a difficulty.
func level(id: String, difficulty: String) -> Dictionary:
	return _played[id][difficulty]


## Node that gives a "tower" or a "rune"; empty when it is there from the start.
func node_of(kind: String, id: String) -> String:
	return _givers[kind].get(id, "")


## The towers without those that are still to come.
func towers_in_play() -> Array[String]:
	var result: Array[String] = []
	result.assign(towers.keys().filter(func(id: String) -> bool: return not towers[id]["coming"]))
	return result


## Every enemy that some match can meet. The others are still to come: no wave has them.
func enemies_in_play() -> Array[String]:
	var met: Dictionary[String, bool] = {}
	for id: String in levels:
		if not levels[id]["visitor"].is_empty():
			met[levels[id]["visitor"]["enemy"]] = true
		for difficulty: String in Difficulty.ALL:
			for wave: Dictionary in _played[id][difficulty]["waves"]:
				for group: Dictionary in wave["groups"] + ([wave["guardian"]] if not wave["guardian"].is_empty() else []):
					met[group["enemy"]] = true
	for id: String in met.keys():
		if not enemies[id]["limbs"].is_empty():
			met[enemies[id]["limbs"]["enemy"]] = true
	var result: Array[String] = []
	result.assign(enemies.keys().filter(func(id: String) -> bool: return met.has(id)))
	return result


func _index_reactions() -> void:
	for element: String in ContentSpecs.ELEMENTS:
		status_reactions[element] = []
		ground_reactions[element] = []
	for id: String in reactions:
		var reaction: Dictionary = reactions[id]
		reaction["id"] = id
		var index: Dictionary = ground_reactions if reaction["status"].is_empty() else status_reactions
		index[reaction["on"]].append(reaction)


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
