class_name SimRoutes
extends RefCounted
## The ways through the fjord that are really different (G-02). Two of them differ when
## they pass on opposite sides of an island: a piece of land, a raft or solid ice that
## touches neither bank. For each combination of sides there is one way, the shortest.

## A way can be this many times as long as the shortest one, not more.
const MAX_LENGTH := 1.5
## Beyond this number the smallest islands count for nothing: boats pass where it is
## shorter. Every island doubles the search.
const MAX_ISLANDS := 6


## Cells crossed by each way from each of the `entries` to one of the `goals`, the shortest
## first. `open` has 1 for the cells where the enemy fits.
##
## Every island has a gate, a line from its first row to the left bank: who crosses it
## passes on the left. The search goes from the goals to the entries and remembers which
## gates are still to be crossed: a state is a cell and one bit for each island.
static func find(open: PackedByteArray, entries: Array[Vector2i], goals: Array[Vector2i]) -> Array[Array]:
	var gates: PackedInt32Array = _gates(open)
	var distance: PackedInt32Array = []
	distance.resize(SimGrid.CELLS << MAX_ISLANDS)
	distance.fill(SimGrid.UNREACHABLE)
	var queue: PackedInt32Array = []
	for goal: Vector2i in goals:
		var state: int = SimGrid.index(goal) << MAX_ISLANDS
		distance[state] = 0
		queue.append(state)
	# Entry -> the most steps that a way from there can have, known with the first one.
	var longest: Dictionary[int, int] = {}
	for entry: Vector2i in entries:
		longest[SimGrid.index(entry)] = distance.size()
	var last: int = distance.size()
	var ways: Array[Array] = []
	var head: int = 0
	while head < queue.size():
		var state: int = queue[head]
		head += 1
		var steps: int = distance[state]
		if steps > last:
			break
		var most: int = longest.get(state >> MAX_ISLANDS, -1)
		if most >= 0:
			if most == distance.size():
				longest[state >> MAX_ISLANDS] = floori(steps * MAX_LENGTH)
				last = longest.values().max()
			if steps <= most:
				_add(ways, _walk(distance, gates, state))
			continue
		for direction: Vector2i in SimGrid.DIRECTIONS:
			var before: int = _step(gates, state, direction, false)
			if before >= 0 and distance[before] < 0 and open[before >> MAX_ISLANDS] == 1:
				distance[before] = steps + 1
				queue.append(before)
	return ways


## The steps left from each cell of a way; the other cells are unreachable.
static func steps_of(way: Array) -> PackedInt32Array:
	var steps: PackedInt32Array = []
	steps.resize(SimGrid.CELLS)
	steps.fill(SimGrid.UNREACHABLE)
	for i: int in way.size():
		steps[SimGrid.index(way[i])] = way.size() - 1 - i
	return steps


## The state after a step in a direction, or before it when `forward` is false. -1 for
## a step that leaves the map or crosses a gate a second time.
static func _step(gates: PackedInt32Array, state: int, direction: Vector2i, forward: bool) -> int:
	var cell: int = state >> MAX_ISLANDS
	var other: Vector2i = SimGrid.cell_of(cell) + (direction if forward else -direction)
	if other.x < 0 or other.y < 0 or other.x >= SimGrid.ROW or other.y >= SimGrid.MAX_HEIGHT:
		return -1
	var other_cell: int = SimGrid.index(other)
	var left: int = state & ((1 << MAX_ISLANDS) - 1)
	if direction.y != 0:
		# The gate is on the upper side of its cells. A step down crosses it, a step up
		# takes it back.
		var gate: int = gates[maxi(cell, other_cell)]
		var is_crossed: bool = (direction.y > 0) == forward
		if left & gate != (gate if is_crossed else 0):
			return -1
		left ^= gate
	return other_cell << MAX_ISLANDS | left


## Cells from the entry to the shore, straight when several steps are as good.
static func _walk(distance: PackedInt32Array, gates: PackedInt32Array, start: int) -> Array[Vector2i]:
	var way: Array[Vector2i] = [SimGrid.cell_of(start >> MAX_ISLANDS)]
	var state: int = start
	var heading := Vector2i.DOWN
	while distance[state] > 0:
		for direction: Vector2i in [heading] + SimGrid.DIRECTIONS:
			var next: int = _step(gates, state, direction, true)
			if next >= 0 and distance[next] == distance[state] - 1:
				state = next
				heading = direction
				break
		way.append(SimGrid.cell_of(state >> MAX_ISLANDS))
	return way


## A way that comes back to the same cell goes around an island for nothing.
static func _add(ways: Array[Array], way: Array[Vector2i]) -> void:
	var seen: Dictionary[Vector2i, bool] = {}
	for cell: Vector2i in way:
		seen[cell] = true
	if seen.size() == way.size():
		ways.append(way)


## The islands whose gate is above each cell, one bit each.
static func _gates(open: PackedByteArray) -> PackedInt32Array:
	var islands: Array[PackedInt32Array] = _islands(open)
	islands.sort_custom(func(a: PackedInt32Array, b: PackedInt32Array) -> bool:
		return a.size() > b.size() if a.size() != b.size() else a[0] < b[0])
	var gates: PackedInt32Array = []
	gates.resize(SimGrid.CELLS)
	for i: int in mini(islands.size(), MAX_ISLANDS):
		# The first cell found is the leftmost one of the highest row.
		var first: int = islands[i][0]
		for x: int in first % SimGrid.ROW:
			gates[first - 1 - x] |= 1 << i
	return gates


## Closed cells that touch each other, also by a corner, and not the edge of the map.
static func _islands(open: PackedByteArray) -> Array[PackedInt32Array]:
	var islands: Array[PackedInt32Array] = []
	var seen: PackedByteArray = open.duplicate()
	for start: int in SimGrid.CELLS:
		if seen[start] == 1:
			continue
		seen[start] = 1
		var cells: PackedInt32Array = [start]
		var is_bank := false
		var head: int = 0
		while head < cells.size():
			var cell: Vector2i = SimGrid.cell_of(cells[head])
			head += 1
			if cell.x == 0 or cell.y == 0 or cell.x == SimGrid.ROW - 1 or cell.y == SimGrid.MAX_HEIGHT - 1:
				is_bank = true
			for ny: int in range(maxi(cell.y - 1, 0), mini(cell.y + 2, SimGrid.MAX_HEIGHT)):
				for nx: int in range(maxi(cell.x - 1, 0), mini(cell.x + 2, SimGrid.ROW)):
					var next: int = ny * SimGrid.ROW + nx
					if seen[next] == 0:
						seen[next] = 1
						cells.append(next)
		if not is_bank:
			islands.append(cells)
	return islands
