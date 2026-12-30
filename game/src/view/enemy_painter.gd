class_name EnemyPainter
extends RefCounted
## Draws an enemy with all that it wears: tower on board, colour and rune of an elite,
## statuses and health.

const LOOP: Array[String] = ["loop"]
const STATUSES: Array[String] = ["burning", "chilled", "frozen", "wet", "bleeding", "slowed"]
const BAR_WIDTH := 18.0
const GUARDIAN_BAR_WIDTH := 40.0
## Colour multiplier of an enemy that has just been hit.
const LIT := Color(2.2, 2.2, 2.2)
const ELUSIVE_SWAY := 6.0
## Space between a health bar and the head under it, and between the rune of an elite and the bar.
const BAR_GAP := 6.0
const RUNE_GAP := 14.0
## Middle of the drawing of a status, above its foot.
const STATUS_RISE := 9.0
## An elite takes the colour of its rune: share of it over the sprite but not over its
## ink, then a line around the shape, and a glow that breathes slowly further out.
const ELITE_TINT := 0.4
const ELITE_LINE := 0.9
const ELITE_GLOW := Vector2(0.12, 0.34)
const BREATH_SECONDS := 2.4
const LINE_SIDES: Array[Vector2] = [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]
const GLOW_SIDES: Array[Vector2] = [Vector2(3, 0), Vector2(-3, 0), Vector2(0, 3), Vector2(0, -3), Vector2(2, 2), Vector2(-2, 2), Vector2(2, -2), Vector2(-2, -2)]

## Tentacle -> when it came out.
var risen: Dictionary[int, float] = {}
var canvas: CanvasItem
var motion: Motion
var feel: ImpactFeel


func _init(new_canvas: CanvasItem, new_motion: Motion, new_feel: ImpactFeel) -> void:
	canvas = new_canvas
	motion = new_motion
	feel = new_feel


func draw(enemy: Enemy) -> void:
	var pos: Vector2 = _place_of(enemy)
	var sheet: SpriteSheet = SpriteSheet.find(sprite_of(enemy))
	if sheet == null:
		canvas.draw_circle(pos, 9.0 * enemy.size, Palette.RED)
		return
	var seconds: float = 0.0 if enemy.frozen_ticks > 0 else motion.clock
	var frame: int = sheet.frame_at(sheet.pick([_way(enemy)]), seconds, enemy.id)
	var tint: Color = LIT if feel.is_lit(enemy.id) else Color.WHITE
	_draw_body(enemy, sprite_of(enemy), frame, pos, tint)
	if not sheet.mounts.is_empty():
		_draw_cargo(enemy, sheet, frame, pos, tint)
	_draw_statuses(enemy, pos)


## The sprite, and around it the aura of an elite.
func _draw_body(enemy: Enemy, sprite: String, frame: int, pos: Vector2, tint: Color = Color.WHITE) -> void:
	var sheet: SpriteSheet = SpriteSheet.find(sprite)
	var is_left: bool = enemy.heading.x < 0
	if enemy.elite == "":
		sheet.draw(canvas, frame, pos, is_left, 0.0, tint)
		return
	var shape: SpriteSheet = SpriteSheet.find_shape(sprite)
	var aura: Color = RuneColours.aura(enemy.elite)
	var breath: float = 0.5 - 0.5 * cos(motion.clock * TAU / BREATH_SECONDS)
	for side: Vector2 in GLOW_SIDES:
		shape.draw(canvas, frame, pos + side, is_left, 0.0, Color(aura, lerpf(ELITE_GLOW.x, ELITE_GLOW.y, breath)))
	for side: Vector2 in LINE_SIDES:
		shape.draw(canvas, frame, pos + side, is_left, 0.0, Color(aura, ELITE_LINE))
	sheet.draw(canvas, frame, pos, is_left, 0.0, tint)
	SpriteSheet.find_filling(sprite).draw(canvas, frame, pos, is_left, 0.0, Color(RuneColours.of(enemy.elite), ELITE_TINT))


## Around the tower that it holds, on the same foot.
func draw_tentacle(enemy: Enemy) -> void:
	var sheet: SpriteSheet = SpriteSheet.find("enemies/" + enemy.type)
	if sheet == null:
		return
	var pos: Vector2 = motion.layout.to_canvas(enemy.holds.pos) + ActorsView.TOWER_DROP
	var ground: String = ground_of(enemy)
	var age: float = motion.clock - risen.get(enemy.id, -INF)
	var frame: int = sheet.frame_at(ground + "_rise", age) if age < sheet.duration(ground + "_rise") else sheet.frame_at(ground, motion.clock, enemy.id)
	sheet.draw(canvas, frame, pos, enemy.heading.x > 0, 0.0, LIT if feel.is_lit(enemy.id) else Color.WHITE)
	_draw_statuses(enemy, pos)


## Where a tentacle comes out, as its animations are called.
static func ground_of(enemy: Enemy) -> String:
	return "land" if enemy.heading == Vector2i.ZERO else "water"


## Only a dark shape, below everything that floats. Some have their own.
func draw_under_water(enemy: Enemy) -> void:
	var sprite: String = "enemies/%s_under" % enemy.type
	var way: String = _way(enemy)
	if SpriteSheet.find(sprite) == null:
		sprite = "effects/sunk"
		way = "loop"
	var sheet: SpriteSheet = SpriteSheet.find(sprite)
	_draw_body(enemy, sprite, sheet.frame_at(sheet.pick([way]), motion.clock, enemy.id), _place_of(enemy))


func draw_health(enemy: Enemy) -> void:
	var width: float = BAR_WIDTH
	if enemy.unlocks != "" or not motion.simulation.state.content.enemies[enemy.type]["limbs"].is_empty():
		width = GUARDIAN_BAR_WIDTH
	if enemy.part in [Serpent.BODY, Serpent.TAIL]:
		width = BAR_WIDTH * 0.6
	var corner: Vector2 = (head_of(enemy) - Vector2(width / 2.0, BAR_GAP)).round()
	canvas.draw_rect(Rect2(corner, Vector2(width, 4.0)), Palette.INK)
	canvas.draw_rect(Rect2(corner + Vector2.ONE, Vector2(maxf(1.0, roundf((width - 2.0) * enemy.hp / enemy.max_hp)), 2.0)),
			Palette.GREEN_LIGHT if enemy.hp > enemy.max_hp * 0.35 else Palette.RED_LIGHT)


## The rune that it carries, over its head.
func draw_elite_rune(enemy: Enemy) -> void:
	SpriteSheet.find("runes/" + enemy.elite).draw(canvas, 0, head_of(enemy) - Vector2(0.0, RUNE_GAP))


## A guardian is drawn in two halves with the tower that it brings between them.
func _draw_cargo(enemy: Enemy, back: SpriteSheet, frame: int, pos: Vector2, tint: Color) -> void:
	var is_left: bool = enemy.heading.x < 0
	var cargo: SpriteSheet = SpriteSheet.find("carried/" + enemy.unlocks) if enemy.unlocks != "" else null
	if cargo != null:
		cargo.draw(canvas, cargo.frame_at("idle", motion.clock), pos.round() + mount_of(back, frame, is_left), is_left, 0.0, tint)
	var front: SpriteSheet = SpriteSheet.find("enemies/%s_front" % enemy.type)
	if front != null:
		front.draw(canvas, frame, pos, is_left, 0.0, tint)


func _draw_statuses(enemy: Enemy, pos: Vector2) -> void:
	if enemy.layer == Enemy.LAYER_FLYING:
		pos -= Vector2(0.0, Motion.FLYER_LIFT - STATUS_RISE)
	for status: String in STATUSES:
		var by_nature: bool = status == "frozen" and enemy.crust > 0 or status == "burning" and enemy.is_raging()
		if not enemy.has_status(status) and not by_nature:
			continue
		var overlay: SpriteSheet = SpriteSheet.find("effects/status_" + status)
		if overlay != null:
			overlay.draw(canvas, overlay.frame_at(overlay.pick(LOOP), motion.clock, enemy.id), pos)


## An elusive elite never goes straight.
func _place_of(enemy: Enemy) -> Vector2:
	var pos: Vector2 = motion.between(enemy.id, enemy.pos)
	if enemy.elite != "" and motion.simulation.state.content.elites[enemy.elite]["dodge"] > 0.0 and enemy.frozen_ticks == 0:
		pos.x += sin(motion.clock * 5.0 + enemy.id) * ELUSIVE_SWAY
	return pos


## Top of the picture of an enemy, tower on board included.
func head_of(enemy: Enemy) -> Vector2:
	var sheet: SpriteSheet = SpriteSheet.find(sprite_of(enemy))
	var height: float = 12.0
	if enemy.holds != null:
		return motion.layout.to_canvas(enemy.holds.pos) + ActorsView.TOWER_DROP - Vector2(0.0, sheet.height("water") if sheet != null else height)
	if enemy.under:
		var own: SpriteSheet = SpriteSheet.find("enemies/%s_under" % enemy.type)
		height = own.height(own.pick([_way(enemy)])) if own != null else 10.0
	elif sheet != null:
		height = sheet.height(sheet.pick([_way(enemy)]))
		var cargo: SpriteSheet = SpriteSheet.find("carried/" + enemy.unlocks) if enemy.unlocks != "" else null
		if cargo != null and not sheet.mounts.is_empty():
			var frame: int = sheet.frame_at(sheet.pick([_way(enemy)]), 0.0)
			height = maxf(height, cargo.height("idle") - sheet.mounts[frame].y)
	return _place_of(enemy) - Vector2(0.0, height)


## Name of the animation of its heading.
static func _way(enemy: Enemy) -> String:
	return "side" if enemy.heading.y == 0 else ("down" if enemy.heading.y > 0 else "up")


static func sprite_of(enemy: Enemy) -> String:
	var back: String = "enemies/%s_back" % enemy.type
	if SpriteSheet.find(back) != null:
		return back
	return "enemies/" + (enemy.type if enemy.part == "" else enemy.type + "_" + enemy.part)


static func mount_of(sheet: SpriteSheet, frame: int, flip: bool) -> Vector2:
	return sheet.mounts[frame] * Vector2(-1.0 if flip else 1.0, 1.0)
