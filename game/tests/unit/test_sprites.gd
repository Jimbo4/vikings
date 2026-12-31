extends TestCase


func test_every_sheet_is_in_the_atlas_unchanged() -> void:
	var count: int = 0
	for folder: String in DirAccess.get_directories_at(SpriteSheet.FOLDER):
		if folder in SpriteAtlas.APART:
			continue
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


## Any tower of the hand can be on board, whatever the guardian and its direction.
func test_guardians_carry_the_tower_of_the_hand() -> void:
	var content: Content = Content.load_default()
	for type: String in content.towers:
		check(SpriteSheet.find("carried/" + type) != null, "carried/" + type)
	for level: String in content.levels:
		for wave: Dictionary in content.levels[level]["waves"]:
			if wave["guardian"].is_empty() or wave["guardian"]["boss"]:
				continue
			var id: String = wave["guardian"]["enemy"]
			var enemy := Enemy.new()
			enemy.type = id
			equal(EnemyPainter.sprite_of(enemy), "enemies/%s_back" % id, "first half")
			var back: SpriteSheet = SpriteSheet.find("enemies/%s_back" % id)
			var front: SpriteSheet = SpriteSheet.find("enemies/%s_front" % id)
			if back == null or front == null:
				continue
			equal([front.pivot, front.frame_size, front.animations], [back.pivot, back.frame_size, back.animations], id + ": the halves match")
			equal(back.mounts.size(), back._regions.size(), id + ": a mount for each frame")
			for frame: int in back.mounts.size():
				var right: Vector2 = EnemyPainter.mount_of(back, frame, false)
				equal(EnemyPainter.mount_of(back, frame, true), Vector2(-right.x, right.y), id + ": mirrored")
				check(Rect2(-back.pivot, back.frame_size).has_point(right), "%s: mount %s out of the frame" % [id, right])


## D-057: only the ship that comes as a boss is drawn in halves, around its banner.
func test_boss_ships_carry_the_banner() -> void:
	for id: String in ["fire_ship", "shield_ship", "flagship", "whale"]:
		var ship := Enemy.new()
		ship.type = id
		ship.vikings = 2
		if id != "flagship":
			equal(EnemyPainter.sprite_of(ship), "enemies/" + id, "a common one is whole")
		ship.become_boss()
		equal(EnemyPainter.sprite_of(ship), "enemies/%s_back" % id, "first half")
		var back: SpriteSheet = SpriteSheet.find("enemies/%s_back" % id)
		var front: SpriteSheet = SpriteSheet.find("enemies/%s_front" % id)
		if back == null or front == null:
			continue
		equal([front.pivot, front.frame_size, front.animations], [back.pivot, back.frame_size, back.animations], id + ": the halves match")
		equal(back.mounts.size(), back._regions.size(), id + ": a mount for each frame")
	var whale := Enemy.new()
	whale.type = "whale"
	whale.vikings = 3
	whale.under = true
	check(not EnemyPainter.is_banner_afloat(whale), "a common whale only leaves a shadow")
	whale.become_boss()
	check(EnemyPainter.is_banner_afloat(whale), "the banner tells where the boss is")
	whale.dive_down = 80
	whale.dive_spout = 20
	check(EnemyPainter.is_banner_afloat(whale), "until it is about to come up")
	whale.dive_ticks = 60
	check(not EnemyPainter.is_banner_afloat(whale), "then its spout does")


## There are no stand-ins any more: whatever is in the data must have its own drawing.
func test_everything_in_the_data_is_drawn() -> void:
	var content: Content = Content.load_default()
	var wanted: Array[String] = ["effects/sunk", "effects/rune_drop", "effects/rune_trail", "effects/rope"]
	for id: String in content.towers:
		wanted.append("towers/" + id)
	for id: String in ShotPainter.SHOT_BODIES.values():
		wanted.append("projectiles/" + id)
	for id: String in EnemyPainter.STATUSES:
		wanted.append("effects/status_" + id)
	for id: String in content.runes:
		wanted.append_array(["runes/" + id, "runes_small/" + id, "runes_large/" + id])
	for id: String in content.bindrunes:
		wanted.append("bindrunes/" + id)
	for id: String in content.enemies_in_play():
		var parts: Array = ["_head", "_body", "_tail"] if not content.enemies[id]["segments"].is_empty() else [""]
		if content.enemies[id]["kin"] != "" and SpriteSheet.find("enemies/" + id) == null:
			parts = ["_back", "_front"]
		for part: String in parts:
			wanted.append("enemies/" + id + part)
			var sheet: SpriteSheet = SpriteSheet.find("enemies/" + id + part)
			var needed: Array = ["water", "land", "water_rise", "land_rise"] if content.enemies[id]["grips"] else ["side", "down", "up"]
			check(sheet == null or sheet.animations.has_all(needed), id + ": every direction")
		if content.enemies[id]["grips"]:
			wanted.append("effects/%s_cut" % id)
		if not content.enemies[id]["limbs"].is_empty():
			wanted.append_array(["enemies/%s_under" % id, "effects/%s_sunk" % id, "ui/enemy_" + id])
	for path: String in wanted:
		check(SpriteSheet.find(path) != null, path)


func test_hits_are_seen_on_the_body_of_who_flies() -> void:
	var simulation: Simulation = Simulation.new(content_with(), TEST_LEVEL, 1)
	var motion := Motion.new()
	motion.show_match(simulation)
	var raven: Enemy = Laboratory.add_enemy(simulation, "hel_raven", Vector2(3.5, 4.5))
	var skiff: Enemy = Laboratory.add_enemy(simulation, "skiff", Vector2(5.5, 4.5))
	var lift := Vector2(0.0, Motion.FLYER_LIFT / BattleLayout.FIELD_CELL)
	var event: Dictionary = {"type": "lightning", "from": skiff.pos, "to": raven.pos}
	var seen: Dictionary = motion.raised(event)
	equal([seen["from"], seen["to"]], [skiff.pos, raven.pos - lift], "only the raven is in the air")
	equal(event["to"], raven.pos, "the event stays as it was")
	# In a real step the shots land exactly where the raven is.
	Laboratory.add_tower(simulation, "archer", Vector2i(3, 2))
	var raised: int = 0
	for i: int in 100:
		motion.remember()
		simulation.step()
		for hit: Dictionary in simulation.take_events():
			if hit["type"] == "impact" and hit["hits"] > 0:
				raised += 1
				check(motion.raised(hit)["pos"].y < hit["pos"].y, "impact at %s" % hit["pos"])
	check(raised > 0, "the archer strikes")


func test_only_boats_sink() -> void:
	var simulation: Simulation = Simulation.new(content_with(), TEST_LEVEL, 1)
	var cases: Dictionary = {"skiff": "sink", "eel": "splash", "sea_serpent": "splash", "hel_raven": "feathers", "wolf_cub": "splash"}
	for type: String in cases:
		var effects := EffectQueue.new()
		effects.add_for_event({"type": "enemy_killed", "enemy_type": type, "pos": Vector2.ONE}, 0.0, simulation)
		check(effects._items[0]["sheet"] == SpriteSheet.find("effects/" + cases[type]), type)
	var last := EffectQueue.new()
	last.add_for_event({"type": "enemy_killed", "enemy_type": "wolf_cub", "pos": Vector2.ONE, "howls": true}, 0.0, simulation)
	check(last._items.size() == 1 and last._items[0]["sheet"] == SpriteSheet.find("effects/wolf_cub_last"), "the last howl")


## D-050: an elite takes the colour of its rune, from the only list of them.
func test_every_rune_has_its_colour_and_every_enemy_a_shape() -> void:
	var content: Content = Content.load_default()
	var seen: Array[Color] = []
	for rune: String in content.runes:
		var colour: Color = RuneColours.of(rune)
		check(RuneColours._colours.has(rune) and not seen.has(colour), rune + ": a colour of its own")
		seen.append(colour)
	for enemy: String in content.enemies:
		for path: String in ["enemies/" + enemy, "enemies/%s_under" % enemy]:
			var sheet: SpriteSheet = SpriteSheet.find(path)
			if sheet == null:
				continue
			var shape: SpriteSheet = SpriteSheet.find_shape(path)
			equal([shape.frame_size, shape.pivot], [sheet.frame_size, sheet.pivot], path + ": same place")
			check(shape._image.get_used_rect().has_area(), path + ": something to colour")
			var filling: Image = SpriteSheet.find_filling(path)._image
			var original: Image = sheet._repainted(func(_image: Image) -> void: pass)._image
			var stained: int = 0
			for i: int in filling.get_width() * filling.get_height():
				@warning_ignore("integer_division")
				var at := Vector2i(i % filling.get_width(), i / filling.get_width())
				stained += int(filling.get_pixelv(at).a > 0.0 and original.get_pixelv(at).is_equal_approx(Palette.INK))
			equal(stained, 0, path + ": the outlines stay dark")


## The field can have pixels of its own size: every place stays where it was.
func test_field_keeps_its_places_at_any_scale() -> void:
	for size: Vector2 in [Vector2(270, 480), Vector2(270, 585), Vector2(360, 480)]:
		var layout := BattleLayout.new(size, Vector2i(11, 15))
		var field: BattleLayout = layout.for_field()
		equal([field.cell, field.size * BattleLayout.FIELD_SCALE], [BattleLayout.FIELD_CELL, size], "the whole screen")
		for cell: Vector2 in [Vector2.ZERO, Vector2(5.5, 3.25), Vector2(11, 15)]:
			check((field.to_canvas(cell) * BattleLayout.FIELD_SCALE).distance_to(layout.to_canvas(cell)) < 0.01, "%s at %s" % [cell, size])


## The same numbers as `_hash` in art/pix/gen/terrain.py: the scenes of ART show the
## same places as the game.
func test_chance_of_a_cell_is_that_of_the_scenes() -> void:
	var expected: Dictionary = {Vector3i(0, 0, 21): 0.1602804227732122, Vector3i(5, 7, 21): 0.39048904343508184, Vector3i(-1, 3, 31): 0.19739648303948343, Vector3i(10, 16, 31): 0.8948665633797646}
	for at: Vector3i in expected:
		check(is_equal_approx(CellNoise.at(Vector2i(at.x, at.y), at.z), expected[at]), "%s" % at)


func test_every_world_has_its_drawings() -> void:
	var content: Content = Content.load_default()
	for level: String in content.levels:
		var needed: Array[String] = ["sea", "deep", "coast", "cliff", "boulder", "drift", "shore"]
		needed.append("slab" if content.levels[level]["raft_waves"] > 0 else "raft")
		for bank: int in TerrainView.BANKS:
			needed.append("bank_%d" % (bank + 1))
		for block: Vector2i in Mountains.BLOCKS:
			needed.append("block_%dx%d" % [block.x, block.y])
		for sprite: String in needed:
			check(SpriteSheet.find("%s/%s" % [content.levels[level]["world"], sprite]) != null, "%s: %s" % [level, sprite])
