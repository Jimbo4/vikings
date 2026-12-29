extends TestCase
## Plays the real game screen with simulated touches.

const PHONE := Vector2i(216, 468)
const ROCK := Vector2i(4, 2)

var _screen: SubViewport
var _player: ScreenPlayer
var _battle: Battle


func _open(size: Vector2i = PHONE) -> void:
	_screen = SubViewport.new()
	_screen.size = size
	(Engine.get_main_loop() as SceneTree).root.add_child(_screen)
	_player = ScreenPlayer.new(_screen, content_with(), 1, TEST_LEVEL)
	_battle = _player.battle


func _close() -> void:
	_screen.free()


func _tap_cell(cell: Vector2i) -> void:
	_player.tap_cell(cell)


func _tap_button(mark: String) -> void:
	check(_player.tap_button(mark), "no visible button for " + mark)


func _play(seconds: float) -> void:
	_player.play(seconds)


func test_build_from_card_then_cell() -> void:
	_open()
	_tap_button("towers/lookout")
	_tap_cell(ROCK)
	check(_battle.simulation.state.towers.is_empty(), "nothing is built before the confirmation")
	_tap_button("confirm")
	equal(_battle.simulation.state.towers.size(), 1, "towers")
	equal(_battle.simulation.state.gold, 10, "gold")
	check(_battle.placement == null, "the placement ends")
	_close()


func test_build_from_cell_then_card_and_second_touch() -> void:
	_open()
	_tap_cell(ROCK)
	_tap_button("towers/lookout")
	equal(_battle.placement.cell, ROCK, "the marked cell is used")
	_tap_cell(ROCK)
	equal(_battle.simulation.state.towers.size(), 1, "a second touch confirms")
	_close()


func test_placement_snaps_and_cancels() -> void:
	_open()
	_tap_button("towers/lookout")
	_player.tap(_battle.layout.to_canvas(Vector2(5.2, 2.5)))
	equal(_battle.placement.cell, ROCK, "touching the water next to a rock")
	_tap_button("close")
	check(_battle.placement == null and _battle.simulation.state.gold == 15, "cancelling costs nothing")
	_close()


func test_upgrade_and_sell() -> void:
	_open()
	_battle.simulation.state.gold = 1000
	_battle.play({"type": "build", "tower": "catapult", "cell": ROCK})
	_tap_cell(ROCK)
	_tap_button("up")
	equal(_battle.simulation.state.towers[0].grade, 2, "grade")
	_tap_button(_battle.tr("ui.sell"))
	check(_battle.simulation.state.towers.is_empty(), "sold")
	check(_battle.selected == null, "nothing stays selected")
	_close()


func test_wave_pause_and_speed() -> void:
	_open()
	_battle.play({"type": "build", "tower": "lookout", "cell": ROCK})
	_battle.call_wave()
	_play(8.0)
	check(_battle.simulation.state.has_enemies(), "enemies arrive")
	_tap_button("pause")
	var tick: int = _battle.simulation.state.tick
	_play(1.0)
	equal(_battle.simulation.state.tick, tick, "paused")
	_tap_button("play")
	_tap_button("speed")
	_play(1.0)
	check(absi(_battle.simulation.state.tick - tick - 2 * SimState.TICK_RATE) <= 1, "double speed")
	_close()


func test_layout_fits_every_shape() -> void:
	for size: Vector2 in [Vector2(216, 384), Vector2(216, 468), Vector2(216, 500), Vector2(288, 384), Vector2(512, 384)]:
		for margins: Vector2 in [Vector2.ZERO, Vector2(31, 19)]:
			var layout := BattleLayout.new(size, margins.x, margins.y)
			check(layout.field.y >= 0.0 and layout.left >= 0.0, "%s: field inside" % size)
			check(layout.shore.size.y >= BattleLayout.SHORE_MIN, "%s: shore visible" % size)
			check(layout.panel.size.y >= BattleLayout.PANEL_HEIGHT, "%s: panel complete" % size)


func test_raft_bought_and_rotated() -> void:
	_open()
	_battle.simulation.state.rafts.assign(["single", "duo", "bend"])
	_player.tap(_battle._home.get_global_rect().position + Vector2(60, 14))
	check(_battle.placement != null and _battle.placement.is_raft(), "touching a raft starts the placement")
	_tap_cell(Vector2i(4, 4))
	check(_battle.placement.can_confirm(), "the raft fits: " + _battle.placement.error)
	var cells: Array = _battle.placement.cells
	_tap_button("rotate")
	check(_battle.placement.cells != cells, "it turns")
	_tap_button("confirm")
	equal(_battle.simulation.state.rafts_bought, 1, "rafts bought")
	equal(_battle.simulation.state.gold, 13, "gold")
	_close()


func test_countdown_waits_for_the_raft() -> void:
	_open()
	_battle.simulation.state.phase = SimState.PHASE_INTERMISSION
	_battle.simulation.state.intermission_ticks = 100
	_play(1.0)
	var left: int = _battle.simulation.state.intermission_ticks
	check(left < 100, "the countdown runs")
	_battle.begin_raft(0)
	_play(1.0)
	equal(_battle.simulation.state.intermission_ticks, left, "ticks left while placing a raft")
	_battle.cancel()
	_play(1.0)
	check(_battle.simulation.state.intermission_ticks < left, "then it goes on")
	_close()


func test_rune_choice_replacement_and_discovery() -> void:
	_open()
	var s: SimState = _battle.simulation.state
	s.offers.append(["kenaz", "isa"])
	_battle.open_runes()
	_play(0.5)
	var tick: int = s.tick
	_play(0.5)
	equal(s.tick, tick, "the battle waits for the choice")
	check(not _player.tap_button("towers/catapult"), "towers wait until a rune is chosen")
	_tap_button("runes_large/isa")
	_tap_button("runes_large/kenaz")
	equal(s.offers.size(), 1, "looking at a rune does not take it")
	_tap_button("towers/catapult")
	equal(s.inscriptions["catapult"], ["kenaz"], "runes of the catapult")
	check(_player.open_window() == null, "the window closes")
	s.runes.assign(["berkano"])
	s.inscriptions["catapult"].assign(["kenaz", "isa", "isa"])
	_battle.open_runes()
	_play(0.5)
	_tap_button("towers/catapult")
	_tap_button("runes_large/isa")
	equal(s.inscriptions["catapult"], ["kenaz", "berkano", "isa"], "the second rune is replaced")
	check(_player.open_window() is DiscoveryWindow, "new bindrunes are announced")
	_close()


func test_full_tower_keeps_the_offer_until_the_exchange() -> void:
	_open()
	var s: SimState = _battle.simulation.state
	s.offers.append(["isa", "hagalaz"])
	s.inscriptions["catapult"].assign(["kenaz", "isa", "berkano"])
	s.inscriptions["brazier"].assign(["isa", "isa"])
	_battle.open_runes()
	_play(0.5)
	_tap_button("runes_large/isa")
	_tap_button("towers/brazier")
	check(_player.has_text(tr("error.rune_at_max")), "a third copy is explained")
	_tap_button("towers/catapult")
	check(not _player.tap_button("runes_large/isa"), "a rune cannot replace itself")
	_tap_button("close")
	equal(s.offers.size(), 1, "the offer is still there")
	_tap_button("runes_large/hagalaz")
	_tap_button("towers/catapult")
	_tap_button("runes_large/isa")
	equal(s.inscriptions["catapult"], ["kenaz", "hagalaz", "berkano"], "exchange")
	check(s.offers.is_empty() and s.runes.is_empty(), "the offered rune has been used")
	_close()


func test_next_wave_does_not_cover_the_field_while_building() -> void:
	_open(Vector2i(216, 384))
	_battle.advance(0.0)
	check(_battle._hud._tab.visible, "shown at rest")
	_battle.begin_raft(0)
	_battle.advance(0.0)
	check(not _battle._hud._tab.visible, "hidden while placing")
	_battle.close_panel()
	_player.tap_cell(ROCK)
	check(not _battle._hud._tab.visible and _battle._notice.visible, "hidden after a touch on the field")
	_battle.begin_tower("lookout")
	_battle.advance(0.0)
	check(not _battle._notice.visible, "the advice goes away with the choice")
	_battle.close_panel()
	_battle.advance(0.0)
	check(_battle._hud._tab.visible, "back at rest")
	_close()


func test_windows_stay_inside_the_smallest_screen() -> void:
	_open(Vector2i(216, 384))
	var s: SimState = _battle.simulation.state
	s.offers.append(["kenaz", "isa"])
	for type: String in s.inscriptions:
		s.inscriptions[type].assign(["kenaz", "isa", "berkano"])
	_battle.open_runes()
	_play(0.5)
	for mark: String in ["runes_large/kenaz", "towers/catapult", ""]:
		var window: Rect2 = _player.open_window().body.get_global_rect()
		check(Rect2(Vector2.ZERO, _screen.size).encloses(window), "%s before %s" % [window, mark])
		if mark != "":
			_tap_button(mark)
	_close()


func test_closing_keeps_the_rune() -> void:
	_open()
	_battle.simulation.state.runes.append("isa")
	_battle.open_runes()
	_play(0.5)
	_tap_button("close")
	check(_player.open_window() == null, "closed")
	_tap_button("runes/isa")
	check(_player.open_window() is RuneWindow, "the rune in hand opens it again")
	_close()


func test_last_viking_has_the_last_word() -> void:
	equal(Shouts.line_key("viking_04", false), "viking.viking_04.farewell", "normal line")
	equal(Shouts.line_key("viking_04", true), "viking.last_farewell", "last viking")


func test_defeat_and_new_match() -> void:
	_open()
	_player.play_with(IdleBot.new(), 400.0)
	check(_battle.simulation.is_over() and not _battle.simulation.is_won(), "nobody defends the shore")
	check(_player.open_window() is EndWindow, "the result is shown")
	_play(0.5)
	_tap_button(_battle.tr("ui.play_again"))
	equal(_battle.simulation.state.vikings.size(), 10, "vikings of the new match")
	check(_player.open_window() == null, "the window closes")
	_close()


func test_full_match_through_the_screen() -> void:
	_open()
	var bot: Bot = load("res://tools/example_bot.gd").new()
	bot.start(_battle.simulation)
	_player.play_with(bot, 600.0)
	check(_battle.simulation.is_over(), "the match ends")
	equal(_battle.simulation.state.waves_started, 3, "waves")
	check(_player.open_window() is EndWindow, "the result is shown")
	_close()


func test_mountains_cover_each_cliff_once() -> void:
	var map: Array = content_with().levels[TEST_LEVEL]["map"]
	var is_cliff: Callable = func(cell: Vector2i) -> bool: return map[maxi(cell.y, 0)][clampi(cell.x, 0, SimGrid.WIDTH - 1)] == "X"
	var covered: Dictionary[Vector2i, bool] = {}
	for mountain: Mountains in Mountains.arrange(is_cliff):
		for cell: Vector2i in mountain.cells:
			check(is_cliff.call(cell) and not covered.has(cell), "cell %s" % cell)
			covered[cell] = true
	for y: int in SimGrid.HEIGHT:
		for x: int in SimGrid.WIDTH:
			equal(covered.has(Vector2i(x, y)), is_cliff.call(Vector2i(x, y)), "cell %d, %d" % [x, y])


## Calls every wave and builds nothing.
class IdleBot extends Bot:
	func act(simulation: Simulation) -> void:
		simulation.apply({"type": "start_wave"})


func _touch(pos: Vector2) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = pos
		event.global_position = pos
		_screen.push_input(event, true)


## The other tests open the battle alone: here touches cross the real main scene.
func test_touches_reach_the_field_in_the_main_scene() -> void:
	_screen = SubViewport.new()
	_screen.size = PHONE
	(Engine.get_main_loop() as SceneTree).root.add_child(_screen)
	var main: Node = load("res://src/app/main.tscn").instantiate()
	_screen.add_child(main)
	var battle: Battle = main.get_children().filter(func(child: Node) -> bool: return child is Battle)[0]
	battle.set_process(false)
	battle.advance(0.5)
	check(battle.is_stopped() and not battle._interface.visible, "the title screen waits")
	var field: Vector2 = battle.layout.to_canvas(SimGrid.center(ROCK))
	_touch(field)
	equal(battle._field.planning.marked_cell, SimGrid.NO_CELL, "the field cannot be used yet")
	_touch(battle.layout.panel.position + Vector2(BattleLayout.WIDTH, BattleLayout.PANEL_HEIGHT) / 2.0)
	battle.advance(0.0)
	check(not battle.is_stopped() and battle._interface.visible, "the match starts")
	battle.begin_tower("lookout")
	_touch(field)
	equal(battle.placement.cell, ROCK, "cell of the tower")
	_close()
