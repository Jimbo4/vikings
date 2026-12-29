class_name Shouts
extends Control
## Speech bubbles of the vikings that jump, one at a time. They never stop the game.

const SECONDS := 2.8
## When someone else is waiting to speak.
const SHORT_SECONDS := 1.4
## Waiting lines; when too many jump together the oldest stay silent.
const LIMIT := 2
## Longer lines wrap.
const TEXT_WIDTH := 100.0
const MARGIN := Vector2(5.0, 4.0)
const TAIL := 5.0

## {text, anchor, bounds}
var _waiting: Array[Dictionary] = []
var _bubble: Panel
var _since: float = -INF


## The line of a viking; the last one left always has the same.
static func line_key(viking: String, is_last: bool) -> String:
	return "viking.last_farewell" if is_last else "viking.%s.farewell" % viking


## `anchor` is the head of the viking; the bubble stays inside `bounds`.
func say(viking: String, is_last: bool, anchor: Vector2, bounds: Rect2) -> void:
	_waiting.append({"text": tr(line_key(viking, is_last)), "anchor": anchor, "bounds": bounds})
	if _waiting.size() > LIMIT:
		_waiting.pop_front()


## `now` is real time in seconds.
func advance(now: float) -> void:
	if _bubble != null and now - _since >= (SECONDS if _waiting.is_empty() else SHORT_SECONDS):
		_bubble.queue_free()
		_bubble = null
	if _bubble == null and not _waiting.is_empty():
		_since = now
		_show(_waiting.pop_front())


func _show(line: Dictionary) -> void:
	var text: String = line["text"]
	var bounds: Rect2 = line["bounds"]
	var width: float = minf(ceilf(UiKit.text_width(text)) + 1.0, TEXT_WIDTH)
	var height: float = UiKit.line_count(text, width) * UiKit.FONT_SIZE
	var box: Vector2 = Vector2(width, height) + MARGIN * 2.0
	var corner: Vector2 = line["anchor"] - Vector2(box.x / 2.0, box.y + TAIL)
	corner = corner.clamp(bounds.position, bounds.end - box - Vector2(0.0, TAIL)).round()
	_bubble = UiKit.panel(self, Rect2(corner, box), Color.WHITE)
	var label: Label = UiKit.paragraph(_bubble, Rect2(MARGIN + Vector2(0.0, 2.0), Vector2(width, height)), text, UiKit.CENTER)
	label.add_theme_font_override("font", UiKit.SKALD_PLAIN)
	label.add_theme_color_override("font_color", Palette.INK)
	Icon.create(_bubble, Vector2(clampf(line["anchor"].x - corner.x, 8.0, box.x - 8.0), box.y + 2.0).round(), "tail")
