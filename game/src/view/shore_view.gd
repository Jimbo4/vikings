class_name ShoreView
extends Node2D
## The ten vikings waiting on the shore and the ones jumping on an enemy.

const JUMP_HEIGHT := 22.0
const BODY_HEIGHT := 24.0
## Heights of the shore for which ART has placed the crew: art/scenes/intro_compact.toml
## and intro.toml.
const LOW_SHORE := 26.0
const HIGH_SHORE := 64.0
## Viking -> what he does while waiting, his place on the low shore and on the high one.
const CREW: Dictionary = {
	"viking_03": ["idle", Vector2(20, 11), Vector2(22, 24)],
	"viking_05": ["sit", Vector2(41, 21), Vector2(45, 37)],
	"viking_09": ["idle", Vector2(60, 11), Vector2(64, 20)],
	"viking_07": ["sit_back", Vector2(88, 23), Vector2(97, 48)],
	"viking_08": ["idle", Vector2(116, 20), Vector2(124, 30)],
	"viking_01": ["idle", Vector2(139, 12), Vector2(147, 23)],
	"viking_04": ["sit", Vector2(163, 22), Vector2(168, 54)],
	"viking_02": ["back", Vector2(187, 11), Vector2(196, 21)],
	"viking_06": ["idle", Vector2(212, 21), Vector2(221, 36)],
	"viking_10": ["idle", Vector2(242, 13), Vector2(247, 25)],
}

## How far from the middle of a viking a touch still reaches him.
const TOUCH_DISTANCE := 17.0

## The first two drawings of the flames of a phoenix.
const FLAMES_SECONDS := 2.0 / 12.0
## Drawings of the waves on the beach per second.
const WAVES_PER_SECOND := 3.0

var layout: BattleLayout:
	set(value):
		layout = value
		beach.queue_redraw()
var simulation: Simulation
## Viking with a speech bubble.
var talking: String = ""
## The one with a bubble who is happy: he does not just talk.
var cheering: String = ""
## The sand, or what a world has in its place: enemies stand in front of it.
var beach := Node2D.new()
## Vikings that leave.
var arrivals := Arrivals.new()
## Vikings that come back.
var returns := Returns.new()

## Viking -> when he came back.
var _risen: Dictionary[String, float] = {}
var _clock: float = 0.0
var _wave: int = 0


func _init() -> void:
	beach.draw.connect(_draw_beach)


func show_match(new_simulation: Simulation) -> void:
	simulation = new_simulation
	returns = Returns.new()
	_risen.clear()


func advance(clock: float, real_clock: float) -> void:
	_clock = clock
	queue_redraw()
	var wave: int = floori(real_clock * WAVES_PER_SECOND)
	if wave != _wave:
		_wave = wave
		beach.queue_redraw()


## Every viking keeps the same place for the whole match.
func place_of(viking: String) -> Vector2:
	var places: Array = CREW[viking]
	var height: float = clampf(inverse_lerp(LOW_SHORE, HIGH_SHORE, layout.shore.size.y), 0.0, 1.0)
	return (layout.shore.position + places[1].lerp(places[2], height)).round()


## The viking on the shore under a touch, empty if there is none.
func viking_at(pos: Vector2) -> String:
	var best: String = ""
	var best_distance: float = TOUCH_DISTANCE
	for viking: String in _standing():
		var distance: float = (place_of(viking) - Vector2(0.0, BODY_HEIGHT / 2.0)).distance_to(pos)
		if distance < best_distance:
			best = viking
			best_distance = distance
	return best


## Everybody but who still waits for the tail of a phoenix, or is hidden by its first flames.
func _standing() -> Array[String]:
	return simulation.state.vikings.filter(func(viking: String) -> bool:
		return not returns.is_awaited(viking) and _clock - _risen.get(viking, -INF) >= FLAMES_SECONDS)


## Top of the head of who is standing on the shore.
func head_of(viking: String) -> Vector2:
	return place_of(viking) - Vector2(0.0, BODY_HEIGHT)


## A point for the speech bubble that covers neither the jumping viking nor the head of
## the enemy, which is at height `top`.
func above_jump(viking: String, target: Vector2, top: float) -> Vector2:
	var from: Vector2 = place_of(viking)
	var to: Vector2 = layout.to_canvas(target)
	return Vector2((from.x + to.x) / 2.0, minf(minf(from.y, to.y) - JUMP_HEIGHT - BODY_HEIGHT, top))


## One strip in the middle; on a wide screen it goes on mirrored, without a seam.
func _draw_beach() -> void:
	if simulation == null or layout == null:
		return
	var sheet: SpriteSheet = SpriteSheet.find(simulation.state.level["world"] + "/shore")
	var frame: int = sheet.frame_at("idle", _wave / WAVES_PER_SECOND + 0.01)
	var middle := Vector2(layout.shore.get_center().x, layout.shore.position.y)
	var strips: int = ceili(maxf(layout.size.x / sheet.frame_size.x - 1.0, 0.0) / 2.0)
	for i: int in range(-strips, strips + 1):
		sheet.draw(beach, frame, middle + Vector2(i * sheet.frame_size.x, 0.0), i % 2 != 0)


func _draw() -> void:
	if simulation == null:
		return
	var waiting: Array[String] = _standing()
	waiting.sort_custom(func(a: String, b: String) -> bool: return place_of(a).y < place_of(b).y)
	var is_party: bool = simulation.is_won() and not arrivals.is_before_impact()
	for viking: String in waiting:
		_draw_viking(viking, _pose_of(viking, is_party), place_of(viking))
	for item: Dictionary in arrivals.vikings(_clock):
		_draw_leaving(item)
	var flames: SpriteSheet = SpriteSheet.find("effects/phoenix_rise")
	for viking: String in _risen:
		if flames != null and _clock - _risen[viking] < flames.duration("play"):
			flames.draw(self, flames.frame_at("play", _clock - _risen[viking]), place_of(viking))
	for tail: Dictionary in returns.tails(_clock):
		_draw_tail(tail)


## Where a tail lands: on its viking, or in the middle of the beach.
func landing_of(viking: String) -> Vector2:
	return place_of(viking) if viking != "" else layout.shore.get_center().round()


func _draw_tail(tail: Dictionary) -> void:
	var sheet: SpriteSheet = SpriteSheet.find("effects/phoenix_tail")
	if sheet != null:
		var progress: float = tail["progress"]
		var pos: Vector2 = tail["from"].lerp(landing_of(tail["viking"]), ease(progress, 1.6)) - Vector2(0.0, sin(progress * PI) * Returns.ARC)
		sheet.draw(self, sheet.frame_at(sheet.pick(["loop"]), _clock), pos.round())


## Flames where a viking stands up again.
func rise(viking: String) -> void:
	_risen[viking] = _clock


func _pose_of(viking: String, is_party: bool) -> String:
	if viking == talking:
		return "cheer" if viking == cheering else "talk"
	return "cheer" if is_party else CREW[viking][0]


func _draw_leaving(item: Dictionary) -> void:
	var target: Vector2 = layout.to_canvas(item["to"]) + Vector2(item["aside"], 0.0)
	var progress: float = item["progress"]
	if item["beam"] >= 0.0:
		_draw_beam(target, item["beam"])
	elif progress <= 0.0 or progress >= 1.0:
		_draw_viking(item["id"], "idle", place_of(item["id"]) if progress <= 0.0 else target)
	else:
		var ground: Vector2 = place_of(item["id"]).lerp(target, progress)
		var shadow: SpriteSheet = SpriteSheet.find("effects/shot_shadow")
		if shadow != null:
			shadow.draw(self, shadow.frame_at(shadow.pick(["idle"]), 0.0), ground)
		_draw_leap(item["id"], progress, ground - Vector2(0.0, sin(progress * PI) * JUMP_HEIGHT))


## Valhalla takes whoever landed on an enemy.
func _draw_beam(pos: Vector2, seconds: float) -> void:
	var sheet: SpriteSheet = SpriteSheet.find("effects/valhalla_beam")
	if sheet != null:
		sheet.draw(self, sheet.frame_at(sheet.pick(["play"]), seconds), pos)


func _draw_viking(viking: String, animation: String, pos: Vector2) -> void:
	var sheet: SpriteSheet = SpriteSheet.find("vikings/" + viking)
	if sheet == null:
		draw_rect(Rect2(pos - Vector2(5.0, 16.0), Vector2(10.0, 16.0)), Palette.GOLD)
		return
	# Everybody stamps at a different moment.
	sheet.draw(self, sheet.frame_at(sheet.pick([animation]), _clock, hash(viking) % 7), pos)


## The animation lasts as long as the jump, whatever its speed.
func _draw_leap(viking: String, progress: float, pos: Vector2) -> void:
	var sheet: SpriteSheet = SpriteSheet.find("vikings/" + viking)
	if sheet == null:
		_draw_viking(viking, "", pos)
		return
	var animation: String = sheet.pick(["leap", "charge"])
	sheet.draw(self, sheet.frame_at(animation, progress * sheet.duration(animation)), pos)
