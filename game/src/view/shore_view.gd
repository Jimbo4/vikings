class_name ShoreView
extends Node2D
## The ten vikings waiting on the shore and the ones jumping on an enemy.

const JUMP_SECONDS := 0.9
const BEAM_SECONDS := 0.66
const JUMP_HEIGHT := 22.0
const BODY_HEIGHT := 24.0
const MARGIN := 13.0
const ROW_HEIGHT := 20.0
## Distance of the first row from the top of the shore.
const FIRST_ROW := 21.0

## How far from the middle of a viking a touch still reaches him.
const TOUCH_DISTANCE := 17.0

var layout: BattleLayout
var simulation: Simulation
## Viking with a speech bubble.
var talking: String = ""

var _clock: float = 0.0
## Vikings on their way: {id, from, to, start}. `to` is in cells.
var _jumps: Array[Dictionary] = []


func show_match(new_simulation: Simulation) -> void:
	simulation = new_simulation
	_jumps.clear()


func advance(seconds: float) -> void:
	_clock = seconds
	_jumps = _jumps.filter(func(jump: Dictionary) -> bool: return _clock - jump["start"] < JUMP_SECONDS + BEAM_SECONDS)
	queue_redraw()


func jump(viking: String, target: Vector2) -> void:
	_jumps.append({"id": viking, "to": target, "start": _clock})


## Every viking keeps the same place for the whole match.
func place_of(viking: String) -> Vector2:
	var everyone: Array = simulation.state.content.vikings
	var index: int = everyone.find(viking)
	var rows: int = 2 if layout.shore.size.y >= FIRST_ROW + ROW_HEIGHT + 2.0 else 1
	var columns: int = ceili(everyone.size() / float(rows))
	var step: float = (BattleLayout.WIDTH - 2.0 * MARGIN) / (columns - (0.5 if rows == 2 else 1.0))
	var row: int = index % rows
	return layout.shore.position + Vector2(MARGIN + (index / rows + row * 0.5) * step, FIRST_ROW + row * ROW_HEIGHT)


## The viking on the shore under a touch, empty if there is none.
func viking_at(pos: Vector2) -> String:
	var best: String = ""
	var best_distance: float = TOUCH_DISTANCE
	for viking: String in simulation.state.vikings:
		var distance: float = (place_of(viking) - Vector2(0.0, BODY_HEIGHT / 2.0)).distance_to(pos)
		if distance < best_distance:
			best = viking
			best_distance = distance
	return best


## Top of the head of who is standing on the shore.
func head_of(viking: String) -> Vector2:
	return place_of(viking) - Vector2(0.0, BODY_HEIGHT)


## A point that the jumping viking never covers, for the speech bubble.
func above_jump(viking: String, target: Vector2) -> Vector2:
	var from: Vector2 = place_of(viking)
	var to: Vector2 = layout.to_canvas(target)
	return Vector2((from.x + to.x) / 2.0, minf(from.y, to.y) - JUMP_HEIGHT - BODY_HEIGHT)


func _draw() -> void:
	if simulation == null:
		return
	var waiting: Array[String] = simulation.state.vikings.duplicate()
	waiting.sort_custom(func(a: String, b: String) -> bool: return place_of(a).y < place_of(b).y)
	var cheering: bool = simulation.is_won()
	for viking: String in waiting:
		_draw_viking(viking, "talk" if viking == talking else ("cheer" if cheering else "idle"), place_of(viking))
	for item: Dictionary in _jumps:
		var progress: float = (_clock - item["start"]) / JUMP_SECONDS
		if progress >= 1.0:
			_draw_beam(layout.to_canvas(item["to"]), _clock - item["start"] - JUMP_SECONDS)
			continue
		var ground: Vector2 = place_of(item["id"]).lerp(layout.to_canvas(item["to"]), progress)
		var shadow: SpriteSheet = SpriteSheet.find("effects/shot_shadow")
		if shadow != null:
			shadow.draw(self, shadow.frame_at(shadow.pick(["idle"]), 0.0), ground)
		_draw_leap(item["id"], progress, ground - Vector2(0.0, sin(progress * PI) * JUMP_HEIGHT))


## Valhalla takes whoever has just landed on an enemy.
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
