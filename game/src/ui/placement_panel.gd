class_name PlacementPanel
extends Control
## Bottom panel while a tower or a raft is being positioned.

const TEXT := Rect2(8, 21, 200, 36)

var _battle: Battle
var _name: Label
var _price: Label
var _text: Label
var _rotate: Button
var _confirm: Button


func setup(battle: Battle) -> void:
	_battle = battle
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name = UiKit.title(self, Vector2(8, 7))
	_price = UiKit.title(self, Vector2(198, 7), "", UiKit.RIGHT)
	Icon.create(self, Vector2(205, 11), "coin")
	_text = UiKit.paragraph(self, TEXT)
	const Y := 51.0
	Icon.create(UiKit.button(self, Rect2(4, Y, 48, UiKit.TOUCH), battle.close_panel, "SoftButton"), Vector2(24, 13), "close")
	_rotate = UiKit.button(self, Rect2(56, Y, 48, UiKit.TOUCH), battle.rotate_raft, "SoftButton")
	Icon.create(_rotate, Vector2(24, 13), "rotate")
	_confirm = UiKit.button(self, Rect2(118, Y, 94, UiKit.TOUCH), battle.confirm, "GoldButton")
	Icon.create(_confirm, Vector2(47, 13), "confirm")


func refresh() -> void:
	var placement: Placement = _battle.placement
	if placement == null:
		return
	placement.refresh()
	_rotate.visible = placement.is_raft()
	_confirm.disabled = not placement.can_confirm()
	UiKit.dim(_confirm.get_child(0), _confirm.disabled)
	UiKit.on_gold([_confirm.get_child(0)], not _confirm.disabled)
	var key: String = "ui.raft" if placement.is_raft() else "tower.%s.name" % placement.tower_type
	var cost: int = _battle.simulation.raft_cost(placement.raft) if placement.is_raft() else _battle.simulation.build_cost(placement.tower_type)
	_name.text = tr(key)
	_price.text = str(cost)
	var refused: bool = placement.has_cell() and placement.error != ""
	_text.text = tr("ui.raft_hint" if placement.is_raft() else "tower.%s.desc" % placement.tower_type)
	if refused:
		_text.text = tr("error." + placement.error)
	_text.modulate = Palette.FIRE if refused else Color.WHITE
