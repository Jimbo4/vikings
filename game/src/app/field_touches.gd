class_name FieldTouches
extends Node
## Touches of the player: dragging towers and rafts from the panel to the field,
## and choosing a tower already built.

## A finger hides what is under it: the piece stays two cells above. A mouse does not.
const FINGER_OFFSET := Vector2(0.0, -2.0 * BattleLayout.CELL)
const DRAG_START := 5.0

var _battle: Battle
var _press_pos := Vector2.INF
## Pressed in the panel and not moved yet: it can still be a simple touch.
var _held: Placement


func _init(battle: Battle) -> void:
	_battle = battle


## Called by the cards of the panel when they are pressed.
func hold(piece: Placement) -> void:
	_held = piece


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _battle.placement != null:
		_battle.cancel()


## Touches on the field that no button used.
func _unhandled_input(event: InputEvent) -> void:
	if not _battle.is_playable():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_press(event.position)


## Dragging starts on a card, so it is followed before the buttons see it.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		if _held != null and event.position.distance_to(_press_pos) >= DRAG_START:
			_battle.pick_up(_held)
			_held = null
		if _battle.placement != null:
			_drag(event.position, event.device == InputEvent.DEVICE_ID_EMULATION)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press_pos = event.position
		elif _battle.placement != null:
			if event.canceled:
				_battle.cancel()
			else:
				_battle.drop()
		elif _held != null and not event.canceled:
			_battle.touch_card(_held)
		_held = null


func _drag(pos: Vector2, by_finger: bool) -> void:
	var aimed: Vector2 = pos + FINGER_OFFSET if by_finger else pos
	# Going back to the panel is the way to change idea.
	if _battle.layout.in_field(aimed) and pos.y < _battle.layout.panel.position.y:
		_battle.placement.aim((aimed - _battle.layout.field) / BattleLayout.CELL)
	else:
		_battle.placement.clear()


func _press(pos: Vector2) -> void:
	if _battle.touch_viking(pos) or not _battle.layout.in_field(pos):
		return
	var cell: Vector2i = _battle.layout.cell_at(pos)
	var was_open: bool = _battle.selected != null
	_battle.cancel()
	if _battle.simulation.state.tower_at.has(cell):
		_battle.selected = _battle.simulation.state.tower_at[cell]
		_tell_received_runes()
		_battle.sounds.play("ui_open")
	elif was_open:
		_battle.sounds.play("ui_close")


## Runes that come from a menhir are not in the slots of the panel.
func _tell_received_runes() -> void:
	var names: Array = _battle.selected.received_runes.map(func(rune: String) -> String: return tr("rune.%s.name" % rune))
	if not _battle.selected.ignored_runes.is_empty():
		_battle.notify(tr("ui.ignored_rune").format({"rune": tr("rune.%s.name" % _battle.selected.ignored_runes[0])}))
	elif not names.is_empty():
		_battle.notify(tr("ui.received_runes").format({"runes": ", ".join(names)}))
