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

## Viking on the shore who is speaking, empty when there is none.
var talking: String = ""

## Farewells: {viking, text, anchor, bounds}
var _waiting: Array[Dictionary] = []
var _bubble: SpeechBubble
var _since: float = -INF
var _seconds: float = 0.0


## `anchor` is the head of the viking; the bubble stays inside `bounds`.
func say_farewell(viking: String, text: String, anchor: Vector2, bounds: Rect2) -> void:
	_waiting.append({"viking": viking, "text": text, "anchor": anchor, "bounds": bounds})
	if _waiting.size() > LIMIT:
		_waiting.pop_front()


func is_silent() -> bool:
	return _bubble == null and _waiting.is_empty()


## False during a farewell.
func can_answer() -> bool:
	return _waiting.is_empty() and (_bubble == null or talking != "")


## The answer to a touch replaces the previous one.
func answer(viking: String, text: String, anchor: Vector2, bounds: Rect2, now: float) -> void:
	_close()
	talking = viking
	_since = now
	_show({"viking": viking, "text": text, "anchor": anchor, "bounds": bounds})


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
	_bubble = SpeechBubble.create(self, line["viking"], text, line["anchor"], line["bounds"], TEXT_WIDTH)
