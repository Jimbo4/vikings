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
## Rafts are too many to try them all: a quick look keeps the most promising.
const QUICK_REACH := 2.8
const RAFTS_TRIED := 12

var _simulation: Simulation
var _content: Content
## Factor of each tower type: 0 forbids it, 1 trusts the estimate, "*"
## stands for the types not named. Empty allows all.
var _weights: Dictionary
## Cells of the current route, then of the routes that the purchases are judged on:
## where ice comes and goes there is one for each group of floes (`_ways` of them).
var _present: Array[Vector2] = []
var _route: Array[Vector2] = []
var _ways: int = 1
## Straight flight.
var _flight: Array[Vector2] = []
var _exposure: Dictionary[Array, float] = {}
## Tower of the start, trusted by every style until one of its own is unlocked.
var _opening: String = ""


func _init(simulation: Simulation, weights: Dictionary) -> void:
	_simulation = simulation
	_content = simulation.state.content
	_weights = weights
	refresh()


## To be called before new purchases: rafts change the route, guardians the towers.
func refresh() -> void:
	var has_choice: bool = _content.towers.keys().any(func(type: String) -> bool:
		return not _content.towers[type]["attack"].is_empty() and _base_weight(type) > 0.0 and not _is_locked(type))
	_opening = "" if has_choice else _simulation.state.unlocked[0]
	_exposure.clear()
	_flight.clear()
	_present = centers(_simulation.routes())
	_ways = SimGrid.FLOES.size() if _simulation.state.grid.has_floes() else 1
	_route = _routes_with([])
	var from: Vector2 = _present[0]
	var to: Vector2 = SimGrid.center(_simulation.state.grid.shore[0])
	for i: int in ceili(from.distance_to(to)) + 1:
		_flight.append(from.move_toward(to, i))


func route_length() -> int:
	return _present.size()


## The routes after placing a raft on `cells`, or a tower that melts the ice within
## `reach` of `warmth`.
func _routes_with(cells: Array[Vector2i], warmth := Vector2.ZERO, reach: float = 0.0) -> Array[Vector2]:
	var grid: SimGrid = _simulation.state.grid
	var rafts: PackedInt32Array = grid.with_raft(cells)
	var routes: Array[Array] = []
	for group: int in SimGrid.FLOES.values().slice(0, _ways):
		var ice: PackedByteArray = grid.whole_ice(group)
		for cell: Vector2i in grid.floes:
			if SimGrid.center(cell).distance_to(warmth) <= reach or _is_warm(cell):
				ice[SimGrid.index(cell)] = 0
		var field: PackedInt32Array = grid.compute_field(1, rafts, ice)
		for entry: Vector2i in grid.entries:
			routes.append(SimGrid.route(field, entry))
	return centers(routes)


func _is_warm(cell: Vector2i) -> bool:
	return _simulation.state.towers.any(func(tower: Tower) -> bool:
		return _content.towers[tower.type]["melts_ice"] and tower.pos.distance_to(SimGrid.center(cell)) <= tower.profile.attack_range)


static func centers(routes: Array[Array]) -> Array[Vector2]:
	var result: Array[Vector2] = []
	for route: Array in routes:
		for cell: Vector2i in route:
			result.append(SimGrid.center(cell))
	return result


## The raft that helps most for its price, with its "ratio", or empty: alone, for
## the route that it changes, or together with a tower standing on it. The price
## of both must fit in the gold.
func best_raft(rafts: Array[Dictionary], can_build: bool) -> Dictionary:
	var towers: Array[Dictionary] = _current_towers()
	var threats: Array[Dictionary] = _threats()
	var best: Dictionary = {}
	var present: Array[Vector2] = _route
	var before: float = _score(towers, threats)
	for raft: Dictionary in _most_promising(rafts):
		_route = _routes_with(raft["cells"])
		_exposure.clear()
		var ratio: float = (_score(towers, threats) - before) / maxi(raft["cost"], 1)
		for type: String in _content.towers:
			var cost: int = raft["cost"] + _simulation.build_cost(type)
			if not can_build or cost > _simulation.state.gold or _weight(type) <= 0.0 or not _is_allowed(type):
				continue
			for cell: Vector2i in raft["cells"]:
				var more: Array[Dictionary] = towers.duplicate()
				more.append(_new_tower(type, cell))
				ratio = maxf(ratio, (_score(more, threats) - before) / cost)
		if ratio > best.get("ratio", 0.0):
			best = raft.merged({"ratio": ratio})
	_route = present
	_exposure.clear()
	return best


## Rafts that let the towers in place, and one on the raft, see the most cells of
## the route for the price.
func _most_promising(rafts: Array[Dictionary]) -> Array[Dictionary]:
	var ranked: Array[Array] = []
	for i: int in rafts.size():
		var route: Array[Vector2] = rafts[i]["route"]
		var seen: int = 0
		for cell: Vector2i in rafts[i]["cells"]:
			seen = maxi(seen, _cells_near(cell, route))
		for tower: Tower in _simulation.state.towers:
			seen += _cells_near(tower.cell, route) - _cells_near(tower.cell, _present)
		ranked.append([rafts[i]["cost"] - seen, i])
	ranked.sort()
	var result: Array[Dictionary] = []
	for entry: Array in ranked.slice(0, RAFTS_TRIED):
		result.append(rafts[entry[1]])
	return result


static func _cells_near(cell: Vector2i, route: Array[Vector2]) -> int:
	var center: Vector2 = SimGrid.center(cell)
	return route.filter(func(pos: Vector2) -> bool: return pos.distance_to(center) <= QUICK_REACH).size()


func _new_tower(type: String, cell: Vector2i) -> Dictionary:
	return {"type": type, "cell": cell, "grade": 1, "runes": _simulation.state.inscriptions[type]}


## The purchase with the best gain for its price, among those that cost at most
## `budget`: {"command", "cost", "ratio"}, or empty.
func best_purchase(budget: int, max_towers: int) -> Dictionary:
	var towers: Array[Dictionary] = _current_towers()
	var threats: Array[Dictionary] = _threats()
	var before: float = _score(towers, threats)
	var best: Dictionary = {}
	var present: Array[Vector2] = _route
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
		if cost > budget or _weight(type) <= 0.0 or not _is_allowed(type):
			continue
		for cell: Vector2i in _free_cells():
			var more: Array[Dictionary] = towers.duplicate()
			more.append(_new_tower(type, cell))
			var melts: bool = _ways > 1 and _content.towers[type]["melts_ice"]
			if melts:
				_route = _routes_with([], SimGrid.center(cell), _reach(_content.towers[type]["grades"][0]))
				_exposure.clear()
			best = _better(best, {"type": BUILD, "tower": type, "cell": cell}, cost, _score(more, threats) - before)
			if melts:
				_route = present
				_exposure.clear()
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


func _is_locked(type: String) -> bool:
	return not _simulation.state.unlocked.has(type)


## Unlocked and below the limit of its type (D-030).
func _is_allowed(type: String) -> bool:
	return not _is_locked(type) and _simulation.tower_count(type) < _simulation.tower_limit(type)


func _weight(type: String) -> float:
	return 1.0 if type == _opening else _base_weight(type)


func _base_weight(type: String) -> float:
	return 1.0 if _weights.is_empty() else _weights.get(type, _weights.get("*", 0.0))


func _current_towers() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for tower: Tower in _simulation.state.towers:
		result.append({"tower": tower, "type": tower.type, "cell": tower.cell, "grade": tower.grade, "runes": tower.runes})
	return result


func _free_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for y: int in _simulation.state.grid.height:
		for x: int in _simulation.state.grid.width:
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
		var guardian: Dictionary = waves[index]["guardian"]
		for group: Dictionary in waves[index]["groups"] + ([] if guardian.is_empty() else [guardian.merged({"count": 1})]):
			var data: Dictionary = _content.enemies[group["enemy"]]
			var entry: Dictionary = found.get(group["enemy"], {"data": data, "hp": 0.0, "weight": 0.0})
			entry["hp"] = maxf(entry["hp"], _health(data) * waves[index]["hp_factor"])
			entry["weight"] += float(group["count"]) * data["vikings"]
			found[group["enemy"]] = entry
	var result: Array[Dictionary] = []
	result.assign(found.values())
	return result


## Damage needed to stop one enemy. A serpent falls with its head, which the body
## protects, or piece by piece.
static func _health(data: Dictionary) -> float:
	var segments: Dictionary = data["segments"]
	if segments.is_empty():
		return data["hp"]
	return minf(data["hp"] / segments["head_guard"], data["hp"] + segments["body_count"] * segments["body_hp"] + segments["tail_hp"])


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
	var tiles: float = _tiles_in_range(entry["cell"], _reach(grade), enemy["layer"])
	if tiles <= 0.0:
		return 0.0
	var seconds: float = (tiles + _tiles_again(entry, towers, enemy)) / enemy["speed"]
	var hit: float = maxf(grade["damage"] - enemy["armor"], _content.rules["min_damage"])
	if attack["bleed_ratio"] > 0.0:
		var stacked: float = minf(attack["bleed_duration"], grade["cooldown"] * _content.statuses["bleeding"]["max_stacks"])
		hit *= 1.0 + attack["bleed_ratio"] * stacked
	if attack["delivery"] == "lob":
		hit *= (1.0 + CROWD * attack["area"]) * minf(1.0, LOB_REFERENCE_SPEED / (enemy["speed"] * attack["flight_time"] + 0.4))
	elif attack["delivery"] == "wave":
		hit *= 1.0 + CROWD * _reach(grade)
	return hit * seconds / grade["cooldown"] * _trust(entry, towers)


## Same, for the flames that the tower leaves.
func _burn(entry: Dictionary, towers: Array[Dictionary], threat: Dictionary) -> float:
	var tower: Dictionary = _content.towers[entry["type"]]
	var grade: Dictionary = tower["grades"][entry["grade"] - 1]
	if grade["burn_dps"] <= 0.0 or not tower["attack"]["targets"].has(threat["data"]["layer"]):
		return 0.0
	var seconds: float = _tiles_in_range(entry["cell"], _reach(grade), threat["data"]["layer"]) / threat["data"]["speed"]
	return 0.0 if seconds <= 0.0 else grade["burn_dps"] * (seconds + tower["attack"]["burn_duration"]) * _trust(entry, towers)


func _burn_limit(entry: Dictionary, towers: Array[Dictionary], threat: Dictionary) -> float:
	var dps: float = _content.towers[entry["type"]]["grades"][entry["grade"] - 1]["burn_dps"]
	return dps * _route.size() / _ways / threat["data"]["speed"] * _trust(entry, towers)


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
		var near: Callable = func(pos: Vector2) -> bool: return pos.distance_to(center) <= reach
		_exposure[key] = float(path.filter(near).size()) / (1 if layer == "flying" else _ways)
	return _exposure[key]


func _reach(grade: Dictionary) -> float:
	return grade["range"] * _simulation.state.boons.reach


## Tiles in range of a tower that an enemy sails twice, because others push it back.
func _tiles_again(entry: Dictionary, towers: Array[Dictionary], enemy: Dictionary) -> float:
	if not enemy["segments"].is_empty():
		return 0.0
	var again: float = 0.0
	var fading: float = _content.rules["push"]["repeat_factor"]
	var reach: float = _reach(_content.towers[entry["type"]]["grades"][entry["grade"] - 1])
	for other: Dictionary in towers:
		var tower: Dictionary = _content.towers[other["type"]]
		if tower["attack"].is_empty() or not tower["attack"]["targets"].has(enemy["layer"]):
			continue
		var grade: Dictionary = tower["grades"][other["grade"] - 1]
		if grade["push"] > 0.0 and Vector2(other["cell"]).distance_to(entry["cell"]) <= reach:
			var pushes: float = _tiles_in_range(other["cell"], _reach(grade), enemy["layer"]) / enemy["speed"] / grade["cooldown"]
			again += grade["push"] / enemy["size"] * (1.0 - pow(fading, pushes)) / (1.0 - fading)
	return again
