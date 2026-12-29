extends SceneTree
## D-023: starts the game from its main scene and plays a whole match with touch
## events that go through the input system. It opens a window for about 30 s.
##
##   godot --path game --resolution 432x936 --script res://tests/qa/real_launch.gd -- [PREFIX]
##
## With PREFIX it saves PREFIX_<step>.png. Useful sizes: 432x936, 450x800, 768x1024.
## Gold and the third set of runes are set by hand, to reach every panel.

const CALM_SECONDS := 0.6
const SMALLEST_TARGET := 44.0
const PHONE_WIDTH := 360.0

var _battle: Battle
var _prefix: String = ""
var _failures: int = 0


func _initialize() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		_prefix = OS.get_cmdline_user_args()[0]
	_run.call_deferred()


func _run() -> void:
	change_scene_to_file("res://src/app/main.tscn")
	await _frames(10)
	for node: Node in current_scene.find_children("*", "Control", true, false):
		if node is Battle:
			_battle = node
	if _battle == null:
		_check(false, "the main scene opens the battle")
	else:
		await _look("title")
		var play: Button = _button_with_text(tr("ui.play"))
		_check(play != null, "the title offers to play")
		if play != null:
			await _touch(play.get_global_rect().get_center())
			await _calm()
		await _look("start")
		await _build_and_buy()
		await _play_controls()
		await _play_waves()
		await _finish()
	print("%d failures" % _failures)
	quit(1 if _failures > 0 else 0)


func _build_and_buy() -> void:
	var state: SimState = _battle.simulation.state
	await _press("lookout")
	await _touch_cell(_free_cell())
	await _look("placing")
	await _press("confirm")
	_check(state.towers.size() == 1, "tower first, then cell")
	state.gold += 200
	await _touch_cell(_free_cell())
	await _press("brazier")
	await _press("confirm")
	_check(state.towers.size() == 2, "cell first, then tower")
	var move: Dictionary = _raft_move()
	var card: Vector2 = _find("raft_" + state.rafts[0]).get_global_rect().get_center()
	var goal: Vector2 = _battle.layout.to_canvas(SimGrid.center(move["cell"]))
	_send_touch(card, true)
	for i: int in 6:
		_send_drag(card.lerp(goal, (i + 1) / 6.0))
		await _frames(1)
	_send_touch(goal, false)
	await _frames(3)
	_check(_battle.placement != null, "a dragged raft waits for the confirmation")
	for i: int in move["rotation"]:
		await _press("rotate")
	await _touch_cell(move["cell"])
	await _look("raft")
	var gold: int = state.gold
	var cost: int = _battle.simulation.raft_cost(0)
	if state.rafts_bought == 0:
		await _press("confirm")
		_check(state.gold == gold - cost, "raft paid")
	_check(state.rafts_bought == 1, "raft bought")


func _play_controls() -> void:
	var state: SimState = _battle.simulation.state
	await _press("play")
	_check(state.waves_started == 1, "wave called")
	await _press("speed")
	_check(_battle.speed == 2, "double speed")
	await _press("pause")
	var tick: int = state.tick
	await _frames(30)
	_check(_battle.paused and state.tick == tick, "pause stops the match")
	await _look("pause")
	await _press("play")
	await _touch_cell(state.towers[0].cell)
	_check(_battle.selected == state.towers[0], "tower selected")
	await _look("tower")
	state.gold += 5000
	await _frames(3)
	await _press("up")
	await _press("up")
	_check(state.towers[0].grade == 3, "tower upgraded twice")
	_battle.cancel()


func _play_waves() -> void:
	var state: SimState = _battle.simulation.state
	var types: Array = state.content.towers.keys()
	for y: int in SimGrid.HEIGHT:
		for x: int in SimGrid.WIDTH:
			_battle.simulation.apply({"type": "build", "tower": types[(x + y) % types.size()], "cell": Vector2i(x, y)})
	Engine.time_scale = 6.0
	var offers: int = 0
	var limit: float = _battle.real_clock + 600.0
	while not state.is_over() and _battle.real_clock < limit:
		await _frames(2)
		var window: Modal = _open_window()
		if window is RuneWindow:
			offers += 1
			await _take_rune(offers)
		elif window != null:
			await _calm()
			await _look("discovery")
			await _touch(_buttons()[0].get_global_rect().get_center())
		elif state.phase == SimState.PHASE_INTERMISSION:
			await _press("play")
	Engine.time_scale = 1.0
	_check(state.is_over(), "the match ends")
	_check(offers == state.level["rune_offers_after_waves"].size(), "%d rune offers" % offers)


## From the third offer on the tower is full, so a rune has to be replaced.
func _take_rune(number: int) -> void:
	var state: SimState = _battle.simulation.state
	var held: Array = state.inscriptions["lookout"]
	if number >= 3:
		held.assign(["kenaz", "berkano", "isa"])
		state.offers[0].assign(["thurisaz", "hagalaz"])
		_open_window().open_next()
	await _calm()
	await _look("offer%d" % number)
	var rune: String = state.offers[0][0]
	var before: int = held.size()
	await _press("runes_large/" + rune)
	await _look("rune%d" % number)
	await _press("lookout")
	if number >= 3:
		await _look("replace%d" % number)
		await _press("close")
		_check(state.offers[0].has(rune) and state.runes.is_empty(), "leaving the exchange keeps the offer")
		await _press("runes_large/" + rune)
		await _press("lookout")
		await _press("runes_large/kenaz")
		_check(held == [rune, "berkano", "isa"], "rune replaced: %s" % [held])
	else:
		_check(held.size() == before + 1 and held[-1] == rune, "rune inscribed: %s" % [held])


func _finish() -> void:
	await create_timer(3.5).timeout
	await _look("end")
	var old: Simulation = _battle.simulation
	await _touch(_buttons()[0].get_global_rect().get_center())
	await _frames(5)
	_check(_battle.simulation != old and _battle.simulation.state.waves_started == 0, "new match from the result")


func _check(condition: bool, message: String) -> void:
	print("%s %s" % ["ok  " if condition else "FAIL", message])
	_failures += 0 if condition else 1


## Checks the buttons on screen and saves the picture.
func _look(step: String) -> void:
	for button: Button in _buttons():
		var rect: Rect2 = button.get_global_rect()
		if not Rect2(Vector2.ZERO, _battle.size).grow(0.5).encloses(rect):
			_check(false, "%s: button out of the screen at %s" % [step, rect])
		if minf(rect.size.x, rect.size.y) * PHONE_WIDTH / BattleLayout.WIDTH < SMALLEST_TARGET - 1.0:
			_check(false, "%s: button too small, %s" % [step, rect])
	if _prefix != "":
		await _frames(3)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s_%s.png" % [_prefix, step])


func _open_window() -> Modal:
	for node: Node in _battle.find_children("*", "Control", true, false):
		if node is Modal and node.visible:
			return node
	return null


func _buttons() -> Array:
	var window: Modal = _open_window()
	return (window if window != null else _battle).find_children("*", "Button", true, false).filter(
			func(button: Button) -> bool: return button.is_visible_in_tree())


func _button_with_text(text: String) -> Button:
	for button: Button in _buttons():
		if button.text == text or button.get_children().any(func(child: Node) -> bool: return child is Label and child.text == text):
			return button
	return null


## Button of a tower type, or with that icon.
func _find(mark: String) -> Button:
	for button: Button in _buttons():
		if button is TowerColumn and button.type == mark:
			return button
		if button.get_children().any(func(child: Node) -> bool: return child is Icon and child.symbol == mark):
			return button
	return null


func _press(mark: String) -> void:
	var button: Button = _find(mark)
	if button == null:
		_check(false, "button %s on screen" % mark)
	else:
		await _touch(button.get_global_rect().get_center())


func _touch_cell(cell: Vector2i) -> void:
	await _touch(_battle.layout.to_canvas(SimGrid.center(cell)))


func _touch(pos: Vector2) -> void:
	_send_touch(pos, true)
	await _frames(2)
	_send_touch(pos, false)
	await _frames(3)


func _send_touch(pos: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.pressed = pressed
	event.position = root.get_final_transform() * pos
	Input.parse_input_event(event)


func _send_drag(pos: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.position = root.get_final_transform() * pos
	event.relative = Vector2.ONE
	Input.parse_input_event(event)


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


## Sheets ignore the touches of their first instants.
func _calm() -> void:
	var goal: float = _battle.real_clock + CALM_SECONDS
	while _battle.real_clock < goal:
		await process_frame


func _free_cell() -> Vector2i:
	for y: int in range(4, SimGrid.HEIGHT):
		for x: int in SimGrid.WIDTH:
			var cell := Vector2i(x, y)
			if _battle.simulation.state.grid.is_buildable(cell) and not _battle.simulation.state.tower_at.has(cell):
				return cell
	return SimGrid.NO_CELL


func _raft_move() -> Dictionary:
	for y: int in range(3, SimGrid.HEIGHT):
		for x: int in SimGrid.WIDTH:
			for rotation: int in 4:
				var move: Dictionary = {"type": "place_raft", "raft": 0, "cell": Vector2i(x, y), "rotation": rotation}
				if _battle.simulation.check(move) == "":
					return move
	return {}
