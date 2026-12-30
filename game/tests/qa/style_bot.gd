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
##   cells       "best", or "random": any place that sees some of the way
##   rafts       "best" (buys the raft that, alone or with a tower on it, is
##               worth more for its price than any other purchase), "maze"
##               (longest route first, once before each wave), "detour" (before
##               each wave the one that adds most steps for its price, from two
##               a coin, then as "best"), "random" (one before each wave) or "none"
##   call        "patient" (waits for the timer), "ready" (as soon as the sea is
##               clear) or "rush" (as soon as the rules allow)
##   max_towers  stops building at this number and only upgrades
##   save        how much more than the gold in hand a purchase may cost before
##               the bot prefers a cheaper one
##   random      true plays random accepted moves, never taking anything back

const TowerValue := preload("res://tests/qa/tower_value.gd")
const DEFAULTS: Dictionary = {
	"weights": {},
	"main": "", "runes": [], "use_runes": true, "cells": "best", "rafts": "best", "call": "ready",
	"max_towers": 14, "save": 1.3, "random": false,
}

var _style: Dictionary
var _value: TowerValue
var _gold_seen: int = -1
## Possible rafts for `_rafts_key`: finding them is slow, and they change only
## with the grid and its ice. Each one is {"command", "cost", "route", "cells"}.
var _rafts: Array[Dictionary] = []
var _rafts_key: Array = []
var _raft_wave: int = -1


func start(simulation: Simulation) -> void:
	for key: String in arguments:
		assert(DEFAULTS.has(key), "Unknown bot argument: " + key)
	_style = DEFAULTS.merged(arguments, true)
	if _style["random"]:
		return
	_value = TowerValue.new(simulation, _style["weights"], _style["use_runes"])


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
	while true:
		var gold: int = simulation.state.gold
		var wish: Dictionary = _value.best_purchase(int(gold * _style["save"]), _style["max_towers"])
		if _style["rafts"] in ["best", "detour"] and not simulation.state.has_enemies():
			var can_build: bool = simulation.state.towers.size() < _style["max_towers"]
			var raft: Dictionary = _value.best_raft(_affordable_rafts(simulation), can_build)
			if raft.get("ratio", 0.0) > wish.get("ratio", 0.0) and _buy_raft(simulation, raft):
				continue
		if wish.is_empty() or wish["cost"] > gold:
			return
		if _style["cells"] == "random" and wish["command"].has("tower"):
			wish["command"]["cell"] = _value.any_cell(wish["command"]["tower"], rng)
		if simulation.apply(wish["command"]) != "":
			return
		if _style["use_runes"]:
			_inscribe(simulation)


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
	elif _style["rafts"] == "detour":
		var steps: Callable = func(option: Dictionary) -> float: return float(option["route"].size() - _value.route_length()) / maxi(option["cost"], 1)
		var most: float = options.reduce(func(most: float, option: Dictionary) -> float: return maxf(most, steps.call(option)), 0.0)
		options = options.filter(func(option: Dictionary) -> bool: return most >= 2.0 and steps.call(option) == most)
	if not options.is_empty():
		_buy_raft(simulation, options[rng.randi_range(0, options.size() - 1)])


func _buy_raft(simulation: Simulation, raft: Dictionary) -> bool:
	if simulation.apply(raft["command"]) != "":
		return false
	_value.refresh()
	return true


func _affordable_rafts(simulation: Simulation) -> Array[Dictionary]:
	var state: SimState = simulation.state
	var key: Array = [state.waves_started, state.rafts_bought, state.grid.ice]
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
							"cost": simulation.raft_cost(raft), "route": TowerValue.centers(preview["routes"]), "cells": preview["cells"],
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


## The tower for a rune: {"cell", "score"}, or empty when every slot is taken.
func _best_place(simulation: Simulation, rune: String) -> Dictionary:
	var strengths: Dictionary[int, float] = _value.strengths()
	var best: Dictionary = {}
	for tower: Tower in simulation.state.towers:
		if tower.runes.size() >= tower.grade or tower.runes.count(rune) >= simulation.state.content.runes[rune]["levels"].size():
			continue
		var score: float = strengths[tower.id] * _fitness(simulation, tower, rune) + 0.001
		if tower.type == _style["main"]:
			score += 1000.0
		if best.is_empty() or score > best["score"]:
			best = {"cell": tower.cell, "score": score}
	return best


## A named bindrune is worth more, following a target that the tower already follows less.
func _fitness(simulation: Simulation, tower: Tower, rune: String) -> float:
	var fitness: float = 1.0 + 0.4 * simulation.fusions(tower, rune).size()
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
