class_name RaftPanel
extends Control
## Bottom panel for an empty raft that can be removed. Touching the field elsewhere
## closes it.

var _battle: Battle
var _price: Label


func setup(battle: Battle) -> void:
	_battle = battle
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.title(self, Vector2(12, 8), tr("ui.raft"))
	UiKit.paragraph(self, Rect2(12, 24, 246, 24), tr("ui.raft_note"))
	var remove: Button = UiKit.button(self, Rect2(12, 52, 110, UiKit.TOUCH), battle.remove_raft, "SoftButton")
	UiKit.line(remove, Vector2(8, 12), tr("ui.remove"))
	_price = UiKit.title(remove, Vector2(82, 12), "", UiKit.RIGHT)
	Icon.create(remove, Vector2(90, 16), "coin")


func refresh() -> void:
	_price.text = "+%d" % _battle.simulation.raft_refund(_battle.selected_raft)
