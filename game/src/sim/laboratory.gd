class_name Laboratory
extends RefCounted
## Controlled scenes for tests and rune measurements: chosen towers, runes and
## enemies, with no waves, gold or end. Advance the match with step() as usual.
##
##     var lab := Laboratory.create(content, 1)
##     Laboratory.add_tower(lab, "lookout", Vector2i(4, 5), ["kenaz", "berkano"])
##     Laboratory.add_enemy(lab, "skiff", Vector2(4.5, 3.5), {"speed": 0.0, "hp": 1000.0})
##     lab.step(200)

const OPEN_SEA: Array[String] = [
	"....E....", ".........", ".........", ".........", ".........", ".........",
	".........", ".........", ".........", ".........", ".........", "....S....",
]


## An empty match on open sea, or on another map.
static func create(content: Content, match_seed: int, map: Array = OPEN_SEA) -> Simulation:
	var simulation := Simulation.new(content, content.levels.keys()[0], match_seed)
	simulation.state.grid = SimGrid.new(map)
	simulation.state.phase = SimState.PHASE_LAB
	return simulation


## Puts a tower on any cell, with its own runes. It does not affect the others.
static func add_tower(simulation: Simulation, type: String, cell: Vector2i, runes: Array = [], grade: int = 1) -> Tower:
	var s: SimState = simulation.state
	var tower := Tower.new()
	tower.id = s.new_id()
	tower.type = type
	tower.cell = cell
	tower.pos = SimGrid.center(cell)
	tower.grade = grade
	tower.runes = runes.duplicate()
	s.towers.append(tower)
	s.tower_at[cell] = tower
	SimCommands.refresh_profiles(s)
	return tower


## Puts an enemy anywhere on the grid. `changes` replaces "hp", "armor", "speed"
## (tiles per second) or "freeze_threshold".
static func add_enemy(simulation: Simulation, type: String, pos: Vector2, changes: Dictionary = {}) -> Enemy:
	var s: SimState = simulation.state
	var enemy: Enemy = SimWaves.create_enemy(s, type)
	enemy.max_hp = changes.get("hp", enemy.max_hp)
	enemy.hp = enemy.max_hp
	enemy.armor = changes.get("armor", enemy.armor)
	enemy.speed = changes.get("speed", enemy.speed * SimState.TICK_RATE) / SimState.TICK_RATE
	enemy.freeze_threshold = changes.get("freeze_threshold", enemy.freeze_threshold)
	enemy.pos = pos
	enemy.cell = Vector2i(pos)
	enemy.next = enemy.cell
	SimMovement.update_remaining(s, enemy)
	s.enemies.append(enemy)
	return enemy
