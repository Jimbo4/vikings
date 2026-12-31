class_name SavedMatch
extends RefCounted
## A match in progress as JSON-ready data: its seed and its moves. Playing them
## again gives the same match, with the same losses and the same runes on offer.

## A day: more than any match. Waiting between two waves takes no time to play again.
const MAX_TICKS := 24 * 60 * 60 * SimState.TICK_RATE
const MAX_MOVES := 10000


static func pack(simulation: Simulation) -> Dictionary:
	return {
		"level": simulation.state.level_id,
		"difficulty": simulation.state.difficulty,
		"seed": simulation.state.match_seed,
		"tick": simulation.state.tick,
		"loadout": simulation.state.loadout.to_data(),
		"tutorial": simulation.state.tutorial,
		"moves": simulation.history.duplicate(true),
		"hash": str(simulation.state_hash()),
	}


## Null when the data is wrong or comes from a version of the game with other rules.
static func restore(content: Content, data: Dictionary) -> Simulation:
	if not _is_sound(content, data):
		return null
	var options: Dictionary = {"difficulty": data["difficulty"], "record_events": false, "loadout": Loadout.from_data(data.get("loadout")), "tutorial": is_same(data.get("tutorial"), true)}
	var simulation: Simulation = Simulation.replay(content, data["level"], int(data["seed"]), data["moves"], int(data["tick"]), options)
	if str(simulation.state_hash()) != data["hash"] or simulation.is_over() or simulation.history.size() != data["moves"].size():
		return null
	simulation.state.record_events = true
	return simulation


static func _is_sound(content: Content, data: Dictionary) -> bool:
	if not data.get("level") is String or not content.levels.has(data["level"]):
		return false
	if not data.get("difficulty") is String or not Difficulty.ALL.has(data["difficulty"]):
		return false
	if not data.get("hash") is String or not data.get("moves") is Array:
		return false
	if not _is_whole(data.get("seed"), 1 << 53) or not _is_whole(data.get("tick"), MAX_TICKS) or data["moves"].size() > MAX_MOVES:
		return false
	var last: int = 0
	for move: Variant in data["moves"]:
		if not move is Dictionary or not move.get("command") is Dictionary or not _is_whole(move.get("tick"), int(data["tick"])):
			return false
		if move["tick"] < last:
			return false
		last = int(move["tick"])
	return true


static func _is_whole(value: Variant, maximum: int) -> bool:
	return (value is int or value is float) and is_finite(value) and value == floorf(value) and value >= 0 and value <= maximum
