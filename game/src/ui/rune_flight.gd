class_name RuneFlight
extends Control
## Runes that fly from where an elite fell to the bag of the player.

const SECONDS := 0.8
const RISE := 30.0

## {rune, from, start}, on the canvas and in real time.
var _items: Array[Dictionary] = []
var _to: Vector2


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func launch(rune: String, from: Vector2, now: float) -> void:
	_items.append({"rune": rune, "from": from, "start": now})


func advance(to: Vector2, now: float) -> void:
	if _items.is_empty():
		return
	_to = to
	_items = _items.filter(func(item: Dictionary) -> bool: return now - item["start"] < SECONDS)
	for item: Dictionary in _items:
		item["progress"] = ease((now - item["start"]) / SECONDS, 2.0)
	queue_redraw()


func _draw() -> void:
	for item: Dictionary in _items:
		var progress: float = item.get("progress", 0.0)
		var pos: Vector2 = item["from"].lerp(_to, progress) - Vector2(0.0, sin(progress * PI) * RISE)
		SpriteSheet.find("runes_large/" + item["rune"]).draw(self, 0, pos)
