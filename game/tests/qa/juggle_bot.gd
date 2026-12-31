extends "res://tests/qa/style_bot.gd"
## The style bot that also moves the boats around during a wave (D-067): it places the raft
## that lengthens most the way of those on the field and, with Njord's beard, takes
## it back as soon as that lengthens it again or the wave is over.
##
## Arguments, besides those of the style: "least", "removes" and "from", explained below.

## Tiles more for each boat, weighed by its vikings and by the life left, that make a coin
## worth spending.
var _least: float = 4.0
var _removes := true
## First wave to do it in: before, the coins are for the towers.
var _from: int = 1
var _mine: Array[Vector2i] = []
var _next_look: int = 0


func start(simulation: Simulation) -> void:
	_least = arguments.get("least", _least)
	_removes = arguments.get("removes", _removes)
	_from = arguments.get("from", _from)
	arguments.erase("from")
	arguments.erase("least")
	arguments.erase("removes")
	super(simulation)


func act(simulation: Simulation) -> void:
	var state: SimState = simulation.state
	# Before the rest, which calls the next wave.
	if not state.has_enemies():
		_take_back(simulation, [])
	super(simulation)
	if state.tick < _next_look or state.waves_started < _from:
		return
	_next_look = state.tick + SimState.TICK_RATE / 2
	var boats: Array = state.enemies.filter(func(enemy: Enemy) -> bool: return enemy.alive and enemy.layer != Enemy.LAYER_FLYING and state.grid.inside(enemy.next)) if state.has_enemies() else []
	_take_back(simulation, boats)
	if boats.is_empty():
		return
	var best: Dictionary = {}
	var most: float = _least
	for raft: int in state.rafts.size():
		if state.rafts[raft] == SimBazaar.EMPTY or simulation.raft_cost(raft) > state.gold:
			continue
		for y: int in state.grid.height:
			for x: int in state.grid.width:
				for rotation: int in 4:
					var cells: Array[Vector2i] = SimCommands.raft_cells(state, raft, Vector2i(x, y), rotation)
					if cells.any(func(cell: Vector2i) -> bool: return SimCommands.raft_cell_error(state, cell) != ""):
						continue
					var worth: float = _longer(state, boats, state.grid.with_raft(cells)) / simulation.raft_cost(raft)
					if worth > most and simulation.preview_raft(raft, Vector2i(x, y), rotation)["error"] == "":
						most = worth
						best = {"type": "place_raft", "raft": raft, "cell": Vector2i(x, y), "rotation": rotation}
	if not best.is_empty() and simulation.apply(best) == "":
		_mine.append(_first_cell(state))


func _take_back(simulation: Simulation, boats: Array) -> void:
	var state: SimState = simulation.state
	if not _removes or state.boons.raft_refund <= 0.0:
		return
	for cell: Vector2i in _mine.duplicate():
		var number: int = state.grid.raft_at(cell)
		if number < 0:
			_mine.erase(cell)
			continue
		var layer: PackedInt32Array = state.grid.raft.duplicate()
		for covered: Vector2i in state.grid.raft_cells(number):
			layer[SimGrid.index(covered)] = -1
		if (not state.has_enemies() or _longer(state, boats, layer) > 0.0) and simulation.apply({"type": "remove_raft", "cell": cell}) == "":
			_mine.erase(cell)


static func _first_cell(state: SimState) -> Vector2i:
	return state.grid.raft_cells(state.rafts_bought - 1)[0]


static func _longer(state: SimState, boats: Array, layer: PackedInt32Array) -> float:
	var fields: Dictionary = {}
	var sum: float = 0.0
	for enemy: Enemy in boats:
		if not fields.has(enemy.size):
			fields[enemy.size] = [state.grid.field(enemy.size), state.grid.compute_field(enemy.size, layer)]
		var at: int = SimGrid.index(enemy.next)
		var before: int = fields[enemy.size][0][at]
		var after: int = fields[enemy.size][1][at]
		if before >= 0 and after >= 0 and after < 10000:
			sum += (after - before) * enemy.vikings * clampf(enemy.hp / enemy.max_hp, 0.0, 1.0)
	return sum

