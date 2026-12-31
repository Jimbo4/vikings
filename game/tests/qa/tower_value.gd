extends RefCounted
## Rough estimate of how much a defence can hurt the waves still to come. The
## bot compares purchases with it. It reads the game data, so it follows every
## balance change without edits.

const BossWalk := preload("res://tests/qa/boss_walk.gd")
const BUILD := "build"
const UPGRADE := "upgrade"
## Enemies hit on average by one square cell of blast, and accuracy of lobbed shots.
const CROWD := 0.9
const LOB_REFERENCE_SPEED := 1.0
## What a dive is worth over its plain damage. Measured on whole matches at hard: with 1 the bot
## almost ignores the peaks and loses with them, with 2 they win as much as the archers.
const SWOOP := 2.0
## Part of a piercing shot that flies over the way, and not over the land beside it.
const LINE_SHARE := 0.5
## Extra strength given by each rune.
const RUNE_BONUS := 0.45
## Enemies on the way when the wave of a nova strikes them all, over the one of the estimate.
const EVERYONE := 5.0
## Chance that a jump of lightning finds somebody.
const JUMP_FINDS := 0.5
## Share of the enemies in range that a stare holds back: it follows one at a time.
const STARE_SHARE := 0.6
## Columns, from the side of the map, where the fliers of the estimate leave and land.
const FLIGHTS: Array[Vector2i] = [Vector2i(2, 2), Vector2i(5, 5), Vector2i(8, 8), Vector2i(2, 8), Vector2i(8, 2)]
## The threats of the estimate come from this many waves.
const WAVES_AHEAD := 2
## A horn pushes everybody within its range, a harpoon drags one enemy of the group.
const DRAGGED := 0.3
## Number of the first way of a boss that stops, after those of everybody.
const BOSS_LANE := 100
## The same for the visitor, and its rows: from the left side and on the right one.
const VISITOR_LANE := 200
const CROSSINGS: Array[Vector2i] = [Vector2i(3, 3), Vector2i(7, 7), Vector2i(3, 10), Vector2i(10, 3)]
## What bringing it down is worth, in vikings, when none is missing: only some gold.
const GOLD_GIFT := 0.3
## Rafts are too many to try them all: a quick look keeps the most promising.
const QUICK_REACH := 2.8
const RAFTS_TRIED := 12
## Where a style wants its towers: massed where the enemies come in, or as many in each part
## of the way.
const ENTRANCE := "entrance"
const ENTRANCE_FIRST := "entrance_first"
const SPREAD := "spread"
## The same where the most ways can be reached from one place.
const CONFLUENCE := "confluence"
## Cells as good as the best one, for that style.
const AS_MANY := 0.9
const PARTS := 3
## Range of a nova, in tiles: INF would spoil the sums.
const EVERYWHERE := 30.0

var _simulation: Simulation
var _content: Content
## Factor of each tower type: 0 forbids it, 1 trusts the estimate, "*"
## stands for the types not named. Empty allows all.
var _weights: Dictionary
var _use_runes: bool
## Zone of the style, that holds for this many towers, and the one that holds now.
var _wished_zone: String
var _zone_towers: int
var _zone: String
## The ways that a boat can draw, each one {"cells", "share"}: the places that it crosses
## and how likely it is.
var _ways: Array[Dictionary] = []
## The same for who flies.
var _flights: Array[Dictionary] = []
## The same for the visitor, from side to side.
var _crossings: Array[Dictionary] = []
var _exposure: Dictionary[Array, float] = {}
## Ways of the bosses that stop, by their data, with the raft that is being judged: its
## cells, and whether a tower stands on it.
var _walks: Dictionary[Dictionary, Array] = {}
var _planned: Array = []
var _planned_tower: bool = false
## Tower of the start, trusted by every style until one of its own is unlocked.
var _opening: String = ""


func _init(simulation: Simulation, weights: Dictionary, use_runes: bool = true, zone: String = "", zone_towers: int = 0) -> void:
	_wished_zone = zone
	_zone_towers = zone_towers
	_simulation = simulation
	_use_runes = use_runes
	_content = simulation.state.content
	_weights = weights
	refresh()


## To be called before new purchases: rafts change the ways, guardians the towers.
func refresh() -> void:
	_zone = _wished_zone if _simulation.state.towers.size() < _zone_towers else ""
	var has_choice: bool = _content.towers.keys().any(func(type: String) -> bool:
		return not _content.towers[type]["attack"].is_empty() and _base_weight(type) > 0.0 and not _is_locked(type))
	_opening = "" if has_choice else _simulation.state.unlocked[0]
	_exposure.clear()
	_ways = ways_of(_simulation.routes())
	var grid: SimGrid = _simulation.state.grid
	var flights: Array[Array] = []
	for columns: Vector2i in FLIGHTS:
		var cells: Array[Vector2i] = []
		for y: int in grid.height:
			cells.append(Vector2i(roundi(lerpf(columns.x, columns.y, float(y) / (grid.height - 1))), y))
		flights.append(cells)
	_flights = lanes(flights)
	var crossings: Array[Array] = []
	for rows: Vector2i in CROSSINGS:
		crossings.append(range(grid.width).map(func(x: int) -> Vector2i: return Vector2i(x, roundi(lerpf(rows.x, rows.y, float(x) / (grid.width - 1))))))
	_crossings = lanes(crossings)
	_plan([])


## From now on the bosses meet this raft too.
func _plan(cells: Array, has_tower: bool = false) -> void:
	_planned = cells
	_planned_tower = has_tower
	_walks.clear()
	_exposure.clear()


## As `_ways`, for a boss that stops on its way.
func _ways_of_boss(data: Dictionary) -> Array[Dictionary]:
	if not _walks.has(data):
		var walks: Array[Dictionary] = []
		# The beaver has only one way from each entry.
		var from: Dictionary[Vector2, Dictionary] = {}
		for way: Dictionary in _ways:
			var entry: Vector2 = way["cells"][0]
			if data["gnaws"] > 0.0 and from.has(entry):
				from[entry]["share"] += way["share"]
				continue
			from[entry] = {"cells": BossWalk.new(_simulation, data, way["cells"], _planned, _planned_tower).cells, "share": way["share"]}
			walks.append(from[entry])
		_walks[data] = walks
	return _walks[data]


## Steps of the average way.
func route_length() -> float:
	return mean_length(_ways)


static func mean_length(ways: Array[Dictionary]) -> float:
	return ways.reduce(func(sum: float, way: Dictionary) -> float: return sum + way["share"] * way["cells"].size(), 0.0)


## Share of the waves that the estimate looks at in which a tower on this cell works: on
## a slab of ice it goes under water from time to time (D-052).
func _afloat(cell: Vector2i) -> float:
	var left: int = _simulation.raft_waves_left(cell)
	if left == 0:
		return 1.0
	var level: Dictionary = _simulation.state.level
	var solid: bool = not _simulation.is_melted(cell)
	var count: int = 0
	for wave: int in WAVES_AHEAD:
		count += int(solid)
		left -= 1
		if left == 0:
			solid = not solid
			left = level["raft_waves"] if solid else level["raft_melted_waves"]
	return float(count) / WAVES_AHEAD


## Price of a raft for all the time that it is there: a slab is melted now and then.
func _rent(cost: int) -> float:
	var level: Dictionary = _simulation.state.level
	var melted: float = float(level["raft_melted_waves"]) / level["raft_waves"] if level["raft_waves"] > 0 else 0.0
	return maxf(cost, 1.0) * (1.0 + melted)


## The ways of the boats of the next waves. Before a wave the game tells which entries it
## uses, and always when the others open.
func ways_of(routes: Array[Array]) -> Array[Dictionary]:
	var state: SimState = _simulation.state
	var worth: Dictionary[Vector2i, float] = {}
	var last: int = state.level["waves"].size() - 1
	for wave: int in range(mini(state.waves_started, last), mini(state.waves_started + WAVES_AHEAD, last + 1)):
		var used: Array[Vector2i] = []
		if wave == state.waves_started:
			used = SimEntries.next_in_use(state)
		if used.is_empty():
			used.assign(SimEntries.open_for(state.grid, state.level, wave, 1).map(func(entry: int) -> Vector2i: return state.grid.entries[entry]))
		for entry: Vector2i in used:
			worth[entry] = worth.get(entry, 0.0) + 1.0 / used.size()
	var result: Array[Dictionary] = lanes(routes.filter(func(route: Array) -> bool: return worth.has(route[0])))
	var count: Dictionary[Vector2i, int] = {}
	for way: Dictionary in result:
		var entry := Vector2i(way["cells"][0].floor())
		count[entry] = count.get(entry, 0) + 1
	var total: float = count.keys().reduce(func(sum: float, entry: Vector2i) -> float: return sum + worth[entry], 0.0)
	for way: Dictionary in result:
		var entry := Vector2i(way["cells"][0].floor())
		way["share"] = worth[entry] / total / count[entry]
	return result


static func lanes(routes: Array[Array]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for route: Array in routes:
		result.append({"cells": PackedVector2Array(route.map(func(cell: Vector2i) -> Vector2: return SimGrid.center(cell))), "share": 1.0 / routes.size()})
	return result


## The raft that helps most for its price, with its "ratio", or empty: alone, for
## the ways that it changes, or together with a tower standing on it. The price
## of both must fit in the gold.
func best_raft(rafts: Array[Dictionary], can_build: bool) -> Dictionary:
	var towers: Array[Dictionary] = _current_towers()
	var threats: Array[Dictionary] = _threats()
	var best: Dictionary = {}
	var present: Array[Dictionary] = _ways
	var before: float = _score(towers, threats)
	var bosses: Array = threats.map(func(threat: Dictionary) -> Dictionary: return threat["data"]).filter(BossWalk.is_needed)
	for raft: Dictionary in _most_promising(rafts, bosses):
		_ways = raft["ways"]
		_plan(raft["cells"])
		var rent: float = _rent(raft["cost"])
		var ratio: float = (_score(towers, threats) - before) / rent
		if not bosses.is_empty():
			_plan(raft["cells"], true)
		for type: String in _content.towers:
			var price: int = _simulation.build_cost(type)
			if not can_build or raft["cost"] + price > _simulation.state.gold or _weight(type) <= 0.0 or _is_locked(type):
				continue
			for cell: Vector2i in raft["cells"]:
				var more: Array[Dictionary] = towers.duplicate()
				more.append(_new_tower(type, cell))
				ratio = maxf(ratio, (_score(more, threats) - before) / (rent + price))
		if ratio > best.get("ratio", 0.0):
			best = raft.merged({"ratio": ratio})
	_ways = present
	_plan([])
	return best


## Rafts that let the towers in place, and one on the raft, see the most cells of
## the average way for the price, or keep a boss under the towers.
func _most_promising(rafts: Array[Dictionary], bosses: Array) -> Array[Dictionary]:
	var ranked: Array[Array] = []
	if _zone in [ENTRANCE, ENTRANCE_FIRST]:
		var early: Array[Dictionary] = rafts.filter(func(raft: Dictionary) -> bool: return raft["cells"].all(func(cell: Vector2i) -> bool: return part_of(cell, raft["ways"]) == 0))
		if _zone == ENTRANCE or not early.is_empty():
			rafts = early
	elif _zone == CONFLUENCE:
		var center: Array[Vector2i] = _in_zone(_all_cells())
		rafts = rafts.filter(func(raft: Dictionary) -> bool: return raft["cells"].any(func(cell: Vector2i) -> bool: return center.has(cell)))
	var walks: Array = bosses.map(func(data: Dictionary) -> BossWalk: return BossWalk.new(_simulation, data, _ways[0]["cells"]))
	for i: int in rafts.size():
		var ways: Array[Dictionary] = rafts[i]["ways"]
		var seen: float = 0.0
		for cell: Vector2i in rafts[i]["cells"]:
			seen = maxf(seen, _cells_near(cell, ways))
		for tower: Tower in _simulation.state.towers:
			seen += _cells_near(tower.cell, ways) - _cells_near(tower.cell, _ways)
		for boss: int in bosses.size():
			if raft_meets(rafts[i], walks[boss]):
				var held: BossWalk = BossWalk.new(_simulation, bosses[boss], ways[0]["cells"], rafts[i]["cells"])
				for tower: Tower in _simulation.state.towers:
					seen += _count_near(held.cells, SimGrid.center(tower.cell), QUICK_REACH) - _count_near(walks[boss].cells, SimGrid.center(tower.cell), QUICK_REACH)
		ranked.append([rafts[i]["cost"] - seen, i])
	ranked.sort()
	var result: Array[Dictionary] = []
	for entry: Array in ranked.slice(0, RAFTS_TRIED):
		result.append(rafts[entry[1]])
	return result


static func raft_meets(raft: Dictionary, walk: BossWalk) -> bool:
	return raft["cells"].any(func(cell: Vector2i) -> bool: return walk.crossed.has(cell))


static func _cells_near(cell: Vector2i, ways: Array[Dictionary]) -> float:
	var near: float = 0.0
	for way: Dictionary in ways:
		near += way["share"] * _count_near(way["cells"], SimGrid.center(cell), QUICK_REACH)
	return near


static func _count_near(cells: PackedVector2Array, center: Vector2, reach: float) -> int:
	var count: int = 0
	for pos: Vector2 in cells:
		count += int(pos.distance_to(center) <= reach)
	return count


func _new_tower(type: String, cell: Vector2i) -> Dictionary:
	return {"type": type, "cell": cell, "grade": 1, "runes": _waiting_rune()}


## 1 when a rune in the bag waits for a free slot.
func _waiting_rune() -> int:
	return 1 if _use_runes and not _simulation.state.runes.is_empty() else 0


## The purchase with the best gain for its price, among those that cost at most
## `budget`: {"command", "cost", "ratio"}, or empty.
func best_purchase(budget: int, max_towers: int, upgrades: bool = true) -> Dictionary:
	var towers: Array[Dictionary] = _current_towers()
	var threats: Array[Dictionary] = _threats()
	var before: float = _score(towers, threats)
	var best: Dictionary = {}
	for i: int in towers.size() if upgrades else 0:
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
	var on_lanes: Array[Dictionary] = _on_lanes(threats)
	var sums: Array[Dictionary] = _sums(towers, on_lanes)
	for type: String in _content.towers:
		var cost: int = _simulation.build_cost(type)
		if cost > budget or _weight(type) <= 0.0 or _is_locked(type):
			continue
		var helps: bool = _helps_others(type)
		for cell: Vector2i in cells_for(type):
			var tower: Dictionary = _new_tower(type, cell)
			var gain: float
			if helps:
				gain = _score(towers + ([tower] as Array[Dictionary]), threats) - before
			else:
				gain = _total(_sums([tower], on_lanes, towers, sums), on_lanes) - before
			best = _better(best, {"type": BUILD, "tower": type, "cell": cell}, cost, gain)
	return best


## The tower that gains most from a potion, as `best_purchase`. The rune of a bottle may
## complete a bindrune, unless the style avoids them.
func best_sip(potion: Dictionary, may_fuse: bool) -> Dictionary:
	var data: Dictionary = _content.potions[potion["id"]]
	var towers: Array[Dictionary] = _current_towers()
	var threats: Array[Dictionary] = _threats()
	var before: float = _score(towers, threats)
	var best: Dictionary = {}
	for i: int in towers.size():
		var tower: Tower = towers[i]["tower"]
		if SimPotions.check(_simulation.state, tower.cell) != "":
			continue
		var fusions: int = _simulation.fusions(tower, potion["rune"]).size() if data["effect"] == "rune" else 0
		if fusions > 0 and not may_fuse:
			continue
		var better: Array[Dictionary] = towers.duplicate()
		better[i] = towers[i].duplicate()
		match data["effect"]:
			"haste":
				better[i]["boost"] = 1.0 + data["amount"]
			"reach":
				better[i]["stretch"] = 1.0 + data["amount"] / tower.profile.attack_range
			"steady":
				better[i]["steady"] = true
			"rune":
				better[i]["runes"] += 1 + 2 * fusions
		best = _better(best, {"type": "pour", "cell": tower.cell}, data["cost"], _score(better, threats) - before)
	return best


## Estimated strength of a tower in the current defence, by its id.
func strengths() -> Dictionary[int, float]:
	var result: Dictionary[int, float] = {}
	var towers: Array[Dictionary] = _current_towers()
	for entry: Dictionary in towers:
		result[entry["tower"].id] = _strength(entry, towers)
	return result


func _strength(entry: Dictionary, towers: Array[Dictionary]) -> float:
	return _on_lanes(_threats()).reduce(func(sum: float, threat: Dictionary) -> float:
		return sum + (_damage(entry, towers, threat) + _burn(entry, threat)) * threat["weight"] / threat["hp"], 0.0)


## What a tower gains when its range grows by `factor`, in runes: 1 is worth any other.
func worth_of_reach(tower: Tower, factor: float) -> float:
	var towers: Array[Dictionary] = _current_towers()
	var entry: Dictionary = towers.filter(func(other: Dictionary) -> bool: return other["tower"] == tower)[0]
	var before: float = _strength(entry, towers)
	entry["stretch"] = factor
	return 1.0 if before <= 0.0 else (_strength(entry, towers) / before - 1.0) / RUNE_BONUS


## True for a tower whose presence makes the others hit for longer.
func _helps_others(type: String) -> bool:
	var grade: Dictionary = _content.towers[type]["grades"][0]
	return grade["push"] + grade["drag"] > 0.0 or grade["slow"] > 0.0


func _better(best: Dictionary, command: Dictionary, cost: int, gain: float) -> Dictionary:
	var ratio: float = gain / cost
	if gain <= 0.0 or (not best.is_empty() and ratio <= best["ratio"]):
		return best
	return {"command": command, "cost": cost, "ratio": ratio}


func _is_locked(type: String) -> bool:
	return not _simulation.state.unlocked.has(type)


func _weight(type: String) -> float:
	return 1.0 if type == _opening else _base_weight(type)


func _base_weight(type: String) -> float:
	return 1.0 if _weights.is_empty() else _weights.get(type, _weights.get("*", 0.0))


func _current_towers() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for tower: Tower in _simulation.state.towers:
		result.append({"tower": tower, "type": tower.type, "cell": tower.cell, "grade": tower.grade, "runes": tower.runes.size()})
	return result


## Where a tower of this type can stand: on the banks and on the rafts, or in the water.
func cells_for(type: String) -> Array[Vector2i]:
	if not _content.towers[type]["in_water"]:
		return _free_cells()
	if _simulation.state.has_enemies():
		return []
	var cells: Array[Vector2i] = _all_cells().filter(func(cell: Vector2i) -> bool:
		return not _simulation.state.tower_at.has(cell) and _way_near(cell) and SimCommands.water_error(_simulation.state, cell) == "")
	return cells if _zone == "" else _in_zone(cells)


func _way_near(cell: Vector2i) -> bool:
	return _ways.any(func(way: Dictionary) -> bool: return _count_near(way["cells"], SimGrid.center(cell), QUICK_REACH) > 0)


func _free_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for y: int in _simulation.state.grid.height:
		for x: int in _simulation.state.grid.width:
			var cell := Vector2i(x, y)
			if _simulation.state.grid.is_buildable(cell) and not _simulation.is_melted(cell) and not _simulation.state.tower_at.has(cell):
				result.append(cell)
	return result if _zone == "" else _in_zone(result)


## The cells that the style wants now.
func _in_zone(cells: Array[Vector2i]) -> Array[Vector2i]:
	if _zone in [ENTRANCE, ENTRANCE_FIRST]:
		var early: Array[Vector2i] = cells.filter(func(cell: Vector2i) -> bool: return part_of(cell, _ways) == 0)
		return early if _zone == ENTRANCE or not early.is_empty() else cells
	if _zone == CONFLUENCE:
		var every: Array[Dictionary] = lanes(_simulation.routes())
		var seen: Array = cells.map(func(cell: Vector2i) -> float: return _share_near(cell, every))
		var most: float = seen.reduce(func(high: float, share: float) -> float: return maxf(high, share), 0.0)
		var center: Array[Vector2i] = []
		for i: int in cells.size():
			if seen[i] >= most * AS_MANY:
				center.append(cells[i])
		return center
	var parts: Array = cells.map(func(cell: Vector2i) -> int: return part_of(cell, _ways))
	var standing: Array = _simulation.state.towers.map(func(tower: Tower) -> int: return part_of(tower.cell, _ways))
	var fewest: Array = range(PARTS).filter(func(part: int) -> bool: return parts.has(part))
	fewest.sort_custom(func(a: int, b: int) -> bool: return standing.count(a) < standing.count(b))
	return cells.filter(func(cell: Vector2i) -> bool: return part_of(cell, _ways) == fewest[0])


func _all_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for i: int in SimGrid.CELLS:
		result.append(Vector2i(i % _simulation.state.grid.width, i / _simulation.state.grid.width))
	return result


## Share of the ways that pass close to a cell.
static func _share_near(cell: Vector2i, ways: Array[Dictionary]) -> float:
	return ways.reduce(func(sum: float, way: Dictionary) -> float: return sum + way["share"] * int(_count_near(way["cells"], SimGrid.center(cell), QUICK_REACH) > 0), 0.0)


## Part of the way closest to a cell, on average among the ways that pass close to it, or
## among all: 0 is where the enemies come in.
static func part_of(cell: Vector2i, ways: Array[Dictionary]) -> int:
	var center: Vector2 = SimGrid.center(cell)
	var progress: float = 0.0
	var total: float = 0.0
	var near: Array[Dictionary] = ways.filter(func(way: Dictionary) -> bool: return _count_near(way["cells"], center, QUICK_REACH) > 0)
	for way: Dictionary in ways if near.is_empty() else near:
		var cells: PackedVector2Array = way["cells"]
		var closest: int = 0
		for i: int in cells.size():
			if cells[i].distance_squared_to(center) < cells[closest].distance_squared_to(center):
				closest = i
		progress += way["share"] * closest / cells.size()
		total += way["share"]
	return mini(int(progress / total * PARTS), PARTS - 1)


## One entry per enemy type of the next waves, or of the last one, one for each boss and one
## for the elite of the next wave, that the game announces. Whatever a boss loses counts,
## because each notch of its health saves a viking (D-054): the score gives credit for a
## part of the damage to every enemy already.
func _threats() -> Array[Dictionary]:
	var waves: Array = _simulation.state.level["waves"]
	var first: int = clampi(_simulation.state.waves_started, 0, waves.size() - 1)
	var found: Dictionary = {}
	for index: int in range(first, mini(first + WAVES_AHEAD, waves.size())):
		var guardian: Dictionary = waves[index]["guardian"]
		for group: Dictionary in waves[index]["groups"] + ([] if guardian.is_empty() else [guardian.merged({"count": 1})]):
			var data: Dictionary = _content.enemies[group["enemy"]]
			if data["grips"]:
				# A tentacle does not travel: whoever is close to the wrapped tower cuts it.
				continue
			# A boss has a health of its own, that says nothing of the others of its type.
			var key: String = group["enemy"] + (" boss" if group.get("boss", false) else "")
			var entry: Dictionary = found.get(key, {"data": data, "hp": 0.0, "weight": 0.0, "dodge": 0.0})
			entry["hp"] = maxf(entry["hp"], _health(data) * waves[index]["hp_factor"] * group.get("hp_factor", 1.0))
			entry["weight"] += float(group["count"]) * data["vikings"]
			found[key] = entry
	var result: Array[Dictionary] = []
	result.assign(found.values())
	if _simulation.state.waves_started < waves.size() and _simulation.state.visitor_wave == first:
		result.append(_visitor(waves[first]["hp_factor"]))
	var rune: String = _simulation.next_rune()
	var group: int = SimElites.group_of(_content, waves[first], rune) if rune != "" else -1
	if group >= 0:
		result.append(_elite(_content.enemies[waves[first]["groups"][group]["enemy"]], _content.elites[rune], waves[first]["hp_factor"]))
	return result


## Announced only with its wave (D-056): the bot must not know before.
func _visitor(hp_factor: float) -> Dictionary:
	var data: Dictionary = _content.enemies[_simulation.state.level["visitor"]["enemy"]]
	var is_missed: bool = _simulation.state.vikings.size() < _content.vikings.size()
	return {"data": data, "hp": data["hp"] * hp_factor, "weight": 1.0 if is_missed else GOLD_GIFT, "dodge": 0.0}


func _elite(data: Dictionary, elite: Dictionary, hp_factor: float) -> Dictionary:
	var changed: Dictionary = data.duplicate()
	changed["speed"] *= elite["speed_factor"]
	if not elite["dive"].is_empty() and data["layer"] == "floating":
		changed["dive"] = elite["dive"]
	return {
		"data": changed, "hp": data["hp"] * hp_factor * elite["hp_factor"], "weight": float(data["vikings"]) * elite["copies"],
		"dodge": elite["dodge"],
	}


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
	var on_lanes: Array[Dictionary] = _on_lanes(threats)
	return _total(_sums(towers, on_lanes), on_lanes)


## The threats, once for each way that they can take. A way that nobody guards counts for
## what it lets through, however strong the others are.
func _on_lanes(threats: Array[Dictionary]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for threat: Dictionary in threats:
		var ways: Array[Dictionary] = _flights if threat["data"]["layer"] == "flying" else _ways
		var first: int = 0
		if BossWalk.is_needed(threat["data"]):
			ways = _ways_of_boss(threat["data"])
			first = BOSS_LANE
		elif threat["data"]["crosses"]:
			ways = _crossings
			first = VISITOR_LANE
		for i: int in ways.size():
			var one: Dictionary = threat.duplicate()
			one["weight"] *= ways[i]["share"]
			one["cells"] = ways[i]["cells"]
			one["lane"] = first + i
			result.append(one)
	return result


## What `added` do to each threat on each way, over what the `others` already do.
func _sums(added: Array[Dictionary], threats: Array[Dictionary], others: Array[Dictionary] = [], before: Array[Dictionary] = []) -> Array[Dictionary]:
	var towers: Array[Dictionary] = others + added
	var result: Array[Dictionary] = []
	for i: int in threats.size():
		# Flames on the same enemy do not add up: at most the strongest burns all the way.
		var sum: Dictionary = {"damage": 0.0, "burning": 0.0, "limit": 0.0} if before.is_empty() else before[i].duplicate()
		for entry: Dictionary in added:
			sum["damage"] += _damage(entry, towers, threats[i])
			var burning: float = _burn(entry, threats[i])
			if burning > 0.0:
				sum["burning"] += burning
				sum["limit"] = maxf(sum["limit"], _burn_limit(entry, threats[i]))
		result.append(sum)
	return result


static func _total(sums: Array[Dictionary], threats: Array[Dictionary]) -> float:
	var total: float = 0.0
	for i: int in threats.size():
		var damage: float = sums[i]["damage"] + minf(sums[i]["burning"], sums[i]["limit"])
		total += threats[i]["weight"] * log(1.0 + 3.0 * damage / threats[i]["hp"])
	return total


## Share of the time that an enemy spends where the tower can hit it.
static func _in_sight(attack: Dictionary, enemy: Dictionary) -> float:
	if attack.is_empty() or not attack["targets"].has(enemy["layer"]):
		return 0.0
	var dive: Dictionary = enemy["dive"]
	return 1.0 if dive.is_empty() or attack["targets"].has("submerged") else dive["up"] / (dive["up"] + dive["down"])


## Damage of the shots of one tower on one enemy of a type along its whole way.
func _damage(entry: Dictionary, towers: Array[Dictionary], threat: Dictionary) -> float:
	var attack: Dictionary = _content.towers[entry["type"]]["attack"]
	var enemy: Dictionary = threat["data"]
	var in_sight: float = _in_sight(attack, enemy)
	if in_sight <= 0.0:
		return 0.0
	var grade: Dictionary = _content.towers[entry["type"]]["grades"][entry["grade"] - 1]
	# Who dives never comes up where the water is deep.
	var only_shallow: bool = not enemy["dive"].is_empty() and not attack["targets"].has("submerged")
	var tiles: float = _tiles_in_range(entry["cell"], _reach(entry), threat, only_shallow)
	if tiles <= 0.0:
		return 0.0
	var seconds: float = (tiles + _tiles_again(entry, towers, threat)) / enemy["speed"] * in_sight
	var hit: float = grade["damage"]
	if attack["bleed_ratio"] > 0.0:
		var stacked: float = minf(attack["bleed_duration"], grade["cooldown"] * _content.statuses["bleeding"]["max_stacks"])
		hit *= 1.0 + attack["bleed_ratio"] * stacked
	for jump: int in grade["jumps"]:
		hit += grade["damage"] * pow(attack["jump_factor"] * JUMP_FINDS, jump + 1)
	if attack["delivery"] == "lob":
		hit *= (1.0 + CROWD * attack["area"]) * minf(1.0, LOB_REFERENCE_SPEED / (enemy["speed"] * attack["flight_time"] + 0.4))
	elif attack["delivery"] == "wave":
		hit *= 1.0 + CROWD * _reach(entry)
	elif attack["delivery"] == "slap":
		hit *= 1.0 + CROWD * attack["area"]
	elif attack["delivery"] == "nova":
		hit *= 1.0 + EVERYONE
	elif attack["delivery"] == "pierce":
		hit *= 1.0 + CROWD * attack["area"] * _reach(entry) * LINE_SHARE
	elif attack["delivery"] == "swoop":
		hit *= SWOOP
	if not enemy["flex"].is_empty() and not entry.get("steady", false):
		hit *= 1.0 - _time_off(enemy["flex"]) * minf(1.0, _tiles_in_range(entry["cell"], enemy["flex"]["range"], threat) / tiles)
	if not attack["seeks"]:
		hit *= 1.0 - threat["dodge"]
	return hit * seconds / grade["cooldown"] * _trust(entry)


## Share of the time that a tower close to a werewolf is off.
static func _time_off(flex: Dictionary) -> float:
	return flex["duration"] / (flex["interval"] + flex["pose"])


## True when somebody will strike a pose or howl as it falls: ice spoils both.
func expects_pose() -> bool:
	return _threats().any(func(threat: Dictionary) -> bool: return not threat["data"]["flex"].is_empty() or not threat["data"]["howl"].is_empty())


## Same, for the flames that the tower leaves.
func _burn(entry: Dictionary, threat: Dictionary) -> float:
	var tower: Dictionary = _content.towers[entry["type"]]
	var grade: Dictionary = tower["grades"][entry["grade"] - 1]
	if grade["burn_dps"] <= 0.0 or not tower["attack"]["targets"].has(threat["data"]["layer"]):
		return 0.0
	var seconds: float = _tiles_in_range(entry["cell"], _reach(entry), threat) / threat["data"]["speed"]
	return 0.0 if seconds <= 0.0 else grade["burn_dps"] * (seconds + tower["attack"]["burn_duration"]) * _trust(entry)


func _burn_limit(entry: Dictionary, threat: Dictionary) -> float:
	var dps: float = _content.towers[entry["type"]]["grades"][entry["grade"] - 1]["burn_dps"]
	return dps * threat["cells"].size() / threat["data"]["speed"] * _trust(entry)


func _trust(entry: Dictionary) -> float:
	return (1.0 + RUNE_BONUS * entry["runes"]) * _weight(entry["type"]) * _afloat(entry["cell"]) * entry.get("boost", 1.0)


## Steps of its way that an enemy makes within `reach` of a cell.
func _tiles_in_range(cell: Vector2i, reach: float, threat: Dictionary, only_shallow: bool = false) -> float:
	var key: Array = [cell, reach, threat["data"]["layer"] == "flying", threat["lane"], only_shallow]
	if not _exposure.has(key):
		var cells: PackedVector2Array = threat["cells"]
		if only_shallow:
			cells = PackedVector2Array(Array(cells).filter(func(pos: Vector2) -> bool: return not _simulation.state.grid.is_deep(SimGrid.index_at(pos))))
		_exposure[key] = _count_near(cells, SimGrid.center(cell), reach)
	return _exposure[key]


## A tower in place keeps what its runes add, whatever they are.
func _reach(entry: Dictionary) -> float:
	if _content.towers[entry["type"]]["attack"].get("delivery", "") == "nova":
		return EVERYWHERE
	var grades: Array = _content.towers[entry["type"]]["grades"]
	var reach: float = grades[entry["grade"] - 1]["range"] * entry.get("stretch", 1.0)
	var tower: Tower = entry.get("tower")
	return reach * (_simulation.state.boons.reach if tower == null else tower.profile.attack_range / grades[tower.grade - 1]["range"])


## Tiles more in range of a tower, because others push the enemy back or slow it.
func _tiles_again(entry: Dictionary, towers: Array[Dictionary], threat: Dictionary) -> float:
	var enemy: Dictionary = threat["data"]
	var again: float = 0.0
	var slow: float = 0.0
	var fading: float = _content.rules["push"]["repeat_factor"]
	var reach: float = _reach(entry)
	for other: Dictionary in towers:
		var grade: Dictionary = _content.towers[other["type"]]["grades"][other["grade"] - 1]
		var push: float = grade["push"] + grade["drag"] * DRAGGED
		if push <= 0.0 and grade["slow"] <= 0.0:
			continue
		var in_sight: float = _in_sight(_content.towers[other["type"]]["attack"], enemy)
		var gap: float = Vector2(other["cell"]).distance_to(entry["cell"])
		if in_sight <= 0.0 or gap > reach:
			continue
		var tiles: float = _tiles_in_range(other["cell"], _reach(other), threat)
		if grade["slow"] > 0.0:
			# The stares do not add up, and count where the two ranges meet.
			var shared: float = tiles * clampf(1.5 - gap / reach, 0.0, 1.0)
			slow = maxf(slow, shared * STARE_SHARE * in_sight * (1.0 / (1.0 - grade["slow"]) - 1.0))
		if push > 0.0 and enemy["segments"].is_empty() and not enemy["steady"]:
			var pushes: float = tiles / enemy["speed"] / grade["cooldown"]
			again += push / enemy["size"] * (1.0 - pow(fading, pushes)) / (1.0 - fading)
	return again + slow


## A free cell from which a tower of this type sees some of the way, at random.
func any_cell(type: String, rng: RandomNumberGenerator) -> Vector2i:
	var ways: Array[Dictionary] = _ways if _content.towers[type]["attack"]["targets"].has("floating") else _flights
	var cells: Array[Vector2i] = cells_for(type).filter(func(cell: Vector2i) -> bool:
		var reach: float = _reach(_new_tower(type, cell))
		return ways.any(func(way: Dictionary) -> bool: return _count_near(way["cells"], SimGrid.center(cell), reach) > 0))
	return cells[rng.randi_range(0, cells.size() - 1)] if not cells.is_empty() else SimGrid.NO_CELL
