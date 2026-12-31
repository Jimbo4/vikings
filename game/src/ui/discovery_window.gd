class_name DiscoveryWindow
extends Modal
## Announces the bindrunes seen for the first time, one at a time.

## Longer descriptions make the window taller.
const TEXT := Rect2(10, 61, 250, 36)

var _waiting: Array[String] = []


func announce(bindrune: String) -> void:
	_waiting.append(bindrune)
	if not visible:
		_show_first()


func _show_first() -> void:
	var id: String = _waiting[0]
	var text: String = tr("bindrune.%s.desc" % id)
	var more: float = maxf(UiKit.line_count(text, TEXT.size.x) * UiKit.row() - TEXT.size.y, 0.0)
	open(54.0 + more)
	UiKit.line(page, Vector2(135, 8), tr("ui.new_bindrune"), UiKit.CENTER).modulate = Palette.STONE_LIGHT
	Icon.create(page, Vector2(135, 30), "bindrunes/" + id)
	UiKit.title(page, Vector2(135, 47), tr("bindrune.%s.name" % id), UiKit.CENTER)
	UiKit.paragraph(page, TEXT.grow_side(SIDE_BOTTOM, more), text, UiKit.CENTER)
	var next: Button = UiKit.button(page, Rect2(88, 101 + more, 94, UiKit.TOUCH), guarded(_next), "GoldButton")
	UiKit.on_gold([Icon.create(next, Vector2(47, 15), "confirm")])


func _next() -> void:
	_waiting.pop_front()
	_battle.sounds.play("ui_close")
	if _waiting.is_empty():
		hide()
	else:
		_show_first()
