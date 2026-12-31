extends TestCase
## U-10: which music plays, and how it changes.


## The audio server of the tests is silent and does not keep time: here the time is given.
class Clocked extends MusicPlayer:
	var at: float = 0.0

	func _position() -> float:
		return at

	func go(seconds: float) -> void:
		for i: int in roundi(seconds * 20.0):
			at = fmod(at + 0.05, bar * 32.0)
			advance(0.05)


func _player() -> Clocked:
	var player := Clocked.new()
	player.is_allowed = true
	player.wanted = "menu"
	return player


func test_tracks_are_there_and_loop() -> void:
	var player := MusicPlayer.new()
	check(player.errors.is_empty(), str(player.errors))
	equal(player.tracks.keys(), ["battle", "boss", "menu", "preparation"], "tracks")
	for id: String in player.tracks:
		var stream: AudioStreamWAV = load(player.tracks[id])
		check(stream.loop_mode == AudioStreamWAV.LOOP_FORWARD, id + " loops")
		check(absf(stream.get_length() - player.bar * 32.0) < 0.05, "%s lasts %s" % [id, stream.get_length()])
	player.free()


func test_it_changes_at_the_end_of_the_bar() -> void:
	var player: Clocked = _player()
	player.go(0.5)
	equal(player.playing, "menu", "the first one starts at once")
	player.wanted = "battle"
	player.go(0.4)
	equal(player.playing, "menu", "it waits")
	player.go(0.3)
	equal([player.playing, player._shares[0] > 0.0, player._shares[1] > 0.0], ["battle", true, false], "a quick fade")
	player.wanted = "preparation"
	player.go(player.bar)
	equal(player.playing, "preparation", "another change")
	check(player._shares[1] > 0.0, "with a longer fade")
	player.go(0.5)
	equal(player._shares, [1.0, 0.0] as Array[float], "one is left")
	player.free()


func test_silence() -> void:
	var player: Clocked = _player()
	player.is_allowed = false
	player.go(1.0)
	equal(player.playing, "", "not before a touch")
	player.is_allowed = true
	player.is_away = true
	player.go(1.0)
	equal(player.playing, "", "nor in the background")
	player.is_away = false
	player.go(1.0)
	equal(player.playing, "menu", "then it plays")
	var loud: float = player._decks[0].volume_db
	player.is_ducked = true
	player.go(1.0)
	check(is_equal_approx(player._decks[0].volume_db, loud + MusicPlayer.DUCKED_DB), "lower in pause")
	player.level = 0
	player.go(0.1)
	equal(player.playing, "", "off")
	player.free()


func test_the_match_chooses_the_track() -> void:
	var screen := SubViewport.new()
	screen.size = Vector2i(270, 585)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	var player := ScreenPlayer.new(screen, null, 1, "", "")
	var battle: Battle = player.battle
	equal(battle._track(), "menu", "title")
	battle.uncover()
	equal(battle._track(), "preparation", "before the wave")
	battle.simulation.apply({"type": "start_wave"})
	equal(battle._track(), "battle", "during the wave")
	var boss: Enemy = Laboratory.add_enemy(battle.simulation, "shield_ship", SimGrid.center(battle.simulation.state.grid.entries[0]))
	boss.become_boss()
	player.play(0.1)
	equal(battle._track(), "boss", "with its bar")
	screen.free()
