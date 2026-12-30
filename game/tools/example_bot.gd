extends Bot
## Simple player used as an example and by the smoke tests. It builds on the
## spots that see most of the route, fuses its runes on the towers of one type and
## upgrades with the spare gold.
##
## Arguments: "towers" (build order, repeated), "main" (type that gets the
## runes), "rafts" (bool), "early" (bool: calls waves with enemies still around).

const RAFTS_AFTER := 2
## Cells of a new route that the towers must gain to make a raft worth its price.
const RAFT_GAIN := 1.0

## One purchase in three strikes who flies, as the game announces them. Same order as
## BEGINNER in qa/balance.py.
var _order: Array = ["spearman", "archer", "eagle_peak", "spearman", "archer", "eagle_peak", "stone_idol", "catapult", "storm_totem", "brazier"]
var _main: String = "spearman"
var _use_rafts := true
var _call_early := false
var _built: int = 0
## Waves already started at the last purchase of a raft: one for each pause.
var _raft_wave: int = -1


func start(simulation: Simulation) -> void:
	_order = arguments.get("towers", _order)
	_main = arguments.get("main", _main)
	_use_rafts = arguments.get("rafts", _use_rafts)
	_call_early = arguments.get("early", _call_early)


func act(simulation: Simulation) -> void:
	while not simulation.state.offers.is_empty():
		simulation.apply({"type": "choose_rune", "choice": 0})
	_inscribe(simulation)
	if _use_rafts and _built >= RAFTS_AFTER and not simulation.state.has_enemies() and _raft_wave != simulation.state.waves_started:
		_raft_wave = simulation.state.waves_started
		_buy_raft(simulation)
	while _build_next(simulation) or _upgrade_one(simulation):
		pass
	if not simulation.state.has_enemies() or _call_early:
		simulation.apply({"type": "start_wave"})


## Buys the affordable raft that takes the enemies closest to the towers.
func _buy_raft(simulation: Simulation) -> void:
	var best: Dictionary = {}
	var best_worth: float = _worth(simulation, simulation.routes()) + RAFT_GAIN
	for raft: int in simulation.state.rafts.size():
		if simulation.state.gold < simulation.raft_cost(raft):
			continue
		for y: int in simulation.state.grid.height:
			for x: int in simulation.state.grid.width:
				for rotation: int in 4:
					var preview: Dictionary = simulation.preview_raft(raft, Vector2i(x, y), rotation)
					var worth: float = _worth(simulation, preview["routes"]) if preview["error"] == "" else 0.0
					if worth > best_worth:
						best_worth = worth
						best = {"type": "place_raft", "raft": raft, "cell": Vector2i(x, y), "rotation": rotation}
	if not best.is_empty():
		simulation.apply(best)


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
	if simulation.apply({"type": "build", "tower": type, "cell": cell}) != "":
		return false
	_built += 1
	return true


## The next of the order that is unlocked; the first tower of the level while none of
## the order is. Empty when there is nothing to build.
func _next_type(simulation: Simulation) -> String:
	if _built >= 10:
		return ""
	var candidates: Array = range(_order.size()).map(func(i: int) -> String: return _order[(_built + i) % _order.size()])
	candidates = candidates.filter(func(type: String) -> bool: return simulation.state.unlocked.has(type))
	if candidates.is_empty():
		candidates = [simulation.state.unlocked[0]]
	return candidates[0]


func _best_cell(simulation: Simulation, type: String) -> Vector2i:
	var reach: float = simulation.state.content.towers[type]["grades"][0]["range"]
	var routes: Array[Array] = simulation.routes()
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
	if _built < 5 and _next_type(simulation) != "":
		return false
	for tower: Tower in simulation.state.towers:
		if simulation.apply({"type": "upgrade", "cell": tower.cell}) == "":
			return true
	return false
