extends TestCase


func test_every_sheet_is_in_the_atlas_unchanged() -> void:
	var count: int = 0
	for folder: String in DirAccess.get_directories_at(SpriteSheet.FOLDER):
		for file: String in DirAccess.get_files_at(SpriteSheet.FOLDER.path_join(folder)):
			var path: String = folder.path_join(file.get_basename())
			if file.get_extension() != "json" or SpriteSheet.read(path).is_empty():
				continue
			var sheet: SpriteSheet = SpriteSheet.find(path)
			if sheet == null:
				check(false, path + " cannot be loaded")
				continue
			count += 1
			var strip: Image = load(SpriteSheet.FOLDER.path_join(path) + ".png").get_image()
			strip.convert(Image.FORMAT_RGBA8)
			for animation: String in sheet.animations:
				var data: Dictionary = sheet.animations[animation]
				for frame: int in range(data["from"], data["from"] + data["count"]):
					var expected: Image = strip.get_region(Rect2i(Vector2i(frame * int(sheet.frame_size.x), 0), Vector2i(sheet.frame_size)))
					var found: Image = SpriteSheet._atlas.image.get_region(Rect2i(sheet.region(frame)))
					check(expected.get_data() == found.get_data(), "%s, frame %d" % [path, frame])
	check(count > 100, "%d sheets" % count)
	for path: String in ["bindrunes/aurora", "runes_large/isa", "runes_small/isa", "ui/logo"]:
		check(SpriteSheet.find(path) != null, path)
	check(SpriteSheet.find("towers/missing") == null, "a missing sheet")
