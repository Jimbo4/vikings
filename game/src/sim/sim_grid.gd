class_name SimGrid
extends RefCounted
## Terrain, rafts and shortest routes. Enemies of size N occupy NxN cells and are
## identified by their top-left cell. The map decides the size of the grid; cells
## are stored in rows of ROW, and those outside the map count as cliffs.

const ROW := 16
const MAX_HEIGHT := 24
const CELLS := ROW * MAX_HEIGHT
const UNREACHABLE := -1
const NO_CELL := Vector2i(-1, -1)
## In the layer of the rafts, a cell that a tower in the water keeps for itself.
const TAKEN := 1 << 20

enum Terrain { WATER, ROCK, CLIFF }

const LEGEND: Dictionary = {".": Terrain.WATER, "E": Terrain.WATER, "S": Terrain.WATER, "R": Terrain.ROCK, "X": Terrain.CLIFF, "P": Terrain.WATER}
## Deep water: no raft holds there, and who can dive stays under. See SimDiving.
const DEEP := "P"
## Order used to break ties between routes of equal length.
const DIRECTIONS: Array[Vector2i] = [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP]

var width: int
var height: int
var terrain: PackedByteArray
## Raft index covering each cell, TAKEN or -1. Melted slabs are not here.
var raft: PackedInt32Array
## Number of each slab that is water now -> its cells: see SimIce.
var melted: Dictionary[int, Array] = {}
var entries: Array[Vector2i] = []
var shore: Array[Vector2i] = []

var _deep: PackedByteArray
var _fields: Dictionary[int, PackedInt32Array] = {}
## Size and entry -> ways of the enemies of that size, as the steps left from each cell.
var _ways: Dictionary[Vector2i, Array] = {}
## Size -> entries where an enemy of that size fits without any raft.
var _fitting: Dictionary[int, Array] = {}


func _init(map: Array) -> void:
	width = map[0].length()
	height = map.size()
	terrain.resize(CELLS)
	terrain.fill(Terrain.CLIFF)
	raft.resize(CELLS)
	raft.fill(-1)
	_deep.resize(CELLS)
	for y: int in height:
		for x: int in width:
			var symbol: String = map[y][x]
			terrain[y * ROW + x] = LEGEND[symbol]
			if symbol == "E":
				entries.append(Vector2i(x, y))
			elif symbol == "S":
				shore.append(Vector2i(x, y))
			elif symbol == DEEP:
				_deep[y * ROW + x] = 1


static func map_errors(map: Array, path: String) -> PackedStringArray:
	var errors: PackedStringArray = []
	var joined: String = "".join(PackedStringArray(map))
	if map[0].length() > ROW:
		errors.append("%s: at most %d cells in a row" % [path, ROW])
	for y: int in map.size():
		if map[y].length() != map[0].length():
			errors.append("%s[%d]: expected %d cells like the first row, got %d" % [path, y, map[0].length(), map[y].length()])
	for symbol: String in joined:
		if not LEGEND.has(symbol):
			errors.append("%s: unknown symbol \"%s\", use %s" % [path, symbol, " ".join(PackedStringArray(LEGEND.keys()))])
	for symbol: String in ["E", "S"]:
		if not joined.contains(symbol):
			errors.append("%s: at least one \"%s\" is needed" % [path, symbol])
	return errors


## Sizes of the non-flying enemies that appear in a level.
static func sizes_in_level(content: Content, level: Dictionary) -> Array[int]:
	var sizes: Array[int] = []
	for wave: Dictionary in level["waves"]:
		for size: int in sizes_in(content, wave):
			if not sizes.has(size):
				sizes.append(size)
	return sizes


static func sizes_in(content: Content, wave: Dictionary) -> Array[int]:
	var sizes: Array[int] = []
	for group: Dictionary in wave["groups"] + ([wave["guardian"]] if not wave["guardian"].is_empty() else []):
		var enemy: Dictionary = content.enemies[group["enemy"]]
		if enemy["layer"] != "flying" and not sizes.has(enemy["size"]):
			sizes.append(enemy["size"])
	return sizes


func inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < width and cell.y < height


static func index(cell: Vector2i) -> int:
	return cell.y * ROW + cell.x


@warning_ignore("integer_division")
static func cell_of(cell_index: int) -> Vector2i:
	return Vector2i(cell_index % ROW, cell_index / ROW)


static func center(cell: Vector2i, size: int = 1) -> Vector2:
	return Vector2(cell) + Vector2.ONE * (size * 0.5)


## Cell index under a position, or -1 where nothing can be stored.
static func index_at(pos: Vector2) -> int:
	if pos.x < 0.0 or pos.y < 0.0 or pos.x >= ROW or pos.y >= MAX_HEIGHT:
		return -1
	return int(pos.y) * ROW + int(pos.x)


func is_open_water(cell_index: int) -> bool:
	return terrain[cell_index] == Terrain.WATER and raft[cell_index] < 0


func is_deep(cell_index: int) -> bool:
	return cell_index >= 0 and _deep[cell_index] == 1


func is_buildable(cell: Vector2i) -> bool:
	if not inside(cell):
		return false
	var i: int = index(cell)
	return terrain[i] == Terrain.ROCK or has_raft(cell)


func has_raft(cell: Vector2i) -> bool:
	return raft[index(cell)] >= 0 and raft[index(cell)] != TAKEN


## Number of the raft over this cell, melted or not, or -1.
func raft_at(cell: Vector2i) -> int:
	for number: int in melted:
		if melted[number].has(cell):
			return number
	return raft[index(cell)] if inside(cell) and has_raft(cell) else -1


func place_raft(raft_index: int, cells: Array[Vector2i]) -> void:
	for cell: Vector2i in cells:
		raft[index(cell)] = raft_index
	_forget()


## A tower in the water shuts its cell, or leaves it.
func set_taken(cell: Vector2i, is_taken: bool) -> void:
	raft[index(cell)] = TAKEN if is_taken else -1
	_forget()


func remove_raft(number: int) -> void:
	for cell: Vector2i in raft_cells(number):
		raft[index(cell)] = -1
	melted.erase(number)
	_forget()


## A slab becomes water, or ice again.
func set_melted(number: int, is_melted: bool) -> void:
	var cells: Array[Vector2i] = raft_cells(number)
	if is_melted:
		melted[number] = cells
	else:
		melted.erase(number)
	for cell: Vector2i in cells:
		raft[index(cell)] = -1 if is_melted else number
	_forget()


## Every cell of the raft with this number, melted or not.
func raft_cells(number: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	cells.assign(melted.get(number, []))
	for i: int in CELLS:
		if raft[i] == number and number >= 0:
			cells.append(cell_of(i))
	return cells


## Copy of the raft layer with extra cells covered, for previews and checks.
func with_raft(cells: Array[Vector2i]) -> PackedInt32Array:
	var layer: PackedInt32Array = raft.duplicate()
	for cell: Vector2i in cells:
		layer[index(cell)] = 0
	return layer


## The same with the melted slabs too, as if all were ice again.
func with_every_raft(cells: Array[Vector2i]) -> PackedInt32Array:
	var all: Array[Vector2i] = cells.duplicate()
	for number: int in melted:
		all.append_array(melted[number])
	return with_raft(all)


## Steps to the shore from every cell for the current rafts.
func field(size: int) -> PackedInt32Array:
	if not _fields.has(size):
		_fields[size] = compute_field(size, raft)
	return _fields[size]


func compute_field(size: int, raft_layer: PackedInt32Array) -> PackedInt32Array:
	var open: PackedByteArray = _open_cells(size, raft_layer)
	var distance: PackedInt32Array = []
	distance.resize(CELLS)
	distance.fill(UNREACHABLE)
	var queue: Array[Vector2i] = _goals(size, open)
	for goal: Vector2i in queue:
		distance[index(goal)] = 0
	var head: int = 0
	while head < queue.size():
		var cell: Vector2i = queue[head]
		head += 1
		var next_distance: int = distance[index(cell)] + 1
		for direction: Vector2i in DIRECTIONS:
			var next: Vector2i = cell + direction
			if inside(next) and open[index(next)] == 1 and distance[index(next)] < 0:
				distance[index(next)] = next_distance
				queue.append(next)
	return distance


## Every way that an enemy can choose now from an entry, given by its position in
## `entries`: see SimRoutes. Each one is like a `field` where only its cells can be reached.
func ways(size: int, entry: int) -> Array:
	var key := Vector2i(size, entry)
	if not _ways.has(key):
		var found: Dictionary[Vector2i, Array] = _find_routes(size, _open_cells(size, raft))
		for i: int in entries.size():
			_ways[Vector2i(size, i)] = found[entries[i]].map(SimRoutes.steps_of)
	return _ways[key]


## The ways that never pass between two sides of land or rafts only one cell apart.
func wide_ways(size: int, entry: int) -> Array:
	return ways(size, entry).filter(func(way: PackedInt32Array) -> bool:
		return range(CELLS).all(func(i: int) -> bool: return way[i] < 0 or not _is_narrow(cell_of(i))))


func _is_narrow(cell: Vector2i) -> bool:
	return [Vector2i.RIGHT, Vector2i.DOWN].any(func(side: Vector2i) -> bool: return _is_shut(cell + side) and _is_shut(cell - side))


## The sea goes on beyond the first and the last row.
func _is_shut(cell: Vector2i) -> bool:
	return cell.y >= 0 and cell.y < height and not (inside(cell) and is_open_water(index(cell)))


## The ways from every entry as lists of cells, with other rafts.
func compute_routes(size: int, raft_layer: PackedInt32Array) -> Array[Array]:
	var found: Dictionary[Vector2i, Array] = _find_routes(size, _open_cells(size, raft_layer))
	var routes: Array[Array] = []
	for entry: Vector2i in entries:
		routes.append_array(found[entry])
	return routes


## The ways from each entry. Each landing place has ways of its own, and nobody passes over
## one to reach another.
func _find_routes(size: int, open: PackedByteArray) -> Dictionary[Vector2i, Array]:
	var found: Dictionary[Vector2i, Array] = {}
	for entry: Vector2i in entries:
		found[entry] = []
	var landings: Array[Array] = _landings(_goals(size, open))
	for landing: Array in landings:
		var sea: PackedByteArray = open.duplicate()
		for other: Array in landings:
			if other != landing:
				for cell: Vector2i in other:
					sea[index(cell)] = 0
		var starts: Array[Vector2i] = entries.filter(func(entry: Vector2i) -> bool: return sea[index(entry)] == 1)
		for way: Array in SimRoutes.find(sea, starts, Array(landing, TYPE_VECTOR2I, "", null)):
			found[way[0]].append(way)
	for entry: Vector2i in entries:
		var ways_there: Array = found[entry]
		var order: Array = range(ways_there.size())
		order.sort_custom(func(a: int, b: int) -> bool:
			return ways_there[a].size() < ways_there[b].size() if ways_there[a].size() != ways_there[b].size() else a < b)
		found[entry] = order.map(func(i: int) -> Array: return ways_there[i]).filter(func(way: Array) -> bool:
			return way.size() - 1 <= (ways_there[order[0]].size() - 1) * SimRoutes.MAX_LENGTH)
	return found


## The cells of the shore, together when they touch.
static func _landings(goals: Array[Vector2i]) -> Array[Array]:
	var result: Array[Array] = []
	for goal: Vector2i in goals:
		if not result.is_empty() and result[-1].has(goal + Vector2i.LEFT):
			result[-1].append(goal)
		else:
			result.append([goal])
	return result


## Where boats go as they come through an entry: down from the first row, or from a side.
func way_in(entry: Vector2i) -> Vector2i:
	if entry.y == 0:
		return Vector2i.DOWN
	if entry.x == 0:
		return Vector2i.RIGHT
	return Vector2i.LEFT if entry.x == width - 1 else Vector2i.DOWN


## Still beyond an entry.
func is_outside(pos: Vector2) -> bool:
	return pos.y < 0.0 or pos.x < 0.0 or pos.x > width


## Next cell on the shortest route, going straight when several are as short.
static func next_cell(distance: PackedInt32Array, cell: Vector2i, heading: Vector2i) -> Vector2i:
	var wanted: int = distance[index(cell)] - 1
	if wanted < 0:
		return NO_CELL
	if heading != Vector2i.ZERO and _is_stored(cell + heading) and distance[index(cell + heading)] == wanted:
		return cell + heading
	for direction: Vector2i in DIRECTIONS:
		var next: Vector2i = cell + direction
		if _is_stored(next) and distance[index(next)] == wanted:
			return next
	return NO_CELL


## Cell from which the shortest route comes, straight behind when possible.
static func cell_before(distance: PackedInt32Array, cell: Vector2i, heading: Vector2i) -> Vector2i:
	var wanted: int = distance[index(cell)] + 1
	if wanted <= 0:
		return NO_CELL
	if heading != Vector2i.ZERO and _is_stored(cell - heading) and distance[index(cell - heading)] == wanted:
		return cell - heading
	for direction: Vector2i in DIRECTIONS:
		if _is_stored(cell + direction) and distance[index(cell + direction)] == wanted:
			return cell + direction
	return NO_CELL


## Cells crossed from an entry to the shore; empty when there is no way.
static func route(distance: PackedInt32Array, start: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if distance[index(start)] < 0:
		return cells
	var cell: Vector2i = start
	var heading: Vector2i = Vector2i.DOWN
	while cell != NO_CELL:
		cells.append(cell)
		var next: Vector2i = next_cell(distance, cell, heading)
		heading = next - cell
		cell = next
	return cells


## Every entry must keep a way, also those that are not open yet. Large enemies may not fit
## in some of them even without rafts: those do not count.
func has_route(size: int, raft_layer: PackedInt32Array) -> bool:
	var distance: PackedInt32Array = compute_field(size, raft_layer)
	return entries_for(size).all(func(entry: int) -> bool: return distance[index(entries[entry])] >= 0)


## Positions in `entries` of those with a way for an enemy of that size, rafts apart.
func entries_for(size: int) -> Array[int]:
	if not _fitting.has(size):
		var bare: PackedInt32Array = []
		bare.resize(CELLS)
		bare.fill(-1)
		var distance: PackedInt32Array = compute_field(size, bare)
		_fitting[size] = range(entries.size()).filter(func(entry: int) -> bool: return distance[index(entries[entry])] >= 0)
	return Array(_fitting[size], TYPE_INT, "", null)


func _forget() -> void:
	_fields.clear()
	_ways.clear()


## Where the enemies of a size touch the shore.
func _goals(size: int, open: PackedByteArray) -> Array[Vector2i]:
	var goals: Array[Vector2i] = []
	for cell: Vector2i in shore:
		for dy: int in size:
			for dx: int in size:
				var goal := Vector2i(cell.x - dx, cell.y - dy)
				if inside(goal) and open[index(goal)] == 1 and not goals.has(goal):
					goals.append(goal)
	return goals


static func _is_stored(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < ROW and cell.y < MAX_HEIGHT


func _open_cells(size: int, raft_layer: PackedInt32Array) -> PackedByteArray:
	var open: PackedByteArray = []
	open.resize(CELLS)
	for y: int in height - size + 1:
		for x: int in width - size + 1:
			var free: int = 1
			for dy: int in size:
				for dx: int in size:
					var i: int = (y + dy) * ROW + x + dx
					if terrain[i] != Terrain.WATER or raft_layer[i] >= 0:
						free = 0
			open[y * ROW + x] = free
	return open
