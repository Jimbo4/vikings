class_name Shouts
extends Control
## Speech bubbles of the vikings, one at a time. They never stop the game. Who is
## leaving for Valhalla goes before who has only been touched.

## Time to notice a bubble, plus the time to read each letter.
const SECONDS := 1.6
const LETTER_SECONDS := 0.045
## When someone else is waiting to speak.
const SHORT_SECONDS := 1.4
## Waiting lines; when too many jump together the oldest stay silent.
const LIMIT := 2
## Longer lines wrap.
const TEXT_WIDTH := 150.0
const MARGIN := Vector2(5.0, 4.0)
const TAIL := 5.0

## Viking on the shore who is speaking, empty when there is none.
var talking: String = ""

## Farewells: {text, anchor, bounds}
var _waiting: Array[Dictionary] = []
var _bubble: Panel
var _since: float = -INF
var _seconds: float = 0.0


## `anchor` is the head of the viking; the bubble stays inside `bounds`.
func say_farewell(text: String, anchor: Vector2, bounds: Rect2) -> void:
	_waiting.append({"text": text, "anchor": anchor, "bounds": bounds})
	if _waiting.size() > LIMIT:
		_waiting.pop_front()


## False during a farewell.
func can_answer() -> bool:
	return _waiting.is_empty() and (_bubble == null or talking != "")


## The answer to a touch replaces the previous one.
func answer(viking: String, text: String, anchor: Vector2, bounds: Rect2, now: float) -> void:
	_close()
	talking = viking
	_since = now
	_show({"text": text, "anchor": anchor, "bounds": bounds})


## `now` is real time in seconds.
func advance(now: float) -> void:
	var limit: float = _seconds
	if not _waiting.is_empty():
		limit = 0.0 if talking != "" else SHORT_SECONDS
	if _bubble != null and now - _since >= limit:
		_close()
	if _bubble == null and not _waiting.is_empty():
		_since = now
		_show(_waiting.pop_front())


func _close() -> void:
	talking = ""
	if _bubble != null:
		_bubble.queue_free()
		_bubble = null


func _show(line: Dictionary) -> void:
	var text: String = line["text"]
	_seconds = SECONDS + LETTER_SECONDS * text.length()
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
