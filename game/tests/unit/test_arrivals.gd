extends TestCase
## D-034: the enemy stays until the last viking lands, then it blows up, then the beam.
## D-035: hits that the armour stops are told apart.

var _screen: SubViewport
var _player: ScreenPlayer
var _battle: Battle


func _open() -> void:
	_screen = SubViewport.new()
	_screen.size = Vector2i(270, 585)
	(Engine.get_main_loop() as SceneTree).root.add_child(_screen)
	_player = ScreenPlayer.new(_screen, content_with(), 1, TEST_LEVEL)
	_battle = _player.battle
	_battle.simulation.state.phase = SimState.PHASE_SPAWNING


## Puts an enemy one step from the shore and plays until it is gone for the simulation.
func _arrive(type: String, changes: Dictionary = {}) -> Enemy:
	var enemy: Enemy = Laboratory.add_enemy(_battle.simulation, type, Vector2(4.5, 10.5), changes)
	while _battle.simulation.state.enemies.has(enemy):
		_battle.advance(ScreenPlayer.FRAME)
	return enemy


## Seconds of the match, which last longer than real ones.
func _play(seconds: float) -> void:
	_player.play(seconds / _battle.simulation.state.content.rules["pace"])


func _shown() -> Array[Enemy]:
	return _battle._field.actors.arrivals.enemies(_battle._clock)


func test_enemy_waits_for_the_last_landing() -> void:
	for speed: int in [1, 2]:
		_open()
		_battle.speed = speed
		var ship: Enemy = _arrive("shield_ship")
		equal(_battle.simulation.state.vikings.size(), 8, "the simulation does not wait")
		equal(_shown(), [ship] as Array[Enemy], "in sight on arrival")
		_play((Arrivals.JUMP_SECONDS + Arrivals.LEAP_GAP / 2.0) / speed)
		equal(_shown(), [ship] as Array[Enemy], "one has landed, the other is in the air")
		var vikings: Array[Dictionary] = _battle._field.shore.arrivals.vikings(_battle._clock)
		check(vikings[0]["progress"] == 1.0 and vikings[1]["progress"] < 1.0, "one after the other")
		check(vikings[0]["beam"] < 0.0, "no beam before the explosion")
		_play(Arrivals.LEAP_GAP / speed)
		equal(_shown().size(), 0, "gone with the explosion")
		check(_battle._field.actors.effects._items.size() > 0, "an explosion")
		_play((Arrivals.BEAM_DELAY + Arrivals.BEAM_SECONDS) / speed)
		check(not _battle.voices.arrivals.is_going_on(), "then it is over")
		_close()


func test_pause_stops_the_jump() -> void:
	_open()
	var skiff: Enemy = _arrive("skiff")
	_play(Arrivals.JUMP_SECONDS / 2.0)
	_battle.toggle_pause()
	_player.play(5.0)
	equal(_shown(), [skiff] as Array[Enemy], "still there in pause")
	_battle.toggle_pause()
	_play(Arrivals.JUMP_SECONDS / 2.0 + 0.1)
	equal(_shown().size(), 0, "gone after the landing")
	_close()


func test_whole_serpent_waits() -> void:
	_open()
	var head: Enemy = _arrive("sea_serpent")
	equal(_battle.simulation.state.vikings.size(), 8, "at most two vikings")
	equal(_shown().size(), 5, "all of its pieces")
	check(_shown().has(head), "head too")
	_close()


func test_news_wait_for_the_explosion() -> void:
	_open()
	_battle.start(content_with(), "fjord_01", 1)
	_battle.simulation.state.phase = SimState.PHASE_SPAWNING
	var s: SimState = _battle.simulation.state
	s.vikings.resize(1)
	s.waves_started = 11
	_arrive("skiff")
	check(_battle.simulation.is_over() and _battle.awards.size() == 1, "the match is over and paid")
	equal(_battle._ended_at, INF, "the result waits")
	_play(Arrivals.JUMP_SECONDS + 0.1)
	check(_battle._ended_at < INF, "until the explosion")
	_player.play(Battle.END_DELAY + 0.1)
	check(_player.open_window() is EndWindow, "then it comes")
	_battle.start(content_with(), "fjord_01", 1)
	_battle.simulation.state.phase = SimState.PHASE_SPAWNING
	_arrive("smuggler")
	var type: String = _battle.simulation.state.hand[1]
	_battle.simulation.state.unlocked.append(type)
	_battle.simulation.state.emit("tower_unlocked", {"tower_type": type, "pos": Vector2(4, 11)})
	_battle._handle_events()
	_battle.advance(0.0)
	check(ScreenPlayer._find_button(_battle, "towers/" + type) == null, "unknown during the jumps")
	_player.play(4.5)
	check(ScreenPlayer._find_button(_battle, "towers/" + type) != null, "then open")
	_close()


func test_armour_stops_light_hits() -> void:
	for case: Array in [["spearman", "shield_ship", true], ["spearman", "skiff", false], ["catapult", "shield_ship", false]]:
		var lab: Simulation = Laboratory.create(content_with(), 1)
		Laboratory.add_tower(lab, case[0], Vector2i(4, 6), [], 1)
		Laboratory.add_enemy(lab, case[1], Vector2(4.5, 5.0), {"speed": 0.0, "hp": 1000.0})
		var feel := ImpactFeel.new()
		var was_lit := false
		var events: Array = []
		for i: int in 100:
			feel.advance(i / 20.0)
			lab.step()
			for event: Dictionary in lab.take_events():
				feel.show_event(event, lab)
				was_lit = was_lit or event["type"] == "damage" and feel.is_lit(event["enemy"])
				events.append(event)
		equal(was_lit, not case[2], "%s lights up %s" % [case[0], case[1]])
		var hits: Array = events.filter(func(event: Dictionary) -> bool: return event["type"] == "impact" and event["hits"] > 0)
		check(not hits.is_empty() and hits.all(func(event: Dictionary) -> bool: return event["stopped"] == case[2]), "%s on %s" % [case[0], case[1]])


func test_spark_has_no_colour() -> void:
	var image: Image = SpriteSheet.find_grey("effects/hit").texture.get_image()
	var seen: int = 0
	for y: int in image.get_height():
		for x: int in image.get_width():
			var color: Color = image.get_pixel(x, y)
			seen += 1 if color.a > 0.0 else 0
			check(color.a == 0.0 or color.s < 0.02, "grey at %d, %d" % [x, y])
	check(seen > 20, "%d pixels to see" % seen)


func _close() -> void:
	_screen.free()
