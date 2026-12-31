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
## Towers drawn while they strike to their left; the others strike to their right.
const LEFT_HANDED: Array[String] = ["little_kraken"]
## In its last wave the sign of a potion fades down to this and back: seconds that it stays
## whole, then to go down and again to come back. All the signs do it together.
const FADED := 0.5
const WHOLE_SECONDS := 1.0
const FADING_SECONDS := 0.3
## From the first drop to the sign of the potion.
const DRINK_SECONDS := 0.6
## A tower goes under with its slab of ice, or comes back.
const SINK_SECONDS := 0.5
const SINK_DEPTH := 10.0

## The tower of this cell is still in the air: see DraggedPiece.
var falling_cell := SimGrid.NO_CELL
## Enemies on the shore, waiting for the vikings to land on them.
var arrivals := Arrivals.new()
var motion := Motion.new()
var effects := EffectQueue.new()
var feel := ImpactFeel.new()
## Shared with the other views of the field: see FieldView.
var layout: BattleLayout:
	get:
		return motion.layout
	set(value):
		motion.layout = value

var _enemies := EnemyPainter.new(self, motion, feel)
var _shots := ShotPainter.new(self, motion)
## What is there to be read: whoever shows the field puts it in front.
var signs := SignsView.new(self, _enemies)
var _attack_times: Dictionary[int, float] = {}
## Tower -> when it has shrugged off a howl.
var _unmoved: Dictionary[int, float] = {}
## Tower -> when it has begun to drink.
var _drinking: Dictionary[int, float] = {}
var _mirrored: Dictionary[int, bool] = {}
## Mouths of the fjord that are closed, or opening.
var gates: Array[Gate] = []
## Entries that the next wave comes from.
var entries: Array[Vector2i] = []
## Cell -> when the ice there melted or came back.
var _turned: Dictionary[Vector2i, float] = {}


## Where nobody shows the signs, nobody else frees them.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(signs) and signs.get_parent() == null:
		signs.free()


func show_match(new_simulation: Simulation) -> void:
	motion.show_match(new_simulation)
	effects.clear()
	signs.numbers.clear()
	_attack_times.clear()
	_mirrored.clear()
	_unmoved.clear()
	_drinking.clear()
	_turned.clear()
	gates = Gate.all_of(new_simulation.state)
	entries.clear()
	_enemies.risen.clear()


func advance(seconds: float, blend: float) -> void:
	motion.clock = seconds
	motion.blend = blend
	queue_redraw()
	signs.queue_redraw()


func show_event(event: Dictionary) -> void:
	if event["type"] == "shot_fired":
		_attack_times[event["tower"]] = motion.clock
		var tower: Tower = _tower(event["tower"])
		for enemy: Enemy in motion.simulation.state.enemies:
			if tower != null and enemy.id == event["target"]:
				_mirrored[tower.id] = (enemy.pos.x < tower.pos.x) != LEFT_HANDED.has(tower.type)
	if event["type"] in ["ice_melted", "ice_formed"]:
		for cell: Vector2i in event["cells"]:
			_turned[cell] = motion.clock
	var seen: Dictionary = motion.raised(event)
	effects.add_for_event(seen, motion.clock, motion.simulation)
	feel.show_event(event, motion.simulation)
	if event["type"] == "entry_opened":
		for gate: Gate in gates:
			if gate.entry == event["entry"]:
				gate.opened_at = motion.clock
	if event["type"] == "potion_poured":
		_drinking[event["tower"]] = motion.clock
	if event["type"] == "tower_unmoved":
		_unmoved[event["tower"]] = motion.clock
	if event["type"] == "tower_wrapped":
		_enemies.risen[event["enemy"]] = motion.clock
	if event["type"] == "damage":
		signs.numbers.add(seen, motion.clock)


func _tower(id: int) -> Tower:
	for tower: Tower in motion.simulation.state.towers:
		if tower.id == id:
			return tower
	return null


## Height on the canvas of the highest head.
func top_of(enemies: Array[Enemy]) -> float:
	return enemies.reduce(func(top: float, enemy: Enemy) -> float: return minf(top, _enemies.head_of(enemy).y * BattleLayout.FIELD_SCALE), INF)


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
	standing.append_array(gates)
	standing.append_array(enemies.filter(func(enemy: Enemy) -> bool: return enemy.layer != Enemy.LAYER_FLYING and enemy.holds == null and (not enemy.under or EnemyPainter.is_banner_afloat(enemy))))
	standing.sort_custom(func(a: RefCounted, b: RefCounted) -> bool: return a.pos.y < b.pos.y if a.pos.y != b.pos.y else a.id < b.id)
	for actor: RefCounted in standing:
		if actor is Tower:
			_draw_tower(actor)
		elif actor is Gate:
			actor.draw(self, layout, s, motion.clock)
		elif actor.under:
			_enemies.draw_afloat(actor)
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
	_draw_entries()


## A skull and an arrow towards the fjord, swinging also while the game is paused. Not
## before the gate has finished breaking.
func _draw_entries() -> void:
	var mark: SpriteSheet = SpriteSheet.find("effects/mouth_mark")
	for cell: Vector2i in entries:
		if gates.any(func(gate: Gate) -> bool: return gate.still_stands_on(cell, motion.simulation.state, motion.clock)):
			continue
		var inward: Vector2i = motion.simulation.state.grid.way_in(cell)
		var frame: int = mark.frame_at("down" if inward.y > 0 else "side", signs.real_clock)
		mark.draw(self, frame, Gate.in_sight(layout, SimGrid.center(cell)), inward == Vector2i.LEFT)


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
	draw_tower(self, tower.type, tower.grade, pos, 0.0, INF, _mirrored.get(tower.id, false), 0, DROWNED)
	var path: String = "towers/" + tower.type
	var sheet: SpriteSheet = SpriteSheet.find(path)
	SpriteSheet.find_shape(path).draw(self, sheet.frame_at(sheet.pick([sheet.of_grade("idle", tower.grade), "idle"]), 0.0), pos + TOWER_DROP, _mirrored.get(tower.id, false), 0.0, DEEP_BLUE)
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
			motion.clock - _attack_times.get(tower.id, -INF), _mirrored.get(tower.id, false), tower.id,
			Color(_tint(tower), above), tower.charge)
	if tower.sunk:
		return
	if shows_potion(tower):
		_draw_potion(tower)
	if tower.disabled_ticks > 0 and tower.held_by == 0:
		var stars: SpriteSheet = SpriteSheet.find("effects/stars")
		var sheet: SpriteSheet = SpriteSheet.find("towers/" + tower.type)
		if stars != null and sheet != null:
			var top: float = sheet.height("idle_%d" % tower.grade) - TOWER_DROP.y
			stars.draw(self, stars.frame_at("loop", motion.clock, tower.id), layout.to_canvas(tower.pos) - Vector2(0.0, top))


## The sign of a potion comes when the bottle is empty.
func shows_potion(tower: Tower) -> bool:
	return not tower.potion.is_empty() and not is_drinking(tower)


## Whole, then fading and coming back when the wave is the last one.
func potion_tint(tower: Tower) -> Color:
	if tower.potion["waves"] > 1:
		return Color.WHITE
	var since: float = fmod(motion.clock, WHOLE_SECONDS + 2.0 * FADING_SECONDS) - WHOLE_SECONDS
	var share: float = maxf(1.0 - absf(since - FADING_SECONDS) / FADING_SECONDS, 0.0)
	return Color(Color.WHITE, lerpf(1.0, FADED, share))


func is_drinking(tower: Tower) -> bool:
	return motion.clock - _drinking.get(tower.id, -INF) < DRINK_SECONDS


## What a tower has drunk, as long as it works.
func _draw_potion(tower: Tower) -> void:
	var sheet: SpriteSheet = SpriteSheet.find("effects/potion_" + tower.potion["id"])
	if sheet == null:
		return
	var since: float = motion.clock - _unmoved.get(tower.id, -INF)
	var is_hit: bool = sheet.animations.has("block") and since < sheet.duration("block")
	var frame: int = sheet.frame_at("block", since) if is_hit else sheet.frame_at("idle", motion.clock, tower.id)
	sheet.draw(self, frame, layout.to_canvas(tower.pos), false, 0.0, Color.WHITE if is_hit else potion_tint(tower))


static func _tint(tower: Tower) -> Color:
	return WRAPPED if tower.held_by > 0 or tower.disabled_ticks > 0 else Color.WHITE


## Shared with the placement preview.
static func draw_tower(canvas: CanvasItem, type: String, grade: int, pos: Vector2, seconds: float,
		since_attack: float = INF, flip: bool = false, offset: int = 0, tint: Color = Color.WHITE, charge: float = 0.0) -> void:
	pos += TOWER_DROP
	var sheet: SpriteSheet = SpriteSheet.find("towers/" + type)
	if sheet == null:
		canvas.draw_rect(Rect2(pos - Vector2(8.0, 16.0), Vector2(16.0, 22.0)), Palette.WOOD * tint)
		return
	var attack: String = sheet.of_grade("attack", grade)
	if sheet.animations.has(attack) and since_attack < sheet.duration(attack):
		sheet.draw(canvas, sheet.frame_at(attack, since_attack), pos, flip, 0.0, tint)
	elif charge > 0.0 and sheet.animations.has(sheet.of_grade("charge", grade)):
		var steps: Dictionary = sheet.animations[sheet.of_grade("charge", grade)]
		sheet.draw(canvas, steps["from"] + mini(floori(charge * steps["count"]), steps["count"] - 1), pos, flip, 0.0, tint)
	else:
		sheet.draw(canvas, sheet.frame_at(sheet.pick([sheet.of_grade("idle", grade), "idle"]), seconds, offset), pos, flip, 0.0, tint)
