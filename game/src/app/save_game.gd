class_name SaveGame
extends RefCounted
## Everything the game remembers, in one file on the device: progress, settings and
## the match in progress. The content is wrapped with a version and a checksum. A file
## that cannot be trusted is set aside and the game starts from zero.

const VERSION := 1
## Raised when the nodes of the tree change. The trees of the season before go on, see
## WorldTree.renew; of older ones all the rubies spent come back.
const TREE_SEASON := 5
const MAX_BYTES := 4 * 1024 * 1024

## Where the player's file is. Empty for tests and tools, which leave no trace.
static var file := "user://save.json"

var progress := Progress.new()
var settings := Settings.new()
var tree := WorldTree.new(progress)
var seen := Seen.new()
var lessons := Lessons.new()
## See SavedMatch. Empty when there is none.
var match_data: Dictionary = {}
## The last file could not be read: a copy is next to it.
var was_damaged := false

var _path: String = ""


static func open(path: String = file) -> SaveGame:
	var save := SaveGame.new()
	save._path = path
	if path == "" or not FileAccess.file_exists(path):
		return save
	var data: Variant = _read(path)
	if not data is Dictionary:
		save.was_damaged = true
		DirAccess.rename_absolute(path, damaged_copy(path))
		return save
	save.progress = Progress.from_data(data.get("progress"))
	save.settings = Settings.from_data(data.get("settings"))
	save.tree = WorldTree.new(save.progress, Loadout.from_data(data.get("tree")))
	save.seen = Seen.from_data(data.get("seen"))
	save.lessons = Lessons.from_data(data.get("lessons"))
	# The value can be of any type: the file is not trusted.
	var season: Variant = data.get("tree_season")
	if season is float and WorldTree.OLD_COSTS.has(season):
		save.tree.renew(int(season))
	elif not is_same(season, float(TREE_SEASON)):
		save.tree.reset()
	if data.get("match") is Dictionary:
		save.match_data = data["match"]
	return save


static func damaged_copy(path: String) -> String:
	return path.get_basename() + "_damaged.json"


## Remembers the match as it is now, to continue it after closing the game.
func keep_match(simulation: Simulation) -> void:
	match_data = SavedMatch.pack(simulation)
	write()


## Pays the finished match, which can no longer be continued. See Progress.finish.
func finish_match(simulation: Simulation) -> Array[Dictionary]:
	var awards: Array[Dictionary] = progress.finish(simulation)
	lessons.finish(simulation)
	match_data = {}
	write()
	return awards


## The saved match ready to be played, or null. One that cannot be played is forgotten.
func open_match(content: Content) -> Simulation:
	if match_data.is_empty():
		return null
	var simulation: Simulation = SavedMatch.restore(content, match_data)
	if simulation == null:
		match_data = {}
		write()
	return simulation


## The new file takes the place of the old one only when it is complete.
func write() -> void:
	if _path == "":
		return
	var text: String = JSON.stringify({"progress": progress.to_data(), "settings": settings.values, "tree": tree.loadout.to_data(), "tree_season": TREE_SEASON, "seen": seen.to_data(), "lessons": lessons.to_data(), "match": match_data})
	var draft: String = _path + ".tmp"
	var output := FileAccess.open(draft, FileAccess.WRITE)
	if output == null:
		push_warning("%s: %s" % [draft, error_string(FileAccess.get_open_error())])
		return
	output.store_string(JSON.stringify({"version": VERSION, "checksum": text.sha256_text(), "data": text}))
	var error: Error = output.get_error()
	output.close()
	if error == OK:
		error = DirAccess.rename_absolute(draft, _path)
	if error != OK:
		push_warning("%s: %s" % [_path, error_string(error)])


## The content of the file, or null if anything is wrong.
static func _read(path: String) -> Variant:
	var input := FileAccess.open(path, FileAccess.READ)
	if input == null or input.get_length() > MAX_BYTES:
		return null
	var outer: Variant = _parse(input.get_buffer(input.get_length()).get_string_from_utf8())
	if not outer is Dictionary or not outer.get("data") is String:
		return null
	if outer.get("version") != float(VERSION) or outer.get("checksum") != outer["data"].sha256_text():
		return null
	return _parse(outer["data"])


static func _parse(text: String) -> Variant:
	var json := JSON.new()
	return json.data if json.parse(text) == OK else null
