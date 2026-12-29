class_name EndWindow
extends Modal
## Victory or defeat, with a button to play again.


func open_result() -> void:
	var result: Dictionary = _battle.simulation.summary()
	var won: bool = _battle.simulation.is_won()
	open(112.0)
	var title: Label = UiKit.label(body, Rect2(4, 8, 200, 16), tr("ui.victory" if won else "ui.defeat"), HORIZONTAL_ALIGNMENT_CENTER, 13)
	title.add_theme_color_override("font_color", Palette.GOLD if won else Palette.RED_LIGHT)
	UiKit.paragraph(body, Rect2(8, 28, 192, 26), tr("ui.victory_text" if won else "ui.defeat_text"), HORIZONTAL_ALIGNMENT_CENTER)
	var state: SimState = _battle.simulation.state
	var numbers: String = tr("ui.vikings_left").format({"count": result["vikings_left"], "total": state.content.vikings.size()})
	if not won:
		numbers = tr("ui.wave").format({"wave": state.waves_started, "total": state.level["waves"].size()})
	UiKit.label(body, Rect2(4, 56, 200, 12), numbers, HORIZONTAL_ALIGNMENT_CENTER)
	UiKit.button(body, Rect2(44, 78, 120, UiKit.TOUCH), guarded(_battle.restart), tr("ui.play_again"), "", "GoldButton")
