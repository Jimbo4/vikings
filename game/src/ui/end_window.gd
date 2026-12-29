class_name EndWindow
extends Modal
## Victory or defeat, with a button to play again.


func open_result() -> void:
	var state: SimState = _battle.simulation.state
	var won: bool = _battle.simulation.is_won()
	var text: String = tr("ui.victory" if won else "ui.defeat")
	const BIG := 2 * UiKit.FONT_SIZE
	var lines: float = ceilf(UiKit.text_width(text.to_upper(), UiKit.SAGA) * 2.0 / 262.0)
	var y: float = 14.0 + lines * BIG
	open(y + 12.0)
	var title: Label = UiKit.paragraph(page, Rect2(4, 14, 262, lines * BIG), text, UiKit.CENTER)
	title.add_theme_font_override("font", UiKit.SAGA)
	title.add_theme_font_size_override("font_size", BIG)
	title.uppercase = true
	UiKit.paragraph(page, Rect2(10, y + 4, 250, 24), tr("ui.victory_text" if won else "ui.defeat_text"), UiKit.CENTER)
	Icon.create(page, Vector2(119, y + 39), "viking" if won else "wave")
	var numbers: String = "%d/%d" % [state.vikings.size(), state.content.vikings.size()]
	if not won:
		numbers = "%d/%d" % [state.waves_started, state.level["waves"].size()]
	UiKit.title(page, Vector2(130, y + 36), numbers)
	var again: Button = UiKit.button(page, Rect2(77, y + 57, 116, UiKit.TOUCH), guarded(_battle.restart), "GoldButton")
	UiKit.on_gold([UiKit.title(again, Vector2(58, 12), tr("ui.play_again"), UiKit.CENTER)])
