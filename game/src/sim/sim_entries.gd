class_name SimEntries
extends RefCounted
## The mouths of the fjord (D-061). A level can have more than one, and "entry_waves" says
## from which wave each of them is open, in the order of the map. The boats of a group all
## come from the same one, drawn from the seed: the player knows which ones before each
## wave, never the way that the boats will take. Who flies comes from anywhere.

const NONE := -1


## First wave of an entry, from 1.
static func opens_at(level: Dictionary, entry: int) -> int:
	return level["entry_waves"][entry] if entry < level["entry_waves"].size() else 1


## Entries open in a wave, counted from 0, where an enemy of that size fits.
static func open_for(grid: SimGrid, level: Dictionary, wave: int, size: int) -> Array[int]:
	return grid.entries_for(size).filter(func(entry: int) -> bool: return opens_at(level, entry) <= wave + 1)


## Entry of each group of a wave, NONE for who flies. The groups are dealt to the open
## entries one at a time, starting from the one that has just opened; who "follows" has the
## one of the boats before it.
static func of_groups(s: SimState, wave: int) -> Array[int]:
	var order: Array[int] = _order(s, wave)
	var result: Array[int] = []
	for group: Dictionary in s.level["waves"][wave]["groups"]:
		var enemy: Dictionary = s.content.enemies[group["enemy"]]
		if enemy["layer"] == "flying":
			result.append(NONE)
			continue
		if group["follows"]:
			# Checked with the content: somebody is before it, but it may fly.
			var before: int = result.rfind_custom(func(entry: int) -> bool: return entry != NONE)
			if before >= 0:
				result.append(result[before])
				continue
		var fits: Array[int] = s.grid.entries_for(enemy["size"])
		var turn: int = order.find_custom(func(entry: int) -> bool: return fits.has(entry))
		result.append(order.pop_at(turn))
		order.append(result[-1])
	return result


## A guardian has one of its own, NONE when it flies. Who needs "wide" passages comes from
## an entry that has one, if any.
static func of_guardian(s: SimState, wave: int) -> int:
	var enemy: Dictionary = s.content.enemies[s.level["waves"][wave]["guardian"]["enemy"]]
	if enemy["layer"] == "flying":
		return NONE
	var open: Array[int] = open_for(s.grid, s.level, wave, enemy["size"])
	if enemy["wide"]:
		var bare := SimGrid.new(s.level["map"])
		var wide: Array[int] = open.filter(func(entry: int) -> bool: return not bare.wide_ways(enemy["size"], entry).is_empty())
		if not wide.is_empty():
			open = wide
	return open[SimWaves.luck_of(s, wave, "guardian entry").randi_range(0, open.size() - 1)]


## Cells that the wave being prepared will come from. Empty when there is nothing to
## choose, with a single entry.
static func next_in_use(s: SimState) -> Array[Vector2i]:
	var wave: int = s.waves_started
	if s.grid.entries.size() < 2 or s.phase not in [SimState.PHASE_READY, SimState.PHASE_INTERMISSION] or wave >= s.level["waves"].size():
		return []
	var used: Array[int] = of_groups(s, wave)
	if not s.level["waves"][wave]["guardian"].is_empty():
		used.append(of_guardian(s, wave))
	var cells: Array[Vector2i] = []
	for entry: int in s.grid.entries.size():
		if used.has(entry):
			cells.append(s.grid.entries[entry])
	return cells


## Open now, or for the wave being prepared.
static func is_open(s: SimState, entry: int) -> bool:
	var is_waiting: bool = s.phase not in [SimState.PHASE_SPAWNING, SimState.PHASE_CLEARING]
	return opens_at(s.level, entry) <= s.waves_started + int(is_waiting)


## Tells which ones open for the next wave, as soon as it can be prepared.
static func announce(s: SimState) -> void:
	for entry: int in s.grid.entries.size():
		if opens_at(s.level, entry) == s.waves_started + 1:
			s.emit("entry_opened", {"entry": entry, "pos": SimGrid.center(s.grid.entries[entry])})


static func _order(s: SimState, wave: int) -> Array[int]:
	var luck: RandomNumberGenerator = SimWaves.luck_of(s, wave, "entries")
	var left: Array[int] = open_for(s.grid, s.level, wave, 1)
	var order: Array[int] = []
	while not left.is_empty():
		var entry: int = left.pop_at(luck.randi_range(0, left.size() - 1))
		if wave > 0 and opens_at(s.level, entry) == wave + 1:
			order.push_front(entry)
		else:
			order.append(entry)
	return order
