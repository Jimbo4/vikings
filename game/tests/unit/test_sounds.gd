extends TestCase

const FOLDER := "user://test_settings.json"


func _player() -> SoundPlayer:
	return SoundPlayer.new(SoundBank.load_default())


func test_index_is_valid_and_names_match_the_content() -> void:
	var bank: SoundBank = SoundBank.load_default()
	equal(bank.errors, PackedStringArray(), "errors")
	var content: Content = content_with()
	for type: String in content.towers:
		if not content.towers[type]["attack"].is_empty():
			check(bank.sounds.has("fire_" + type) and bank.sounds.has("hit_" + type), "sounds of " + type)
	for type: String in content.enemies:
		var kin: String = content.enemies[type]["kin"]
		check(bank.sounds.has("kill_" + (kin if kin != "" else type)), "sound of " + type)


func test_gap_and_voices_are_respected() -> void:
	var player: SoundPlayer = _player()
	player.bank.sounds["fire_lookout"].merge({"gap": 0.1, "voices": 2}, true)
	var started: int = 0
	for i: int in 10:
		player.advance(10.0 + i * 0.001)
		started += 1 if player.play("fire_lookout") != "" else 0
	equal(started, 1, "sounds within the gap")
	player._ends["fire_lookout"] = [99.0, 99.0]
	player.advance(11.0)
	equal(player.play("fire_lookout"), "", "a third copy")
	player.advance(100.0)
	check(player.play("fire_lookout") != "", "copies that ended leave room")
	player.free()


func test_unknown_ids_and_the_switch_are_silent() -> void:
	var player: SoundPlayer = _player()
	equal(player.play("status_wet"), "", "missing from the index")
	player.play_later("viking_leap", 0.5)
	player.enabled = false
	equal(player.play("ui_tap"), "", "switched off")
	player.enabled = true
	player.advance(1.0)
	check(not player._last.has("viking_leap"), "switching off forgets what was waiting")
	player.free()


func test_events_have_their_sound() -> void:
	var lab: Simulation = Laboratory.create(content_with(), 1)
	var tower: Tower = Laboratory.add_tower(lab, "eagle_peak", Vector2i(4, 6))
	var expected: Dictionary = {
		"fire_eagle_peak": {"type": "shot_fired", "tower": tower.id},
		"hit_shard": {"type": "impact", "kind": "shard", "hits": 1},
		"hit_catapult": {"type": "impact", "kind": "catapult", "hits": 0},
		"kill_skiff": {"type": "enemy_killed", "enemy_type": "skiff", "part": ""},
		"kill_sea_serpent": {"type": "enemy_killed", "enemy_type": "sea_serpent", "part": "head"},
		"kill_sea_serpent_part": {"type": "enemy_killed", "enemy_type": "sea_serpent", "part": "tail"},
		"status_frozen": {"type": "status_applied", "status": "frozen"},
		"zone_burning": {"type": "zone_added", "kind": "burning"},
		"conduct": {"type": "reaction", "reaction": "conduct"},
		"shatter": {"type": "frozen_burst"},
		"raft_placed": {"type": "raft_placed"},
	}
	var bank: SoundBank = SoundBank.load_default()
	for id: String in expected:
		equal(EventSounds.id_for(expected[id], lab), id, "sound")
		check(bank.sounds.has(id), id + " is in the index")
	equal(EventSounds.id_for({"type": "impact", "kind": "shard", "hits": 0}, lab), "", "a stray shard")


func test_settings_survive_and_ignore_bad_files() -> void:
	DirAccess.remove_absolute(FOLDER)
	var settings: Settings = Settings.open(FOLDER)
	check(settings.is_on("sound"), "on by default")
	settings.toggle("sound")
	check(not Settings.open(FOLDER).is_on("sound"), "remembered")
	for text: String in ["", "[1]", "{\"sound\": 3, \"other\": true}", "{broken"]:
		var file := FileAccess.open(FOLDER, FileAccess.WRITE)
		file.store_string(text)
		file.close()
		var read: Settings = Settings.open(FOLDER)
		check(read.is_on("sound") and read.values.size() == Settings.DEFAULTS.size(), "bad file: " + text)
	DirAccess.remove_absolute(FOLDER)
