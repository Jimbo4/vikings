class_name RuneFlight
extends Control
## Runes left by the elites: each rises from a column of light where the elite fell, then
## flies to the bag of the player and leaves a trail.

## The light comes first, alone.
const LIGHT_SECONDS := 0.16
const RISE_SECONDS := 0.45
const FLY_SECONDS := 0.8
## How far the rune comes out of the light, and the height of its flight.
const RISE := 34.0
const ARC := 30.0
## Seconds between two sparks of the trail.
const TRAIL_GAP := 0.06
## Light is brighter than the colour of its rune.
const LIGHTER := 0.35

## {rune, from, start}, on the canvas and in real time.
var _items: Array[Dictionary] = []
var _to: Vector2
var _now: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func launch(rune: String, from: Vector2, now: float) -> void:
	_items.append({"rune": rune, "from": from, "start": now})


func advance(to: Vector2, now: float) -> void:
	if _items.is_empty():
		return
	_to = to
	_now = now
	_items = _items.filter(func(item: Dictionary) -> bool: return now - item["start"] < RISE_SECONDS + FLY_SECONDS)
	queue_redraw()


func _draw() -> void:
	for item: Dictionary in _items:
		var seconds: float = _now - item["start"]
		var colour: Color = RuneColours.of(item["rune"]).lightened(LIGHTER)
		_draw_once("effects/rune_drop", item["from"], seconds, colour)
		var trail: SpriteSheet = SpriteSheet.find("effects/rune_trail")
		var last: int = floori((seconds - RISE_SECONDS) / TRAIL_GAP)
		var sparks: int = ceili(trail.duration("once") / TRAIL_GAP) if trail != null else 0
		for i: int in range(maxi(last - sparks, 0), last + 1):
			var born: float = RISE_SECONDS + i * TRAIL_GAP
			_draw_once("effects/rune_trail", _place(item["from"], born), seconds - born, colour)
		if seconds >= LIGHT_SECONDS:
			SpriteSheet.find("runes_large/" + item["rune"]).draw(self, 0, _place(item["from"], seconds))


## Where a rune is some seconds after the fall.
func _place(from: Vector2, seconds: float) -> Vector2:
	var out: Vector2 = from - Vector2(0.0, RISE * ease(clampf(inverse_lerp(LIGHT_SECONDS, RISE_SECONDS, seconds), 0.0, 1.0), 0.4))
	if seconds <= RISE_SECONDS:
		return out
	var progress: float = ease(minf((seconds - RISE_SECONDS) / FLY_SECONDS, 1.0), 2.0)
	return out.lerp(_to, progress) - Vector2(0.0, sin(progress * PI) * ARC)


## In the colour of the rune.
func _draw_once(sprite: String, at: Vector2, seconds: float, colour: Color) -> void:
	var sheet: SpriteSheet = SpriteSheet.find_grey(sprite)
	if sheet != null and seconds < sheet.duration("once"):
		sheet.draw(self, sheet.frame_at("once", seconds), at, false, 0.0, colour)
