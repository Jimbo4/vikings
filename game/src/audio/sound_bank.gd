class_name SoundBank
extends RefCounted
## The sounds exported by ART and the limits that keep many towers from becoming
## noise. An id that is not in the index is silent on purpose.

const FOLDER := "res://assets/audio"
## Sounds that serve more than one tower or enemy. One with its own name comes first.
const SHARED: Dictionary = {
	"fire_spearman": "fire_lookout", "fire_archer": "fire_lookout", "fire_stone_idol": "fire_lookout", "fire_storm_totem": "fire_lookout",
	"hit_spearman": "hit_lookout", "hit_archer": "hit_lookout", "hit_stone_idol": "hit_lookout", "hit_storm_totem": "hit_lookout",
	"kill_draugr": "kill_skiff",
}

## Id -> {files, gap, voices}: variants to choose from, least seconds between two
## plays, most copies at the same time.
var sounds: Dictionary = {}
var errors: PackedStringArray = []

var _streams: Dictionary[String, AudioStream] = {}


static func load_default() -> SoundBank:
	var bank := SoundBank.new()
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "/sounds.json"))
	var spec: Dictionary = DataSchema.table(DataSchema.object({
		"files": DataSchema.list(DataSchema.text(), 1, 20),
		"gap": DataSchema.num(0.0, 60.0),
		"voices": DataSchema.integer(1, 16),
	}))
	var checked: Variant = DataSchema.check(raw, spec, "sounds", bank.errors)
	if bank.errors.is_empty():
		bank.sounds = checked
		for id: String in SHARED:
			if not bank.sounds.has(id) and bank.sounds.has(SHARED[id]):
				bank.sounds[id] = bank.sounds[SHARED[id]]
	for id: String in bank.sounds:
		for file: String in bank.sounds[id]["files"]:
			var path: String = FOLDER.path_join(file.get_file())
			if ResourceLoader.exists(path):
				bank._streams[file] = load(path)
			else:
				bank.errors.append("sounds.%s: missing file %s" % [id, file])
	return bank


func stream(file: String) -> AudioStream:
	return _streams.get(file)
