class_name SpriteSheet
extends RefCounted
## A strip of frames exported by ART, described by the JSON next to it. Sizes and
## pivots always come from the JSON, so replaced art needs no code changes.

const FOLDER := "res://assets"

static var _cache: Dictionary[String, SpriteSheet] = {}
static var _grey_cache: Dictionary[String, SpriteSheet] = {}
static var _shape_cache: Dictionary[String, SpriteSheet] = {}
static var _filling_cache: Dictionary[String, SpriteSheet] = {}
static var _atlas: SpriteAtlas

var texture: Texture2D
var frame_size: Vector2
var pivot: Vector2
var animations: Dictionary
## For each frame, from the pivot: where a carried tower stands on a guardian, where the
## smoke comes out of a volcano. INF on the frames without one.
var mounts: Array[Vector2] = []

## The same pixels of the texture, on this side.
var _image: Image
## Place of each frame in the texture.
var _regions: Array[Rect2] = []
var _visible: Dictionary[int, Rect2] = {}
var _heights: Dictionary[String, float] = {}


## For example find("towers/spearman"). Null when ART has not delivered it yet.
static func find(path: String) -> SpriteSheet:
	if not _cache.has(path):
		_cache[path] = _load(path)
	return _cache[path]


## The same sheet without colours. A tint alone would turn yellow into brown.
static func find_grey(path: String) -> SpriteSheet:
	if not _grey_cache.has(path):
		var sheet: SpriteSheet = find(path)
		_grey_cache[path] = sheet._to_grey() if sheet != null else null
	return _grey_cache[path]


## Only its shape, all white: drawn over a sprite it colours it, whatever its own colours.
static func find_shape(path: String) -> SpriteSheet:
	if not _shape_cache.has(path):
		var sheet: SpriteSheet = find(path)
		_shape_cache[path] = sheet._to_shape(true) if sheet != null else null
	return _shape_cache[path]


## The same without the ink: a colour over it leaves the outlines dark.
static func find_filling(path: String) -> SpriteSheet:
	if not _filling_cache.has(path):
		var sheet: SpriteSheet = find(path)
		_filling_cache[path] = sheet._to_shape(false) if sheet != null else null
	return _filling_cache[path]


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
	for mount: Variant in data.get("mounts", []):
		sheet.mounts.append(Vector2(mount[0], mount[1]) - sheet.pivot if mount != null else Vector2.INF)
	sheet._regions.assign(_atlas.frames_of(path))
	if sheet._regions.is_empty():
		push_error("%s.png cannot be read" % path)
		return null
	return sheet


func _to_grey() -> SpriteSheet:
	return _repainted(func(image: Image) -> void: image.adjust_bcs(1.0, 1.0, 0.0))


## Shadows, which are half transparent, are not part of the shape.
func _to_shape(has_ink: bool) -> SpriteSheet:
	return _repainted(func(image: Image) -> void:
		for y: int in image.get_height():
			for x: int in image.get_width():
				var pixel: Color = image.get_pixel(x, y)
				image.set_pixel(x, y, Color(1.0, 1.0, 1.0, float(pixel.a > 0.9 and (has_ink or not pixel.is_equal_approx(Palette.INK))))))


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


## The animation of a grade of a tower, or of the closest one before it.
func of_grade(animation: String, grade: int) -> String:
	while grade > 1 and not animations.has("%s_%d" % [animation, grade]):
		grade -= 1
	return "%s_%d" % [animation, grade]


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


## How far the picture rises over the pivot in any frame of an animation: what stands
## above it does not jump at every step.
func height(animation: String) -> float:
	if not _heights.has(animation):
		var data: Dictionary = animations[animation]
		var top: float = frame_size.y
		for i: int in int(data["count"]):
			top = minf(top, visible_region(int(data["from"]) + i).position.y)
		_heights[animation] = pivot.y - top
	return _heights[animation]


## Repeats a frame from one point to another, cutting the last one.
func draw_along(canvas: CanvasItem, frame: int, from: Vector2, to: Vector2) -> void:
	canvas.draw_set_transform(from, from.angle_to_point(to))
	var length: float = from.distance_to(to)
	var x: float = 0.0
	while x < length:
		var part := Rect2(region(frame).position, Vector2(minf(frame_size.x, length - x), frame_size.y))
		canvas.draw_texture_rect_region(texture, Rect2(Vector2(x, -pivot.y), part.size), part)
		x += part.size.x
	canvas.draw_set_transform(Vector2.ZERO)


## Draws a frame with its pivot on `pos`, mirrored or turned around the pivot.
func draw(canvas: CanvasItem, frame: int, pos: Vector2, flip: bool = false, angle: float = 0.0, modulate: Color = Color.WHITE) -> void:
	pos = pos.round()
	if angle != 0.0 or flip:
		canvas.draw_set_transform(pos, angle, Vector2(-1.0 if flip else 1.0, 1.0))
		canvas.draw_texture_rect_region(texture, Rect2(-pivot, frame_size), region(frame), modulate)
		canvas.draw_set_transform(Vector2.ZERO)
	else:
		canvas.draw_texture_rect_region(texture, Rect2(pos - pivot, frame_size), region(frame), modulate)
