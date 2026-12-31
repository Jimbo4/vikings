class_name EddaScene
extends Node2D
## A small piece of fjord where a page of the Lost Edda shows what it does: a real
## match in miniature, with nobody to lose.

const COLUMNS := 11
## Cells of the towers: one alone in the middle, or two side by side.
const MIDDLE := Vector2i(5, 7)
const PAIR: Array[Vector2i] = [Vector2i(4, 7), Vector2i(6, 7)]
## Seconds between two guests, and those already gone when the entry opens.
const EVERY := 2.4
const HEAD_START := 9.0
## A slow monster needs longer to reach the middle.
const LONGEST_START := 60.0
const RINGS := 60
const ISLAND: Dictionary = {6: "....RRR....", 7: "....RRR....", 8: ".....RR...."}
## A tower in the water has the boats on both sides.
const STRAIT: Dictionary = {6: "RRRR...RRRR", 7: "RRRR...RRRR", 8: "RRRR...RRRR"}
## Charge of a tower that gathers its strength, when its page opens.
const FIRST_CHARGE := 0.8
## A monster swims around two tongues of land.
const BENDS: Dictionary = {4: "RRRRRRR....", 5: "RRRRRR.....", 9: "....RRRRRRR", 10: ".....RRRRRR"}
## Who slides runs into a bank before leaving the window.
const BANK: Dictionary = {6: "RR.........", 7: "RR.........", 8: "R.........."}
## Where the way of a monster is narrow: a raft here is on it, and a tower is close to it.
const NARROW: Array[Vector2i] = [Vector2i(0, 9), Vector2i(1, 9), Vector2i(2, 9), Vector2i(3, 9)]
const BESIDE := Vector2i(5, 9)
const GUESTS: Dictionary = {"floating": ["skiff", "shield_ship"], "submerged": ["eel"], "flying": ["hel_raven"]}
## Guests last longer than in a match.
const GUEST_HP := 3.0

var _simulation: Simulation
var _terrain := TerrainView.new()
var _actors := ActorsView.new()
var _layout: BattleLayout
var _cast: Array[String] = []
var _entries: Array[Vector2i] = []
var _sent: int = 0
var _wait: float = 0.0
var _pending: float = 0.0
var _clock: float = 0.0
var _last: float = -1.0
var _ring := Node2D.new()
## Radius of the dotted ring, in cells, 0 for none.
var _reach: float = 0.0
## Enemies below this line go away.
var _end: float


## `area` is the size of the window: the tower stands in the middle.
func _init(content: Content, kind: String, id: String, area: Vector2) -> void:
	_layout = BattleLayout.new(area, Vector2i(COLUMNS, 15))
	_layout.field = Vector2(floorf((area.x - COLUMNS * BattleLayout.CELL) / 2.0), floorf(area.y / 2.0) - MIDDLE.y * BattleLayout.CELL)
	_layout = _layout.for_field()
	scale = Vector2.ONE * BattleLayout.FIELD_SCALE
	_end = (_layout.size.y - _layout.field.y) / _layout.cell + 1.5
	var grips: bool = kind == "enemy" and content.enemies[id]["grips"]
	var pieces: Dictionary = BENDS if kind == "enemy" and not grips else ISLAND
	if kind == "enemy" and not content.enemies[id]["charge"].is_empty():
		pieces = BENDS.merged(BANK)
	if kind == "tower" and content.towers[id]["in_water"]:
		pieces = STRAIT
	var map: Array[String] = []
	for y: int in SimGrid.MAX_HEIGHT:
		var last: bool = y == SimGrid.MAX_HEIGHT - 1
		map.append("...E.E.E..." if y == 0 else ("SSSSSSSSSSS" if last else pieces.get(y, ".".repeat(COLUMNS))))
	_simulation = Laboratory.create(content, 1, map)
	_terrain.layout = _layout
	_terrain.show_level(_simulation.state.grid, map)
	_actors.layout = _layout
	_actors.show_match(_simulation)
	add_child(_terrain)
	add_child(_actors)
	add_child(_actors.signs)
	add_child(_ring)
	_ring.draw.connect(_draw_ring)
	match kind:
		"enemy" when grips:
			# One tower is wrapped, the other one cuts it free.
			for cell: Vector2i in [PAIR[0], MIDDLE]:
				Laboratory.add_tower(_simulation, "spearman", cell)
			_cast = [id]
			_entries = [PAIR[0]]
		"enemy":
			_cast = [id]
			if not content.enemies[id]["flex"].is_empty() or not content.enemies[id]["howl"].is_empty():
				Laboratory.add_tower(_simulation, "spearman", BESIDE)
			# Just above the window, so that it is not empty for long.
			_entries = [Vector2i(5, maxi(floori(-_layout.field.y / _layout.cell) - 2, 0))]
		"tower":
			var tower: Tower = Laboratory.add_tower(_simulation, id, MIDDLE)
			if not tower.profile.nova:
				_reach = tower.profile.attack_range
			for target: String in content.towers[id]["attack"]["targets"]:
				_cast.append_array(GUESTS[target])
			_entries = [Vector2i(3, 0), Vector2i(7, 0)]
		_:
			var runes: Array = [id] if kind == "rune" else content.bindrunes[id]["runes"]
			Laboratory.add_tower(_simulation, "spearman", PAIR[0], runes)
			Laboratory.add_tower(_simulation, "archer", PAIR[1], runes)
			_cast = ["skiff", "hel_raven"]
			_entries = [Vector2i(3, 0), Vector2i(7, 0)]
	for i: int in int((LONGEST_START if kind == "enemy" else HEAD_START) * SimState.TICK_RATE):
		_step()
		# The page of a monster opens with the monster in the middle.
		if kind == "enemy" and _simulation.state.enemies.any(func(enemy: Enemy) -> bool: return enemy.pos.y >= MIDDLE.y and enemy.pos.x > 1.0):
			break
	for tower: Tower in _simulation.state.towers:
		if tower.profile.nova:
			tower.charge = FIRST_CHARGE
	_simulation.take_events()


func advance(now: float) -> void:
	var delta: float = clampf(now - _last, 0.0, 0.1) if _last >= 0.0 else 0.0
	_last = now
	_clock += delta
	_pending += delta * SimState.TICK_RATE
	while _pending >= 1.0:
		_pending -= 1.0
		_actors.motion.remember()
		_step()
		for event: Dictionary in _simulation.take_events():
			_actors.show_event(event)
			if event["type"] == "raft_eaten":
				_terrain.refresh()
	_terrain.show_gnawed(SimActs.gnawed(_simulation.state))
	_terrain.advance(now)
	_actors.feel.advance(now)
	_actors.advance(_clock, _pending)


func _step() -> void:
	var s: SimState = _simulation.state
	_wait -= 1.0 / SimState.TICK_RATE
	# A monster comes back when it has left, guests come one after the other.
	if _wait <= 0.0 and (_entries.size() > 1 or s.enemies.is_empty()):
		_wait = EVERY
		_send(s)
	_simulation.step()
	s.vikings.assign(s.content.vikings)
	s.enemies = s.enemies.filter(func(enemy: Enemy) -> bool: return enemy.pos.y < _end or enemy.part not in ["", Serpent.HEAD])
	if s.enemies.all(func(enemy: Enemy) -> bool: return enemy.part in [Serpent.BODY, Serpent.TAIL]):
		s.enemies.clear()


func _send(s: SimState) -> void:
	var type: String = _cast[_sent % _cast.size()]
	var entry: Vector2i = _entries[_sent % _entries.size()]
	_sent += 1
	if s.content.enemies[type]["grips"]:
		SimTentacles.rise(s, SimWaves.create_enemy(s, type), SimGrid.center(entry) + Vector2.LEFT, INF)
		return
	if s.content.enemies[type]["gnaws"] > 0.0 and not s.grid.has_raft(NARROW[0]):
		s.grid.place_raft(0, NARROW)
		_terrain.refresh()
	var hp: float = s.content.enemies[type]["hp"] * GUEST_HP
	var is_guest: bool = _entries.size() > 1 or not s.towers.is_empty()
	if s.content.enemies[type]["crosses"]:
		var visitor: Enemy = SimWaves.create_enemy(s, type)
		var height: float = (MIDDLE.y + 0.5 - SimVisitor.ROWS_ABOVE) / (s.grid.height - SimVisitor.ROWS_ABOVE - SimVisitor.ROWS_BELOW)
		SimVisitor.place(s, visitor, [height, height, 0.0])
		SimWaves.enter(s, visitor)
		return
	var enemy: Enemy = Laboratory.add_enemy(_simulation, type, SimGrid.center(entry), {"hp": hp} if is_guest else {})
	enemy.unlocks = Figure.tower_of(type, s.content)


func _draw_ring() -> void:
	for i: int in RINGS if _reach > 0.0 else 0:
		var dot: Vector2 = _layout.to_canvas(SimGrid.center(MIDDLE)) + Vector2.from_angle(TAU * i / RINGS) * _reach * _layout.cell
		_ring.draw_rect(Rect2(dot.round() - Vector2.ONE, Vector2.ONE * 2.0), Palette.SNOW)
