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


## Ends the match in progress, without playing it.
func _finish(vikings: int) -> void:
	var s: SimState = _battle.simulation.state
	s.vikings.resize(vikings)
	s.waves_started = 7
	SimWaves._finish(s, SimState.PHASE_WON if vikings > 0 else SimState.PHASE_LOST)
	_battle._handle_events()
	_player.play(Battle.END_DELAY + 0.5)


func test_from_the_title_to_the_next_difficulty() -> void:
	_open()
	check(_battle._cover is TitleScreen, "the title comes first")
	check(not _player.tap_button(tr("ui.continue")), "nothing to continue")
	_tap(tr("ui.levels"))
	_tap("level_medium")
	check(_battle._cover is MapScreen, "medium is closed")
	check(_player.has_text(tr("ui.win_first").format({"difficulty": tr("difficulty.easy")})), "and says why")
	_tap("stops/fjord_02_closed")
	equal(_battle._cover.level, "fjord_01", "a closed stop cannot be chosen")
	_tap("level_easy")
	check(_battle._cover == null, "the match starts")
	equal(_battle.simulation.state.difficulty, Difficulty.EASY, "difficulty")
	_finish(10)
	check(_player.open_window() is EndWindow, "the result")
	_player.play(3.0)
	check(_player.has_text("4"), "four rubies in the end")
	_tap(tr("ui.next"))
	check(_battle._cover is MapScreen, "back to the map")
	_tap("stops/fjord_02")
	_tap("level_easy")
	# There are five towers for its four guardians.
	check(_battle._cover is HandScreen, "the hand")
	_tap(tr("ui.set_sail"))
	equal(_battle.simulation.state.level_id, "fjord_02", "the second level is open too")
	_finish(0)
	_tap(tr("ui.map"))
	_tap("stops/fjord_01")
	_tap("level_medium")
	equal(_battle.simulation.state.difficulty, Difficulty.MEDIUM, "and so is medium")
	_close()


func test_defeat_offers_another_try() -> void:
	_open()
	_tap(tr("ui.levels"))
	_tap("level_easy")
	var first: Simulation = _battle.simulation
	_finish(0)
	_tap(tr("ui.again"))
	check(_battle.simulation != first and _battle._cover == null, "a new match")
	equal(_battle.simulation.state.difficulty, Difficulty.EASY, "same difficulty")
	_finish(0)
	_tap(tr("ui.map"))
	check(_battle._cover is MapScreen, "the map")
	_close()


func test_match_left_in_pause_and_continued() -> void:
	DirAccess.remove_absolute(FILE)
	_open(SIZES[1], FILE)
	_tap(tr("ui.levels"))
	_tap("level_easy")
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


## U-02: everything can be touched, on every shape of screen.
func test_buttons_are_large_and_inside() -> void:
	for size: Vector2i in SIZES:
		_open(size)
		_check_buttons("title")
		_tap(tr("ui.levels"))
		_check_buttons("map")
		_tap("level_easy")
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


func test_yggdrasil_is_bought_and_given_back() -> void:
	for size: Vector2i in SIZES:
		_open(size)
		var tree: WorldTree = _grow(5, [])
		_tap(tr("ui.levels"))
		_tap(tr("ui.yggdrasil"))
		check(_battle._cover is TreeScreen, "the tree")
		_tap("tree/node_harpoon")
		check(_player.has_text(tr("ratatoskr.soon")), "still growing")
		_tap("tree/node_heritage")
		check(_player.has_text(tr("node.heritage.effect")) and tree.loadout.nodes.is_empty(), "the first touch explains")
		_tap("tree/node_heritage")
		equal(tree.loadout.nodes, {"heritage": 1} as Dictionary[String, int], "the second one buys")
		check(_player.has_text("1"), "one ruby left")
		_tap(tr("rune.kenaz.name"))
		equal(tree.loadout.first_rune, "isa", "the next rune")
		_tap("tree/node_war_horn")
		_tap("tree/node_war_horn")
		check(_player.has_text(tr("ratatoskr.poor")), "too poor")
		_tap(tr("ui.reassign"))
		check(tree.loadout.nodes.is_empty() and _player.has_text("5"), "all back")
		_tap("back")
		check(_battle._cover is MapScreen, "back to the map")
		_close()


func test_hand_is_chosen_by_dragging_or_with_two_touches() -> void:
	for size: Vector2i in SIZES:
		_open(size)
		var tree: WorldTree = _grow(8, ["sacred_oak", "war_horn"])
		_tap(tr("ui.levels"))
		_tap("level_easy")
		var hand: HandScreen = _battle._cover as HandScreen
		if hand == null:
			check(false, "the choice of the hand")
			_close()
			continue
		equal(hand.hand(), ["catapult", "stone_idol", "storm_totem", "eagle_peak"] as Array[String], "the usual ones")
		_player.drag(hand._place_of("war_horn") + HandScreen.BODY, hand._place_of("stone_idol"))
		_player.drag(hand._place_of("eagle_peak") + HandScreen.BODY, hand._place_of("catapult"))
		equal(hand.hand(), ["eagle_peak", "war_horn", "storm_totem", "catapult"] as Array[String], "dragged")
		_player.tap(hand._place_of("sacred_oak") + HandScreen.BODY)
		_player.tap(hand._place_of("storm_totem") + HandScreen.BODY)
		_player.tap(hand._place_of("spearman") + HandScreen.BODY)
		equal(hand.hand(), ["eagle_peak", "war_horn", "sacred_oak", "catapult"] as Array[String], "two touches")
		_tap(tr("ui.set_sail"))
		equal(_battle.simulation.state.hand, ["spearman", "archer", "eagle_peak", "war_horn", "sacred_oak", "catapult"] as Array[String], "in the match")
		equal(tree.loadout.hand.size(), 4, "remembered")
		_close()


func test_texts_of_the_tree_and_of_the_hand_fit() -> void:
	var content: Content = Content.load_default()
	for language: String in ["it", "en"]:
		TranslationServer.set_locale(language)
		for id: String in content.yggdrasil:
			var effect: int = UiKit.line_count(tr("node.%s.effect" % id), TreeScreen.TEXT.size.x)
			for said: String in ["node.%s.line" % id, "ratatoskr.poor", "ratatoskr.reset", "ratatoskr.soon"]:
				check(effect + UiKit.line_count(tr(said), TreeScreen.TEXT.size.x) <= 4, "%s: %s with %s" % [language, id, said])
		for type: String in content.towers:
			check(UiKit.line_count(tr("tower.%s.desc" % type), HandScreen.TEXT.size.x) <= 3, "%s: %s" % [language, type])
	TranslationServer.set_locale("it")


func test_next_difficulty_starts_right_after_a_victory() -> void:
	_open()
	_tap(tr("ui.levels"))
	_tap("level_easy")
	_battle.play({"type": "start_wave"})
	_finish(10)
	_player.play(3.5)
	_tap(tr("ui.next"))
	_player.play(0.4)
	_tap("level_medium")
	_player.play(0.1)
	check(_battle.is_playable() and _battle.simulation.state.waves_started == 0, "a new match")
	equal(_battle.simulation.state.difficulty, Difficulty.MEDIUM, "difficulty")
	_close()
