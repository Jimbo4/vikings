extends SceneTree
## D-023: starts the game from its main scene and plays a whole match with touch
## events that go through the input system. It opens a window for about a minute.
##
##   godot --path game --max-fps 60 --resolution 432x936 --script res://tests/qa/real_launch.gd -- [PREFIX]
##
## With PREFIX it saves PREFIX_<step>.png. Useful sizes: 432x936, 450x800, 768x1024.
## Without --max-fps a covered window runs too fast and touches get lost.
## While the display sleeps a window never draws: --headless plays the same match, without
## pictures and so without PREFIX.
## Gold is set by hand, to reach every panel.
## The progress goes to a file of its own, never to the one of the player.

const CALM_SECONDS := 0.6
const SAVE := "user://real_launch.json"
const LEVEL := "fjord_01"

var _battle: Battle
var _prefix: String = ""
var _failures: int = 0
## Runes taken from the bag to the first tower, and those that they replaced.
var _inscribed: int = 0
var _replaced: int = 0


func _initialize() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		_prefix = OS.get_cmdline_user_args()[0]
	_run.call_deferred()


func _run() -> void:
	# The pointer of whoever is using the computer must not cross the window: moving it
	# between a press and its release cancels the touch.
	root.mouse_passthrough = true
	DirAccess.remove_absolute(SAVE)
	SaveGame.file = SAVE
	change_scene_to_file("res://src/app/main.tscn")
	await _frames(10)
	for node: Node in current_scene.find_children("*", "Control", true, false):
		if node is Battle:
			_battle = node
	if _battle == null:
		_check(false, "the main scene opens the battle")
	else:
		await _look("title")
		for page: String in ["ui.yggdrasil", "encyclopedia.title"]:
			await _visit(page)
		var levels: Button = _button_with_text(tr("ui.levels"))
		_check(levels != null, "the title leads to the levels")
		if levels != null:
			await _touch(levels.get_global_rect().get_center())
			await _calm()
			await _look("map")
			await _choose_level(Difficulty.EASY)
			_check(await _hear_story() > 0, "the story opens the level")
			_check(_battle.is_playable() and _battle.simulation.state.difficulty == Difficulty.EASY, "the map starts the easy level")
		await _look("start")
		await _build_and_buy()
		await _play_controls()
		await _play_waves()
		await _finish()
	print("%d failures" % _failures)
	DirAccess.remove_absolute(SAVE)
	quit(1 if _failures > 0 else 0)


## The arrows lead to the level, that shows its difficulties.
func _choose_level(difficulty: String) -> void:
	var screen: LevelsScreen = null
	for node: Node in current_scene.find_children("*", "Control", true, false):
		if node is LevelsScreen and node.is_visible_in_tree():
			screen = node
	_check(screen != null, "the choice of the level is on screen")
	if screen == null:
		return
	for i: int in 3:
		if screen.level == LEVEL:
			break
		var way: String = "next" if LEVEL > screen.level else "previous"
		for button: Button in _buttons():
			if button.name == way:
				await _touch(button.get_global_rect().get_center())
		await _calm()
	_check(screen.level == LEVEL, "the arrows lead to " + LEVEL)
	await _look("difficulties")
	await _press("level_" + difficulty)
	await _calm()


## Touches until the crew has said everything. Returns the number of sentences.
func _hear_story() -> int:
	var said: int = 0
	while _battle._panels.story.visible and said < 10:
		if said == 0:
			await _look("story")
		await _touch(_battle.size / 2.0)
		await _calm()
		said += 1
	return said


## A page of the menu, and back to the title (G-31).
func _visit(page: String) -> void:
	var button: Button = _button_with_text(tr(page))
	_check(button != null, "the title leads to " + page)
	if button == null:
		return
	await _touch(button.get_global_rect().get_center())
	await _calm()
	_check(_button_with_text(tr("ui.levels")) == null, page + " opens")
	await _look(page.get_slice(".", 1) if page.begins_with("ui.") else "encyclopedia")
	await _press("back")
	await _calm()
	_check(_button_with_text(tr("ui.levels")) != null, page + " goes back to the title")


func _build_and_buy() -> void:
	var state: SimState = _battle.simulation.state
	state.gold += 60
	await _frames(3)
	var goal: Vector2 = SimGrid.center(_free_cell())
	await _drag("spearman", goal, "dragging")
	_check(state.towers.size() == 1, "tower dragged to the field")
	await _press("undo")
	_check(state.towers.is_empty(), "tower taken back")
	await _drag("spearman", goal)
	_check(state.towers.size() == 1, "tower dragged again")
	var move: Dictionary = _raft_move()
	var card: String = "raft_" + state.rafts[0]
	# The first touch on the card chooses it, the next ones turn it.
	for i: int in move["rotation"] + 1 if move["rotation"] > 0 else 0:
		await _press(card)
	var middle := Vector2.ZERO
	var cells: Array[Vector2i] = SimCommands.raft_cells(state, 0, move["cell"], move["rotation"])
	for cell: Vector2i in cells:
		middle += SimGrid.center(cell) / cells.size()
	var gold: int = state.gold
	var cost: int = _battle.simulation.raft_cost(0)
	await _drag(card, middle, "raft")
	_check(state.rafts_bought == 1 and state.gold == gold - cost, "raft dragged and paid")
	_check(cells.all(func(cell: Vector2i) -> bool: return state.grid.has_raft(cell)), "raft turned %d times where it was meant" % move["rotation"])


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
	await _upgrade_to_the_top(state.towers[0])
	_battle.cancel()


## The card of a tower: every slot is there from the first grade, and an upgrade takes its
## exact price or nothing.
func _upgrade_to_the_top(tower: Tower) -> void:
	var state: SimState = _battle.simulation.state
	var slots: int = state.content.rules["rune_slots"]
	var grades: int = state.content.towers[tower.type]["grades"].size()
	while tower.grade < grades:
		var grade: int = tower.grade
		var cost: int = _battle.simulation.upgrade_cost(tower)
		state.gold = cost - 1
		await _frames(3)
		_check(_shown("slot_empty") == slots - tower.runes.size(), "grade %d: %d empty slots" % [grade, _shown("slot_empty")])
		await _press("up")
		_check(tower.grade == grade and state.gold == cost - 1, "grade %d: no upgrade without the last coin" % grade)
		state.gold = cost
		await _frames(3)
		await _look("tower%d" % grade)
		await _press("up")
		_check(tower.grade == grade + 1 and state.gold == 0, "grade %d: upgraded for %d coins" % [grade, cost])
	await _look("tower%d" % grades)
	_check(_find("up") == null, "no upgrade after grade %d" % grades)


## Icons with this symbol on screen.
func _shown(symbol: String) -> int:
	return _battle.find_children("*", "Control", true, false).filter(
			func(node: Node) -> bool: return node is Icon and node.symbol == symbol and node.is_visible_in_tree()).size()


func _play_waves() -> void:
	var state: SimState = _battle.simulation.state
	_fortify()
	Engine.time_scale = 6.0
	var limit: float = _battle.real_clock + 600.0
	while not state.is_over() and _battle.real_clock < limit:
		await _frames(2)
		if _open_window() != null:
			await _calm()
			await _look("discovery")
			await _touch(_buttons()[0].get_global_rect().get_center())
		elif state.phase == SimState.PHASE_INTERMISSION:
			_fortify()
			await _frames(3)
			await _use_runes()
			# A fusion may have opened its window, or the wait may be over.
			if _open_window() == null and state.phase == SimState.PHASE_INTERMISSION:
				await _press("play")
	Engine.time_scale = 1.0
	_check(state.is_over(), "the match ends")
	_check(_inscribed == state.content.rules["rune_slots"] and _replaced == 1, "runes dragged: %d in a free slot, %d in place of another" % [_inscribed, _replaced])
	var found: int = state.runes.size() + _inscribed + _replaced
	var planned: int = state.planned_runes.slice(0, state.waves_started).filter(func(rune: String) -> bool: return rune != "").size()
	_check(found == planned, "%d runes found, %d elites in %d waves" % [found, planned, state.waves_started])


## Every free place gets a tower and every tower its best grade, to see all the waves. Half
## of the places wait for the second type, because spears do not reach who flies.
func _fortify() -> void:
	var state: SimState = _battle.simulation.state
	state.gold = 5000
	for y: int in state.grid.height:
		for x: int in state.grid.width:
			var cell := Vector2i(x, y)
			if state.unlocked.size() == 1 and (x + y) % 2 == 1:
				continue
			_battle.simulation.apply({"type": "build", "tower": state.unlocked[(x + y) % state.unlocked.size()], "cell": cell})
			while _battle.simulation.apply({"type": "upgrade", "cell": cell}) == "":
				pass


## Drags runes from the bag to the first tower, until it is full and one is replaced.
func _use_runes() -> void:
	var state: SimState = _battle.simulation.state
	var tower: Tower = state.towers[0]
	for rune: String in state.runes.duplicate():
		if _replaced > 0 or _open_window() != null:
			return
		if tower.runes.has(rune):
			continue
		var before: Array = tower.runes.duplicate()
		var bag: int = state.runes.size()
		await _drag("runes/" + rune, tower.pos, "rune%d" % (_inscribed + 1))
		if before.size() < state.content.rules["rune_slots"]:
			_inscribed += 1
			_check(tower.runes.size() == before.size() + 1 and tower.runes[-1] == rune, "rune inscribed: %s" % [tower.runes])
		else:
			_check(tower.runes == before, "a full tower asks which rune to replace")
			await _look("replace")
			await _press("runes_large/" + before[0])
			_replaced += 1
			_check(tower.runes[0] == rune and state.runes.size() == bag - 1, "rune replaced: %s, in the bag %s" % [tower.runes, state.runes])
		_battle.cancel()
		await _frames(3)


func _finish() -> void:
	await create_timer(3.5).timeout
	await _look("end")
	var won: bool = _battle.simulation.is_won()
	var paid: int = SaveGame.open(SAVE).progress.rubies
	_check(paid > 0 or not won, "%d rubies saved" % paid)
	var leave: Button = _button_with_text(tr("ui.next" if won else "ui.map"))
	_check(leave != null, "the result leads to the map")
	if leave == null:
		return
	await _touch(leave.get_global_rect().get_center())
	await _calm()
	await _look("map_after")
	await _choose_level(Difficulty.MEDIUM if won else Difficulty.EASY)
	await _hear_story()
	_check(_battle.is_playable() and _battle.simulation.state.waves_started == 0, "new match from the map")


func _check(condition: bool, message: String) -> void:
	print("%s %s" % ["ok  " if condition else "FAIL", message])
	_failures += 0 if condition else 1


## Checks the buttons on screen and saves the picture.
func _look(step: String) -> void:
	for button: Button in _buttons():
		var rect: Rect2 = button.get_global_rect()
		if not Rect2(Vector2.ZERO, _battle.size).grow(0.5).encloses(rect):
			_check(false, "%s: button out of the screen at %s" % [step, rect])
		if minf(rect.size.x, rect.size.y) < UiKit.TOUCH:
			_check(false, "%s: button too small, %s" % [step, rect])
	if _prefix != "":
		await _frames(3)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s_%s.png" % [_prefix, step])


func _open_window() -> Modal:
	for node: Node in _battle.find_children("*", "Control", true, false):
		if node is Modal and node.is_visible_in_tree():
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
		if button.find_children("*", "", true, false).any(func(child: Node) -> bool: return child is Icon and child.symbol == mark):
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


## Drags a card of the panel with a finger, so that the piece, which stays above
## the finger, reaches a position in cells. The picture is taken before the release.
func _drag(mark: String, goal: Vector2, step: String = "") -> void:
	var card: Button = _find(mark)
	if card == null:
		_check(false, "card %s on screen" % mark)
		return
	var from: Vector2 = card.get_global_rect().get_center()
	var to: Vector2 = _battle.layout.to_canvas(goal) - FieldTouches.FINGER_OFFSET
	_send_touch(from, true)
	for i: int in 6:
		_send_drag(from.lerp(to, (i + 1) / 6.0))
		await _frames(1)
		if i == 0 and _battle.placement != null:
			# Tall rafts stay higher above the finger.
			to = _battle.layout.to_canvas(goal) - FieldTouches.finger_offset(_battle.placement)
	if step != "":
		await _look(step)
	_send_touch(to, false)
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
	var grid: SimGrid = _battle.simulation.state.grid
	for y: int in range(4, grid.height):
		for x: int in grid.width:
			var cell := Vector2i(x, y)
			if grid.is_buildable(cell) and not _battle.simulation.state.tower_at.has(cell):
				return cell
	return SimGrid.NO_CELL


func _raft_move() -> Dictionary:
	var grid: SimGrid = _battle.simulation.state.grid
	for y: int in range(3, grid.height):
		for x: int in grid.width:
			for rotation: int in 4:
				var move: Dictionary = {"type": "place_raft", "raft": 0, "cell": Vector2i(x, y), "rotation": rotation}
				if _battle.simulation.check(move) == "":
					return move
	return {}
