class_name StandIns
extends RefCounted
## Drawings and sounds of other towers, used by the new ones until ART delivers theirs:
## as soon as the real file exists it is the one that counts.

const SPRITES: Dictionary = {
	"spearman": "lookout", "archer": "lookout", "stone_idol": "menhir", "storm_totem": "sacred_oak",
	"heavy_gaze": "stone_idol", "extra_spark": "storm_totem",
}
## Two towers with the same drawing must not look the same: here one colour of the
## original becomes another.
const OWN_COLOURS: Array[String] = ["archer", "storm_totem"]
## Nodes of the tree that show the sign of a rune.
const NODES: Dictionary = {"node_wandering_rune": "raidho", "node_rich_prey": "uruz"}
const SOUNDS: Dictionary = {
	"fire_spearman": "fire_lookout", "fire_archer": "fire_lookout", "fire_stone_idol": "fire_lookout", "fire_storm_totem": "fire_lookout",
	"hit_spearman": "hit_lookout", "hit_archer": "hit_lookout", "hit_stone_idol": "hit_lookout", "hit_storm_totem": "hit_lookout",
	"kill_draugr": "kill_skiff",
}
## A drowned head with two pale eyes and an arm out of the water.
const DRAUGR: Array[String] = [
	"................",
	".....#####......",
	"....#ooooo#.....",
	"...#ooooooo#....",
	"...#oeeoeeo#.##.",
	"...#oeeoeeo##oo#",
	"...#ooooooo##oo#",
	"....#o###o#.#oo#",
	"....#ooooo###o#.",
	"..##ooooooooo#..",
	".#oooooooooo#...",
	"~~~~~~~~~~~~~~~~",
	".~~~~~~~~~~~~~~.",
]


## The path with the name of the substitute, or an empty string when there is none.
static func path_for(path: String, table: Dictionary) -> String:
	for id: String in table:
		if path.ends_with(id):
			return path.trim_suffix(id) + table[id]
	return ""


static func has_own_colours(path: String) -> bool:
	return OWN_COLOURS.any(func(id: String) -> bool: return path.ends_with(id))


## The red shield of the archer turns blue, the leaves of the totem turn violet.
static func recolour(image: Image, path: String) -> void:
	for y: int in image.get_height():
		for x: int in image.get_width():
			var pixel: Color = image.get_pixel(x, y)
			if path.ends_with("archer") and pixel.r - maxf(pixel.g, pixel.b) > 0.4:
				image.set_pixel(x, y, Color(pixel.b, pixel.g, pixel.r, pixel.a))
			elif path.ends_with("storm_totem") and pixel.g - maxf(pixel.r, pixel.b) > 0.05:
				image.set_pixel(x, y, Color(pixel.r, pixel.b, pixel.g, pixel.a))


## Strokes of the runes still to be drawn, in a square from (0, 0) to (1, 1).
const STROKES: Dictionary = {
	"raidho": [[Vector2(0.3, 0.9), Vector2(0.3, 0.1), Vector2(0.7, 0.3), Vector2(0.3, 0.5), Vector2(0.7, 0.9)]],
	"uruz": [[Vector2(0.3, 0.9), Vector2(0.3, 0.1), Vector2(0.7, 0.4), Vector2(0.7, 0.9)]],
}
const COLOURS: Dictionary = {"raidho": Palette.SNOW, "uruz": Palette.GOLD}
const FUSIONS: Dictionary = {"wild_hunt": ["raidho", "uruz"], "flock": ["raidho"], "long_wave": ["uruz"]}


## The book of the Encyclopedia, closed.
const BOOK: Array[String] = [
	"##################",
	"#ddrrrrrrrrrrrrrr#",
	"#ddrrrrrrrrrrrrrr#",
	"#ddrrrrrrrrrrrrrr#",
	"#ddrrrrrjjjrrrrrr#",
	"#ddrrrrrjjjrrrrrr#",
	"#ddrrrrrjjjrrrrrr#",
	"#ddrrrrrrrrrrrrrr#",
	"#ddrrrrrrrrrrrrrr#",
	"#ddrrrrrrrrrrrrrr#",
	"#dd###############",
	"#deeeeeeeeeeeeeee#",
	"#deeeeeeeeeeeeeee#",
	"##################",
]


## A plain picture of a missing drawing, null when there is none.
static func picture(path: String) -> Image:
	var rows: Array[String] = DRAUGR if path == "enemies/draugr" else BOOK
	if not path in ["enemies/draugr", "ui/book"]:
		return _glyph(path)
	var colours: Dictionary = {"r": Palette.RED, "d": Palette.WOOD_DARK, "j": Palette.GOLD, "#": Palette.INK, "o": Palette.TIDE, "e": Palette.SNOW, "~": Palette.FOAM, ".": Color.TRANSPARENT}
	var image := Image.create_empty(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
	for y: int in rows.size():
		for x: int in rows[y].length():
			image.set_pixel(x, y, colours[rows[y][x]])
	return image


static func _glyph(path: String) -> Image:
	var id: String = NODES.get(path.get_file(), path.get_file())
	var folder: String = path.get_base_dir()
	if not folder in ["runes", "runes_small", "runes_large", "bindrunes", "tree"] or not (STROKES.has(id) or FUSIONS.has(id)):
		return null
	var side: int = {"runes": 13, "runes_small": 9, "runes_large": 29, "bindrunes": 21, "tree": 17}[folder]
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
