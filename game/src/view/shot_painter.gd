class_name ShotPainter
extends RefCounted
## Draws shots and eagles with the layers of their runes.

const SHOT_BODIES: Dictionary = {"spearman": "spear", "archer": "arrow", "catapult": "boulder", "brazier": "ember", "sacred_oak": "leaf", "harpoon": "harpoon", "shard": "shard"}
const LAYERS_UNDER: Array[String] = ["ansuz", "laguz", "raidho", "kenaz", "isa", "thurisaz"]
const LAYERS_OVER: Array[String] = ["hagalaz", "uruz"]
const IDLE: Array[String] = ["idle"]
const LOB_HEIGHT := 26.0
const FAN_WIDTH := 9.0
## Shots that flutter to their target instead of flying straight.
const FLUTTERING: Array[String] = ["sacred_oak"]
## The shots of a volley start already open, far enough from the tower to be
## counted (D-021).
const FAN_ANGLE := deg_to_rad(22.0)
const FAN_START := 34.0
const EAGLE_HEIGHT := 30.0
## From the pivot of the harpoon to its tail, where the rope is tied.
const TAIL := 21.0
## The ring of a nova: how flat it is, its colours, and its centre above that of the cell.
const RING_FLATNESS := 0.9
const RING_WIDTH := 7.0
const RING_EDGE := 1.0
const RING_HEIGHT := 14.0
const RING_POINTS := 96

var canvas: CanvasItem
var motion: Motion


func _init(new_canvas: CanvasItem, new_motion: Motion) -> void:
	canvas = new_canvas
	motion = new_motion


func draw(shot: Projectile) -> void:
	# The ring of the horn is an effect: see EffectQueue.
	if shot.generation == 1 and shot.profile.nova:
		_draw_ring(shot)
	if shot.generation == 1 and (shot.profile.wave or shot.profile.slap):
		return
	var before: Vector2 = motion.previous.get(shot.id, shot.origin)
	var ground: Vector2 = motion.layout.to_canvas(before.lerp(shot.pos, motion.blend))
	var direction: Vector2 = shot.destination - shot.origin
	var drawn: Vector2 = ground
	var in_fan: bool = shot.generation == 1 and shot.profile.volley > 1 and not shot.profile.swoop
	if shot.way != Vector2.ZERO:
		direction = shot.way
		_draw_rope(motion.layout.to_canvas(shot.origin), drawn - direction * TAIL, direction)
	elif shot.guided:
		var length: float = maxf(direction.length(), 0.01)
		var progress: float = clampf((shot.pos - shot.origin).length() / length, 0.0, 1.0)
		var side: Vector2 = direction.orthogonal() / length
		if in_fan:
			var path: Array[Vector2] = fan_path(shot, progress, 0.0)
			drawn = path[0]
			direction = path[1] / motion.layout.cell
		else:
			var bend: int = shot.id % 3 - 1 if FLUTTERING.has(shot.kind) else shot.fan
			drawn += side * sin(progress * PI) * bend * FAN_WIDTH
			direction += side * cos(progress * PI) * bend * 0.8
		var lift: float = Motion.FLYER_LIFT if shot.target != null and shot.target.layer == Enemy.LAYER_FLYING else 0.0
		if shot.profile.swoop and shot.generation == 1:
			_draw_flying_eagle(drawn, lerpf(EAGLE_HEIGHT, lift, progress), direction.x < 0.0, "dive", shot.profile, shot.id)
			return
		drawn.y -= lift * progress
		direction.y -= lift / motion.layout.cell
	else:
		var progress: float = clampf(1.0 - (shot.ticks_left + 1.0 - motion.blend) / shot.ticks_total, 0.0, 1.0)
		var height: float = LOB_HEIGHT if shot.generation == 1 else 8.0
		direction *= motion.layout.cell
		if in_fan:
			var path: Array[Vector2] = fan_path(shot, progress, shot.profile.volley_spread)
			ground = path[0]
			direction = path[1]
		drawn = ground - Vector2(0.0, sin(progress * PI) * height)
		direction += Vector2(0.0, -cos(progress * PI) * height * PI)
		_draw_shadow(ground)
	_draw_rune_layers(LAYERS_UNDER, shot.profile, drawn, direction.angle(), shot.id)
	var body: SpriteSheet = SpriteSheet.find("projectiles/" + SHOT_BODIES.get(shot.kind, "arrow"))
	if body != null:
		body.draw(canvas, body.frame_at(body.pick(IDLE), motion.clock, shot.id), drawn, false, direction.angle())
	else:
		canvas.draw_circle(drawn, 2.0, Palette.SNOW)
	if shot.generation == 1:
		_draw_rune_layers(LAYERS_OVER, shot.profile, drawn, direction.angle(), shot.id)


func _draw_ring(shot: Projectile) -> void:
	var radius: float = SimCombat.ring_of(shot, 1.0 - motion.blend) * motion.layout.cell
	if radius < RING_WIDTH:
		return
	var center: Vector2 = motion.layout.to_canvas(shot.origin) - Vector2(0.0, RING_HEIGHT)
	var points: PackedVector2Array = []
	for i: int in RING_POINTS + 1:
		points.append(center + Vector2.from_angle(TAU * i / RING_POINTS) * Vector2(radius, radius * RING_FLATNESS))
	canvas.draw_polyline(points, Palette.SPARKS, RING_WIDTH + 2.0 * RING_EDGE)
	canvas.draw_polyline(points, Palette.SNOW, RING_WIDTH)


## From the tower to the tail of the harpoon, once it is out.
func _draw_rope(from: Vector2, to: Vector2, way: Vector2) -> void:
	var sheet: SpriteSheet = SpriteSheet.find("effects/rope")
	if sheet != null and (to - from).dot(way) > 1.0:
		sheet.draw_along(canvas, 0, from, to)


func draw_eagle(tower: Tower, eagle: Eagle) -> void:
	var before: Vector2 = motion.previous.get(eagle.id, eagle.pos)
	var ground: Vector2 = motion.layout.to_canvas(before.lerp(eagle.pos, motion.blend))
	_draw_flying_eagle(ground, eagle.altitude * EAGLE_HEIGHT, eagle.pos.x < before.x, "circle", tower.profile, tower.id)


## Eagles never turn: they face left or right (art/STYLE.md).
func _draw_flying_eagle(ground: Vector2, height: float, flip: bool, animation: String, profile: ShotProfile, offset: int) -> void:
	_draw_shadow(ground)
	var pos: Vector2 = ground - Vector2(0.0, height)
	var angle: float = PI if flip else 0.0
	_draw_rune_layers(LAYERS_UNDER, profile, pos, angle, offset)
	var sheet: SpriteSheet = SpriteSheet.find("projectiles/eagle")
	if sheet != null:
		sheet.draw(canvas, sheet.frame_at(sheet.pick([animation]), motion.clock, offset), pos, flip)


func _draw_shadow(ground: Vector2) -> void:
	var shadow: SpriteSheet = SpriteSheet.find("effects/shot_shadow")
	if shadow != null:
		shadow.draw(canvas, shadow.frame_at(shadow.pick(IDLE), 0.0), ground)


## The first frame depends on the shot: two shots never show the same bolt (D-006).
func _draw_rune_layers(runes: Array[String], profile: ShotProfile, pos: Vector2, angle: float, offset: int) -> void:
	for rune: String in runes:
		if not profile.runes.has(rune):
			continue
		var sheet: SpriteSheet = SpriteSheet.find("projectiles/layer_" + rune)
		if sheet != null:
			sheet.draw(canvas, sheet.frame_at(sheet.pick(IDLE), motion.clock, offset), pos, false, angle)


## Position and direction of a shot of a volley: it leaves at its angle and bends
## towards its destination, which is `spread` tiles away from the target for each
## place in the fan.
func fan_path(shot: Projectile, progress: float, spread: float) -> Array[Vector2]:
	var from: Vector2 = motion.layout.to_canvas(shot.origin)
	var to: Vector2 = motion.layout.to_canvas(shot.destination)
	var length: float = maxf(from.distance_to(to), 0.01)
	var aside: float = asin(clampf(shot.fan * spread * motion.layout.cell / length, -1.0, 1.0))
	var way: Vector2 = (to - from).rotated(aside - shot.fan * FAN_ANGLE) / length
	var start: Vector2 = from + way * minf(FAN_START, length * 0.6)
	var bend: Vector2 = start + way * start.distance_to(to) * 0.4
	return [start.lerp(bend, progress).lerp(bend.lerp(to, progress), progress), 2.0 * (bend - start).lerp(to - bend, progress)]
