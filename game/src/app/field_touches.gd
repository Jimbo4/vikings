class_name FieldTouches
extends Node
## Touches of the player: dragging towers, rafts and runes from the panel to the field,
## and choosing a tower already built.

## A finger hides what is under it: the piece stands on its tip, one cell above. A
## mouse does not.
const FINGER_OFFSET := Vector2(0.0, -BattleLayout.CELL)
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
			_hold_at(_held, event)
			_battle.pick_up(_held)
			_held = null
		if _battle.placement != null:
			_drag(event)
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


## Where the centre of a piece is from the finger that holds it.
static func finger_offset(piece: Placement) -> Vector2:
	return FINGER_OFFSET - Vector2(0.0, piece.drop_height() * BattleLayout.CELL)


func _drag(event: InputEventMouse) -> void:
	var piece: Placement = _battle.placement
	_hold_at(piece, event)
	# Going back to the panel is the way to change idea.
	if _battle.layout.in_field(_battle.layout.to_canvas(piece.held_at)) and event.position.y < _battle.layout.panel.position.y:
		var before: Vector2i = piece.cell
		piece.aim(piece.held_at)
		if piece.is_rune() and piece.has_cell() and piece.cell != before:
			_tell_fusion(piece)
	else:
		piece.clear()
	_battle.dragged.follow(piece)


func _hold_at(piece: Placement, event: InputEventMouse) -> void:
	var by_finger: bool = event.device == InputEvent.DEVICE_ID_EMULATION
	var centre: Vector2 = event.position + (finger_offset(piece) if by_finger else Vector2.ZERO)
	piece.held_at = (centre - _battle.layout.field) / BattleLayout.CELL


## What the rune would make with those of the tower below it.
func _tell_fusion(piece: Placement) -> void:
	var tower: Tower = _battle.simulation.state.tower_at[piece.cell]
	var text: String = tr("tower.%s.name" % tower.type)
	for id: String in _battle.simulation.fusions(tower, piece.rune):
		text += ": " + tr("bindrune.%s.name" % (id if _battle.simulation.state.known_bindrunes.has(id) else "unknown"))
	_battle.notify(text)


func _press(pos: Vector2) -> void:
	if _battle.voices.touch(pos) or not _battle.layout.in_field(pos):
		return
	var cell: Vector2i = _battle.layout.cell_at(pos)
	var was_open: bool = _battle.selected != null or _battle.selected_raft != SimGrid.NO_CELL
	_battle.cancel()
	if _battle.simulation.state.tower_at.has(cell):
		_battle.selected = _battle.simulation.state.tower_at[cell]
		_tell_received_runes()
		_battle.sounds.play("ui_open")
	elif _battle.simulation.check({"type": "remove_raft", "cell": cell}) == "":
		_battle.selected_raft = cell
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
