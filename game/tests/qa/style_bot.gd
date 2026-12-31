extends Bot
## One player for every balance question: the style is only data (styles.json).
##
## Arguments, all optional:
##   weights     tower type -> trust in it; 0 means never built; "*" is the
##               value of the types not named, 0 without it; empty trusts all.
##               The tower of the start is built anyway until one of these is
##               unlocked
##   main        type whose towers get the runes first; "" the strongest tower
##   runes       runes that go together on the same tower
##   use_runes   false leaves them in the bag
##   fusions     "seek" builds bindrunes on purpose, "avoid" never makes one: a rune
##               that could only complete a bindrune stays in the bag
##   cells       "best", or "random": any place that sees some of the way
##   rafts       "best" (buys the raft that, alone or with a tower on it, is
##               worth more for its price than any other purchase), "maze"
##               (longest average way first, once before each wave), "detour" (before
##               each wave the one that adds most steps for its price, from two
##               a coin, then as "best"), "random" (one before each wave) or "none"
##   rafts_after towers that come before the first raft: one alone stops nobody. The
##               styles of the entrance do not wait
##   opening     "raft" buys one as the very first move, "" chooses freely
##   zone        "entrance" keeps rafts and towers in the first third of the way, from a
##               raft before the first wave on; "entrance_first" goes elsewhere when there is
##               no room left; "spread" puts each tower in the third with
##               the fewest; "confluence" goes where the most ways are close; ""
##               anywhere
##   zone_towers how many towers follow the zone, before the others go anywhere
##   max_towers  stops building at this number and only upgrades
##   upgrades    false only builds
##   potions     trust in the potions, that last a few waves while the other purchases last
##               for all those to come; 0 never buys them
##   drinks      the potions that it buys; empty means all
##   save        how much more than the gold in hand a purchase may cost before
##               the bot prefers a cheaper one
##   random      true plays random accepted moves, never taking anything back

const TowerValue := preload("res://tests/qa/tower_value.gd")
## Worth of a bindrune, in runes, and of one that a free slot still allows.
const FUSION := 1.0
const HOPE := 0.15
## Worth of the rune of ice on a slab, that does not melt under it.
const KEEPS_SLAB := 0.5
## Worth of the same rune when a werewolf comes, whose pose ends with the ice.
const BREAKS_POSE := 0.3
## Dearest purchase that is worth waiting for.
const SAVES_FOR := 60
const DEFAULTS: Dictionary = {
	"weights": {},
	"main": "", "runes": [], "use_runes": true, "fusions": "seek", "cells": "best", "rafts": "best", "rafts_after": 2, "opening": "", "zone": "", "zone_towers": 99,
	"max_towers": 14, "upgrades": true, "potions": 1.0, "drinks": [], "save": 1.3, "random": false,
}

var _style: Dictionary
var _value: TowerValue
var _gold_seen: int = -1
## Possible rafts for `_rafts_key`: finding them is slow, and they change only
## with the grid. Each one is {"command", "cost", "ways", "cells"}.
var _rafts: Array[Dictionary] = []
var _rafts_key: Array = []
var _raft_wave: int = -1
## The last potion that was judged, and what came out.
var _sip: Dictionary = {}
var _sip_key: Array = []


func start(simulation: Simulation) -> void:
	for key: String in arguments:
		assert(DEFAULTS.has(key), "Unknown bot argument: " + key)
	_style = DEFAULTS.merged(arguments, true)
	if _style["random"]:
		return
	_value = TowerValue.new(simulation, _style["weights"], _style["use_runes"], _style["zone"], _style["zone_towers"])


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
		if _style["rafts"] in ["maze", "detour", "random"]:
			_buy_first_raft(simulation)
	if simulation.state.gold != _gold_seen:
		_spend(simulation)
		_gold_seen = simulation.state.gold
	_call_wave(simulation)


func _spend(simulation: Simulation) -> void:
	_value.refresh()
	if _style["opening"] == "raft" and simulation.state.towers.is_empty() and simulation.state.rafts_bought == 0:
		var first: Dictionary = _value.best_raft(_affordable_rafts(simulation), true)
		if not first.is_empty():
			_buy_raft(simulation, first)
	while true:
		var gold: int = simulation.state.gold
		var wish: Dictionary = _value.best_purchase(int(gold * _style["save"]), _style["max_towers"], _style["upgrades"])
		if _style["rafts"] in ["best", "detour"] and simulation.state.towers.size() >= (0 if _style["zone"].begins_with(TowerValue.ENTRANCE) else _style["rafts_after"]) and not simulation.state.has_enemies():
			var can_build: bool = simulation.state.towers.size() < _style["max_towers"]
			var raft: Dictionary = _value.best_raft(_affordable_rafts(simulation), can_build)
			if raft.get("ratio", 0.0) > wish.get("ratio", 0.0) and _buy_raft(simulation, raft):
				continue
		var sip: Dictionary = _best_sip(simulation)
		if sip.get("ratio", 0.0) > wish.get("ratio", 0.0) and simulation.apply(sip["command"]) == "":
			continue
		if wish.is_empty() or wish["cost"] > gold:
			return
		if _style["cells"] == "random" and wish["command"].has("tower"):
			wish["command"]["cell"] = _value.any_cell(wish["command"]["tower"], rng)
		if simulation.apply(wish["command"]) != "":
			return
		# A tower in the water moves the boats, as a raft does.
		if simulation.state.content.towers[wish["command"].get("tower", simulation.state.unlocked[0])]["in_water"]:
			_value.refresh()
		if _style["use_runes"]:
			_inscribe(simulation)


## The potion on sale for the tower that gains most, or empty. The estimate is slow: it is
## made again only for another potion, at each half of a wave, and once the coins are enough.
func _best_sip(simulation: Simulation) -> Dictionary:
	var state: SimState = simulation.state
	if state.potion.is_empty() or _style["potions"] <= 0.0 or not (_style["drinks"].is_empty() or _style["drinks"].has(state.potion["id"])):
		return {}
	var data: Dictionary = state.content.potions[state.potion["id"]]
	if state.gold < data["cost"] or (data["effect"] == "rune" and not _style["use_runes"]):
		return {}
	var key: Array = [state.potion, state.waves_started, state.has_enemies()]
	if key != _sip_key:
		_sip_key = key.duplicate(true)
		_sip = _find_sip(state, data)
	return _sip


func _find_sip(state: SimState, data: Dictionary) -> Dictionary:
	var sip: Dictionary = _value.best_sip(state.potion, _style["fusions"] != "avoid")
	if sip.is_empty():
		return {}
	var waves_left: int = maxi(state.level["waves"].size() - state.waves_started + int(state.has_enemies()), 1)
	sip["ratio"] *= _style["potions"] * mini(data["waves"], waves_left) / waves_left
	# The coins may be on their way to something better, that is still too dear.
	var goal: Dictionary = _value.best_purchase(SAVES_FOR, _style["max_towers"], _style["upgrades"])
	return sip if sip["ratio"] > goal.get("ratio", 0.0) else {}


func _call_wave(simulation: Simulation) -> void:
	var phase: String = simulation.state.phase
	if phase in [SimState.PHASE_READY, SimState.PHASE_INTERMISSION]:
		simulation.apply({"type": "start_wave"})


func _buy_first_raft(simulation: Simulation) -> void:
	var options: Array[Dictionary] = _affordable_rafts(simulation)
	if _style["rafts"] == "maze":
		var longest: float = _value.route_length()
		for option: Dictionary in options:
			longest = maxf(longest, TowerValue.mean_length(option["ways"]))
		options = options.filter(func(option: Dictionary) -> bool:
			return longest > _value.route_length() and is_equal_approx(TowerValue.mean_length(option["ways"]), longest))
	elif _style["rafts"] == "detour":
		var steps: Callable = func(option: Dictionary) -> float: return (TowerValue.mean_length(option["ways"]) - _value.route_length()) / maxi(option["cost"], 1)
		var most: float = options.reduce(func(most: float, option: Dictionary) -> float: return maxf(most, steps.call(option)), 0.0)
		options = options.filter(func(option: Dictionary) -> bool: return most >= 2.0 and is_equal_approx(steps.call(option), most))
	if not options.is_empty():
		_buy_raft(simulation, options[rng.randi_range(0, options.size() - 1)])


func _buy_raft(simulation: Simulation, raft: Dictionary) -> bool:
	if simulation.apply(raft["command"]) != "":
		return false
	_value.refresh()
	return true


func _affordable_rafts(simulation: Simulation) -> Array[Dictionary]:
	var state: SimState = simulation.state
	var key: Array = [state.waves_started, state.rafts_bought, state.towers.is_empty(), state.grid.raft,
			state.towers.filter(func(tower: Tower) -> bool: return state.content.towers[tower.type]["in_water"]).size()]
	if key != _rafts_key:
		_rafts_key = key
		_rafts.clear()
		for raft: int in state.rafts.size():
			if state.rafts.find(state.rafts[raft]) < raft:
				continue
			for y: int in state.grid.height:
				for x: int in state.grid.width:
					for rotation: int in 4:
						var preview: Dictionary = simulation.preview_raft(raft, Vector2i(x, y), rotation)
						if preview["error"] != "":
							continue
						_rafts.append({
							"command": {"type": "place_raft", "raft": raft, "cell": Vector2i(x, y), "rotation": rotation},
							"cost": simulation.raft_cost(raft), "ways": _value.ways_of(preview["routes"]), "cells": preview["cells"],
						})
	return _rafts.filter(func(raft: Dictionary) -> bool: return raft["cost"] <= state.gold)


func _take_runes(simulation: Simulation) -> void:
	while not simulation.state.offers.is_empty():
		var offer: Array = simulation.state.offers[0]
		var scores: Array = offer.map(func(rune: String) -> float: return _best_place(simulation, rune).get("score", 0.0))
		simulation.apply({"type": "choose_rune", "choice": scores.find(scores.max())})
	_inscribe(simulation)


## Every rune in the bag goes where it is worth the most, if there is a free slot.
func _inscribe(simulation: Simulation) -> void:
	for rune: String in simulation.state.runes.duplicate():
		var place: Dictionary = _best_place(simulation, rune)
		if not place.is_empty() and simulation.apply({"type": "inscribe", "rune": rune, "cell": place["cell"]}) == "":
			_gold_seen = -1


## The tower for a rune: {"cell", "score"}, or empty when no tower can take it.
func _best_place(simulation: Simulation, rune: String) -> Dictionary:
	var strengths: Dictionary[int, float] = _value.strengths()
	var best: Dictionary = {}
	for tower: Tower in simulation.state.towers:
		if not _fits(simulation, tower, rune) or (_style["fusions"] == "avoid" and not simulation.fusions(tower, rune).is_empty()):
			continue
		var score: float = strengths[tower.id] * _fitness(simulation, tower, rune) + 0.001
		if tower.type == _style["main"]:
			score += 1000.0
		if best.is_empty() or score > best["score"]:
			best = {"cell": tower.cell, "score": score}
	return best


func _fits(simulation: Simulation, tower: Tower, rune: String) -> bool:
	return tower.runes.size() < _slots(simulation) and tower.runes.count(rune) < simulation.state.content.runes[rune]["levels"].size()


## The same rule as SimRunes.check_inscribe, which only answers for the runes already in
## the bag.
func _slots(simulation: Simulation) -> int:
	return simulation.state.content.rules["rune_slots"]


## Bindrunes that this rune could still complete, in the slots left after it.
func _hopes(simulation: Simulation, tower: Tower, rune: String) -> int:
	if tower.runes.size() + 1 >= _slots(simulation):
		return 0
	return simulation.state.content.bindrunes.values().filter(func(bindrune: Dictionary) -> bool:
		var pair: Array = bindrune["runes"]
		var partner: String = pair[1] if pair[0] == rune else pair[0]
		return pair.has(rune) and simulation.state.rune_pool.has(partner) and not tower.runes.has(partner)).size()


## A bindrune is worth more, and so is a rune that can still become one. Following a
## target that the tower already follows is worth less.
func _fitness(simulation: Simulation, tower: Tower, rune: String) -> float:
	var levels: Array = simulation.state.content.runes[rune]["levels"]
	var owned: int = tower.runes.count(rune)
	var reach: float = 1.0 + levels[owned].get("reach", 0.0)
	if owned > 0:
		reach /= 1.0 + levels[owned - 1].get("reach", 0.0)
	var fitness: float = 1.0 if reach == 1.0 else _value.worth_of_reach(tower, reach)
	if _style["fusions"] == "seek":
		fitness += FUSION * simulation.fusions(tower, rune).size() + HOPE * _hopes(simulation, tower, rune)
	if rune == "isa" and simulation.raft_waves_left(tower.cell) > 0 and not simulation.is_melted(tower.cell) and not tower.runes.has(rune):
		fitness += KEEPS_SLAB
	if rune == "isa" and not tower.runes.has(rune) and _value.expects_pose():
		fitness += BREAKS_POSE
	if _style["runes"].has(rune) and tower.runes.any(func(other: String) -> bool: return other != rune and _style["runes"].has(other)):
		fitness += 10.0
	if simulation.state.content.runes[rune]["effect"] == "seek" and simulation.state.content.towers[tower.type]["attack"]["seeks"]:
		fitness *= 0.5
	return fitness


## A beginner who touches everything: a random kind of move, then a random move
## of that kind, so that the many raft positions do not hide the rest.
func _act_randomly(simulation: Simulation) -> void:
	var by_kind: Dictionary = {}
	for move: Dictionary in simulation.legal_moves():
		if move["type"] not in ["sell", "undo", "remove_raft", "take_rune"]:
			by_kind.get_or_add(move["type"], []).append(move)
	if by_kind.is_empty():
		return
	var moves: Array = by_kind.values()[rng.randi_range(0, by_kind.size() - 1)]
	simulation.apply(moves[rng.randi_range(0, moves.size() - 1)])
