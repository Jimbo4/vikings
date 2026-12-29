class_name Shouts
extends Control
## Speech bubbles of the vikings that jump. They never stop the game.

const SECONDS := 2.8
const LIMIT := 3
## Longer lines wrap.
const WIDTH := 104.0
const MARGIN := 3.0

## Bubbles from the oldest: {panel, until}.
var _bubbles: Array[Dictionary] = []


## The line of a viking; the last one left always has the same.
static func line_key(viking: String, is_last: bool) -> String:
	return "viking.last_farewell" if is_last else "viking.%s.farewell" % viking


## `anchor` is the head of the viking, `now` real time in seconds.
func say(viking: String, is_last: bool, anchor: Vector2, bounds: Rect2, now: float) -> void:
	if _bubbles.size() >= LIMIT:
		_remove_first()
	var text: String = tr(line_key(viking, is_last))
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", UiKit.box(Palette.SNOW, Palette.INK))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	var label: Label = UiKit.paragraph(panel, Rect2(MARGIN, 1.0, WIDTH - 2.0 * MARGIN, 40.0), text, HORIZONTAL_ALIGNMENT_CENTER)
	label.add_theme_color_override("font_color", Palette.INK)
	label.add_theme_constant_override("outline_size", 0)
	var height: float = label.get_line_count() * (label.get_line_height() - 1.0) + 4.0
	var width: float = WIDTH
	if label.get_line_count() == 1:
		width = ceilf(label.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.SMALL).x) + 4.0 * MARGIN
	label.size = Vector2(width - 2.0 * MARGIN, height)
	var corner := Vector2(clampf(anchor.x - width / 2.0, bounds.position.x + 2.0, bounds.end.x - width - 2.0), anchor.y - height)
	UiKit.place(panel, Rect2(corner, Vector2(width, height)))
	for bubble: Dictionary in _bubbles:
		bubble["panel"].position.y -= height + 2.0
	_bubbles.append({"panel": panel, "until": now + SECONDS})


func advance(now: float) -> void:
	while not _bubbles.is_empty() and now >= _bubbles[0]["until"]:
		_remove_first()


func _remove_first() -> void:
	_bubbles.pop_front()["panel"].queue_free()
