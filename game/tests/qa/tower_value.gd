extends RefCounted
## Rough estimate of how much a defence can hurt the waves still to come. The
## bot compares purchases with it. It reads the game data, so it follows every
## balance change without edits.

const BUILD := "build"
const UPGRADE := "upgrade"
## Enemies hit on average by one square cell of blast, and accuracy of lobbed shots.
const CROWD := 0.9
const LOB_REFERENCE_SPEED := 1.0
## Extra strength given by each rune in effect.
const RUNE_BONUS := 0.45

var _simulation: Simulation
var _content: Content
## Factor of each tower type: 0 forbids it, 1 trusts the estimate, "*"
## stands for the types not named. Empty allows all.
var _weights: Dictionary
## Cells of the current route and of the straight flight.
var _route: Array[Vector2] = []
var _flight: Array[Vector2] = []
var _exposure: Dictionary[Array, float] = {}


func _init(simulation: Simulation, weights: Dictionary) -> void:
	_simulation = simulation
	_content = simulation.state.content
	_weights = weights
	refresh_route()


## To be called after every raft.
func refresh_route() -> void:
	_exposure.clear()
	_flight.clear()
	_route = centers(_simulation.routes())
	var from: Vector2 = _route[0]
	var to: Vector2 = SimGrid.center(_simulation.state.grid.shore[0])
	for i: int in ceili(from.distance_to(to)) + 1:
		_flight.append(from.move_toward(to, i))


func route_length() -> int:
	return _route.size()


static func centers(routes: Array[Array]) -> Array[Vector2]:
	var result: Array[Vector2] = []
	for route: Array in routes:
		for cell: Vector2i in route:
			result.append(SimGrid.center(cell))
	return result


## The raft whose route helps the present towers most for its price, with its
## "ratio", or empty. The value of the new building places is not counted.
func best_raft(rafts: Array[Dictionary]) -> Dictionary:
	var towers: Array[Dictionary] = _current_towers()
	var threats: Array[Dictionary] = _threats()
	var before: float = _score(towers, threats)
	var best: Dictionary = {}
	var present: Array[Vector2] = _route
	for raft: Dictionary in rafts:
		if raft["route"] == present:
			continue
		_route = raft["route"]
		_exposure.clear()
		var ratio: float = (_score(towers, threats) - before) / raft["cost"]
		if ratio > best.get("ratio", 0.0):
			best = raft.merged({"ratio": ratio})
	_route = present
	_exposure.clear()
	return best


## The purchase with the best gain for its price, among those that cost at most
## `budget`: {"command", "cost", "ratio"}, or empty.
func best_purchase(budget: int, max_towers: int) -> Dictionary:
	var towers: Array[Dictionary] = _current_towers()
	var threats: Array[Dictionary] = _threats()
	var before: float = _score(towers, threats)
	var best: Dictionary = {}
	for i: int in towers.size():
		var tower: Tower = towers[i]["tower"]
		var cost: int = _simulation.upgrade_cost(tower)
		if cost < 0 or cost > budget or _weight(tower.type) <= 0.0:
			continue
		var better: Array[Dictionary] = towers.duplicate()
		better[i] = towers[i].duplicate()
		better[i]["grade"] = tower.grade + 1
		best = _better(best, {"type": UPGRADE, "cell": tower.cell}, cost, _score(better, threats) - before)
	if towers.size() >= max_towers:
		return best
	for type: String in _content.towers:
		var cost: int = _simulation.build_cost(type)
		if cost > budget or _weight(type) <= 0.0:
			continue
		for cell: Vector2i in _free_cells():
			var more: Array[Dictionary] = towers.duplicate()
			more.append({"type": type, "cell": cell, "grade": 1, "runes": _simulation.state.inscriptions[type]})
			best = _better(best, {"type": BUILD, "tower": type, "cell": cell}, cost, _score(more, threats) - before)
	return best


## Estimated strength of each tower type in the current defence.
func strength_by_type() -> Dictionary:
	var result: Dictionary = {}
	var towers: Array[Dictionary] = _current_towers()
	for entry: Dictionary in towers:
		for threat: Dictionary in _threats():
			SimStats.add(result, entry["type"], (_damage(entry, towers, threat) + _burn(entry, towers, threat)) * threat["weight"])
	return result


func _better(best: Dictionary, command: Dictionary, cost: int, gain: float) -> Dictionary:
	var ratio: float = gain / cost
	if gain <= 0.0 or (not best.is_empty() and ratio <= best["ratio"]):
		return best
	return {"command": command, "cost": cost, "ratio": ratio}


func _weight(type: String) -> float:
	return 1.0 if _weights.is_empty() else _weights.get(type, _weights.get("*", 0.0))


func _current_towers() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for tower: Tower in _simulation.state.towers:
		result.append({"tower": tower, "type": tower.type, "cell": tower.cell, "grade": tower.grade, "runes": tower.runes})
	return result


func _free_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for y: int in SimGrid.HEIGHT:
		for x: int in SimGrid.WIDTH:
			var cell := Vector2i(x, y)
			if _simulation.state.grid.is_buildable(cell) and not _simulation.state.tower_at.has(cell):
				result.append(cell)
	return result


## One entry per enemy type of the next two waves, or of the last one.
func _threats() -> Array[Dictionary]:
	var waves: Array = _simulation.state.level["waves"]
	var first: int = clampi(_simulation.state.waves_started, 0, waves.size() - 1)
	var found: Dictionary = {}
	for index: int in range(first, mini(first + 2, waves.size())):
		for group: Dictionary in waves[index]["groups"]:
			var data: Dictionary = _content.enemies[group["enemy"]]
			var entry: Dictionary = found.get(group["enemy"], {"data": data, "hp": 0.0, "weight": 0.0})
			entry["hp"] = maxf(entry["hp"], data["hp"] * waves[index]["hp_factor"])
			entry["weight"] += float(group["count"]) * data["vikings"]
			found[group["enemy"]] = entry
	var result: Array[Dictionary] = []
	result.assign(found.values())
	return result


## Concave in the damage, so that covering a weak side is worth more than
## adding to a strong one.
func _score(towers: Array[Dictionary], threats: Array[Dictionary]) -> float:
	var total: float = 0.0
	for threat: Dictionary in threats:
		var damage: float = 0.0
		# Flames on the same enemy do not add up: at most the strongest burns all the way.
		var burning: float = 0.0
		var burning_limit: float = 0.0
		for entry: Dictionary in towers:
			damage += _damage(entry, towers, threat)
			burning += _burn(entry, towers, threat)
			burning_limit = maxf(burning_limit, _burn_limit(entry, towers, threat))
		damage += minf(burning, burning_limit)
		total += threat["weight"] * log(1.0 + 3.0 * damage / threat["hp"])
	return total


## Damage of the shots of one tower on one enemy of a type along its whole way.
func _damage(entry: Dictionary, towers: Array[Dictionary], threat: Dictionary) -> float:
	var tower: Dictionary = _content.towers[entry["type"]]
	var attack: Dictionary = tower["attack"]
	var enemy: Dictionary = threat["data"]
	if attack.is_empty() or not attack["targets"].has(enemy["layer"]):
		return 0.0
	var grade: Dictionary = tower["grades"][entry["grade"] - 1]
	var seconds: float = _tiles_in_range(entry["cell"], grade["range"], enemy["layer"]) / enemy["speed"]
	if seconds <= 0.0:
		return 0.0
	var hit: float = maxf(grade["damage"] - enemy["armor"], _content.rules["min_damage"])
	if attack["delivery"] == "lob":
		hit *= (1.0 + CROWD * attack["area"]) * minf(1.0, LOB_REFERENCE_SPEED / (enemy["speed"] * attack["flight_time"] + 0.4))
	return hit * seconds / grade["cooldown"] * _trust(entry, towers)


## Same, for the flames that the tower leaves.
func _burn(entry: Dictionary, towers: Array[Dictionary], threat: Dictionary) -> float:
	var tower: Dictionary = _content.towers[entry["type"]]
	var grade: Dictionary = tower["grades"][entry["grade"] - 1]
	if grade["burn_dps"] <= 0.0 or not tower["attack"]["targets"].has(threat["data"]["layer"]):
		return 0.0
	var seconds: float = _tiles_in_range(entry["cell"], grade["range"], threat["data"]["layer"]) / threat["data"]["speed"]
	return 0.0 if seconds <= 0.0 else grade["burn_dps"] * (seconds + tower["attack"]["burn_duration"]) * _trust(entry, towers)


func _burn_limit(entry: Dictionary, towers: Array[Dictionary], threat: Dictionary) -> float:
	var dps: float = _content.towers[entry["type"]]["grades"][entry["grade"] - 1]["burn_dps"]
	return dps * _route.size() / threat["data"]["speed"] * _trust(entry, towers)


func _trust(entry: Dictionary, towers: Array[Dictionary]) -> float:
	return (1.0 + RUNE_BONUS * _runes_in_effect(entry, towers)) * _weight(entry["type"])


func _runes_in_effect(entry: Dictionary, towers: Array[Dictionary]) -> int:
	var received: int = 0
	for other: Dictionary in towers:
		var sent: int = _content.towers[other["type"]]["grades"][other["grade"] - 1]["runes_transmitted"]
		var gap: Vector2i = (other["cell"] - entry["cell"]).abs()
		if sent > 0 and maxi(gap.x, gap.y) == 1:
			received = maxi(received, mini(sent, other["runes"].size()))
	return entry["runes"].size() + received


func _tiles_in_range(cell: Vector2i, reach: float, layer: String) -> float:
	var key: Array = [cell, reach, layer == "flying"]
	if not _exposure.has(key):
		var center: Vector2 = SimGrid.center(cell)
		var path: Array[Vector2] = _flight if layer == "flying" else _route
		_exposure[key] = float(path.filter(func(pos: Vector2) -> bool: return pos.distance_to(center) <= reach).size())
	return _exposure[key]
