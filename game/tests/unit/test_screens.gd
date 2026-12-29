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
	_tap(tr("ui.play"))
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
	equal(_battle.simulation.state.level_id, "fjord_02", "the second level is open too")
	_finish(0)
	_tap(tr("ui.map"))
	_tap("stops/fjord_01")
	_tap("level_medium")
	equal(_battle.simulation.state.difficulty, Difficulty.MEDIUM, "and so is medium")
	_close()


func test_defeat_offers_another_try() -> void:
	_open()
	_tap(tr("ui.play"))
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
	_tap(tr("ui.play"))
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
		_tap(tr("ui.play"))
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
