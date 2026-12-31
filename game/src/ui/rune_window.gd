class_name RuneWindow
extends Modal
## With the eye of Odin, the choice between the runes of an elite: touching one takes it.

const ROW := 40.0
const TOP := 24.0
const TEXT := Rect2(56, 14, 200, 24)


## Opens on the oldest choice, or closes when there is none.
func open_next() -> void:
	var offers: Array[Array] = _battle.simulation.state.offers
	if offers.is_empty():
		hide()
		return
	var runes: Array = offers[0]
	var texts: Array = runes.map(func(rune: String) -> String: return tr("rune.%s.desc" % rune))
	var height: float = maxf(texts.map(func(text: String) -> int: return UiKit.line_count(text, TEXT.size.x)).max() * UiKit.row(), TEXT.size.y)
	var row: float = ROW + height - TEXT.size.y
	open(maxf(TOP + runes.size() * row - BattleLayout.PANEL_HEIGHT + 4.0, 0.0))
	UiKit.title(page, Vector2(BattleLayout.WIDTH / 2.0, 9), tr("ui.choose_rune"), UiKit.CENTER)
	for i: int in runes.size():
		var button: Button = UiKit.button(page, Rect2(4, TOP + i * row, BattleLayout.WIDTH - 8, row - 2), guarded(_take.bind(i)), "SoftButton")
		Icon.create(button, Vector2(28, 19), "runes_large/" + runes[i])
		UiKit.title(button, Vector2(TEXT.position.x, 4), tr("rune.%s.name" % runes[i]))
		UiKit.paragraph(button, Rect2(TEXT.position, Vector2(TEXT.size.x, height)), texts[i])


func _take(choice: int) -> void:
	if _battle.play({"type": "choose_rune", "choice": choice}):
		open_next()
