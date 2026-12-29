extends Bot
## Simple player used as an example and by the smoke tests. It builds on the
## spots that see most of the route, fuses its runes on the towers of one type and
## upgrades with the spare gold.
##
## Arguments: "towers" (build order, repeated), "main" (type that gets the
## runes), "rafts" (bool), "early" (bool: calls waves as soon as possible).

const RAFTS_AFTER := 2
## Steps that a raft must add to the route to be worth its price.
const RAFT_GAIN := 3

var _order: Array = ["lookout", "brazier", "lookout", "catapult"]
var _main: String = "lookout"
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
	if simulation.state.phase == SimState.PHASE_READY or _call_early:
		simulation.apply({"type": "start_wave"})


## Buys the affordable raft that makes the route longest.
func _buy_raft(simulation: Simulation) -> void:
	var best: Dictionary = {}
	var best_length: int = simulation.routes()[0].size() + RAFT_GAIN - 1
	for raft: int in simulation.state.rafts.size():
		if simulation.state.gold < simulation.raft_cost(raft):
			continue
		for y: int in simulation.state.grid.height:
			for x: int in simulation.state.grid.width:
				for rotation: int in 4:
					var preview: Dictionary = simulation.preview_raft(raft, Vector2i(x, y), rotation)
					if preview["error"] == "" and preview["routes"][0].size() > best_length:
						best_length = preview["routes"][0].size()
						best = {"type": "place_raft", "raft": raft, "cell": Vector2i(x, y), "rotation": rotation}
	if not best.is_empty():
		simulation.apply(best)


## Each rune goes on the first tower with a free slot, those of the main type before.
func _inscribe(simulation: Simulation) -> void:
	var towers: Array = simulation.state.towers.filter(func(tower: Tower) -> bool: return tower.type == _main)
	towers += simulation.state.towers.filter(func(tower: Tower) -> bool: return tower.type != _main and tower.profile != null)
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


## The next of the order that is unlocked and below its limit; the first tower of
## the level while none of the order is unlocked. Empty when there is nothing to build.
func _next_type(simulation: Simulation) -> String:
	if _built >= 10:
		return ""
	var candidates: Array = range(_order.size()).map(func(i: int) -> String: return _order[(_built + i) % _order.size()])
	candidates = candidates.filter(func(type: String) -> bool: return simulation.state.unlocked.has(type))
	if candidates.is_empty():
		candidates = [simulation.state.unlocked[0]]
	for type: String in candidates:
		if simulation.tower_count(type) < simulation.tower_limit(type):
			return type
	return ""


func _best_cell(simulation: Simulation, type: String) -> Vector2i:
	var reach: float = simulation.state.content.towers[type]["grades"][0]["range"]
	var route: Array = simulation.routes()[0]
	var best := SimGrid.NO_CELL
	var best_score: int = -1
	for y: int in simulation.state.grid.height:
		for x: int in simulation.state.grid.width:
			var cell := Vector2i(x, y)
			if not simulation.state.grid.is_buildable(cell) or simulation.state.tower_at.has(cell):
				continue
			var score: int = 0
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
