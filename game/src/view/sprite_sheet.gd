class_name SpriteSheet
extends RefCounted
## A strip of frames exported by ART, described by the JSON next to it. Sizes and
## pivots always come from the JSON, so replaced art needs no code changes.

const FOLDER := "res://assets"

static var _cache: Dictionary[String, SpriteSheet] = {}
static var _grey_cache: Dictionary[String, SpriteSheet] = {}
static var _atlas: SpriteAtlas

var texture: Texture2D
var frame_size: Vector2
var pivot: Vector2
var animations: Dictionary
## Where a carried tower stands, from the pivot, for each frame. Only on guardians.
var mounts: Array[Vector2] = []

## The same pixels of the texture, on this side.
var _image: Image
## Place of each frame in the texture.
var _regions: Array[Rect2] = []
var _visible: Dictionary[int, Rect2] = {}


## For example find("towers/spearman"). Null when ART has not delivered it yet.
static func find(path: String) -> SpriteSheet:
	if not _cache.has(path):
		_cache[path] = _load(path)
		var other: String = StandIns.path_for(path, StandIns.SPRITES)
		if _cache[path] == null and other != "":
			_cache[path] = _load(other)
			if _cache[path] != null and StandIns.has_own_colours(path):
				_cache[path] = _cache[path]._repainted(StandIns.recolour.bind(path))
		if _cache[path] == null and StandIns.picture(path) != null:
			_cache[path] = _from_image(StandIns.picture(path))
	return _cache[path]


## The same sheet without colours. A tint alone would turn yellow into brown.
static func find_grey(path: String) -> SpriteSheet:
	if not _grey_cache.has(path):
		var sheet: SpriteSheet = find(path)
		_grey_cache[path] = sheet._to_grey() if sheet != null else null
	return _grey_cache[path]


## The description of a sheet, empty when it is missing or wrong.
static func read(path: String) -> Dictionary:
	var base: String = FOLDER.path_join(path)
	if not ResourceLoader.exists(base + ".png") or not FileAccess.file_exists(base + ".json"):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(base + ".json"))
	if not data is Dictionary or not data.has_all(["frame", "pivot", "animations"]) or data["animations"].is_empty():
		push_error("%s.json: expected frame, pivot and animations" % base)
		return {}
	return data


static func _load(path: String) -> SpriteSheet:
	var data: Dictionary = read(path)
	if data.is_empty():
		return null
	if _atlas == null:
		_atlas = SpriteAtlas.build()
	var sheet := SpriteSheet.new()
	sheet.texture = _atlas.texture
	sheet._image = _atlas.image
	sheet.frame_size = Vector2(data["frame"][0], data["frame"][1])
	sheet.pivot = Vector2(data["pivot"][0], data["pivot"][1])
	sheet.animations = data["animations"]
	for mount: Array in data.get("mounts", []):
		sheet.mounts.append(Vector2(mount[0], mount[1]) - sheet.pivot)
	sheet._regions.assign(_atlas.frames_of(path))
	if sheet._regions.is_empty():
		push_error("%s.png cannot be read" % path)
		return null
	return sheet


static func _from_image(image: Image) -> SpriteSheet:
	var sheet := SpriteSheet.new()
	sheet.texture = ImageTexture.create_from_image(image)
	sheet._image = image
	sheet.frame_size = image.get_size()
	sheet.pivot = (sheet.frame_size / 2.0).floor()
	sheet.animations = {"idle": {"from": 0, "count": 1, "fps": 0, "loop": false}}
	sheet._regions.append(Rect2(Vector2.ZERO, sheet.frame_size))
	return sheet


func _to_grey() -> SpriteSheet:
	return _repainted(func(image: Image) -> void: image.adjust_bcs(1.0, 1.0, 0.0))


## A copy in a strip of its own, changed by `paint`.
func _repainted(paint: Callable) -> SpriteSheet:
	var frame := Vector2i(frame_size)
	var image := Image.create_empty(frame.x * _regions.size(), frame.y, false, Image.FORMAT_RGBA8)
	var sheet := SpriteSheet.new()
	for i: int in _regions.size():
		var part: Image = _image.get_region(Rect2i(_regions[i]))
		part.convert(Image.FORMAT_RGBA8)
		image.blit_rect(part, Rect2i(Vector2i.ZERO, frame), Vector2i(frame.x * i, 0))
		sheet._regions.append(Rect2(Vector2(frame.x * i, 0.0), frame_size))
	paint.call(image)
	sheet.texture = ImageTexture.create_from_image(image)
	sheet._image = image
	sheet.mounts = mounts
	sheet.frame_size = frame_size
	sheet.pivot = pivot
	sheet.animations = animations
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
	return _regions[frame] if frame < _regions.size() else Rect2()


## The part of a frame that is not transparent, from the corner of the frame.
func visible_region(frame: int) -> Rect2:
	if not _visible.has(frame):
		var used: Rect2i = _image.get_region(Rect2i(region(frame))).get_used_rect()
		_visible[frame] = Rect2(used) if used.has_area() else Rect2(Vector2.ZERO, frame_size)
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
