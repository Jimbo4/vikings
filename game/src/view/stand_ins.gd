class_name StandIns
extends RefCounted
## Drawings and sounds of other towers, used by the new ones until ART delivers theirs:
## as soon as the real file exists it is the one that counts.

const SPRITES: Dictionary = {"spearman": "lookout", "archer": "lookout", "stone_idol": "menhir", "storm_totem": "sacred_oak"}
const SOUNDS: Dictionary = {"spearman": "lookout", "archer": "lookout", "stone_idol": "lookout", "storm_totem": "lookout"}


## The path with the name of the substitute, or an empty string when there is none.
static func path_for(path: String, table: Dictionary) -> String:
	for id: String in table:
		if path.ends_with(id):
			return path.trim_suffix(id) + table[id]
	return ""
