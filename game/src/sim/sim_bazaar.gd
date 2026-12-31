class_name SimBazaar
extends RefCounted
## The places on sale beside the bag: which shapes they show and what everything costs (D-063).

## A place whose shape has been bought, until the next change.
const EMPTY := ""


## Every place changes when a wave is over, bought or not.
static func wave_over(s: SimState) -> void:
	if not s.content.rules["bazaar"]["changes_each_wave"]:
		return
	SimPotions.wave_over(s)
	SimPotions.offer(s)
	s.rafts.clear()
	fill(s)
	if not s.potion.is_empty():
		s.rafts.append(EMPTY)
	s.last_placement = {}
	s.emit("bazaar_changed")


## Takes the shape away from its place, which stays empty until the next change.
static func take_raft(s: SimState, place: int) -> void:
	if s.content.rules["bazaar"]["changes_each_wave"]:
		s.rafts[place] = EMPTY
	else:
		s.rafts.remove_at(place)
		fill(s, place)


## Draws the missing shapes; new ones go to `position`, or to the end. The last one is
## small when no other is.
static func fill(s: SimState, position: int = -1) -> void:
	var full: int = s.content.rules["raft_hand"] + s.boons.raft_hand - int(not s.potion.is_empty())
	while s.rafts.size() < full:
		var needs_small: bool = s.rafts.size() == full - 1 and not s.rafts.any(func(type: String) -> bool: return is_small(s.content, type))
		var pool: Array = s.level["rafts"].filter(func(type: String) -> bool:
			return s.rafts.count(type) < s.content.rules["raft_same_max"] and (not needs_small or is_small(s.content, type)))
		if pool.is_empty():
			return
		s.rafts.insert(position if position >= 0 else s.rafts.size(), _draw(s, pool))


static func size_of(content: Content, type: String) -> int:
	return content.rafts[type]["cells"].size()


static func is_small(content: Content, type: String) -> bool:
	return content.rafts.has(type) and size_of(content, type) <= content.rules["raft_small_cells"]


## Price of the raft in a place, plus what the difficulty adds to each raft.
static func raft_cost(s: SimState, place: int) -> int:
	if s.rafts[place] == EMPTY:
		return 0
	return s.content.rules["bazaar"]["raft_prices"][size_of(s.content, s.rafts[place]) - 1] + s.level["raft_extra_cost"]


## More for each tower of the same type in the field, less for the first tower with its node.
static func build_cost(s: SimState, type: String) -> int:
	var same: int = s.towers.filter(func(tower: Tower) -> bool: return tower.type == type).size()
	var cost: int = s.content.towers[type]["cost"] + same * s.content.rules["bazaar"]["same_type_price"]
	var is_first: bool = s.stats.towers_built.values().all(func(count: int) -> bool: return count == 0)
	return maxi(cost - s.boons.first_tower, 1) if is_first else cost


## First how large, with the weights of the rules, then which shape of that size.
static func _draw(s: SimState, pool: Array) -> String:
	var weights: Array = s.content.rules["bazaar"]["raft_weights"]
	if weights.is_empty():
		return pool[s.raft_rng.randi_range(0, pool.size() - 1)]
	var total: float = 0.0
	var sizes: Array = range(1, weights.size() + 1).filter(func(cells: int) -> bool:
		return pool.any(func(type: String) -> bool: return size_of(s.content, type) == cells))
	for cells: int in sizes:
		total += weights[cells - 1]
	var left: float = s.raft_rng.randf() * total
	var chosen: int = sizes[-1]
	for cells: int in sizes:
		left -= weights[cells - 1]
		if left < 0.0:
			chosen = cells
			break
	var shapes: Array = pool.filter(func(type: String) -> bool: return size_of(s.content, type) == chosen)
	return shapes[s.raft_rng.randi_range(0, shapes.size() - 1)]
