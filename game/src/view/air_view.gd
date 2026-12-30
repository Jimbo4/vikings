class_name AirView
extends Node2D
## What crosses the air of a world: petals that fall, snow, sparks that rise, and the
## smoke of the craters. Places depend only on the time: nothing to remember.

## World -> its sprite, pixels per second and width of the swing.
const DRIFTING: Dictionary = {
	"spring": {"sprite": "spring/petal", "speed": Vector2(-9.0, 16.0), "swing": 7.0},
	"winter": {"sprite": "winter/flake", "speed": Vector2(-4.0, 20.0), "swing": 4.0},
	"volcano": {"sprite": "volcano/spark", "speed": Vector2(3.0, -15.0), "swing": 5.0},
}
## Pixels of the field for each of them.
const ROOM := 12000.0
const SMOKE := "volcano/smoke"
## A puff climbs one step at a time, and three of them share a crater.
const PUFFS := 3
const PUFF_STEPS := 6.0
const PUFF_STEPS_PER_SECOND := 1.6
const PUFF_START := Vector2(0.0, -6.0)
const PUFF_STEP := Vector2(1.0, -4.0)

var layout: BattleLayout
var world: String = ""

## In cells, and in pixels from there.
var _craters: Array[Array] = []
var _now: float = 0.0


func show_level(new_world: String, mountains: Array[Mountains]) -> void:
	world = new_world
	_craters.clear()
	for mountain: Mountains in mountains:
		var sheet: SpriteSheet = SpriteSheet.find(world + "/" + mountain.sprite())
		if mountain.smokes and not sheet.mounts.is_empty() and sheet.mounts[mountain.frame(sheet)] != Vector2.INF:
			_craters.append([mountain.center, sheet.mounts[mountain.frame(sheet)]])


func advance(seconds: float) -> void:
	_now = seconds
	queue_redraw()


func _draw() -> void:
	if layout == null or not DRIFTING.has(world):
		return
	var smoke: SpriteSheet = SpriteSheet.find(SMOKE)
	for i: int in _craters.size():
		var crater: Vector2 = layout.to_canvas(_craters[i][0]) + _craters[i][1] + PUFF_START
		for puff: int in PUFFS:
			var age: float = fposmod(_now * PUFF_STEPS_PER_SECOND + i * 1.7 + puff * PUFF_STEPS / PUFFS, PUFF_STEPS)
			smoke.draw(self, floori(age), crater + PUFF_STEP * age)
	var kind: Dictionary = DRIFTING[world]
	var sheet: SpriteSheet = SpriteSheet.find(kind["sprite"])
	for i: int in roundi(layout.size.x * layout.size.y / ROOM):
		var pace: float = lerpf(0.7, 1.3, CellNoise.at(Vector2i(i, 0), 1))
		var start: Vector2 = Vector2(CellNoise.at(Vector2i(i, 0), 2), CellNoise.at(Vector2i(i, 0), 3)) * layout.size
		var pos: Vector2 = (start + kind["speed"] * pace * _now).posmodv(layout.size)
		sheet.draw(self, sheet.frame_at("idle", _now * pace, i), pos + Vector2(sin(_now * pace + i) * kind["swing"], 0.0))
