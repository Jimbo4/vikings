class_name SpriteAtlas
extends RefCounted
## All the sprites of ART in one texture, put together at the first use. The
## renderer draws in one go whatever shares a texture: hundreds of shots and
## enemies cost as much as a few.

const WIDTH := 1024
## Pictures as large as the screen stay out.
const APART: Array[String] = ["views"]
## Empty pixels between frames, so that turned sprites do not show their neighbours.
const GAP := 1

var texture: Texture2D
## Kept to look at single pixels without asking the graphics card.
var image: Image

## Sheet path -> place of each frame.
var _frames: Dictionary[String, Array] = {}


static func build() -> SpriteAtlas:
	var atlas := SpriteAtlas.new()
	var images: Dictionary[String, Image] = {}
	# One entry for each frame: [sheet path, index, place in its strip].
	var waiting: Array[Array] = []
	for folder: String in DirAccess.get_directories_at(SpriteSheet.FOLDER):
		if folder in APART:
			continue
		for file: String in DirAccess.get_files_at(SpriteSheet.FOLDER.path_join(folder)):
			if file.get_extension() == "json":
				atlas._cut(folder.path_join(file.get_basename()), images, waiting)
	# Rows of frames of about the same height leave little empty space.
	waiting.sort_custom(func(a: Array, b: Array) -> bool:
		return a[2].size.y > b[2].size.y if a[2].size.y != b[2].size.y else str(a) < str(b))
	var places: Array[Vector2i] = []
	var corner := Vector2i.ZERO
	var row: int = 0
	for frame: Array in waiting:
		var size: Vector2i = frame[2].size
		if corner.x + size.x > WIDTH:
			corner = Vector2i(0, corner.y + row + GAP)
			row = 0
		places.append(corner)
		corner.x += size.x + GAP
		row = maxi(row, size.y)
	if waiting.is_empty():
		return atlas
	atlas.image = Image.create_empty(WIDTH, corner.y + row, false, Image.FORMAT_RGBA8)
	for i: int in waiting.size():
		var path: String = waiting[i][0]
		var source: Rect2i = waiting[i][2]
		atlas.image.blit_rect(images[path], source, places[i])
		atlas._frames[path][waiting[i][1]] = Rect2(places[i], source.size)
	atlas.texture = ImageTexture.create_from_image(atlas.image)
	return atlas


## Empty when the sheet does not exist or cannot be read.
func frames_of(path: String) -> Array:
	return _frames.get(path, [])


func _cut(path: String, images: Dictionary[String, Image], waiting: Array[Array]) -> void:
	var data: Dictionary = SpriteSheet.read(path)
	if data.is_empty():
		return
	var strip: Image = load(SpriteSheet.FOLDER.path_join(path) + ".png").get_image()
	var size := Vector2i(data["frame"][0], data["frame"][1])
	if strip == null or strip.is_empty() or size.x <= 0 or size.y <= 0 or size.x > WIDTH:
		return
	if strip.is_compressed():
		strip.decompress()
	strip.convert(Image.FORMAT_RGBA8)
	images[path] = strip
	@warning_ignore("integer_division")
	var count: int = strip.get_width() / size.x
	_frames[path] = []
	_frames[path].resize(count)
	for i: int in count:
		waiting.append([path, i, Rect2i(Vector2i(i * size.x, 0), size)])
