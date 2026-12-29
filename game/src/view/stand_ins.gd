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


## Strokes of the runes still to be drawn, in a square from (0, 0) to (1, 1).
const STROKES: Dictionary = {
	"raidho": [[Vector2(0.3, 0.9), Vector2(0.3, 0.1), Vector2(0.7, 0.3), Vector2(0.3, 0.5), Vector2(0.7, 0.9)]],
	"uruz": [[Vector2(0.3, 0.9), Vector2(0.3, 0.1), Vector2(0.7, 0.4), Vector2(0.7, 0.9)]],
}
const COLOURS: Dictionary = {"raidho": Palette.SNOW, "uruz": Palette.GOLD}
const FUSIONS: Dictionary = {"wild_hunt": ["raidho", "uruz"], "flock": ["raidho"], "long_wave": ["uruz"]}


## A plain picture of a missing rune or bindrune, null for anything else.
static func glyph(path: String) -> Image:
	var id: String = path.get_file()
	var folder: String = path.get_base_dir()
	if not folder in ["runes", "runes_small", "runes_large", "bindrunes"] or not (STROKES.has(id) or FUSIONS.has(id)):
		return null
	var side: int = {"runes": 13, "runes_small": 9, "runes_large": 29, "bindrunes": 21}[folder]
	var image := Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	image.fill_rect(Rect2i(1, 1, side - 2, side - 2), Palette.STONE_DARK if folder != "runes_small" else Palette.INK)
	var thick: int = maxi(roundi(side / 13.0), 1)
	for rune: String in FUSIONS.get(id, [id]):
		for stroke: Array in STROKES[rune]:
			for i: int in stroke.size() - 1:
				for step: int in side * 2:
					var at := Vector2i((stroke[i].lerp(stroke[i + 1], step / (side * 2.0)) * (side - thick)).round())
					image.fill_rect(Rect2i(at, Vector2i.ONE * thick), COLOURS[rune])
	return image
