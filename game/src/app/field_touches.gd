class_name FieldTouches
extends Node
## Touches on the field: choosing a cell, a tower, or the place of what is being
## built, by touching or by dragging.

## While dragging with a finger the piece stays visible above it.
const FINGER_OFFSET := Vector2(0.0, -30.0)
const DRAG_START := 5.0

var _battle: Battle
var _press_pos := Vector2.INF
var _press_confirms := false
var _dragging := false


func _init(battle: Battle) -> void:
	_battle = battle


## Touches on the field that no button used.
func _unhandled_input(event: InputEvent) -> void:
	if not _battle.is_playable():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_press(event.position)


## Dragging may start on a card, so it is followed before the buttons see it.
func _input(event: InputEvent) -> void:
	if _battle.simulation == null:
		return
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT and _battle.placement != null:
		_drag(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press_pos = event.position
			_dragging = false
		elif _press_confirms and not _dragging:
			_press_confirms = false
			_battle.confirm()


func _press(pos: Vector2) -> void:
	_press_confirms = false
	if not _battle.layout.in_field(pos):
		return
	var cell: Vector2i = _battle.layout.cell_at(pos)
	if _battle.placement != null:
		if _battle.placement.can_confirm() and _battle.placement.cells.has(cell):
			_press_confirms = true
		else:
			_battle.placement.aim((pos - _battle.layout.field) / BattleLayout.CELL)
			_battle.sounds.play("ui_tap")
		return
	var was_open: bool = _battle.selected != null
	_battle.cancel()
	if _battle.simulation.state.tower_at.has(cell):
		_battle.selected = _battle.simulation.state.tower_at[cell]
		_tell_received_runes()
		_battle.sounds.play("ui_open")
	elif _battle.simulation.state.grid.is_buildable(cell):
		_battle.mark(cell)
		_battle.notify(tr("ui.choose_tower"))
		_battle.sounds.play("ui_tap")
	elif was_open:
		_battle.sounds.play("ui_close")


## Runes that come from a menhir are not in the slots of the panel.
func _tell_received_runes() -> void:
	var names: Array = _battle.selected.received_runes.map(func(rune: String) -> String: return tr("rune.%s.name" % rune))
	if not _battle.selected.ignored_runes.is_empty():
		_battle.notify(tr("ui.ignored_rune").format({"rune": tr("rune.%s.name" % _battle.selected.ignored_runes[0])}))
	elif not names.is_empty():
		_battle.notify(tr("ui.received_runes").format({"runes": ", ".join(names)}))


func _drag(pos: Vector2) -> void:
	if not _dragging and pos.distance_to(_press_pos) < DRAG_START:
		return
	_dragging = true
	if DisplayServer.is_touchscreen_available():
		pos += FINGER_OFFSET
	if _battle.layout.in_field(pos):
		_battle.placement.aim((pos - _battle.layout.field) / BattleLayout.CELL)
