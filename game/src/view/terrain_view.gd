class_name TerrainView
extends Node2D
## Water, land, cliffs and rafts of one of the worlds. Land uses the dual grid described
## in art/STYLE.md: tiles are half a cell off and look at the four cells around. Same
## rules as art/pix/world.py. The land is drawn again only when it changes, the sea a
## few times per second.

const STEPS_PER_SECOND := 3.0
const CORNERS: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]
const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const LAND: Array[String] = ["X", "R", SHORE]
## Symbol of everything below the map: the beach of ShoreView covers it.
const SHORE := "V"
const SHORE_ROWS := 1
## Masks of the dual grid: every tile comes in two variants that take turns.
const MASKS := 16
## The land is drawn lower than its cells: its front hangs over the water and the cell
## stays free.
const DROP := Vector2(0.0, 6.0)
## Kinds of bank in a world, each for a stretch of some cells.
const BANKS := 3
## Share of the water next to the land with something afloat, and its salt for CellNoise.
const ADRIFT := 0.4
const ADRIFT_SALT := 21
## Drawings of a raft that somebody eats, one after the other.
const BITES := 3

var layout: BattleLayout:
	set(value):
		layout = value
		refresh()
var grid: SimGrid
var map: Array
## Folder of its drawings: the "world" of the level.
var world: String = "spring"
## Which kind of bank comes first.
var bank_phase: int = 0
## Slabs of ice are drawn by IceView.
var has_slabs := false
## Raft that somebody is eating -> which of its drawings.
var _bites: Dictionary[int, int] = {}
var mountains: Array[Mountains] = []

var _step: int = -1
var _land := Node2D.new()
## What floats, in front of the banks.
var _afloat := Node2D.new()
var _coast: Array[Tile] = []
var _deep: Array[Tile] = []
var _drifts: Array[Vector2i] = []


## A tile of the dual grid, on the corner after `cell`.
class Tile:
	var cell: Vector2i
	var mask: int
	var pos: Vector2


func _init() -> void:
	_land.draw.connect(_draw_land)
	_afloat.draw.connect(_draw_afloat)
	add_child(_land)
	add_child(_afloat)


func show_level(new_grid: SimGrid, new_map: Array) -> void:
	grid = new_grid
	map = new_map
	mountains = Mountains.arrange(func(cell: Vector2i) -> bool: return _symbol(cell) == "X", Vector2i(grid.width, grid.height))
	refresh()


## To call when a raft or a slab of ice changes the coast.
func refresh() -> void:
	if grid == null or layout == null:
		return
	_coast = _dual_tiles(_is_solid)
	_deep = _dual_tiles(func(cell: Vector2i) -> bool: return _symbol(cell) == SimGrid.DEEP)
	_drifts.clear()
	for cell: Vector2i in _cells():
		if not _is_solid(cell) and CellNoise.at(cell, ADRIFT_SALT) < ADRIFT and SIDES.any(func(side: Vector2i) -> bool: return _is_solid(cell + side)):
			_drifts.append(cell)
	_land.queue_redraw()
	_draw_sea()


## Rafts that somebody is eating -> how much is gone, from 0 to 1.
func show_gnawed(rafts: Dictionary[int, float]) -> void:
	var bites: Dictionary[int, int] = {}
	for raft: int in rafts:
		bites[raft] = clampi(floori(rafts[raft] * BITES), 0, BITES - 1)
	if bites != _bites:
		_bites = bites
		_land.queue_redraw()


func advance(seconds: float) -> void:
	var step: int = floori(seconds * STEPS_PER_SECOND)
	if step != _step:
		_step = step
		_draw_sea()


func _draw_sea() -> void:
	queue_redraw()
	_afloat.queue_redraw()


## Symbol of a cell; outside the map the border repeats, below it is the shore.
func _symbol(cell: Vector2i) -> String:
	if cell.y >= grid.height:
		return SHORE
	return map[maxi(cell.y, 0)][clampi(cell.x, 0, grid.width - 1)]


func _is_ground(cell: Vector2i) -> bool:
	return _symbol(cell) == "R"


## Raft or slab over a cell; one that has melted is water.
func _raft(cell: Vector2i) -> int:
	var raft: int = grid.raft_at(cell)
	return raft if not grid.melted.has(raft) else -1


func _is_solid(cell: Vector2i) -> bool:
	return LAND.has(_symbol(cell)) or _raft(cell) >= 0


## Kind of bank at the corner after a cell. Next to a cliff it is always the first one:
## sand and reeds belong to the sea.
func _bank(cell: Vector2i) -> int:
	for corner: Vector2i in CORNERS:
		if _symbol(cell + corner) == "X":
			return 1
	var column: int = floori((cell.x + 1) / 4.0)
	return 1 + posmod(column + floori((cell.y + 1 + 2 * column) / 3.0) + bank_phase, BANKS)


func _draw() -> void:
	if grid == null or layout == null:
		return
	_draw_water()
	var deep: SpriteSheet = _sheet("deep")
	for tile: Tile in _deep:
		_draw_tile(self, deep, "mask", tile)
	var coast: SpriteSheet = _sheet("coast")
	for tile: Tile in _coast:
		_draw_tile(self, coast, "step_%d" % posmod(_step, 4), tile, DROP)


func _draw_land() -> void:
	if grid == null or layout == null:
		return
	# The rock goes on under the grass: no water between them.
	var cliff: SpriteSheet = _sheet("cliff")
	for tile: Tile in _dual_tiles(func(cell: Vector2i) -> bool: return _symbol(cell) in ["X", "R"]):
		_draw_tile(_land, cliff, "mask", tile, DROP)
	for tile: Tile in _dual_tiles(_is_ground):
		_draw_tile(_land, _sheet("bank_%d" % _bank(tile.cell)), "mask", tile, DROP)
	_draw_boulders()
	for mountain: Mountains in mountains:
		_sheet(mountain.sprite()).draw(_land, mountain.frame(_sheet(mountain.sprite())), layout.to_canvas(mountain.center))
	if not has_slabs:
		_draw_rafts()


func _draw_afloat() -> void:
	if grid == null or layout == null:
		return
	var drift: SpriteSheet = _sheet("drift")
	for cell: Vector2i in _drifts:
		drift.draw(_afloat, drift.frame_at("idle_%d" % (1 + posmod(cell.x + cell.y, 4)), _step / STEPS_PER_SECOND + 0.01), layout.to_canvas(SimGrid.center(cell)))


## They hide the seam where the coast passes from one kind of bank to another.
func _draw_boulders() -> void:
	var boulder: SpriteSheet = _sheet("boulder")
	for cell: Vector2i in _cells():
		for along: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			var one: Vector2i = cell + along
			var other: Vector2i = cell + Vector2i.ONE
			if _is_ground(one) != _is_ground(other) and "X" not in [_symbol(one), _symbol(other)] and _bank(cell) != _bank(cell + along):
				boulder.draw(_land, posmod(cell.x * 5 + cell.y * 3, 3), layout.to_canvas(Vector2(other) + along * 0.5) + DROP)


func _draw_water() -> void:
	var sea: SpriteSheet = _sheet("sea")
	var frame: int = sea.frame_at("idle", _step / STEPS_PER_SECOND + 0.01)
	var start: Vector2 = layout.field.round().posmodv(sea.frame_size) - sea.frame_size
	for y: int in ceili(layout.size.y / sea.frame_size.y) + 1:
		for x: int in ceili(layout.size.x / sea.frame_size.x) + 1:
			sea.draw(self, frame, start + Vector2(x, y) * sea.frame_size)


func _sheet(sprite: String) -> SpriteSheet:
	return SpriteSheet.find(world + "/" + sprite)


## Every cell in sight, and those just outside.
func _cells() -> Array[Vector2i]:
	var first := Vector2i((-layout.field / layout.cell).floor()) - Vector2i.ONE
	var last := Vector2i(((layout.size - layout.field) / layout.cell).ceil())
	last.y = mini(last.y, grid.height + SHORE_ROWS)
	var cells: Array[Vector2i] = []
	for y: int in range(first.y, last.y + 1):
		for x: int in range(first.x, last.x + 1):
			cells.append(Vector2i(x, y))
	return cells


## Tiles of the dual grid that touch at least one cell of the kind.
func _dual_tiles(belongs: Callable) -> Array[Tile]:
	var tiles: Array[Tile] = []
	for cell: Vector2i in _cells():
		var mask: int = 0
		for i: int in CORNERS.size():
			if belongs.call(cell + CORNERS[i]):
				mask |= 1 << i
		if mask != 0:
			var tile := Tile.new()
			tile.cell = cell
			tile.mask = mask + MASKS * posmod(cell.x * 3 + cell.y, 2)
			tile.pos = layout.to_canvas(cell + Vector2i.ONE)
			tiles.append(tile)
	return tiles


func _draw_tile(canvas: CanvasItem, sheet: SpriteSheet, animation: String, tile: Tile, drop: Vector2 = Vector2.ZERO) -> void:
	sheet.draw(canvas, int(sheet.animations[animation]["from"]) + tile.mask, tile.pos + drop)


func _draw_rafts() -> void:
	var whole: SpriteSheet = _sheet("raft")
	var gnawed: SpriteSheet = _sheet("raft_gnawed") if not _bites.is_empty() else null
	for y: int in grid.height:
		for x: int in grid.width:
			var raft: int = _raft(Vector2i(x, y))
			if raft < 0:
				continue
			var is_bitten: bool = _bites.has(raft) and gnawed != null
			draw_piece_cell(_land, layout, gnawed if is_bitten else whole, "bite_%d" % _bites[raft] if is_bitten else "mask", Vector2i(x, y),
					func(other: Vector2i) -> bool: return _raft(other) == raft)


## A cell of a raft or of a slab, joined to the others of its piece. Shared with IceView
## and with the piece in the hand.
static func draw_piece_cell(canvas: CanvasItem, where: BattleLayout, sheet: SpriteSheet, animation: String, cell: Vector2i, same_piece: Callable) -> void:
	var mask: int = 0
	for i: int in SIDES.size():
		if same_piece.call(cell + SIDES[i]):
			mask |= 1 << i
	sheet.draw(canvas, int(sheet.animations[animation]["from"]) + mask, where.to_canvas(SimGrid.center(cell)))
