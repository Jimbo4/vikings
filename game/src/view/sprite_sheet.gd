class_name SpriteSheet
extends RefCounted
## A strip of frames exported by ART, described by the JSON next to it. Sizes and
## pivots always come from the JSON, so replaced art needs no code changes.

const FOLDER := "res://assets"

static var _cache: Dictionary[String, SpriteSheet] = {}

var texture: Texture2D
var frame_size: Vector2
var pivot: Vector2
var animations: Dictionary

var _visible: Dictionary[int, Rect2] = {}


## For example find("towers/lookout"). Null when ART has not delivered it yet.
static func find(path: String) -> SpriteSheet:
	if not _cache.has(path):
		_cache[path] = _load(path)
	return _cache[path]


static func _load(path: String) -> SpriteSheet:
	var base: String = "%s/%s" % [FOLDER, path]
	if not ResourceLoader.exists(base + ".png") or not FileAccess.file_exists(base + ".json"):
		return null
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(base + ".json"))
	if not data is Dictionary or not data.has_all(["frame", "pivot", "animations"]) or data["animations"].is_empty():
		push_error("%s.json: expected frame, pivot and animations" % base)
		return null
	var sheet := SpriteSheet.new()
	sheet.texture = load(base + ".png")
	sheet.frame_size = Vector2(data["frame"][0], data["frame"][1])
	sheet.pivot = Vector2(data["pivot"][0], data["pivot"][1])
	sheet.animations = data["animations"]
	return sheet


## The first animation found among the names, or the first of the sheet.
func pick(names: Array[String]) -> String:
	for animation: String in names:
		if animations.has(animation):
			return animation
	return animations.keys()[0]


func duration(animation: String) -> float:
	var data: Dictionary = animations[animation]
	return data["count"] / data["fps"] if data["fps"] > 0 else 0.0


## Frame shown after some seconds. `offset` shifts the start of the loop.
func frame_at(animation: String, seconds: float, offset: int = 0) -> int:
	var data: Dictionary = animations[animation]
	var step: int = floori(seconds * data["fps"]) + offset
	var count: int = int(data["count"])
	return int(data["from"]) + (posmod(step, count) if data["loop"] else clampi(step, 0, count - 1))


func region(frame: int) -> Rect2:
	return Rect2(Vector2(frame * frame_size.x, 0.0), frame_size)


## The part of a frame that is not transparent.
func visible_region(frame: int) -> Rect2:
	if not _visible.has(frame):
		var whole: Rect2 = region(frame)
		var image: Image = texture.get_image()
		if image != null and not image.is_empty():
			if image.is_compressed():
				image.decompress()
			var used: Rect2i = image.get_region(Rect2i(whole)).get_used_rect()
			if used.has_area():
				whole = Rect2(whole.position + Vector2(used.position), used.size)
		_visible[frame] = whole
	return _visible[frame]


## Draws a frame with its pivot on `pos`, mirrored or turned around the pivot.
func draw(canvas: CanvasItem, frame: int, pos: Vector2, flip: bool = false, angle: float = 0.0, modulate: Color = Color.WHITE) -> void:
	pos = pos.round()
	if angle != 0.0 or flip:
		canvas.draw_set_transform(pos, angle, Vector2(-1.0 if flip else 1.0, 1.0))
		canvas.draw_texture_rect_region(texture, Rect2(-pivot, frame_size), region(frame), modulate)
		canvas.draw_set_transform(Vector2.ZERO)
	else:
		canvas.draw_texture_rect_region(texture, Rect2(pos - pivot, frame_size), region(frame), modulate)
