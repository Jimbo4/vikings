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

enum Terrain { WATER, ROCK, CLIFF }

const LEGEND: Dictionary = {".": Terrain.WATER, "E": Terrain.WATER, "S": Terrain.WATER, "R": Terrain.ROCK, "X": Terrain.CLIFF,
		"A": Terrain.WATER, "B": Terrain.WATER, "P": Terrain.WATER}
## Deep water: no raft holds there, and who can dive stays under. See SimDiving.
const DEEP := "P"
## Symbols of the ice floes and their group: see SimIce.
const FLOES: Dictionary = {"A": 1, "B": 2}
## Order used to break ties between routes of equal length.
const DIRECTIONS: Array[Vector2i] = [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP]

var width: int
var height: int
var terrain: PackedByteArray
## Raft index covering each cell, or -1.
var raft: PackedInt32Array
## Cells where ice comes and goes, and 1 for each cell that is solid ice now.
var floes: Array[Vector2i] = []
var ice: PackedByteArray
var entries: Array[Vector2i] = []
var shore: Array[Vector2i] = []

var _deep: PackedByteArray
## Group of each floe, 0 for the other cells.
var _groups: PackedByteArray
var _fields: Dictionary[int, PackedInt32Array] = {}
## Size -> ways of the enemies of that size, as the steps left from each cell.
var _ways: Dictionary[int, Array] = {}


func _init(map: Array) -> void:
	width = map[0].length()
	height = map.size()
	terrain.resize(CELLS)
	terrain.fill(Terrain.CLIFF)
	raft.resize(CELLS)
	raft.fill(-1)
	_groups.resize(CELLS)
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
			elif FLOES.has(symbol):
				floes.append(Vector2i(x, y))
				_groups[y * ROW + x] = FLOES[symbol]
	ice = whole_ice(1)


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
	return terrain[cell_index] == Terrain.WATER and raft[cell_index] < 0 and ice[cell_index] == 0


func has_floes() -> bool:
	return not floes.is_empty()


func is_floe(cell: Vector2i) -> bool:
	return _groups[index(cell)] > 0


func is_deep(cell_index: int) -> bool:
	return cell_index >= 0 and _deep[cell_index] == 1


## Every floe of a group, solid.
func whole_ice(group: int) -> PackedByteArray:
	var layer: PackedByteArray = []
	layer.resize(CELLS)
	for cell: Vector2i in floes:
		layer[index(cell)] = int(_groups[index(cell)] == group)
	return layer


func set_ice(layer: PackedByteArray) -> void:
	ice = layer
	_forget()


func is_buildable(cell: Vector2i) -> bool:
	if not inside(cell):
		return false
	var i: int = index(cell)
	return terrain[i] == Terrain.ROCK or raft[i] >= 0


func has_raft(cell: Vector2i) -> bool:
	return raft[index(cell)] >= 0


func place_raft(raft_index: int, cells: Array[Vector2i]) -> void:
	for cell: Vector2i in cells:
		raft[index(cell)] = raft_index
	_forget()


func remove_raft(cells: Array[Vector2i]) -> void:
	for cell: Vector2i in cells:
		raft[index(cell)] = -1
	_forget()


## Every cell of the raft that covers this one.
func cells_of_raft(cell: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for i: int in CELLS:
		if raft[i] >= 0 and raft[i] == raft[index(cell)]:
			cells.append(cell_of(i))
	return cells


## Copy of the raft layer with extra cells covered, for previews and checks.
func with_raft(cells: Array[Vector2i]) -> PackedInt32Array:
	var layer: PackedInt32Array = raft.duplicate()
	for cell: Vector2i in cells:
		layer[index(cell)] = 0
	return layer


## Steps to the shore from every cell for the current rafts and ice.
func field(size: int) -> PackedInt32Array:
	if not _fields.has(size):
		_fields[size] = compute_field(size, raft, ice)
	return _fields[size]


func compute_field(size: int, raft_layer: PackedInt32Array, ice_layer: PackedByteArray) -> PackedInt32Array:
	var open: PackedByteArray = _open_cells(size, raft_layer, ice_layer)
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


## Every way that an enemy can choose now, from any entry: see SimRoutes. Each one is
## like a `field` where only its cells can be reached.
func ways(size: int) -> Array:
	if not _ways.has(size):
		_ways[size] = compute_routes(size, raft, ice).map(SimRoutes.steps_of)
	return _ways[size]


## The ways that never pass between two sides of land, rafts or ice only one cell apart.
func wide_ways(size: int) -> Array:
	return ways(size).filter(func(way: PackedInt32Array) -> bool:
		return range(CELLS).all(func(i: int) -> bool: return way[i] < 0 or not _is_narrow(cell_of(i))))


func _is_narrow(cell: Vector2i) -> bool:
	return [Vector2i.RIGHT, Vector2i.DOWN].any(func(side: Vector2i) -> bool: return _is_shut(cell + side) and _is_shut(cell - side))


## The sea goes on beyond the first and the last row.
func _is_shut(cell: Vector2i) -> bool:
	return cell.y >= 0 and cell.y < height and not (inside(cell) and is_open_water(index(cell)))


## The same ways as lists of cells, with other rafts and ice.
func compute_routes(size: int, raft_layer: PackedInt32Array, ice_layer: PackedByteArray) -> Array[Array]:
	var open: PackedByteArray = _open_cells(size, raft_layer, ice_layer)
	var routes: Array[Array] = []
	for entry: Vector2i in entries:
		if open[index(entry)] == 1:
			routes.append_array(SimRoutes.find(open, entry, _goals(size, open)))
	return routes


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


## Boats need a way whatever group of floes is solid. Single cell enemies must be able
## to use every entry, larger ones at least one.
func has_route(size: int, raft_layer: PackedInt32Array) -> bool:
	if not has_floes():
		return _has_route_with(size, raft_layer, ice)
	return FLOES.values().all(func(group: int) -> bool: return _has_route_with(size, raft_layer, whole_ice(group)))


func _has_route_with(size: int, raft_layer: PackedInt32Array, ice_layer: PackedByteArray) -> bool:
	var distance: PackedInt32Array = compute_field(size, raft_layer, ice_layer)
	var open_count: int = 0
	for entry: Vector2i in entries:
		if distance[index(entry)] >= 0:
			open_count += 1
	return open_count == entries.size() if size == 1 else open_count > 0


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


func _open_cells(size: int, raft_layer: PackedInt32Array, ice_layer: PackedByteArray) -> PackedByteArray:
	var open: PackedByteArray = []
	open.resize(CELLS)
	for y: int in height - size + 1:
		for x: int in width - size + 1:
			var free: int = 1
			for dy: int in size:
				for dx: int in size:
					var i: int = (y + dy) * ROW + x + dx
					if terrain[i] != Terrain.WATER or raft_layer[i] >= 0 or ice_layer[i] == 1:
						free = 0
			open[y * ROW + x] = free
	return open
