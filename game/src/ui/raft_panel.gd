class_name RaftPanel
extends Control
## Bottom panel for a slab of ice, with the waves before it melts or comes back, or for an empty
## raft that can be removed.

const REMOVE_Y := 52.0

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
	_waves = UiKit.line(self, Vector2(232, 8), "", UiKit.RIGHT)
	_note = UiKit.paragraph(self, Rect2(12, 24, 246, 24))
	_remove = UiKit.button(self, Rect2(12, REMOVE_Y, 110, UiKit.TOUCH), battle.remove_raft, "SoftButton")
	UiKit.line(_remove, Vector2(8, 12), tr("ui.remove"))
	_price = UiKit.title(_remove, Vector2(82, 12), "", UiKit.RIGHT)
	Icon.create(_remove, Vector2(90, 16), "coin")
	UiKit.close_button(self, battle.close_card)


func refresh() -> void:
	var simulation: Simulation = _battle.simulation
	var left: int = simulation.raft_waves_left(_battle.selected_raft)
	_title.text = tr("ui.slab" if left > 0 else "ui.raft")
	_waves.text = slab_news(simulation, _battle.selected_raft)
	_note.text = tr("ui.slab_hint" if left > 0 else "ui.raft_note")
	UiKit.set_words(_note)
	_note.size.y = UiKit.line_count(_note.text, _note.size.x) * UiKit.row()
	_remove.position.y = maxf(REMOVE_Y, _note.get_rect().end.y + 1.0)
	_remove.visible = simulation.check({"type": "remove_raft", "cell": _battle.selected_raft}) == ""
	if _remove.visible:
		_price.text = "+%d" % simulation.raft_refund(_battle.selected_raft)


## When the slab over this cell changes; empty when there is none.
static func slab_news(simulation: Simulation, cell: Vector2i) -> String:
	var waves: int = simulation.raft_waves_left(cell)
	if waves == 0:
		return ""
	var s: SimState = simulation.state
	if SimIce.is_held(s, s.grid.raft_at(cell)):
		return TranslationServer.translate("ui.slab_held")
	var key: String = "ui.slab_returns" if simulation.is_melted(cell) else "ui.slab_melts"
	return TranslationServer.translate(key + ("_next" if waves == 1 else "")).format({"waves": waves})
