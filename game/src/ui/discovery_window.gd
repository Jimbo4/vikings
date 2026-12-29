class_name DiscoveryWindow
extends Modal
## Announces the bindrunes seen for the first time, one at a time.

var _waiting: Array[String] = []


func announce(bindrune: String) -> void:
	_waiting.append(bindrune)
	if not visible:
		_show_first()


func _show_first() -> void:
	open(116.0)
	var id: String = _waiting[0]
	UiKit.label(body, Rect2(4, 5, 200, 12), tr("ui.new_bindrune"), HORIZONTAL_ALIGNMENT_CENTER, UiKit.SMALL)
	Icon.create(body, Rect2(93, 20, 21, 21), "bindrunes/" + id)
	var title: Label = UiKit.label(body, Rect2(4, 43, 200, 14), tr("bindrune.%s.name" % id), HORIZONTAL_ALIGNMENT_CENTER, 10)
	title.add_theme_color_override("font_color", Palette.GOLD)
	UiKit.paragraph(body, Rect2(8, 59, 192, 26), tr("bindrune.%s.desc" % id), HORIZONTAL_ALIGNMENT_CENTER)
	UiKit.button(body, Rect2(54, 86, 100, UiKit.TOUCH), guarded(_next), tr("ui.continue"), "", "GoldButton")


func _next() -> void:
	_waiting.pop_front()
	if _waiting.is_empty():
		hide()
	else:
		_show_first()
