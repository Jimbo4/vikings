class_name SimTraffic
extends RefCounted
## Boats and whatever is put in the water during a wave (D-067): nothing goes on top of a
## boat, nobody is left without a way, and who finds its own one shut takes the shortest.

## Distance between two points looked at along a serpent, in tiles.
const WAKE_STEP := 0.25


## True when a boat is on one of these cells, or is entering it.
static func is_busy(s: SimState, cells: Array[Vector2i]) -> bool:
	for boat: Enemy in _boats(s):
		var around := Rect2i(boat.cell, Vector2i.ONE * boat.size)
		var ahead := Rect2i(boat.next, Vector2i.ONE * boat.size)
		if cells.any(func(cell: Vector2i) -> bool: return around.has_point(cell) or ahead.has_point(cell)):
			return true
		if boat.part == Serpent.HEAD and boat.serpent.cells(WAKE_STEP).any(func(cell: Vector2i) -> bool: return cells.has(cell)):
			return true
	return false


## True when every boat could still reach the shore with these cells covered.
static func keeps_ways(s: SimState, cells: Array[Vector2i]) -> bool:
	var fields: Dictionary[int, PackedInt32Array] = {}
	for boat: Enemy in _leaders(s):
		if not fields.has(boat.size):
			fields[boat.size] = s.grid.compute_field(boat.size, s.grid.with_raft(cells))
		var steps: PackedInt32Array = fields[boat.size]
		# Who is about to eat a raft has it as its next cell.
		if steps[SimGrid.index(boat.next)] < 0 and steps[SimGrid.index(boat.cell)] < 0:
			return false
	return true


## These cells have just been covered. Also the way behind counts: a push goes back there.
static func turn_away(s: SimState, cells: Array[Vector2i]) -> void:
	for boat: Enemy in _leaders(s):
		if cells.any(func(cell: Vector2i) -> bool: return _passes(boat, cell)):
			boat.way = SimActs.shortest_way(s, boat)
			SimMovement.update_remaining(boat)


static func _passes(boat: Enemy, cell: Vector2i) -> bool:
	for y: int in boat.size:
		for x: int in boat.size:
			var corner: Vector2i = cell - Vector2i(x, y)
			if corner.x >= 0 and corner.y >= 0 and boat.way[SimGrid.index(corner)] >= 0:
				return true
	return false


## Tentacles do not sail.
static func _boats(s: SimState) -> Array[Enemy]:
	return s.enemies.filter(func(enemy: Enemy) -> bool: return enemy.alive and enemy.layer != Enemy.LAYER_FLYING and enemy.holds == null)


## The pieces of a serpent follow its head.
static func _leaders(s: SimState) -> Array[Enemy]:
	return _boats(s).filter(func(boat: Enemy) -> bool: return boat.serpent == null or boat.part == Serpent.HEAD)
