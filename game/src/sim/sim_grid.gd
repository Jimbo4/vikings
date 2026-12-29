class_name SimGrid
extends RefCounted
## Terrain, rafts and shortest routes. Enemies of size N occupy NxN cells and are
## identified by their top-left cell.

const WIDTH := 9
const HEIGHT := 12
const CELLS := WIDTH * HEIGHT
const UNREACHABLE := -1
const NO_CELL := Vector2i(-1, -1)

enum Terrain { WATER, ROCK, CLIFF }

const LEGEND: Dictionary = {".": Terrain.WATER, "E": Terrain.WATER, "V": Terrain.WATER, "R": Terrain.ROCK, "X": Terrain.CLIFF}
## Order used to break ties between routes of equal length.
const DIRECTIONS: Array[Vector2i] = [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP]

var terrain: PackedByteArray
## Raft index covering each cell, or -1.
var raft: PackedInt32Array
var entries: Array[Vector2i] = []
var village: Array[Vector2i] = []

var _fields: Dictionary[int, PackedInt32Array] = {}


func _init(map: Array) -> void:
	terrain.resize(CELLS)
	raft.resize(CELLS)
	raft.fill(-1)
	for y: int in HEIGHT:
		for x: int in WIDTH:
			var symbol: String = map[y][x]
			terrain[y * WIDTH + x] = LEGEND[symbol]
			if symbol == "E":
				entries.append(Vector2i(x, y))
			elif symbol == "V":
				village.append(Vector2i(x, y))


static func map_errors(map: Array, path: String) -> PackedStringArray:
	var errors: PackedStringArray = []
	var joined: String = "".join(PackedStringArray(map))
	for y: int in map.size():
		if map[y].length() != WIDTH:
			errors.append("%s[%d]: expected %d cells, got %d" % [path, y, WIDTH, map[y].length()])
	for symbol: String in joined:
		if not LEGEND.has(symbol):
			errors.append("%s: unknown symbol \"%s\", use %s" % [path, symbol, " ".join(PackedStringArray(LEGEND.keys()))])
	for symbol: String in ["E", "V"]:
		if not joined.contains(symbol):
			errors.append("%s: at least one \"%s\" is needed" % [path, symbol])
	return errors


## Sizes of the non-flying enemies that appear in a level.
static func sizes_in_level(content: Content, level_id: String) -> Array[int]:
	var sizes: Array[int] = []
	for wave: Dictionary in content.levels[level_id]["waves"]:
		for group: Dictionary in wave["groups"]:
			var enemy: Dictionary = content.enemies[group["enemy"]]
			if enemy["layer"] != "flying" and not sizes.has(enemy["size"]):
				sizes.append(enemy["size"])
	return sizes


static func inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < WIDTH and cell.y < HEIGHT


static func index(cell: Vector2i) -> int:
	return cell.y * WIDTH + cell.x


static func center(cell: Vector2i, size: int = 1) -> Vector2:
	return Vector2(cell) + Vector2.ONE * (size * 0.5)


## Cell index under a position, or -1 outside the grid.
static func index_at(pos: Vector2) -> int:
	if pos.x < 0.0 or pos.y < 0.0 or pos.x >= WIDTH or pos.y >= HEIGHT:
		return -1
	return int(pos.y) * WIDTH + int(pos.x)


func is_open_water(cell_index: int) -> bool:
	return terrain[cell_index] == Terrain.WATER and raft[cell_index] < 0


func is_buildable(cell: Vector2i) -> bool:
	var i: int = index(cell)
	return terrain[i] == Terrain.ROCK or raft[i] >= 0


func place_raft(raft_index: int, cells: Array[Vector2i]) -> void:
	for cell: Vector2i in cells:
		raft[index(cell)] = raft_index
	_fields.clear()


## Copy of the raft layer with extra cells covered, for previews and checks.
func with_raft(cells: Array[Vector2i]) -> PackedInt32Array:
	var layer: PackedInt32Array = raft.duplicate()
	for cell: Vector2i in cells:
		layer[index(cell)] = 0
	return layer


## Steps to the village from every cell for the current rafts.
func field(size: int) -> PackedInt32Array:
	if not _fields.has(size):
		_fields[size] = compute_field(size, raft)
	return _fields[size]


func compute_field(size: int, raft_layer: PackedInt32Array) -> PackedInt32Array:
	var open: PackedByteArray = _open_cells(size, raft_layer)
	var distance: PackedInt32Array = []
	distance.resize(CELLS)
	distance.fill(UNREACHABLE)
	var queue: Array[Vector2i] = []
	for goal: Vector2i in village:
		for dy: int in size:
			for dx: int in size:
				var cell := Vector2i(goal.x - dx, goal.y - dy)
				if inside(cell) and open[index(cell)] == 1 and distance[index(cell)] < 0:
					distance[index(cell)] = 0
					queue.append(cell)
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


## Next cell on the shortest route, going straight when several are as short.
static func next_cell(distance: PackedInt32Array, cell: Vector2i, heading: Vector2i) -> Vector2i:
	var wanted: int = distance[index(cell)] - 1
	if wanted < 0:
		return NO_CELL
	if heading != Vector2i.ZERO and inside(cell + heading) and distance[index(cell + heading)] == wanted:
		return cell + heading
	for direction: Vector2i in DIRECTIONS:
		var next: Vector2i = cell + direction
		if inside(next) and distance[index(next)] == wanted:
			return next
	return NO_CELL


## Cells crossed from an entry to the village; empty when there is no way.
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


## Single cell enemies must be able to use every entry, larger ones at least one.
func has_route(size: int, raft_layer: PackedInt32Array) -> bool:
	var distance: PackedInt32Array = compute_field(size, raft_layer)
	var open_count: int = 0
	for entry: Vector2i in entries:
		if distance[index(entry)] >= 0:
			open_count += 1
	return open_count == entries.size() if size == 1 else open_count > 0


## Entries usable right now by enemies of the given size.
func open_entries(size: int) -> Array[Vector2i]:
	var distance: PackedInt32Array = field(size)
	return entries.filter(func(entry: Vector2i) -> bool: return distance[index(entry)] >= 0)


func _open_cells(size: int, raft_layer: PackedInt32Array) -> PackedByteArray:
	var open: PackedByteArray = []
	open.resize(CELLS)
	for y: int in HEIGHT - size + 1:
		for x: int in WIDTH - size + 1:
			var free: int = 1
			for dy: int in size:
				for dx: int in size:
					var i: int = (y + dy) * WIDTH + x + dx
					if terrain[i] != Terrain.WATER or raft_layer[i] >= 0:
						free = 0
			open[y * WIDTH + x] = free
	return open
