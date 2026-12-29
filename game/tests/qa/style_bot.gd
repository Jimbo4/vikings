extends Bot
## One player for every balance question: the style is only data (styles.json).
##
## Arguments, all optional:
##   weights     tower type -> trust in it; missing or 0 means never built
##   main        type that gets the runes; "" picks the strongest one each time
##   second      type that gets the runes when `main` is full
##   runes       runes to prefer, best first
##   use_runes   false ignores the offers
##   rafts       "maze" (longest route), "random" or "none"
##   call        "patient" (waits for the timer), "ready" (as soon as the sea is
##               clear) or "rush" (as soon as the rules allow)
##   max_towers  stops building at this number and only upgrades
##   save        how much more than the gold in hand a purchase may cost before
##               the bot prefers a cheaper one
##   random      true plays random accepted moves, never selling

const TowerValue := preload("res://tests/qa/tower_value.gd")
const DEFAULTS: Dictionary = {
	"weights": {"lookout": 1.0, "catapult": 1.0, "brazier": 1.0, "menhir": 1.0},
	"main": "", "second": "", "runes": [], "use_runes": true, "rafts": "maze", "call": "ready",
	"max_towers": 14, "save": 1.3, "random": false,
}

var _style: Dictionary
var _value: TowerValue
var _gold_seen: int = -1


func start(simulation: Simulation) -> void:
	for key: String in arguments:
		assert(DEFAULTS.has(key), "Unknown bot argument: " + key)
	_style = DEFAULTS.merged(arguments, true)
	if _style["random"]:
		return
	for raft: int in simulation.state.rafts.size():
		_place_raft(simulation, raft)
	_value = TowerValue.new(simulation, _style["weights"])


func act(simulation: Simulation) -> void:
	if _style["random"]:
		_act_randomly(simulation)
		return
	if _style["use_runes"]:
		_take_runes(simulation)
	# Nothing new can be bought until the gold changes.
	if simulation.state.gold != _gold_seen:
		_spend(simulation)
		_gold_seen = simulation.state.gold
	_call_wave(simulation)


func _spend(simulation: Simulation) -> void:
	while true:
		var gold: int = simulation.state.gold
		var wish: Dictionary = _value.best_purchase(int(gold * _style["save"]), _style["max_towers"])
		if wish.is_empty() or wish["cost"] > gold or simulation.apply(wish["command"]) != "":
			return


func _call_wave(simulation: Simulation) -> void:
	var phase: String = simulation.state.phase
	var wanted: bool = phase == SimState.PHASE_READY
	match _style["call"]:
		"ready":
			wanted = wanted or phase == SimState.PHASE_INTERMISSION
		"rush":
			wanted = true
	if wanted:
		simulation.apply({"type": "start_wave"})


func _place_raft(simulation: Simulation, raft: int) -> void:
	if _style["rafts"] == "none":
		return
	var options: Array[Dictionary] = []
	var longest: int = 0
	for y: int in SimGrid.HEIGHT:
		for x: int in SimGrid.WIDTH:
			for rotation: int in 4:
				var preview: Dictionary = simulation.preview_raft(raft, Vector2i(x, y), rotation)
				if preview["error"] != "":
					continue
				var length: int = preview["routes"][0].size() if _style["rafts"] == "maze" else 0
				if length > longest:
					options.clear()
					longest = length
				if length == longest:
					options.append({"type": "place_raft", "raft": raft, "cell": Vector2i(x, y), "rotation": rotation})
	if not options.is_empty():
		simulation.apply(options[rng.randi_range(0, options.size() - 1)])


func _take_runes(simulation: Simulation) -> void:
	while not simulation.state.offers.is_empty():
		var types: Array[String] = _rune_types(simulation)
		var offer: Array = simulation.state.offers[0]
		var choice: int = 1 if _rune_score(simulation, offer[1], types[0]) > _rune_score(simulation, offer[0], types[0]) else 0
		simulation.apply({"type": "choose_rune", "choice": choice})
		for type: String in types:
			if _inscribe(simulation, offer[choice], type):
				break
		_gold_seen = -1


## Types to inscribe, in order of preference.
func _rune_types(simulation: Simulation) -> Array[String]:
	var strength: Dictionary = _value.strength_by_type()
	var types: Array[String] = []
	types.assign(simulation.state.content.towers.keys())
	types.sort_custom(func(a: String, b: String) -> bool:
		return strength.get(a, 0.0) > strength.get(b, 0.0) if strength.get(a, 0.0) != strength.get(b, 0.0) else a < b)
	for favourite: String in [_style["second"], _style["main"]]:
		if favourite != "":
			types.erase(favourite)
			types.push_front(favourite)
	return types


## Wished runes first, then those that make a named bindrune, then new ones.
func _rune_score(simulation: Simulation, rune: String, type: String) -> float:
	var wishes: Array = _style["runes"]
	if wishes.has(rune) and not simulation.state.inscriptions[type].has(rune):
		return 10.0 + wishes.size() - wishes.find(rune)
	var after: Array[String] = []
	after.assign(simulation.state.inscriptions[type])
	var before: int = ShotProfile.bindrunes_of(simulation.state.content, after).size()
	var is_new: float = 0.0 if after.has(rune) else 0.5
	after.append(rune)
	return ShotProfile.bindrunes_of(simulation.state.content, after).size() - before + is_new


func _inscribe(simulation: Simulation, rune: String, type: String) -> bool:
	if simulation.state.content.rules["rune_target"] == "type":
		return simulation.apply({"type": "inscribe", "rune": rune, "tower": type}) == ""
	# Runes on single towers (D-003): the best graded tower of the type.
	var towers: Array[Tower] = simulation.state.towers.filter(func(tower: Tower) -> bool: return tower.type == type)
	towers.sort_custom(func(a: Tower, b: Tower) -> bool: return a.grade > b.grade if a.grade != b.grade else a.id < b.id)
	for tower: Tower in towers:
		if simulation.apply({"type": "inscribe", "rune": rune, "cell": tower.cell}) == "":
			return true
	return false


## A beginner who touches everything: a random kind of move, then a random move
## of that kind, so that the many raft positions do not hide the rest.
func _act_randomly(simulation: Simulation) -> void:
	var by_kind: Dictionary = {}
	for move: Dictionary in simulation.legal_moves():
		if move["type"] != "sell":
			by_kind.get_or_add(move["type"], []).append(move)
	if by_kind.is_empty():
		return
	var moves: Array = by_kind.values()[rng.randi_range(0, by_kind.size() - 1)]
	simulation.apply(moves[rng.randi_range(0, moves.size() - 1)])
