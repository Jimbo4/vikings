extends TestCase
## Title, map, result and the way between them, in the real game.

const SIZES: Array[Vector2i] = [Vector2i(270, 480), Vector2i(270, 585), Vector2i(360, 480)]
const FILE := "user://test_screens.json"

var _screen: SubViewport
var _player: ScreenPlayer
var _battle: Battle


func _open(size: Vector2i = SIZES[1], file: String = "") -> void:
	_screen = SubViewport.new()
	_screen.size = size
	(Engine.get_main_loop() as SceneTree).root.add_child(_screen)
	_player = ScreenPlayer.new(_screen, null, 1, "", file)
	_battle = _player.battle


func _close() -> void:
	_screen.free()


func _tap(mark: String) -> void:
	check(_player.tap_button(mark), "no visible button for " + mark)


## Chooses a difficulty, then listens to the story.
func _begin(mark: String) -> void:
	_tap(mark)
	_player.hear_story()


## Drags the pages sideways, from the middle of the screen.
func _swipe(distance: float) -> void:
	var middle: Vector2 = Vector2(_screen.size) / 2.0
	_player.drag(middle, middle + Vector2(distance, 0.0))
	_player.play(0.5)


## Ends the match in progress, without playing it.
func _finish(vikings: int) -> void:
	var s: SimState = _battle.simulation.state
	s.vikings.resize(vikings)
	s.waves_started = 11
	SimWaves._finish(s, SimState.PHASE_WON if vikings > 0 else SimState.PHASE_LOST)
	_battle._handle_events()
	_player.play(Battle.END_DELAY + 0.5)


func test_from_the_title_to_the_next_difficulty() -> void:
	_open()
	check(_battle._cover is TitleScreen, "the title comes first")
	_player.play(0.1)
	check(_battle._field.actors.entries.is_empty() and not _battle._field.actors.signs.shows_openings, "no signs behind the logo")
	check(not _player.tap_button(tr("ui.continue")), "nothing to continue")
	_tap(tr("ui.levels"))
	_tap("level_medium")
	check(_battle._cover is LevelsScreen, "medium is closed")
	check(_player.has_text(tr("ui.win_first").format({"difficulty": tr("difficulty.easy")})), "and says why")
	_swipe(-90.0)
	equal(_battle._cover.level, "fjord_02", "the next one")
	check(not _player.tap_button("level_easy"), "it is closed")
	_swipe(90.0)
	_tap("level_easy")
	check(_battle._cover == null, "the match starts")
	check(_player.has_text(tr("viking.viking_09.name")) and _player.has_text(tr("story.fjord_01.1")), "somebody tells the story")
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = _battle.layout.panel.get_center()
	_screen.push_input(press)
	check(_player.has_text(tr("story.fjord_01.1")), "it goes on when the finger is lifted")
	press = press.duplicate()
	press.pressed = false
	press.position = Vector2(-1, -1)
	_screen.push_input(press)
	_battle.tell_story()
	equal(_player.hear_story(), ["viking_09", "viking_09", "viking_09"] as Array[String], "in three sentences")
	check(_battle.explained == null and _battle.placement == null, "touches do nothing else")
	equal(_battle.simulation.state.difficulty, Difficulty.EASY, "difficulty")
	_finish(10)
	check(_player.open_window() is EndWindow, "the result")
	_player.play(3.0)
	check(_player.has_text("4"), "four rubies in the end")
	_tap(tr("ui.next"))
	check(_battle._cover is LevelsScreen, "back to the levels")
	_swipe(-90.0)
	_begin("level_easy")
	equal(_battle.simulation.state.level_id, "fjord_02", "the second level is open too")
	_finish(0)
	_tap(tr("ui.map"))
	_swipe(90.0)
	_begin("level_medium")
	equal(_battle.simulation.state.difficulty, Difficulty.MEDIUM, "and so is medium")
	_close()


## A swipe that starts on a button turns the page and presses nothing.
func test_swipe_over_a_difficulty() -> void:
	_open()
	_tap(tr("ui.levels"))
	_player.play(0.1)
	var easy: Vector2 = ScreenPlayer._find_button(_battle, "level_easy").get_global_rect().get_center()
	_player.drag(easy, easy + Vector2(12, 0))
	_player.play(0.3)
	check(_battle._cover is LevelsScreen and _battle._cover.level == "fjord_01", "a short one goes back")
	_player.drag(easy + Vector2(60, 0), easy)
	_player.play(0.5)
	equal(_battle._cover.level, "fjord_02", "a long one goes on")
	_close()


func test_arrows_turn_the_pages() -> void:
	_open()
	_tap(tr("ui.levels"))
	for step: Array in [["previous", "fjord_01"], ["next", "fjord_02"], ["next", "fjord_03"], ["next", "fjord_03"], ["previous", "fjord_02"]]:
		_player.tap_button(step[0])
		_player.play(0.5)
		equal(_battle._cover.level, step[1], "after " + step[0])
		var dots: Array = _battle._cover._dots.map(func(dot: Icon) -> bool: return dot.animation == "current")
		equal([dots.count(true), dots.find(true)], [1, _battle._cover._content.voyage.find(step[1])], "the dot of this level")
	_close()


func test_defeat_offers_another_try() -> void:
	_open()
	_tap(tr("ui.levels"))
	_begin("level_easy")
	var first: Simulation = _battle.simulation
	_finish(0)
	_tap(tr("ui.again"))
	check(_battle.simulation != first and _battle._cover == null, "a new match")
	check(not _battle._panels.story.visible, "the story has already been told")
	equal(_battle.simulation.state.difficulty, Difficulty.EASY, "same difficulty")
	_finish(0)
	_tap(tr("ui.map"))
	check(_battle._cover is LevelsScreen, "the levels")
	_close()


func test_match_left_in_pause_and_continued() -> void:
	DirAccess.remove_absolute(FILE)
	_open(SIZES[1], FILE)
	_tap(tr("ui.levels"))
	_begin("level_easy")
	_battle.call_wave()
	_player.play(5.0)
	_tap("pause")
	_tap("back")
	check(_battle._cover is TitleScreen, "back to the title")
	var hash_before: int = _battle.simulation.state_hash()
	_close()
	_open(SIZES[1], FILE)
	_tap(tr("ui.continue"))
	equal(_battle.simulation.state_hash(), hash_before, "the same match after closing the game")
	check(_battle.paused and _battle._cover == null, "it waits in pause")
	_close()
	DirAccess.remove_absolute(FILE)


## After an update the match left in pause may be impossible to play again.
func test_a_match_that_cannot_go_on_is_explained() -> void:
	for size: Vector2i in SIZES:
		DirAccess.remove_absolute(FILE)
		var save := SaveGame.open(FILE)
		save.keep_match(Simulation.new(Content.load_default(), "fjord_01", 1))
		save.match_data["hash"] = "0"
		save.write()
		_open(size, FILE)
		_tap(tr("ui.continue"))
		_player.play(0.2)
		check(_battle._cover is TitleScreen and _player.has_text(tr("story.match_lost")), "%s: the crew says why" % size)
		equal(_battle._field.shore.talking, "viking_09", "and somebody is speaking")
		var bubble: SpeechBubble = _battle._cover.find_children("*", "SpeechBubble", true, false)[0]
		check(_battle.voices.bounds().encloses(bubble.get_rect()), "%s: inside the screen, %s" % [size, bubble.get_rect()])
		check(not _player.tap_button(tr("ui.continue")), "nothing to continue any more")
		_tap(tr("ui.levels"))
		_player.play(0.1)
		check(_battle._cover is LevelsScreen and _battle._field.shore.talking == "", "then the levels as always")
		_close()
	DirAccess.remove_absolute(FILE)


## U-02: everything can be touched, on every shape of screen.
func test_buttons_are_large_and_inside() -> void:
	for size: Vector2i in SIZES:
		_open(size)
		_check_buttons("title")
		_tap(tr("ui.levels"))
		_check_buttons("levels")
		_begin("level_easy")
		_check_buttons("match")
		_tap("pause")
		_check_buttons("pause")
		_tap("play")
		_finish(10)
		_check_buttons("result")
		_close()


func _check_buttons(step: String) -> void:
	_battle.advance(0.0)
	var screen := Rect2(Vector2.ZERO, _screen.size)
	for button: Button in _battle.find_children("*", "Button", true, false):
		if not button.is_visible_in_tree():
			continue
		var rect: Rect2 = button.get_global_rect()
		check(screen.encloses(rect), "%s at %s: outside %s" % [step, _screen.size, rect])
		check(minf(rect.size.x, rect.size.y) >= UiKit.TOUCH, "%s at %s: small %s" % [step, _screen.size, rect])


## Rubies and nodes, without playing for them.
func _grow(rubies: int, nodes: Array[String]) -> WorldTree:
	_battle.save.progress.rubies = rubies
	for id: String in nodes:
		check(_battle.save.tree.buy(Content.load_default(), id), "cannot buy " + id)
	return _battle.save.tree


func test_yggdrasil_grows_from_one_point() -> void:
	for size: Vector2i in SIZES:
		_open(size)
		var tree: WorldTree = _grow(14, [])
		_tap(tr("ui.yggdrasil"))
		check(_battle._cover is TreeScreen, "the tree")
		check(not _player.tap_button("tree/node_laguz"), "only one point")
		check(_player.has_text(tr("ui.touch_a_node")) and not _player.tap_button("buy"), "nothing is chosen")
		_tap("tree/node_nest_egg")
		_tap("tree/node_nest_egg")
		check(_player.has_text(tr("node.nest_egg.effect")) and tree.loadout.nodes.is_empty(), "touches only explain")
		_tap("buy")
		check(tree.loadout.nodes.has("nest_egg") and _player.has_text(tr("ui.touch_a_node")), "bought, and nothing is chosen again")
		check(not _player.tap_button("buy"), "no second purchase in the same place")
		check(not _player.tap_button("tree/node_laguz"), "the lines are still running")
		_player.play(TreeScreen.REVEAL_SECONDS + 0.1)
		check(not _player.tap_button("tree/node_harpoon"), "after the war horn")
		_check_buttons("tree")
		for id: String in ["laguz", "heritage"]:
			_tap("tree/node_" + id)
			_check_buttons("tree")
			_tap("buy")
			_player.play(TreeScreen.REVEAL_SECONDS + 0.1)
		equal(tree.loadout.nodes, {"nest_egg": 1, "laguz": 1, "heritage": 1} as Dictionary[String, int], "one at a time")
		_tap("tree/node_heritage")
		_tap(tr("rune.kenaz.name"))
		equal(tree.loadout.first_rune, "isa", "the next rune")
		_tap("tree/node_war_horn")
		_tap("buy")
		_tap("tree/node_sacred_oak")
		_tap("buy")
		check(_player.has_text(tr("ratatoskr.poor")) and not tree.loadout.nodes.has("sacred_oak"), "too poor")
		_tap("back")
		check(_battle._cover is TitleScreen, "back to the title")
		_close()


func test_texts_of_the_tree_fit() -> void:
	var content: Content = Content.load_default()
	for language: String in ["it", "en"]:
		TranslationServer.set_locale(language)
		for id: String in content.yggdrasil:
			var effect: int = UiKit.line_count(tr("node.%s.effect" % id), TreeScreen.TEXT.size.x)
			for said: String in ["node.%s.line" % id, "ratatoskr.poor"]:
				check(effect + UiKit.line_count(tr(said), TreeScreen.TEXT.size.x) <= 3, "%s: %s with %s" % [language, id, said])
	TranslationServer.set_locale("it")


func test_next_difficulty_starts_right_after_a_victory() -> void:
	_open()
	_tap(tr("ui.levels"))
	_begin("level_easy")
	_battle.play({"type": "start_wave"})
	_finish(10)
	_player.play(3.5)
	_tap(tr("ui.next"))
	_player.play(0.4)
	_begin("level_medium")
	_player.play(0.1)
	check(_battle.is_playable() and _battle.simulation.state.waves_started == 0, "a new match")
	equal(_battle.simulation.state.difficulty, Difficulty.MEDIUM, "difficulty")
	_close()
