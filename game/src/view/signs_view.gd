class_name SignsView
extends Node2D
## What is there to be read over the field: health, runes of the elites, damage and the
## arrows of who can be upgraded. It stands in front of the whole field and keeps the
## scale of the interface: only the places come from the pixels of the field.

const BAR_WIDTH := 18.0
const GUARDIAN_BAR_WIDTH := 40.0
## Top of the stone with the runes of a tower from the centre of its cell, and room of
## each rune.
const RUNES_Y := 1.0
const RUNE_STEP := 10.0
## Space between a health bar and the head under it, and between the rune of an elite and the bar.
const BAR_GAP := 6.0
const RUNE_GAP := 14.0
## The rune of a bottle, in the bubble at the shoulder of its tower, from the centre of the cell.
const BOTTLED := Vector2(8.0, -19.0)
## Flag of the waves under a closed gate, from its centre, and the number next to it.
const OPENING := Vector2(-6.0, 28.0)
const OPENING_NUMBER := Vector2(9.0, 4.0)
## Room around the flag and its number, on a plane that also stands out on the snow.
const OPENING_PLANE := Rect2(-8.0, -8.0, 14.0, 16.0)

## An arrow over the towers that the gold in hand can upgrade: the player has time to look
## at it. It moves also while the game is paused.
var shows_upgrades := false
## Not behind the logo.
var shows_openings := true
var real_clock: float = 0.0
var numbers := DamageNumbers.new()

var _actors: ActorsView
var _enemies: EnemyPainter


func _init(actors: ActorsView, enemies: EnemyPainter) -> void:
	_actors = actors
	_enemies = enemies
	scale = Vector2.ONE / BattleLayout.FIELD_SCALE


func _draw() -> void:
	var motion: Motion = _actors.motion
	if motion.simulation == null:
		return
	for tower: Tower in motion.simulation.state.towers:
		if not tower.runes.is_empty() and not tower.sunk and tower.cell != _actors.falling_cell:
			_draw_runes(tower)
	for tower: Tower in motion.simulation.state.towers:
		if tower.potion.get("rune", "") != "" and _actors.shows_potion(tower) and tower.cell != _actors.falling_cell:
			SpriteSheet.find("runes_small/" + tower.potion["rune"]).draw(self, 0, (_actors.layout.to_canvas(tower.pos) * BattleLayout.FIELD_SCALE + BOTTLED).round(), false, 0.0, _actors.potion_tint(tower))
	for enemy: Enemy in motion.simulation.state.enemies:
		# The health of a boss is in BossBar.
		if enemy.notches == 0 and enemy.hp < enemy.max_hp or enemy.holds != null:
			_draw_health(enemy)
		if enemy.elite != "":
			SpriteSheet.find("runes/" + enemy.elite).draw(self, 0, _head_of(enemy) - Vector2(0.0, RUNE_GAP))
	if shows_openings:
		_draw_openings()
	if shows_upgrades:
		_draw_upgrades()
	numbers.draw(self, motion.layout, motion.clock)


## The letters of its runes, on a dark stone at the foot of the tower.
func _draw_runes(tower: Tower) -> void:
	var width: float = tower.runes.size() * RUNE_STEP + 1.0
	var corner: Vector2 = (_actors.layout.to_canvas(tower.pos) * BattleLayout.FIELD_SCALE + Vector2(-width / 2.0, RUNES_Y)).round()
	draw_rect(Rect2(corner, Vector2(width, RUNE_STEP + 1.0)), Palette.INK)
	for i: int in tower.runes.size():
		SpriteSheet.find("runes_small/" + tower.runes[i]).draw(self, 0, corner + Vector2(5.0 + i * RUNE_STEP, 5.0))


func _head_of(enemy: Enemy) -> Vector2:
	return _enemies.head_of(enemy) * BattleLayout.FIELD_SCALE


func _draw_health(enemy: Enemy) -> void:
	var width: float = BAR_WIDTH
	if enemy.unlocks != "":
		width = GUARDIAN_BAR_WIDTH
	if enemy.part in [Serpent.BODY, Serpent.TAIL]:
		width = BAR_WIDTH * 0.6
	var corner: Vector2 = (_head_of(enemy) - Vector2(width / 2.0, BAR_GAP)).round()
	draw_rect(Rect2(corner, Vector2(width, 4.0)), Palette.INK)
	draw_rect(Rect2(corner + Vector2.ONE, Vector2(maxf(1.0, roundf((width - 2.0) * enemy.hp / enemy.max_hp)), 2.0)),
			Palette.GREEN_LIGHT if enemy.hp > enemy.max_hp * 0.35 else Palette.RED_LIGHT)


## In which wave each closed mouth opens.
func _draw_openings() -> void:
	var s: SimState = _actors.motion.simulation.state
	for gate: Gate in _actors.gates:
		if gate.opened_at < INF:
			continue
		var place: Vector2 = (gate.place(_actors.layout, s) * BattleLayout.FIELD_SCALE + OPENING).round()
		var number: String = str(SimEntries.opens_at(s.level, gate.entry))
		var plane := Rect2(place + OPENING_PLANE.position, OPENING_PLANE.size + Vector2(OPENING_NUMBER.x - 6.0 + UiKit.text_width(number, UiKit.SAGA) + 3.0, 0.0))
		# Whole on the screen, with what stands on it.
		place.x -= maxf(plane.end.x - BattleLayout.WIDTH, 0.0)
		plane.position.x = place.x + OPENING_PLANE.position.x
		draw_rect(plane, Palette.INK)
		var wave: SpriteSheet = SpriteSheet.find("ui/wave")
		wave.draw(self, wave.frame_at("idle", 0.0), place)
		draw_string(UiKit.SAGA, place + OPENING_NUMBER, number, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.FONT_SIZE, Palette.SNOW)


func _draw_upgrades() -> void:
	var arrow: SpriteSheet = SpriteSheet.find("ui/upgrade")
	var simulation: Simulation = _actors.motion.simulation
	for tower: Tower in simulation.state.towers:
		# The stars of a tower out of action, or its bottle, are in the same place.
		if tower.cell != _actors.falling_cell and not _actors.is_drinking(tower) and tower.disabled_ticks == 0 and simulation.check({"type": "upgrade", "cell": tower.cell}) == "":
			var sheet: SpriteSheet = SpriteSheet.find("towers/" + tower.type)
			var head: Vector2 = _actors.layout.to_canvas(tower.pos) + ActorsView.TOWER_DROP - Vector2(0.0, sheet.height(sheet.of_grade("idle", tower.grade)))
			arrow.draw(self, arrow.frame_at("idle", real_clock), head * BattleLayout.FIELD_SCALE - Vector2(0.0, 1.0))
