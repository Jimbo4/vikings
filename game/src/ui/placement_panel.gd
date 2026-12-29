class_name PlacementPanel
extends Control
## Bottom panel while a tower or a raft is being positioned.

var _battle: Battle
var _title: Label
var _text: Label
var _rotate: Button
var _confirm: Button


func setup(battle: Battle) -> void:
	_battle = battle
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title = UiKit.label(self, Rect2(4, 0, 208, 11))
	_text = UiKit.paragraph(self, Rect2(4, 12, 208, 36))
	UiKit.button(self, Rect2(4, 50, 48, UiKit.TOUCH), battle.cancel, "", "close")
	_rotate = UiKit.button(self, Rect2(56, 50, 48, UiKit.TOUCH), battle.rotate_raft, "", "rotate")
	_confirm = UiKit.button(self, Rect2(112, 50, 100, UiKit.TOUCH), battle.confirm, "", "confirm", "GoldButton")


func refresh() -> void:
	var placement: Placement = _battle.placement
	if placement == null:
		return
	placement.refresh()
	_rotate.visible = placement.is_raft()
	_confirm.disabled = not placement.can_confirm()
	if placement.is_raft():
		_title.text = "%s  (%d)" % [tr("ui.raft"), _battle.simulation.raft_cost(placement.raft)]
		_text.text = tr("ui.raft_hint")
	else:
		var type: String = placement.tower_type
		_title.text = "%s  (%d)" % [tr("tower.%s.name" % type), _battle.simulation.build_cost(type)]
		_text.text = tr("tower.%s.desc" % type)
	var refused: bool = placement.has_cell() and placement.error != ""
	if refused:
		_text.text = tr("error." + placement.error)
	_text.modulate = Palette.RED_LIGHT if refused else Color.WHITE
