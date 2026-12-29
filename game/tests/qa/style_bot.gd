extends Bot
## One player for every balance question: the style is only data (styles.json).
##
## Arguments, all optional:
##   weights     tower type -> trust in it; 0 means never built; "*" is the
##               value of the types not named, 0 without it; empty trusts all
##   main        type that gets the runes; "" picks the strongest one each time
##   second      type that gets the runes when `main` is full
##   runes       runes to prefer, best first
##   use_runes   false ignores the offers
##   rafts       "planned" (chooses a raft of the hand that brings the route
##               near the towers, builds with it in mind and buys it when it is
##               better than any tower for its price), "maze" (longest route
##               first, once before each wave), "random" (one before each wave)
##               or "none"
##   max_rafts   stops buying rafts at this number; with "planned" and 0 the
##               towers go in the same places, to measure the raft alone
##   call        "patient" (waits for the timer), "ready" (as soon as the sea is
##               clear) or "rush" (as soon as the rules allow)
##   max_towers  stops building at this number and only upgrades
##   save        how much more than the gold in hand a purchase may cost before
##               the bot prefers a cheaper one
##   ignore      enemy types that the purchases do not take into account
##   random      true plays random accepted moves, never selling or undoing

const TowerValue := preload("res://tests/qa/tower_value.gd")
const DEFAULTS: Dictionary = {
	"weights": {},
	"main": "", "second": "", "runes": [], "use_runes": true, "rafts": "planned", "max_rafts": 99, "call": "ready",
	"max_towers": 14, "save": 1.3, "ignore": [], "random": false,
}

var _style: Dictionary
var _value: TowerValue
var _gold_seen: int = -1
## Possible rafts for `_rafts_key`: finding them is slow, and they change only
## with the grid. Each one is {"command", "cost", "route"}.
var _rafts: Array[Dictionary] = []
var _rafts_key: Array = []
var _raft_wave: int = -1


func start(simulation: Simulation) -> void:
	for key: String in arguments:
		assert(DEFAULTS.has(key), "Unknown bot argument: " + key)
	_style = DEFAULTS.merged(arguments, true)
	if _style["random"]:
		return
	_value = TowerValue.new(simulation, _style["weights"], _style["ignore"])


func act(simulation: Simulation) -> void:
	if _style["random"]:
		_act_randomly(simulation)
		return
	if _style["use_runes"]:
		_take_runes(simulation)
	# Nothing new can be bought until the gold changes.
	if not simulation.state.has_enemies() and _raft_wave != simulation.state.waves_started:
		_raft_wave = simulation.state.waves_started
		_gold_seen = -1
		if _style["rafts"] == "planned":
			_value.plan_raft(_affordable_rafts(simulation))
		if _style["rafts"] in ["maze", "random"]:
			_buy_first_raft(simulation)
	if simulation.state.gold != _gold_seen:
		_spend(simulation)
		_gold_seen = simulation.state.gold
	_call_wave(simulation)


func _spend(simulation: Simulation) -> void:
	while true:
		var gold: int = simulation.state.gold
		var wish: Dictionary = _value.best_purchase(int(gold * _style["save"]), _style["max_towers"])
		if _style["rafts"] == "planned" and not simulation.state.has_enemies():
			var raft: Dictionary = _value.best_raft(_affordable_rafts(simulation))
			if not raft.is_empty() and simulation.state.rafts_bought < _style["max_rafts"] and raft["ratio"] > wish.get("ratio", 0.0):
				if not _buy_raft(simulation, raft):
					return
				continue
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


func _buy_first_raft(simulation: Simulation) -> void:
	var options: Array[Dictionary] = _affordable_rafts(simulation)
	if _style["rafts"] == "maze":
		var longest: int = _value.route_length()
		for option: Dictionary in options:
			longest = maxi(longest, option["route"].size())
		options = options.filter(func(option: Dictionary) -> bool:
			return option["route"].size() == longest and longest > _value.route_length())
	if not options.is_empty():
		_buy_raft(simulation, options[rng.randi_range(0, options.size() - 1)])


func _buy_raft(simulation: Simulation, raft: Dictionary) -> bool:
	if simulation.state.rafts_bought >= _style["max_rafts"] or simulation.apply(raft["command"]) != "":
		return false
	_value.refresh_route()
	if _style["rafts"] == "planned":
		_value.plan_raft(_affordable_rafts(simulation))
	return true


## The first position found for each raft and resulting route.
func _affordable_rafts(simulation: Simulation) -> Array[Dictionary]:
	var state: SimState = simulation.state
	var key: Array = [state.waves_started, state.rafts_bought]
	if key != _rafts_key:
		_rafts_key = key
		_rafts.clear()
		var seen: Dictionary = {}
		for raft: int in state.rafts.size():
			if state.rafts.find(state.rafts[raft]) < raft or simulation.raft_cost(raft) > state.gold:
				continue
			for y: int in state.grid.height:
				for x: int in state.grid.width:
					for rotation: int in 4:
						var preview: Dictionary = simulation.preview_raft(raft, Vector2i(x, y), rotation)
						if preview["error"] != "":
							continue
						var route: Array[Vector2] = TowerValue.centers(preview["routes"])
						if seen.has([raft, route]):
							continue
						seen[[raft, route]] = true
						_rafts.append({
							"command": {"type": "place_raft", "raft": raft, "cell": Vector2i(x, y), "rotation": rotation},
							"cost": simulation.raft_cost(raft), "route": route,
						})
	return _rafts.filter(func(raft: Dictionary) -> bool: return raft["cost"] <= state.gold)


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
		if move["type"] not in ["sell", "undo"]:
			by_kind.get_or_add(move["type"], []).append(move)
	if by_kind.is_empty():
		return
	var moves: Array = by_kind.values()[rng.randi_range(0, by_kind.size() - 1)]
	simulation.apply(moves[rng.randi_range(0, moves.size() - 1)])
