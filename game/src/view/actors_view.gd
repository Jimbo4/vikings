class_name ActorsView
extends Node2D
## Draws towers, enemies, shots, cell states and short effects from the state of
## the simulation. It never changes it.

const SHOT_BODIES: Dictionary = {"spearman": "spear", "archer": "arrow", "catapult": "boulder", "brazier": "ember", "sacred_oak": "leaf", "shard": "shard"}
const LAYERS_UNDER: Array[String] = ["laguz", "raidho", "kenaz", "isa", "thurisaz"]
const LAYERS_OVER: Array[String] = ["hagalaz", "uruz"]
const LOOP: Array[String] = ["loop"]
const IDLE: Array[String] = ["idle"]
const STATUSES: Array[String] = ["burning", "chilled", "frozen", "wet", "bleeding", "slowed"]
const LOB_HEIGHT := 26.0
const FAN_WIDTH := 9.0
## Shots that flutter to their target instead of flying straight.
const FLUTTERING: Array[String] = ["sacred_oak"]
## The shots of a volley start already open, far enough from the tower to be
## counted (D-021).
const FAN_ANGLE := deg_to_rad(22.0)
const FAN_START := 34.0
const EAGLE_HEIGHT := 30.0
## Who flies is drawn this far above its shadow, which is where the simulation has it.
const FLYER_LIFT := 36.0
## Fields of an event that are places of the field.
const PLACES: Array[String] = ["pos", "from", "to"]
const BAR_WIDTH := 18.0
const GUARDIAN_BAR_WIDTH := 40.0
## Colour multiplier of an enemy that has just been hit.
const LIT := Color(2.2, 2.2, 2.2)
## A tower that a fire ship has put out of action.
const DISABLED := Color(0.45, 0.42, 0.5)
## Towers stand a little below the centre of their cell, so they fill it.
const TOWER_DROP := Vector2(0.0, 5.0)
## Top of the stone with the runes from the centre of the cell, and room of each rune.
const RUNES_Y := 4.0
const RUNE_STEP := 10.0
const ELUSIVE_SWAY := 6.0
## Space between a health bar and the head under it, and between the rune of an elite and the bar.
const BAR_GAP := 6.0
const RUNE_GAP := 14.0
## Middle of the drawing of a status, above its foot.
const STATUS_RISE := 9.0
## Enemies drawn at least this wide wear the large sign of an elite.
const LARGE_FROM := 60.0

## The tower of this cell is still in the air: see DraggedPiece.
var falling_cell := SimGrid.NO_CELL
## Enemies on the shore, waiting for the vikings to land on them.
var arrivals := Arrivals.new()
var layout: BattleLayout
var simulation: Simulation
var effects := EffectQueue.new()
var numbers := DamageNumbers.new()
var feel := ImpactFeel.new()
var clock: float = 0.0

## Progress between the last two simulation steps.
var _blend: float = 1.0
var _previous: Dictionary[int, Vector2] = {}
## Enemies before the last step: the simulation forgets at once who arrives.
var _seen: Array[Enemy] = []
## Places of who flies, gathered once for each tick: there are many events.
var _air: Dictionary[Vector2, bool] = {}
var _air_tick: int = -1
var _attack_times: Dictionary[int, float] = {}
var _facing_left: Dictionary[int, bool] = {}


func show_match(new_simulation: Simulation) -> void:
	simulation = new_simulation
	effects.clear()
	numbers.clear()
	_previous.clear()
	_seen.clear()
	_air_tick = -1
	_attack_times.clear()
	_facing_left.clear()


## To call right before each simulation step.
func remember_positions() -> void:
	_previous.clear()
	_seen.assign(simulation.state.enemies)
	for enemy: Enemy in simulation.state.enemies:
		_previous[enemy.id] = enemy.pos
	for shot: Projectile in simulation.state.projectiles:
		_previous[shot.id] = shot.pos
	for tower: Tower in simulation.state.towers:
		for eagle: Eagle in tower.eagles:
			_previous[eagle.id] = eagle.pos


## An enemy that has just arrived, or what is left of a serpent.
func pieces_of(id: int) -> Array[Enemy]:
	var found: Array[Enemy] = _seen.filter(func(enemy: Enemy) -> bool: return enemy.id == id)
	if found.is_empty() or found[0].serpent == null:
		return found
	return _seen.filter(func(enemy: Enemy) -> bool: return enemy.serpent == found[0].serpent and enemy.hp > 0.0)


func advance(seconds: float, blend: float) -> void:
	clock = seconds
	_blend = blend
	queue_redraw()


func show_event(event: Dictionary) -> void:
	if event["type"] == "shot_fired":
		_attack_times[event["tower"]] = clock
		var tower: Tower = _tower(event["tower"])
		for enemy: Enemy in simulation.state.enemies:
			if tower != null and enemy.id == event["target"]:
				_facing_left[tower.id] = enemy.pos.x < tower.pos.x
	var seen: Dictionary = _raised(event)
	effects.add_for_event(seen, clock, simulation)
	feel.show_event(event, simulation)
	if event["type"] == "damage":
		numbers.add(seen, clock)


## A guided shot lands a little before its target.
func _is_near_flyer(pos: Vector2) -> bool:
	for place: Vector2 in _air:
		if place.distance_squared_to(pos) <= SimCombat.HIT_DISTANCE * SimCombat.HIT_DISTANCE:
			return true
	return false


## The same event with its places on the body of who flies, not on its shadow.
func _raised(event: Dictionary) -> Dictionary:
	if _air_tick != simulation.state.tick:
		_air_tick = simulation.state.tick
		_air.clear()
		for enemy: Enemy in _seen + simulation.state.enemies:
			if enemy.layer == Enemy.LAYER_FLYING:
				_air[enemy.pos] = true
	if _air.is_empty():
		return event
	var result: Dictionary = event
	for key: String in PLACES:
		if event.get(key) is Vector2 and (_air.has(event[key]) or event["type"] == "impact" and _is_near_flyer(event[key])):
			if is_same(result, event):
				result = event.duplicate()
			result[key] = event[key] - Vector2(0.0, FLYER_LIFT / BattleLayout.CELL)
	return result


func _tower(id: int) -> Tower:
	for tower: Tower in simulation.state.towers:
		if tower.id == id:
			return tower
	return null


func _between(id: int, pos: Vector2) -> Vector2:
	return layout.to_canvas(_previous.get(id, pos).lerp(pos, _blend))


func _draw() -> void:
	if simulation == null:
		return
	var s: SimState = simulation.state
	for zone: Zone in s.zones:
		if not zone.kind.ends_with("steam"):
			_draw_zone(zone)
	var enemies: Array[Enemy] = s.enemies + arrivals.enemies(clock)
	for enemy: Enemy in enemies:
		if enemy.under:
			_draw_under_water(enemy)
	var standing: Array = []
	standing.append_array(s.towers)
	standing.append_array(enemies.filter(func(enemy: Enemy) -> bool: return enemy.layer != Enemy.LAYER_FLYING and not enemy.under))
	standing.sort_custom(func(a: RefCounted, b: RefCounted) -> bool: return a.pos.y < b.pos.y if a.pos.y != b.pos.y else a.id < b.id)
	for actor: RefCounted in standing:
		if actor is Tower:
			_draw_tower(actor)
		else:
			_draw_enemy(actor)
	for zone: Zone in s.zones:
		if zone.kind.ends_with("steam"):
			_draw_zone(zone)
	for enemy: Enemy in enemies:
		if enemy.layer == Enemy.LAYER_FLYING:
			_draw_enemy(enemy)
	for tower: Tower in s.towers:
		for eagle: Eagle in tower.eagles:
			if eagle.dive == null:
				_draw_eagle(tower, eagle)
	# After the end nothing moves any more: shots would hang in the air.
	if not simulation.is_over():
		for shot: Projectile in s.projectiles:
			_draw_shot(shot)
	effects.draw(self, layout, clock)
	for enemy: Enemy in s.enemies:
		if enemy.hp < enemy.max_hp:
			_draw_health(enemy)
		if enemy.elite != "":
			_draw_elite_rune(enemy)
	numbers.draw(self, layout, clock)


func _draw_zone(zone: Zone) -> void:
	var center: Vector2 = layout.to_canvas(Vector2(zone.cell()) + Vector2.ONE * 0.5)
	var sheet: SpriteSheet = SpriteSheet.find("effects/zone_" + zone.kind)
	if sheet == null:
		draw_circle(center, 9.0, Color(Palette.FOAM, 0.4))
		return
	sheet.draw(self, sheet.frame_at(sheet.pick(["loop"]), clock, zone.id), center)


func _draw_tower(tower: Tower) -> void:
	if tower.cell == falling_cell:
		return
	draw_tower(self, tower.type, tower.grade, layout.to_canvas(tower.pos), clock,
			clock - _attack_times.get(tower.id, -INF), _facing_left.get(tower.id, false), tower.id,
			DISABLED if tower.disabled_ticks > 0 else Color.WHITE)
	_draw_runes(tower)
	if tower.disabled_ticks > 0:
		var smoke: SpriteSheet = SpriteSheet.find("effects/zone_steam")
		if smoke != null:
			smoke.draw(self, smoke.frame_at(smoke.pick(LOOP), clock, tower.id), layout.to_canvas(tower.pos) - Vector2(0.0, 8.0))


## The letters of its runes, on a dark stone at the foot of the tower.
func _draw_runes(tower: Tower) -> void:
	if tower.runes.is_empty():
		return
	var width: float = tower.runes.size() * RUNE_STEP + 1.0
	var corner: Vector2 = (layout.to_canvas(tower.pos) + Vector2(-width / 2.0, RUNES_Y)).round()
	draw_rect(Rect2(corner, Vector2(width, RUNE_STEP + 1.0)), Palette.INK)
	for i: int in tower.runes.size():
		SpriteSheet.find("runes_small/" + tower.runes[i]).draw(self, 0, corner + Vector2(5.0 + i * RUNE_STEP, 5.0))


## Shared with the placement preview.
static func draw_tower(canvas: CanvasItem, type: String, grade: int, pos: Vector2, seconds: float,
		since_attack: float = INF, flip: bool = false, offset: int = 0, tint: Color = Color.WHITE) -> void:
	pos += TOWER_DROP
	var sheet: SpriteSheet = SpriteSheet.find("towers/" + type)
	if sheet == null:
		canvas.draw_rect(Rect2(pos - Vector2(8.0, 16.0), Vector2(16.0, 22.0)), Palette.WOOD * tint)
		return
	var attack: String = "attack_%d" % grade
	if sheet.animations.has(attack) and since_attack < sheet.duration(attack):
		sheet.draw(canvas, sheet.frame_at(attack, since_attack), pos, flip, 0.0, tint)
	else:
		sheet.draw(canvas, sheet.frame_at(sheet.pick(["idle_%d" % grade, "idle"]), seconds, offset), pos, flip, 0.0, tint)


func _draw_enemy(enemy: Enemy) -> void:
	var pos: Vector2 = _place_of(enemy)
	var sheet: SpriteSheet = SpriteSheet.find(_enemy_sprite(enemy))
	if sheet == null:
		draw_circle(pos, 9.0 * enemy.size, Palette.RED)
		return
	var seconds: float = 0.0 if enemy.frozen_ticks > 0 else clock
	var frame: int = sheet.frame_at(sheet.pick([_way(enemy)]), seconds, enemy.id)
	var tint: Color = LIT if feel.is_lit(enemy.id) else Color.WHITE
	sheet.draw(self, frame, pos, enemy.heading.x < 0, 0.0, tint)
	if not sheet.mounts.is_empty():
		_draw_cargo(enemy, sheet, frame, pos, tint)
	if enemy.elite != "":
		_draw_elite_sign(enemy, sheet, seconds, pos)
	_draw_statuses(enemy, pos)


## Name of the animation of its heading.
static func _way(enemy: Enemy) -> String:
	return "side" if enemy.heading.y == 0 else ("down" if enemy.heading.y > 0 else "up")


## What an elite does is seen around it.
func _draw_elite_sign(enemy: Enemy, body: SpriteSheet, seconds: float, pos: Vector2) -> void:
	var sheet: SpriteSheet = SpriteSheet.find("effects/elite_" + enemy.elite)
	if sheet != null:
		var size: String = "large" if body.frame_size.x >= LARGE_FROM else "small"
		sheet.draw(self, sheet.frame_at(sheet.pick([size]), seconds, enemy.id), pos)


## Only a dark shape, below everything that floats.
func _draw_under_water(enemy: Enemy) -> void:
	var sheet: SpriteSheet = SpriteSheet.find("effects/sunk")
	if sheet != null:
		sheet.draw(self, sheet.frame_at(sheet.pick(LOOP), clock, enemy.id), _place_of(enemy), enemy.heading.x < 0)


## A guardian is drawn in two halves with the tower that it brings between them.
func _draw_cargo(enemy: Enemy, back: SpriteSheet, frame: int, pos: Vector2, tint: Color) -> void:
	var is_left: bool = enemy.heading.x < 0
	var cargo: SpriteSheet = SpriteSheet.find("carried/" + enemy.unlocks) if enemy.unlocks != "" else null
	if cargo != null:
		cargo.draw(self, cargo.frame_at("idle", clock), pos.round() + mount_of(back, frame, is_left), is_left, 0.0, tint)
	var front: SpriteSheet = SpriteSheet.find("enemies/%s_front" % enemy.type)
	if front != null:
		front.draw(self, frame, pos, is_left, 0.0, tint)


static func mount_of(sheet: SpriteSheet, frame: int, flip: bool) -> Vector2:
	return sheet.mounts[frame] * Vector2(-1.0 if flip else 1.0, 1.0)


static func _enemy_sprite(enemy: Enemy) -> String:
	var back: String = "enemies/%s_back" % enemy.type
	if SpriteSheet.find(back) != null:
		return back
	return "enemies/" + (enemy.type if enemy.part == "" else enemy.type + "_" + enemy.part)


## An elusive elite never goes straight.
func _place_of(enemy: Enemy) -> Vector2:
	var pos: Vector2 = _between(enemy.id, enemy.pos)
	if enemy.elite != "" and simulation.state.content.elites[enemy.elite]["dodge"] > 0.0 and enemy.frozen_ticks == 0:
		pos.x += sin(clock * 5.0 + enemy.id) * ELUSIVE_SWAY
	return pos


## The rune that it carries, over its head.
func _draw_elite_rune(enemy: Enemy) -> void:
	SpriteSheet.find("runes/" + enemy.elite).draw(self, 0, _head_of(enemy) - Vector2(0.0, RUNE_GAP))


## Top of the picture of an enemy, tower on board included.
func _head_of(enemy: Enemy) -> Vector2:
	var sheet: SpriteSheet = SpriteSheet.find(_enemy_sprite(enemy))
	var height: float = 12.0
	if enemy.under:
		height = 10.0
	elif sheet != null:
		height = sheet.height(sheet.pick([_way(enemy)]))
		var cargo: SpriteSheet = SpriteSheet.find("carried/" + enemy.unlocks) if enemy.unlocks != "" else null
		if cargo != null and not sheet.mounts.is_empty():
			var frame: int = sheet.frame_at(sheet.pick([_way(enemy)]), 0.0)
			height = maxf(height, cargo.height("idle") - sheet.mounts[frame].y)
	return _place_of(enemy) - Vector2(0.0, height)


func _draw_statuses(enemy: Enemy, pos: Vector2) -> void:
	if enemy.layer == Enemy.LAYER_FLYING:
		pos -= Vector2(0.0, FLYER_LIFT - STATUS_RISE)
	for status: String in STATUSES:
		var by_nature: bool = status == "frozen" and enemy.crust > 0 or status == "burning" and enemy.is_raging()
		if not enemy.has_status(status) and not by_nature:
			continue
		var overlay: SpriteSheet = SpriteSheet.find("effects/status_" + status)
		if overlay != null:
			overlay.draw(self, overlay.frame_at(overlay.pick(LOOP), clock, enemy.id), pos)


func _draw_health(enemy: Enemy) -> void:
	var width: float = BAR_WIDTH + (6.0 if enemy.armor > 0.0 else 0.0)
	if enemy.unlocks != "":
		width = GUARDIAN_BAR_WIDTH
	if enemy.part in [Serpent.BODY, Serpent.TAIL]:
		width = BAR_WIDTH * 0.6
	var corner: Vector2 = (_head_of(enemy) - Vector2(width / 2.0, BAR_GAP)).round()
	draw_rect(Rect2(corner, Vector2(width, 4.0)), Palette.INK)
	draw_rect(Rect2(corner + Vector2.ONE, Vector2(maxf(1.0, roundf((width - 2.0) * enemy.hp / enemy.max_hp)), 2.0)),
			Palette.GREEN_LIGHT if enemy.hp > enemy.max_hp * 0.35 else Palette.RED_LIGHT)


func _draw_eagle(tower: Tower, eagle: Eagle) -> void:
	var before: Vector2 = _previous.get(eagle.id, eagle.pos)
	var ground: Vector2 = layout.to_canvas(before.lerp(eagle.pos, _blend))
	_draw_flying_eagle(ground, eagle.altitude * EAGLE_HEIGHT, eagle.pos.x < before.x, "circle", tower.profile, tower.id)


## Eagles never turn: they face left or right (art/STYLE.md).
func _draw_flying_eagle(ground: Vector2, height: float, flip: bool, animation: String, profile: ShotProfile, offset: int) -> void:
	_draw_shadow(ground)
	var pos: Vector2 = ground - Vector2(0.0, height)
	var angle: float = PI if flip else 0.0
	_draw_rune_layers(LAYERS_UNDER, profile, pos, angle, offset)
	var sheet: SpriteSheet = SpriteSheet.find("projectiles/eagle")
	if sheet != null:
		sheet.draw(self, sheet.frame_at(sheet.pick([animation]), clock, offset), pos, flip)


func _draw_shadow(ground: Vector2) -> void:
	var shadow: SpriteSheet = SpriteSheet.find("effects/shot_shadow")
	if shadow != null:
		shadow.draw(self, shadow.frame_at(shadow.pick(IDLE), 0.0), ground)


## The first frame depends on the shot: two shots never show the same bolt (D-006).
func _draw_rune_layers(runes: Array[String], profile: ShotProfile, pos: Vector2, angle: float, offset: int) -> void:
	for rune: String in runes:
		if not profile.runes.has(rune):
			continue
		var sheet: SpriteSheet = SpriteSheet.find("projectiles/layer_" + rune)
		if sheet != null:
			sheet.draw(self, sheet.frame_at(sheet.pick(IDLE), clock, offset), pos, false, angle)


## Position and direction of a shot of a volley: it leaves at its angle and bends
## towards its destination, which is `spread` tiles away from the target for each
## place in the fan.
func _fan_path(shot: Projectile, progress: float, spread: float) -> Array[Vector2]:
	var from: Vector2 = layout.to_canvas(shot.origin)
	var to: Vector2 = layout.to_canvas(shot.destination)
	var length: float = maxf(from.distance_to(to), 0.01)
	var aside: float = asin(clampf(shot.fan * spread * BattleLayout.CELL / length, -1.0, 1.0))
	var way: Vector2 = (to - from).rotated(aside - shot.fan * FAN_ANGLE) / length
	var start: Vector2 = from + way * minf(FAN_START, length * 0.6)
	var bend: Vector2 = start + way * start.distance_to(to) * 0.4
	return [start.lerp(bend, progress).lerp(bend.lerp(to, progress), progress), 2.0 * (bend - start).lerp(to - bend, progress)]


func _draw_shot(shot: Projectile) -> void:
	# The ring of the horn is an effect: see EffectQueue.
	if shot.profile.wave and shot.generation == 1:
		return
	var before: Vector2 = _previous.get(shot.id, shot.origin)
	var ground: Vector2 = layout.to_canvas(before.lerp(shot.pos, _blend))
	var direction: Vector2 = shot.destination - shot.origin
	var drawn: Vector2 = ground
	var in_fan: bool = shot.generation == 1 and shot.profile.volley > 1 and not shot.profile.swoop
	if shot.guided:
		var length: float = maxf(direction.length(), 0.01)
		var progress: float = clampf((shot.pos - shot.origin).length() / length, 0.0, 1.0)
		var side: Vector2 = direction.orthogonal() / length
		if in_fan:
			var path: Array[Vector2] = _fan_path(shot, progress, 0.0)
			drawn = path[0]
			direction = path[1] / BattleLayout.CELL
		else:
			var bend: int = shot.id % 3 - 1 if FLUTTERING.has(shot.kind) else shot.fan
			drawn += side * sin(progress * PI) * bend * FAN_WIDTH
			direction += side * cos(progress * PI) * bend * 0.8
		var lift: float = FLYER_LIFT if shot.target != null and shot.target.layer == Enemy.LAYER_FLYING else 0.0
		if shot.profile.swoop and shot.generation == 1:
			_draw_flying_eagle(drawn, lerpf(EAGLE_HEIGHT, lift, progress), direction.x < 0.0, "dive", shot.profile, shot.id)
			return
		drawn.y -= lift * progress
		direction.y -= lift / BattleLayout.CELL
	else:
		var progress: float = clampf(1.0 - (shot.ticks_left + 1.0 - _blend) / shot.ticks_total, 0.0, 1.0)
		var height: float = LOB_HEIGHT if shot.generation == 1 else 8.0
		direction *= BattleLayout.CELL
		if in_fan:
			var path: Array[Vector2] = _fan_path(shot, progress, shot.profile.volley_spread)
			ground = path[0]
			direction = path[1]
		drawn = ground - Vector2(0.0, sin(progress * PI) * height)
		direction += Vector2(0.0, -cos(progress * PI) * height * PI)
		_draw_shadow(ground)
	_draw_rune_layers(LAYERS_UNDER, shot.profile, drawn, direction.angle(), shot.id)
	var body: SpriteSheet = SpriteSheet.find("projectiles/" + SHOT_BODIES.get(shot.kind, "arrow"))
	if body != null:
		body.draw(self, body.frame_at(body.pick(IDLE), clock, shot.id), drawn, false, direction.angle())
	else:
		draw_circle(drawn, 2.0, Palette.SNOW)
	if shot.generation == 1:
		_draw_rune_layers(LAYERS_OVER, shot.profile, drawn, direction.angle(), shot.id)
