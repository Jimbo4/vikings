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
## How far the sign of an entry goes, and how long it takes.
const ENTRY_SWING := 5.0
const ENTRY_SECONDS := 1.0

## An arrow over the towers that the gold in hand can upgrade: the player has time to look
## at it. It moves also while the game is paused.
var shows_upgrades := false
var real_clock: float = 0.0
## Entries that the next wave comes from.
var entries: Array[Vector2i] = []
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
	for enemy: Enemy in motion.simulation.state.enemies:
		# The health of a boss is in BossBar.
		if enemy.notches == 0 and enemy.hp < enemy.max_hp or enemy.holds != null:
			_draw_health(enemy)
		if enemy.elite != "":
			SpriteSheet.find("runes/" + enemy.elite).draw(self, 0, _head_of(enemy) - Vector2(0.0, RUNE_GAP))
	_draw_entries()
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


## The flag of the waves, swinging the way the boats will come in.
func _draw_entries() -> void:
	var flag: SpriteSheet = SpriteSheet.find("ui/wave")
	var grid: SimGrid = _actors.motion.simulation.state.grid
	for cell: Vector2i in entries:
		var swing: float = roundf(ENTRY_SWING * absf(sin(real_clock * PI / ENTRY_SECONDS)))
		flag.draw(self, flag.frame_at("idle", real_clock), (_actors.layout.to_canvas(SimGrid.center(cell)) * BattleLayout.FIELD_SCALE + Vector2(grid.way_in(cell)) * swing).round())


func _draw_upgrades() -> void:
	var arrow: SpriteSheet = SpriteSheet.find("ui/upgrade")
	var simulation: Simulation = _actors.motion.simulation
	for tower: Tower in simulation.state.towers:
		# The stars of a tower out of action are in the same place.
		if tower.cell != _actors.falling_cell and tower.disabled_ticks == 0 and simulation.check({"type": "upgrade", "cell": tower.cell}) == "":
			var sheet: SpriteSheet = SpriteSheet.find("towers/" + tower.type)
			var head: Vector2 = _actors.layout.to_canvas(tower.pos) + ActorsView.TOWER_DROP - Vector2(0.0, sheet.height(sheet.of_grade("idle", tower.grade)))
			arrow.draw(self, arrow.frame_at("idle", real_clock), head * BattleLayout.FIELD_SCALE - Vector2(0.0, 1.0))
