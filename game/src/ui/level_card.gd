class_name LevelCard
extends Control
## A level as tall as the screen: its own sea, still, and a plate at the bottom with the
## name. Touched, the plate rises and shows the three difficulties, each with the rubies
## of the next victory. Layout from art/scenes/level_cards.toml.

signal touched
signal picked(difficulty: String)

const WIDTH := 230.0
## Where the first row of the map goes.
const MAP_AT := Vector2(-17, 8)
## Heights of the plate: only the name, closed, with the difficulties.
const NAME_HEIGHT := 32.0
const LOCKED_HEIGHT := 72.0
const OPEN_HEIGHT := 118.0
const CHOICE := Rect2(4, 24, 72, 88)
const CHOICE_STEP := 75.0
const RISE_SECONDS := 0.15
## Who is in the picture: share of the route, from the entry to the shore.
const BOATS: Array[float] = [0.12, 0.45, 0.8]
const TOWERS: Array[float] = [0.3, 0.62]
## Cells around a boss without guests.
const BOSS_ROOM := 2.5
const UNKNOWN_MAP: Array[String] = ["XXXX.E.XXXX", "XXX.....XXX", "XX.......XX", "X.........X", "X.........X", "XX.......XX", "XXXX.S.XXXX"]

var level: String
var is_open: bool
## The plate shows the difficulties.
var is_raised := false

var _content: Content
var _progress: Progress
var _terrain := TerrainView.new()
var _ice := IceView.new()
var _actors := ActorsView.new()
var _veil: Panel
var _plate: Panel
var _title: Label
var _height: float
var _last: float = -1.0


func _init(content: Content, progress: Progress, id: String) -> void:
	_content = content
	_progress = progress
	level = id
	is_open = progress.is_open(content, id)
	name = "level_" + id
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func build(height: float) -> void:
	size = Vector2(WIDTH, height)
	_add_sea()
	var whole: Button = UiKit.button(self, Rect2(Vector2.ZERO, size), touched.emit)
	whole.name = "card_" + level
	_veil = UiKit.panel(self, Rect2(Vector2.ZERO, size), Palette.SHADOW, UiKit.PLANE_MARGIN)
	_plate = UiKit.panel(self, Rect2(), Palette.INK_SOFT, UiKit.PLANE_MARGIN)
	_height = _wanted_height()
	_fill_plate()
	_place_plate()


## In the shade when it is not the one being looked at, or still closed.
func shade(is_current: bool) -> void:
	_veil.visible = not is_current or not is_open


func raise(is_up: bool) -> void:
	if is_raised == is_up or (is_up and not is_open):
		return
	is_raised = is_up
	_fill_plate()


func explain_order(difficulty: String) -> void:
	var easier: String = Difficulty.ALL[Difficulty.ALL.find(difficulty) - 1]
	_title.text = tr("ui.win_first").format({"difficulty": tr("difficulty." + easier)})


func advance(now: float) -> void:
	var delta: float = maxf(now - _last, 0.0) if _last >= 0.0 else 0.0
	_last = now
	_terrain.advance(now)
	_actors.advance(now, 0.0)
	if _ice.simulation != null:
		_ice.advance(now)
	if _height != _wanted_height():
		_height = move_toward(_height, _wanted_height(), delta * (OPEN_HEIGHT - NAME_HEIGHT) / RISE_SECONDS)
		_place_plate()


func _wanted_height() -> float:
	return LOCKED_HEIGHT if not is_open else (OPEN_HEIGHT if is_raised else NAME_HEIGHT)


func _place_plate() -> void:
	UiKit.place(_plate, Rect2(0.0, size.y - roundf(_height), WIDTH, OPEN_HEIGHT + UiKit.PLANE_MARGIN))


## The level as it is at the start, with a few guests along its shortest route.
func _add_sea() -> void:
	var map: Array[String] = UNKNOWN_MAP.duplicate()
	var place := BattleLayout.new(size, Vector2i(map[0].length(), map.size()))
	place.field = MAP_AT
	if _content.levels.has(level):
		map.assign(_content.levels[level]["map"])
		var simulation := Simulation.new(_content, level, 0)
		_add_guests(simulation)
		_ice.show_match(simulation)
		_actors.show_match(simulation)
	while map.size() < SimGrid.MAX_HEIGHT:
		map.append("X".repeat(map[0].length()))
	_terrain.below = "X"
	for view: Node2D in [_terrain, _ice, _actors]:
		view.set("layout", place)
		add_child(view)
	_terrain.show_level(SimGrid.new(map), map)
	_actors.visible = _actors.motion.simulation != null


func _add_guests(simulation: Simulation) -> void:
	var s: SimState = simulation.state
	var way: Array = simulation.routes()[0]
	var types: Array[String] = ["skiff", "shield_ship", "skiff"]
	for i: int in BOATS.size():
		Laboratory.add_enemy(simulation, types[i], SimGrid.center(way[int(way.size() * BOATS[i])]))
	_add_boss(simulation)
	if not is_open:
		return
	for i: int in TOWERS.size():
		var target: Vector2i = way[int(way.size() * TOWERS[i])]
		var best := SimGrid.NO_CELL
		for index: int in s.grid.width * s.grid.height:
			@warning_ignore("integer_division")
			var cell := Vector2i(index % s.grid.width, index / s.grid.width)
			if s.grid.terrain[SimGrid.index(cell)] == SimGrid.Terrain.ROCK and not s.tower_at.has(cell) and (best == SimGrid.NO_CELL or cell.distance_squared_to(target) < best.distance_squared_to(target)):
				best = cell
		Laboratory.add_tower(simulation, ["spearman", "catapult"][i], best)


## The boss of the last wave sleeps in the middle of the deep water.
func _add_boss(simulation: Simulation) -> void:
	var s: SimState = simulation.state
	var guardian: Dictionary = s.level["waves"][-1]["guardian"]
	var deep: Array = range(SimGrid.CELLS).filter(s.grid.is_deep)
	if guardian.is_empty() or not guardian["boss"] or deep.is_empty():
		return
	var middle: Vector2 = deep.reduce(func(sum: Vector2, cell: int) -> Vector2: return sum + SimGrid.center(SimGrid.cell_of(cell)), Vector2.ZERO) / deep.size()
	s.enemies = s.enemies.filter(func(guest: Enemy) -> bool: return guest.pos.distance_to(middle) > BOSS_ROOM)
	Laboratory.add_enemy(simulation, guardian["enemy"], middle).under = true


func _fill_plate() -> void:
	UiKit.clear(_plate)
	if not is_open:
		Icon.create(_plate, Vector2(115, 14), "lock")
		_title = UiKit.title(_plate, Vector2(115, 31), tr("level.%s.name" % level), UiKit.CENTER)
		var place: int = _content.voyage.find(level)
		var why: String = tr("ui.win_level_first").format({"level": tr("level.%s.name" % _content.voyage[place - 1])}) if _content.levels.has(level) else tr("ui.coming")
		for text: Label in [_title, UiKit.line(_plate, Vector2(115, 48), why, UiKit.CENTER)]:
			text.modulate = Palette.STONE_LIGHT
		return
	_title = UiKit.title(_plate, Vector2(115, 8 if is_raised else 11), tr("level.%s.name" % level), UiKit.CENTER)
	if not is_raised:
		return
	var suggested: String = _progress.suggested(_content, level)
	for i: int in Difficulty.ALL.size():
		_add_choice(i, Difficulty.ALL[i] == suggested)


func _add_choice(index: int, is_gold: bool) -> void:
	var difficulty: String = Difficulty.ALL[index]
	var can_play: bool = _progress.is_open(_content, level, difficulty)
	var is_won: bool = _progress.has(level, difficulty, Progress.WON)
	var place := Rect2(CHOICE.position + Vector2(index * CHOICE_STEP, 0.0), CHOICE.size)
	var card: Button = UiKit.button(_plate, place, picked.emit.bind(difficulty), "GoldButton" if is_gold else ("SoftButton" if can_play else ""))
	var flames: Icon = Icon.create(card, Vector2(36, 20), "level_" + difficulty, "on_gold" if is_gold else "idle")
	var text: Label = UiKit.line(card, Vector2(36, 38), tr("difficulty." + difficulty), UiKit.CENTER)
	var prize: Label = UiKit.title(card, Vector2(34, 64), str(_content.rules["rubies"][difficulty][Progress.AGAIN if is_won else Progress.WON]), UiKit.RIGHT)
	var ruby: Icon = Icon.create(card, Vector2(44, 68), "ruby")
	if is_gold:
		UiKit.on_gold([prize])
		text.add_theme_font_override("font", UiKit.SKALD_PLAIN)
		text.add_theme_color_override("font_color", Palette.INK)
	if is_won:
		Icon.create(card, Vector2(62, 10), "won")
	elif not can_play:
		Icon.create(card, Vector2(60, 13), "lock")
		for part: Control in [flames, ruby]:
			UiKit.dim(part, true)
		for label: Label in [text, prize]:
			label.modulate = Palette.STONE
