class_name RaftPanel
extends Control
## Bottom panel for a slab of ice, with the waves that it still lasts, or for an empty
## raft that can be removed. Touching the field elsewhere closes it.

var _battle: Battle
var _title: Label
var _waves: Label
var _note: Label
var _remove: Button
var _price: Label


func setup(battle: Battle) -> void:
	_battle = battle
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title = UiKit.title(self, Vector2(12, 8))
	_waves = UiKit.line(self, Vector2(258, 8), "", UiKit.RIGHT)
	_note = UiKit.paragraph(self, Rect2(12, 24, 246, 24))
	_remove = UiKit.button(self, Rect2(12, 52, 110, UiKit.TOUCH), battle.remove_raft, "SoftButton")
	UiKit.line(_remove, Vector2(8, 12), tr("ui.remove"))
	_price = UiKit.title(_remove, Vector2(82, 12), "", UiKit.RIGHT)
	Icon.create(_remove, Vector2(90, 16), "coin")


func refresh() -> void:
	var simulation: Simulation = _battle.simulation
	var left: int = simulation.raft_waves_left(_battle.selected_raft)
	_title.text = tr("ui.slab" if left > 0 else "ui.raft")
	_waves.text = tr("ui.waves_left").format({"waves": left}) if left > 0 else ""
	_note.text = tr("ui.slab_hint").format({"waves": simulation.state.level["raft_waves"]}) if left > 0 else tr("ui.raft_note")
	_remove.visible = simulation.check({"type": "remove_raft", "cell": _battle.selected_raft}) == ""
	if _remove.visible:
		_price.text = "+%d" % simulation.raft_refund(_battle.selected_raft)
