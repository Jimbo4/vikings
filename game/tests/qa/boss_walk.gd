extends RefCounted
## Where a boss that stops on its way spends its time (D-056): the beaver in front of the
## empty rafts, the walrus against the banks and the slabs. The estimate of the bot sees
## so what a raft is worth as a bait or as an obstacle.

## Number of a raft that is not there yet.
const PLANNED := 1 << 20
## More cells than any way back and forth.
const LONGEST := 600

## Centers of the cells on the way. Who stays in one has it again for every cell that it
## could have crossed meanwhile, so that counting them measures the time.
var cells: PackedVector2Array = []
## Every cell that it touches, those of the runs included.
var crossed: Dictionary[Vector2i, bool] = {}

var _grid: SimGrid
var _data: Dictionary
## Raft of each cell, below 0 for none, as in SimGrid.raft.
var _layer: PackedInt32Array
var _steps: PackedInt32Array
var _cell: Vector2i
var _heading: Vector2i
## Cells that it had the time to cross, and that are not in `cells` yet.
var _owed: float = 0.0


static func is_needed(data: Dictionary) -> bool:
	return data["gnaws"] > 0.0 or not data["charge"].is_empty()


## `lane` are the centers of the cells of a way. `planned` are those of a raft to judge,
## with a tower on it or without.
func _init(simulation: Simulation, data: Dictionary, lane: PackedVector2Array, planned: Array = [], has_tower: bool = false) -> void:
	_grid = simulation.state.grid
	_data = data
	_layer = _grid.raft.duplicate()
	for cell: Vector2i in planned:
		_layer[SimGrid.index(cell)] = PLANNED
	if data["gnaws"] > 0.0:
		var walls: Array = simulation.state.towers.map(func(tower: Tower) -> int: return _grid.raft_at(tower.cell))
		if has_tower:
			walls.append(PLANNED)
		_eat(walls)
	else:
		_charge(simulation, lane)


## Empty rafts are water for the beaver, but each one is a meal.
func _eat(walls: Array) -> void:
	var baits: PackedInt32Array = _layer.duplicate()
	for i: int in SimGrid.CELLS:
		if walls.has(_layer[i]):
			baits[i] = -1
		else:
			_layer[i] = -1
	_steps = _grid.compute_field(1, _layer)
	_cell = _grid.entries[0]
	for entry: Vector2i in _grid.entries:
		if _steps[SimGrid.index(entry)] < _steps[SimGrid.index(_cell)]:
			_cell = entry
	var eaten: Array[int] = [-1]
	while _cell != SimGrid.NO_CELL and cells.size() < LONGEST:
		cells.append(SimGrid.center(_cell))
		crossed[_cell] = true
		var next: Vector2i = SimGrid.next_cell(_steps, _cell, _heading)
		if next != SimGrid.NO_CELL and not eaten.has(baits[SimGrid.index(next)]):
			eaten.append(baits[SimGrid.index(next)])
			_stay(_data["gnaws"])
		_heading = next - _cell
		_cell = next


## The walrus sails along its lane until a good run, then always by the shortest way. A
## run ends against a bank or a slab, that breaks unless a rune of cold holds it.
func _charge(simulation: Simulation, lane: PackedVector2Array) -> void:
	var rule: Dictionary = _data["charge"]
	_steps = _grid.compute_field(1, _layer)
	_cell = Vector2i(lane[0].floor())
	var on_lane: int = 0
	var waited: float = 0.0
	while _cell != SimGrid.NO_CELL and cells.size() < LONGEST:
		cells.append(SimGrid.center(_cell))
		crossed[_cell] = true
		waited += 1.0 / _data["speed"]
		var next: Vector2i = SimGrid.next_cell(_steps, _cell, _heading)
		if on_lane >= 0:
			on_lane += 1
			next = Vector2i(lane[on_lane].floor()) if on_lane < lane.size() else SimGrid.NO_CELL
		if next == SimGrid.NO_CELL:
			return
		_heading = next - _cell
		if waited < rule["interval"] or not _is_good_run():
			_cell = next
			continue
		on_lane = -1
		_stay(rule["aim"])
		for cell: Vector2i in _slide():
			crossed[cell] = true
		if _steps[SimGrid.index(_cell)] == 0:
			cells.append(SimGrid.center(_cell))
			return
		_strike(simulation, _cell + _heading)
		_stay(rule["stun"])
		waited = 0.0
		next = SimGrid.next_cell(_steps, _cell, _heading)
		_heading = next - _cell
		_cell = next


func _slide() -> Array[Vector2i]:
	var run: Array[Vector2i] = []
	while _steps[SimGrid.index(_cell)] > 0 and _is_open(_cell + _heading):
		_cell += _heading
		run.append(_cell)
	return run


## The same rule as in SimActs: at least two cells, and closer to the shore.
func _is_good_run() -> bool:
	var start: Vector2i = _cell
	_slide()
	var end: Vector2i = _cell
	_cell = start
	return maxi(absi(end.x - start.x), absi(end.y - start.y)) >= SimActs.SHORTEST_RUN and _steps[SimGrid.index(end)] < _steps[SimGrid.index(start)]


func _is_open(cell: Vector2i) -> bool:
	return _grid.inside(cell) and _grid.terrain[SimGrid.index(cell)] == SimGrid.Terrain.WATER and _layer[SimGrid.index(cell)] < 0


func _strike(simulation: Simulation, cell: Vector2i) -> void:
	var slab: int = _layer[SimGrid.index(cell)] if _grid.inside(cell) else -1
	if slab < 0 or (slab != PLANNED and SimIce.is_held(simulation.state, slab)):
		return
	for i: int in SimGrid.CELLS:
		if _layer[i] == slab:
			_layer[i] = -1
	_steps = _grid.compute_field(1, _layer)


func _stay(seconds: float) -> void:
	_owed += seconds * _data["speed"]
	while _owed >= 0.5:
		cells.append(SimGrid.center(_cell))
		_owed -= 1.0
