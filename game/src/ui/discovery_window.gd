class_name DiscoveryWindow
extends Modal
## Announces the bindrunes seen for the first time, one at a time.

var _waiting: Array[String] = []


func announce(bindrune: String) -> void:
	_waiting.append(bindrune)
	if not visible:
		_show_first()


func _show_first() -> void:
	open(54.0)
	var id: String = _waiting[0]
	UiKit.line(page, Vector2(135, 8), tr("ui.new_bindrune"), UiKit.CENTER).modulate = Palette.STONE_LIGHT
	Icon.create(page, Vector2(135, 30), "bindrunes/" + id)
	UiKit.title(page, Vector2(135, 47), tr("bindrune.%s.name" % id), UiKit.CENTER)
	UiKit.paragraph(page, Rect2(10, 61, 250, 36), tr("bindrune.%s.desc" % id), UiKit.CENTER)
	var next: Button = UiKit.button(page, Rect2(88, 101, 94, UiKit.TOUCH), guarded(_next), "GoldButton")
	UiKit.on_gold([Icon.create(next, Vector2(47, 15), "confirm")])


func _next() -> void:
	_waiting.pop_front()
	_battle.sounds.play("ui_close")
	if _waiting.is_empty():
		hide()
	else:
		_show_first()
