class_name Returns
extends RefCounted
## The tail of a phoenix that flies to the shore, where a viking stands up again. The
## simulation counts him at once: here he waits for the tail. Times follow the clock of
## the battle. Without a viking the tail only leaves its gold.

const FLY_SECONDS := 1.4
const ARC := 26.0

## {viking, from, start, event}, with `from` on the canvas.
var _items: Array[Dictionary] = []


## `event` is "viking_back" or "gift_gold".
func add(event: Dictionary, from: Vector2, clock: float) -> void:
	_items.append({"viking": event.get("viking", ""), "from": from, "start": clock, "event": event})


## Events whose tail has landed since the last call.
func advance(clock: float) -> Array[Dictionary]:
	var landed: Array[Dictionary] = []
	for item: Dictionary in _items:
		if clock - item["start"] >= FLY_SECONDS:
			landed.append(item["event"])
	_items = _items.filter(func(item: Dictionary) -> bool: return clock - item["start"] < FLY_SECONDS)
	return landed


func is_awaited(viking: String) -> bool:
	return _items.any(func(item: Dictionary) -> bool: return item["viking"] == viking)


## Tails in the air: {viking, from, progress}.
func tails(clock: float) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item: Dictionary in _items:
		result.append({"viking": item["viking"], "from": item["from"], "progress": clampf((clock - item["start"]) / FLY_SECONDS, 0.0, 1.0)})
	return result
