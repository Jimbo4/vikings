class_name ActorsView
extends Node2D
## Draws the field from the state of the simulation, which it never changes: who is in
## front of whom, towers and cell states. The rest is up to EnemyPainter, ShotPainter
## and EffectQueue.

## A tower that a fire ship has put out of action.
const DISABLED := Color(0.45, 0.42, 0.5)
## A tower in the grip of a tentacle: lighter, or it could not be told under it.
const WRAPPED := Color(0.68, 0.64, 0.74)
## A tower under water: its own colours, darker, and the sea over them.
const DROWNED := Color(0.6, 0.7, 0.9)
const DEEP_BLUE := Color(0.122, 0.337, 0.561, 0.55)
## Towers stand a little below the centre of their cell, so they fill it.
const TOWER_DROP := Vector2(0.0, 5.0)
## Top of the stone with the runes from the centre of the cell, and room of each rune.
const RUNES_Y := 4.0
const RUNE_STEP := 10.0
## A tower goes under with its slab of ice, or comes back.
const SINK_SECONDS := 0.5
const SINK_DEPTH := 10.0

## The tower of this cell is still in the air: see DraggedPiece.
var falling_cell := SimGrid.NO_CELL
## An arrow over the towers that the gold in hand can upgrade: the player has time to look
## at it. It moves also while the game is paused.
var shows_upgrades := false
var real_clock: float = 0.0
## Enemies on the shore, waiting for the vikings to land on them.
var arrivals := Arrivals.new()
var motion := Motion.new()
var effects := EffectQueue.new()
var numbers := DamageNumbers.new()
var feel := ImpactFeel.new()
## Shared with the other views of the field: see FieldView.
var layout: BattleLayout:
	get:
		return motion.layout
	set(value):
		motion.layout = value

var _enemies := EnemyPainter.new(self, motion, feel)
var _shots := ShotPainter.new(self, motion)
var _attack_times: Dictionary[int, float] = {}
var _facing_left: Dictionary[int, bool] = {}
## Cell -> when the ice there melted or came back.
var _turned: Dictionary[Vector2i, float] = {}


func show_match(new_simulation: Simulation) -> void:
	motion.show_match(new_simulation)
	effects.clear()
	numbers.clear()
	_attack_times.clear()
	_facing_left.clear()
	_turned.clear()
	_enemies.risen.clear()


func advance(seconds: float, blend: float) -> void:
	motion.clock = seconds
	motion.blend = blend
	queue_redraw()


func show_event(event: Dictionary) -> void:
	if event["type"] == "shot_fired":
		_attack_times[event["tower"]] = motion.clock
		var tower: Tower = _tower(event["tower"])
		for enemy: Enemy in motion.simulation.state.enemies:
			if tower != null and enemy.id == event["target"]:
				_facing_left[tower.id] = enemy.pos.x < tower.pos.x
	if event["type"] in ["ice_melted", "ice_formed"]:
		for cell: Vector2i in event["cells"]:
			_turned[cell] = motion.clock
	var seen: Dictionary = motion.raised(event)
	effects.add_for_event(seen, motion.clock, motion.simulation)
	feel.show_event(event, motion.simulation)
	if event["type"] == "tower_wrapped":
		_enemies.risen[event["enemy"]] = motion.clock
	if event["type"] == "damage":
		numbers.add(seen, motion.clock)


func _tower(id: int) -> Tower:
	for tower: Tower in motion.simulation.state.towers:
		if tower.id == id:
			return tower
	return null


## Height on the screen of the highest head.
func top_of(enemies: Array[Enemy]) -> float:
	return enemies.reduce(func(top: float, enemy: Enemy) -> float: return minf(top, _enemies.head_of(enemy).y), INF)


func _draw() -> void:
	if motion.simulation == null:
		return
	var s: SimState = motion.simulation.state
	for zone: Zone in s.zones:
		if not zone.kind.ends_with("steam"):
			_draw_zone(zone)
	for tower: Tower in s.towers:
		if tower.sunk:
			_draw_under_water(tower)
	var enemies: Array[Enemy] = s.enemies + arrivals.enemies(motion.clock)
	for enemy: Enemy in enemies:
		if enemy.under:
			_enemies.draw_under_water(enemy)
	var standing: Array = []
	standing.append_array(s.towers)
	standing.append_array(enemies.filter(func(enemy: Enemy) -> bool: return enemy.layer != Enemy.LAYER_FLYING and not enemy.under and enemy.holds == null))
	standing.sort_custom(func(a: RefCounted, b: RefCounted) -> bool: return a.pos.y < b.pos.y if a.pos.y != b.pos.y else a.id < b.id)
	for actor: RefCounted in standing:
		if actor is Tower:
			_draw_tower(actor)
		else:
			_enemies.draw(actor)
	# Above every tower: the one in front would hide which one is wrapped.
	for enemy: Enemy in s.enemies:
		if enemy.holds != null:
			_enemies.draw_tentacle(enemy)
	for zone: Zone in s.zones:
		if zone.kind.ends_with("steam"):
			_draw_zone(zone)
	for enemy: Enemy in enemies:
		if enemy.layer == Enemy.LAYER_FLYING:
			_enemies.draw(enemy)
	for tower: Tower in s.towers:
		for eagle: Eagle in tower.eagles:
			if eagle.dive == null and not tower.sunk:
				_shots.draw_eagle(tower, eagle)
	# After the end nothing moves any more: shots would hang in the air.
	if not motion.simulation.is_over():
		for shot: Projectile in s.projectiles:
			_shots.draw(shot)
	effects.draw(self, layout, motion.clock)
	for enemy: Enemy in s.enemies:
		if enemy.hp < enemy.max_hp or enemy.holds != null:
			_enemies.draw_health(enemy)
		if enemy.elite != "":
			_enemies.draw_elite_rune(enemy)
	if shows_upgrades:
		_draw_upgrades()
	numbers.draw(self, layout, motion.clock)


func _draw_upgrades() -> void:
	var arrow: SpriteSheet = SpriteSheet.find("ui/upgrade")
	for tower: Tower in motion.simulation.state.towers:
		if tower.cell != falling_cell and motion.simulation.check({"type": "upgrade", "cell": tower.cell}) == "":
			var sheet: SpriteSheet = SpriteSheet.find("towers/" + tower.type)
			var head: float = sheet.height(sheet.of_grade("idle", tower.grade))
			arrow.draw(self, arrow.frame_at("idle", real_clock), layout.to_canvas(tower.pos) + TOWER_DROP - Vector2(0.0, head + 1.0))


func _draw_zone(zone: Zone) -> void:
	var center: Vector2 = layout.to_canvas(Vector2(zone.cell()) + Vector2.ONE * 0.5)
	var sheet: SpriteSheet = SpriteSheet.find("effects/zone_" + zone.kind)
	if sheet == null:
		draw_circle(center, 9.0, Color(Palette.FOAM, 0.4))
		return
	sheet.draw(self, sheet.frame_at(sheet.pick(["loop"]), motion.clock, zone.id), center)


## The tower itself, blue, to tell which one will come back, and a ripple over it.
func _draw_under_water(tower: Tower) -> void:
	var pos: Vector2 = layout.to_canvas(tower.pos)
	draw_tower(self, tower.type, tower.grade, pos, 0.0, INF, _facing_left.get(tower.id, false), 0, DROWNED)
	var path: String = "towers/" + tower.type
	var sheet: SpriteSheet = SpriteSheet.find(path)
	SpriteSheet.find_shape(path).draw(self, sheet.frame_at(sheet.pick([sheet.of_grade("idle", tower.grade), "idle"]), 0.0), pos + TOWER_DROP, _facing_left.get(tower.id, false), 0.0, DEEP_BLUE)
	var ripple: SpriteSheet = SpriteSheet.find("effects/tower_under")
	ripple.draw(self, ripple.frame_at(ripple.pick(["loop"]), motion.clock, tower.id), pos + TOWER_DROP)


func _draw_tower(tower: Tower) -> void:
	if tower.cell == falling_cell:
		return
	var change: float = clampf((motion.clock - _turned.get(tower.cell, -INF)) / SINK_SECONDS, 0.0, 1.0)
	var above: float = 1.0 - change if tower.sunk else change
	if above == 0.0:
		return
	draw_tower(self, tower.type, tower.grade, layout.to_canvas(tower.pos) + Vector2(0.0, roundf(SINK_DEPTH * (1.0 - above))), motion.clock,
			motion.clock - _attack_times.get(tower.id, -INF), _facing_left.get(tower.id, false), tower.id,
			Color(_tint(tower), above))
	if tower.sunk:
		return
	_draw_runes(tower)
	if tower.disabled_ticks > 0 and tower.held_by == 0:
		var smoke: SpriteSheet = SpriteSheet.find("effects/zone_steam")
		if smoke != null:
			smoke.draw(self, smoke.frame_at(smoke.pick(["loop"]), motion.clock, tower.id), layout.to_canvas(tower.pos) - Vector2(0.0, 8.0))


static func _tint(tower: Tower) -> Color:
	if tower.held_by > 0:
		return WRAPPED
	return DISABLED if tower.disabled_ticks > 0 else Color.WHITE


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
	var attack: String = sheet.of_grade("attack", grade)
	if sheet.animations.has(attack) and since_attack < sheet.duration(attack):
		sheet.draw(canvas, sheet.frame_at(attack, since_attack), pos, flip, 0.0, tint)
	else:
		sheet.draw(canvas, sheet.frame_at(sheet.pick([sheet.of_grade("idle", grade), "idle"]), seconds, offset), pos, flip, 0.0, tint)
