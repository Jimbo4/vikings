extends Bot
## Simple player used as an example and by the smoke tests. It builds on the
## spots that see most of the route, fuses its runes on the towers of one type and
## upgrades with the spare gold.
##
## Arguments: "towers" (build order, repeated), "main" (type that gets the
## runes), "rafts" (bool).

const RAFTS_AFTER := 2
## Cells of a new route that the towers must gain to make a raft worth its price.
const RAFT_GAIN := 1.0
## An entry counts from this many waves before it opens: its sign tells when.
const SEES_AHEAD := 2
const MOST_TOWERS := 10
## Towers kept for each entry that is not seen yet.
const FOR_EACH_ENTRY := 2
const FIRST_TOWERS := 4
## Towers that strike boats along each route, and cells of it that they must see.
const FOR_EACH_ROUTE := 2
const CELLS_SEEN := 3

## One purchase in three strikes who flies, as the game announces them. Same order as
## BEGINNER in qa/balance.py.
var _order: Array = ["spearman", "archer", "eagle_peak", "spearman", "archer", "eagle_peak", "stone_idol", "catapult", "storm_totem", "brazier"]
var _main: String = "spearman"
var _use_rafts := true
## Waves already started at the last purchase of a raft: one for each pause.
var _raft_wave: int = -1


func start(simulation: Simulation) -> void:
	_order = arguments.get("towers", _order)
	_main = arguments.get("main", _main)
	_use_rafts = arguments.get("rafts", _use_rafts)


func act(simulation: Simulation) -> void:
	while not simulation.state.offers.is_empty():
		simulation.apply({"type": "choose_rune", "choice": 0})
	_inscribe(simulation)
	if _use_rafts and simulation.state.towers.size() >= RAFTS_AFTER and not simulation.state.has_enemies() and _raft_wave != simulation.state.waves_started:
		_raft_wave = simulation.state.waves_started
		_buy_raft(simulation)
	while _build_next(simulation) or _upgrade_one(simulation):
		pass
	if not simulation.state.has_enemies():
		simulation.apply({"type": "start_wave"})


## Buys the affordable raft that takes the enemies closest to the towers.
func _buy_raft(simulation: Simulation) -> void:
	var best: Dictionary = {}
	var best_worth: float = _worth(simulation, _open_routes(simulation, simulation.routes())) + RAFT_GAIN
	for raft: int in simulation.state.rafts.size():
		if simulation.state.gold < simulation.raft_cost(raft):
			continue
		for y: int in simulation.state.grid.height:
			for x: int in simulation.state.grid.width:
				for rotation: int in 4:
					var preview: Dictionary = simulation.preview_raft(raft, Vector2i(x, y), rotation)
					var worth: float = _worth(simulation, _open_routes(simulation, preview["routes"])) if preview["error"] == "" else 0.0
					if worth > best_worth:
						best_worth = worth
						best = {"type": "place_raft", "raft": raft, "cell": Vector2i(x, y), "rotation": rotation}
	if not best.is_empty():
		simulation.apply(best)


## The routes from the entries that are open, or about to.
func _open_routes(simulation: Simulation, routes: Array[Array]) -> Array[Array]:
	var open: Array[Vector2i] = _seen_entries(simulation)
	return routes.filter(func(route: Array) -> bool: return open.has(route[0]))


func _seen_entries(simulation: Simulation) -> Array[Vector2i]:
	var state: SimState = simulation.state
	var wave: int = mini(state.waves_started + SEES_AHEAD, state.level["waves"].size() - 1)
	var cells: Array[Vector2i] = []
	cells.assign(SimEntries.open_for(state.grid, state.level, wave, 1).map(func(entry: int) -> Vector2i: return state.grid.entries[entry]))
	return cells


## The routes to guard with the next tower: the one with fewest towers when they are too few,
## or all. The first towers go where they see most.
func _routes_to_guard(simulation: Simulation) -> Array[Array]:
	var routes: Array[Array] = _open_routes(simulation, simulation.routes())
	if simulation.state.towers.size() < FIRST_TOWERS:
		return routes
	var guards: Array = routes.map(func(route: Array) -> int:
		return simulation.state.towers.filter(func(tower: Tower) -> bool: return _strikes_boats(simulation, tower.type) and _sees(tower, route)).size())
	var fewest: int = guards.min()
	if fewest >= FOR_EACH_ROUTE:
		return routes
	var weakest: int = guards.find(fewest)
	return routes.slice(weakest, weakest + 1)


func _strikes_boats(simulation: Simulation, type: String) -> bool:
	return simulation.state.content.towers[type]["attack"]["targets"].has("floating")


## More than a corner of the route.
func _sees(tower: Tower, route: Array) -> bool:
	return route.filter(func(cell: Vector2i) -> bool: return tower.pos.distance_to(SimGrid.center(cell)) <= tower.profile.attack_range).size() >= CELLS_SEEN


## Cells of the average route that the towers can strike.
func _worth(simulation: Simulation, routes: Array[Array]) -> float:
	var covered: int = 0
	for route: Array in routes:
		for cell: Vector2i in route:
			for tower: Tower in simulation.state.towers:
				covered += int(tower.pos.distance_to(SimGrid.center(cell)) <= tower.profile.attack_range)
	return float(covered) / routes.size()


## Each rune goes on the first tower with a free slot, those of the main type before.
func _inscribe(simulation: Simulation) -> void:
	var towers: Array = simulation.state.towers.filter(func(tower: Tower) -> bool: return tower.type == _main)
	towers += simulation.state.towers.filter(func(tower: Tower) -> bool: return tower.type != _main)
	for rune: String in simulation.state.runes.duplicate():
		for tower: Tower in towers:
			if simulation.apply({"type": "inscribe", "rune": rune, "cell": tower.cell}) == "":
				break


func _build_next(simulation: Simulation) -> bool:
	var type: String = _next_type(simulation)
	if type == "" or simulation.state.gold < simulation.build_cost(type):
		return false
	var cell: Vector2i = _best_cell(simulation, type)
	return simulation.apply({"type": "build", "tower": type, "cell": cell}) == ""


## The first of the order that is unlocked and still missing, so that a tower which comes
## late is bought as soon as it can be; the first tower of the level while none of the
## order is unlocked. Empty when there is nothing to build.
func _next_type(simulation: Simulation) -> String:
	var unseen: int = simulation.state.grid.entries.size() - _seen_entries(simulation).size()
	if simulation.state.towers.size() >= MOST_TOWERS - FOR_EACH_ENTRY * unseen:
		return ""
	var order: Array = _order.filter(func(type: String) -> bool: return simulation.state.unlocked.has(type))
	if order.is_empty():
		return simulation.state.unlocked[0]
	var owned: Array = simulation.state.towers.map(func(tower: Tower) -> String: return tower.type)
	var next: int = 0
	while owned.has(order[next % order.size()]):
		owned.erase(order[next % order.size()])
		next += 1
	return order[next % order.size()]


func _best_cell(simulation: Simulation, type: String) -> Vector2i:
	var reach: float = simulation.state.content.towers[type]["grades"][0]["range"]
	var routes: Array[Array] = _routes_to_guard(simulation)
	var best := SimGrid.NO_CELL
	var best_score: int = -1
	for y: int in simulation.state.grid.height:
		for x: int in simulation.state.grid.width:
			var cell := Vector2i(x, y)
			if not simulation.state.grid.is_buildable(cell) or simulation.state.tower_at.has(cell):
				continue
			var score: int = 0
			for route: Array in routes:
				for step: Vector2i in route:
					if Vector2(step).distance_to(cell) <= maxf(reach, 1.5):
						score += 1
			if score > best_score:
				best_score = score
				best = cell
	return best


func _upgrade_one(simulation: Simulation) -> bool:
	if simulation.state.towers.size() < 5 and _next_type(simulation) != "":
		return false
	for tower: Tower in simulation.state.towers:
		if simulation.apply({"type": "upgrade", "cell": tower.cell}) == "":
			return true
	return false
