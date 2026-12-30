class_name ScreenPlayer
extends RefCounted
## Plays the real game screen with simulated touches. Shared by tests and shoot.gd.

const FRAME := 1.0 / 30.0
const BOT_EVERY := 15

var battle: Battle
var _viewport: Viewport


## Opens the battle inside `viewport`, which must already be in the tree. Without
## content it opens the whole game, from its title, with the progress in `save_file`.
func _init(viewport: Viewport, content: Content = null, match_seed: int = 1, level: String = "fjord_01", save_file: String = "") -> void:
	_viewport = viewport
	if content == null:
		SaveGame.file = save_file
		var main: Main = load("res://src/app/main.tscn").instantiate()
		main.battle.set_process(false)
		viewport.add_child(main)
		battle = main.battle
		battle.advance(0.0)
		return
	battle = Battle.new()
	battle.set_process(false)
	viewport.add_child(battle)
	battle.start(content, level, match_seed)
	battle.advance(0.0)


func tap(pos: Vector2) -> void:
	press(pos, true)
	press(pos, false)
	battle.advance(0.0)


func tap_cell(cell: Vector2i) -> void:
	tap(battle.layout.to_canvas(SimGrid.center(cell)))


## Touches the first visible button with that icon, text or name, only in the window
## when one is open. False if there is none.
func tap_button(mark: String) -> bool:
	var window: Modal = open_window()
	var button: Button = _find_button(window if window != null else battle, mark)
	if button != null:
		tap(button.get_global_rect().get_center())
	return button != null


## Drags the card with that icon to a cell of the field. False if there is none.
func drag_card(mark: String, cell: Vector2i) -> bool:
	var card: Button = _find_button(battle, mark)
	if card != null:
		drag(card.get_global_rect().get_center(), battle.layout.to_canvas(SimGrid.center(cell)))
	return card != null


static func _find_button(parent: Node, mark: String) -> Button:
	for button: Button in _buttons(parent):
		if button.name == mark or button.find_children("*", "", true, false).any(func(child: Node) -> bool: return child is Icon and child.symbol == mark or child is Label and child.text == mark):
			return button
	return null


## Touches until the story of the level is over. Returns what has been said.
func hear_story() -> Array[String]:
	var said: Array[String] = []
	while battle._panels.story.visible:
		said.append(battle._panels.story.narrator)
		tap(battle.layout.panel.get_center())
	return said


func has_text(text: String) -> bool:
	return battle.find_children("*", "Label", true, false).any(func(label: Label) -> bool: return label.is_visible_in_tree() and label.text == text)


func press(pos: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	event.pressed = pressed
	event.position = pos
	event.global_position = pos
	_viewport.push_input(event, true)


func move(pos: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	event.position = pos
	event.global_position = pos
	_viewport.push_input(event, true)


func drag(from: Vector2, to: Vector2) -> void:
	hold(from, to)
	press(to, false)
	battle.advance(0.0)


## A drag before the release.
func hold(from: Vector2, to: Vector2) -> void:
	press(from, true)
	for i: int in 5:
		move(from.lerp(to, (i + 1) / 5.0))
	battle.advance(0.0)


func play(seconds: float) -> void:
	for i: int in ceili(seconds / FRAME):
		battle.advance(FRAME)


## Plays with a bot on the field and the first button of every window that opens.
## Stops at the result, or when `until` returns true.
func play_with(bot: Bot, seconds: float, until: Callable = Callable()) -> void:
	for i: int in ceili(seconds / FRAME):
		if until.is_valid() and until.call():
			return
		var window: Modal = open_window()
		if window is EndWindow:
			return
		if i % BOT_EVERY == 0:
			if window != null:
				tap(_buttons(window)[0].get_global_rect().get_center())
			elif bot != null and not battle.simulation.is_over():
				bot.act(battle.simulation)
		battle.advance(FRAME)


func open_window() -> Modal:
	for window: Node in battle.find_children("*", "Control", true, false):
		if window is Modal and window.is_visible_in_tree():
			return window
	return null


static func _buttons(parent: Node) -> Array:
	return parent.find_children("*", "Button", true, false).filter(func(button: Button) -> bool:
		return button.is_visible_in_tree() and not button.disabled)
