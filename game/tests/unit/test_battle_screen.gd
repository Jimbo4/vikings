extends TestCase
## Plays the real game screen with simulated touches.

const PHONE := Vector2i(216, 468)
const ROCK := Vector2i(4, 2)

var _screen: SubViewport
var _battle: Battle


func _open(size: Vector2i = PHONE) -> void:
	_screen = SubViewport.new()
	_screen.size = size
	(Engine.get_main_loop() as SceneTree).root.add_child(_screen)
	_battle = Battle.new()
	_battle.set_process(false)
	_screen.add_child(_battle)
	_battle.start(content_with(), "fjord_01", 1)
	_battle.advance(0.0)


func _close() -> void:
	_screen.free()


func _tap(pos: Vector2) -> void:
	for pressed: bool in [true, false]:
		_button(pos, pressed)
	_battle.advance(0.0)


func _button(pos: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	event.pressed = pressed
	event.position = pos
	event.global_position = pos
	_screen.push_input(event, true)


func _tap_cell(cell: Vector2i) -> void:
	_tap(_battle.layout.to_canvas(SimGrid.center(cell)))


## Touches the visible button found by its icon or by a part of its text.
func _tap_button(mark: String) -> void:
	for node: Node in _battle.find_children("*", "Button", true, false):
		var button: Button = node
		var matches: bool = button.text.contains(mark)
		for child: Node in button.get_children():
			matches = matches or (child is Icon and child.symbol == mark)
		if matches and button.is_visible_in_tree():
			_tap(button.get_global_rect().get_center())
			return
	check(false, "no visible button for " + mark)


func _play(seconds: float) -> void:
	for i: int in ceili(seconds * 30.0):
		_battle.advance(1.0 / 30.0)


func test_build_from_card_then_cell() -> void:
	_open()
	_tap_button("towers/lookout")
	_tap_cell(ROCK)
	check(_battle.simulation.state.towers.is_empty(), "nothing is built before the confirmation")
	_tap_button("confirm")
	equal(_battle.simulation.state.towers.size(), 1, "towers")
	equal(_battle.simulation.state.gold, 100, "gold")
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
	_tap(_battle.layout.to_canvas(Vector2(5.2, 2.5)))
	equal(_battle.placement.cell, ROCK, "touching the water next to a rock")
	_tap_button("close")
	check(_battle.placement == null and _battle.simulation.state.gold == 150, "cancelling costs nothing")
	_close()


func test_upgrade_and_sell() -> void:
	_open()
	_battle.simulation.state.gold = 1000
	_battle.play({"type": "build", "tower": "catapult", "cell": ROCK})
	_tap_cell(ROCK)
	_tap_button(_battle.tr("ui.upgrade"))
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
	_tap_button("x1")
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
