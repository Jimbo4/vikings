class_name DamageNumbers
extends RefCounted
## Damage of the strongest hits, floating over the enemies. Small hits and damage
## over time are left to the health bar.

const SECONDS := 0.7
const RISE := 14.0
## Hits on the same enemy within this time become one number.
const MERGE_SECONDS := 0.12
const LEAST := 12.0
const LIMIT := 10
const STRONG := ["shatter", "cut"]

## {pos, amount, start, strong}, oldest first.
var _items: Array[Dictionary] = []
## Enemy id -> its newest number.
var _latest: Dictionary[int, Dictionary] = {}


func clear() -> void:
	_items.clear()
	_latest.clear()


func add(event: Dictionary, clock: float) -> void:
	if event["generation"] == 0:
		return
	var item: Dictionary = _latest.get(event["enemy"], {})
	if item.is_empty() or clock - item["start"] >= MERGE_SECONDS:
		item = {"pos": event["pos"], "amount": 0.0, "start": clock, "strong": false}
		_latest[event["enemy"]] = item
		_items.append(item)
	item["amount"] += event["amount"]
	item["strong"] = item["strong"] or event["source"] in STRONG


## The strongest ones that can be read together.
func shown(clock: float) -> Array[Dictionary]:
	_items = _items.filter(func(item: Dictionary) -> bool: return clock - item["start"] < SECONDS)
	if _items.is_empty():
		_latest.clear()
	var strong: Array[Dictionary] = _items.filter(func(item: Dictionary) -> bool: return item["amount"] >= LEAST)
	strong.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["amount"] > b["amount"])
	return strong.slice(0, LIMIT)


func draw(canvas: CanvasItem, layout: BattleLayout, clock: float) -> void:
	for item: Dictionary in shown(clock):
		var progress: float = (clock - item["start"]) / SECONDS
		# Not only by its colour (U-04).
		var text: String = str(roundi(item["amount"])) + ("!" if item["strong"] else "")
		var width: float = UiKit.text_width(text, UiKit.SAGA)
		var pos: Vector2 = layout.to_canvas(item["pos"]) * BattleLayout.FIELD_SCALE - Vector2(width / 2.0, 20.0 + RISE * sqrt(progress))
		canvas.draw_string(UiKit.SAGA, pos.round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.FONT_SIZE,
				Color(Palette.SPARKS if item["strong"] else Palette.SNOW, clampf(3.0 * (1.0 - progress), 0.0, 1.0)))
