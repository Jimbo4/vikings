class_name Tutorial
extends RefCounted
## Which gesture is worth showing now, one at a time (G-14). It only suggests: whoever does
## something else can, and the hint waits for a quiet moment or gives up after a while.

## Seconds without a touch before a hint, longer when the player may be thinking.
const QUIET := 0.8
const THINKING := 4.0
## Pauses between waves in which an ignored hint still comes back.
const PATIENCE := 2
## Rows over the shore that the speech bubble may cover.
const BUBBLE_ROWS := 3

## The gesture on the screen, empty when there is none: see Lessons.
var gesture: String = ""
## What to drag, null for the button of the next wave.
var piece: Placement
## Where it goes, in cells.
var target: Vector2
## Those to show around the target. They stay while the player drags the suggested piece.
var cells: Array[Vector2i] = []

var _battle: Battle
var _quiet_since: float = 0.0
## Nobody has touched anything since the hint came.
var _is_showing := false
## Gesture -> waves started when it has been shown.
var _shown: Dictionary[String, Array] = {}
## The match as it was at the last search.
var _seen: Array = []
var _found: Dictionary = {}


func _init(battle: Battle) -> void:
	_battle = battle


## A new match, or everything again.
func begin() -> void:
	gesture = ""
	cells = []
	_shown.clear()
	_seen = []
	touched()


## Any touch: the player is doing something.
func touched() -> void:
	_quiet_since = _battle.real_clock
	_is_showing = false


## `now` is real time in seconds.
func advance(now: float) -> void:
	var is_followed: bool = piece != null and piece.is_same_piece(_battle.placement if _battle.placement != null else _battle.chosen)
	gesture = ""
	if not is_followed:
		cells = []
	if not _battle.save.lessons.is_on(_battle.simulation):
		return
	if _battle.is_busy():
		touched()
		return
	if now - _quiet_since < QUIET:
		return
	_search()
	if _found.is_empty():
		return
	# After a touch a hint already seen does not come back at once.
	var is_back: bool = not _is_showing and _shown.get(_found["gesture"], []).has(_battle.simulation.state.waves_started)
	if now - _quiet_since < (THINKING if is_back else _found["wait"]):
		return
	_is_showing = true
	gesture = _found["gesture"]
	piece = _found.get("piece")
	target = _found.get("target", Vector2.ZERO)
	if piece != null:
		cells = _cells_of(piece, target)
	var waves: Array = _shown.get_or_add(gesture, [])
	if not waves.has(_battle.simulation.state.waves_started):
		waves.append(_battle.simulation.state.waves_started)


## The shape of a raft, or the only cell of a tower.
static func _cells_of(what: Placement, where: Vector2) -> Array[Vector2i]:
	if not what.is_raft():
		return [Vector2i(where.floor())]
	var origin := Vector2i((where - what.middle()).round())
	var covered: Array[Vector2i] = []
	for offset: Vector2i in what.shape:
		covered.append(origin + offset)
	return covered


## Only when something has changed: looking for the best place takes long.
func _search() -> void:
	var s: SimState = _battle.simulation.state
	var now: Array = [_battle.simulation.history.size(), s.gold, s.phase, s.runes.duplicate(), _battle.raft_turns.duplicate(), _battle.can_call_wave()]
	if now == _seen:
		return
	_seen = now
	_found = {}
	for wanted: String in [Lessons.TOWER, Lessons.FUSION, Lessons.RUNE, Lessons.RAFT, Lessons.WAVE]:
		if not _battle.save.lessons.knows(wanted) and not _is_tired_of(wanted):
			_found = _find(wanted)
			if not _found.is_empty():
				_found["gesture"] = wanted
				return


func _is_tired_of(wanted: String) -> bool:
	var waves: Array = _shown.get(wanted, [])
	return waves.size() >= PATIENCE and not waves.has(_battle.simulation.state.waves_started)


## {"wait", "piece", "target"}, empty when it is not the moment.
func _find(wanted: String) -> Dictionary:
	var s: SimState = _battle.simulation.state
	if wanted == Lessons.TOWER:
		return _find_tower() if s.towers.is_empty() or _battle.save.lessons.is_asked else {}
	# The others wait for the end of the wave.
	if s.towers.is_empty() or not s.phase in [SimState.PHASE_READY, SimState.PHASE_INTERMISSION]:
		return {}
	match wanted:
		Lessons.WAVE:
			return {"wait": THINKING} if _battle.can_call_wave() else {}
		Lessons.RAFT:
			return _find_raft() if _battle.save.lessons.knows(Lessons.WAVE) else {}
	return _find_rune(wanted == Lessons.FUSION)


## Where all the boats pass within reach, for as long as possible: so says the sentence.
func _find_tower() -> Dictionary:
	var simulation: Simulation = _battle.simulation
	var tower: Placement = Placement.for_tower(simulation, simulation.state.level["towers"][0])
	if tower.refusal() != "":
		return {}
	var reach: float = simulation.state.content.towers[tower.tower_type]["grades"][0]["range"]
	var routes: Array[Array] = _open_routes(simulation.routes())
	var best := SimGrid.NO_CELL
	var best_score := Vector2i.ZERO
	for cell: Vector2i in tower.free_cells():
		var lengths: Array = routes.map(func(route: Array) -> int:
			return route.filter(func(water: Vector2i) -> bool: return Vector2(cell).distance_to(water) <= reach).size())
		var score := Vector2i(lengths.size() - lengths.count(0), lengths.reduce(func(sum: int, length: int) -> int: return sum + length, 0))
		if _is_in_sight(cell) and score > best_score:
			best = cell
			best_score = score
	# A raft already placed has shown how to drag.
	var wait: float = QUIET if simulation.state.rafts_bought == 0 else THINKING
	return {"wait": wait, "piece": tower, "target": SimGrid.center(best)} if best != SimGrid.NO_CELL else {}


## The cheapest one that makes the way longer, as it is turned now. Without any, the
## gesture waits for the next ones on sale.
func _find_raft() -> Dictionary:
	var simulation: Simulation = _battle.simulation
	var places: Array = range(simulation.state.rafts.size()).filter(func(place: int) -> bool:
		return simulation.state.rafts[place] != SimBazaar.EMPTY and simulation.raft_cost(place) <= simulation.state.gold)
	places.sort_custom(func(a: int, b: int) -> bool: return simulation.raft_cost(a) < simulation.raft_cost(b))
	var routes: Array[Array] = _open_routes(simulation.routes())
	var before: Vector2 = _length_of(routes)
	var origins: Dictionary[Vector2i, bool] = {}
	# Only there a raft can make the shortest way longer.
	for route: Array in routes.filter(func(way: Array) -> bool: return way.size() == before.x):
		for cell: Vector2i in route:
			origins[cell] = _is_in_sight(cell)
	for place: int in places:
		var raft: Placement = Placement.for_raft(simulation, place, _battle.raft_turns.get(place, 0))
		var best := SimGrid.NO_CELL
		var best_length: Vector2 = before
		for cell: Vector2i in origins:
			if not origins[cell]:
				continue
			var preview: Dictionary = simulation.preview_raft(place, cell, raft.rotation)
			if preview["error"] != "":
				continue
			var length: Vector2 = _length_of(_open_routes(preview["routes"]))
			if length.x > before.x and length.y > before.y and length > best_length:
				best = cell
				best_length = length
		if best != SimGrid.NO_CELL:
			return {"wait": QUIET, "piece": raft, "target": Vector2(best) + raft.middle()}
	return {}


## Steps of the shortest way, then of all of them on average.
static func _length_of(routes: Array[Array]) -> Vector2:
	var lengths: Array = routes.map(func(route: Array) -> int: return route.size())
	return Vector2(lengths.min(), lengths.reduce(func(sum: float, length: int) -> float: return sum + length, 0.0) / lengths.size())


## A rune of the bag and a tower with a free slot, and for a fusion with its friend.
func _find_rune(wants_fusion: bool) -> Dictionary:
	var simulation: Simulation = _battle.simulation
	for rune: String in simulation.state.runes:
		for tower: Tower in simulation.state.towers:
			if simulation.check({"type": "inscribe", "rune": rune, "cell": tower.cell}) == "" and (not wants_fusion or not simulation.fusions(tower, rune).is_empty()):
				return {"wait": QUIET, "piece": Placement.for_rune(simulation, rune), "target": tower.pos}
	return {}


## Only from the entries already in use.
func _open_routes(routes: Array[Array]) -> Array[Array]:
	var s: SimState = _battle.simulation.state
	return routes.filter(func(route: Array) -> bool: return SimEntries.is_open(s, s.grid.entries.find(route[0])))


func _is_in_sight(cell: Vector2i) -> bool:
	return cell.y >= 1 and cell.y < _battle.simulation.state.grid.height - BUBBLE_ROWS
