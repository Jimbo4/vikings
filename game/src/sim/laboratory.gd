class_name Laboratory
extends RefCounted
## Controlled scenes for tests and rune measurements: chosen towers, runes and
## enemies, with no waves, gold or end. Advance the match with step() as usual.
##
##     var lab := Laboratory.create(content, 1)
##     Laboratory.add_tower(lab, "spearman", Vector2i(4, 5), ["kenaz", "berkano"])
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
	tower.runes.assign(runes)
	s.towers.append(tower)
	s.tower_at[cell] = tower
	if s.content.towers[type]["in_water"]:
		s.grid.set_taken(cell, true)
	SimCommands.refresh_profiles(s)
	return tower


## Puts an enemy anywhere on the grid. `changes` replaces "hp", "speed"
## (tiles per second) or "freeze_threshold". For a serpent `pos` and the result
## are those of the head, `changes` apply to every piece.
static func add_enemy(simulation: Simulation, type: String, pos: Vector2, changes: Dictionary = {}) -> Enemy:
	var s: SimState = simulation.state
	var enemy: Enemy = SimWaves.create_enemy(s, type)
	for piece: Enemy in SimWaves.pieces_of(enemy):
		piece.max_hp = changes.get("hp", piece.max_hp)
		piece.hp = piece.max_hp
		piece.speed = changes.get("speed", piece.speed * SimState.TICK_RATE) / SimState.TICK_RATE
		piece.freeze_threshold = changes.get("freeze_threshold", piece.freeze_threshold)
	enemy.pos = pos
	enemy.cell = Vector2i(pos)
	enemy.next = enemy.cell
	SimWaves.enter(s, enemy)
	return enemy
