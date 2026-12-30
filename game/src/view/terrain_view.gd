class_name TerrainView
extends Node2D
## Water, land, cliffs and rafts. Land uses the dual grid described in
## art/STYLE.md: tiles are half a cell off and look at the four cells around.
## The land is drawn again only when it changes, the sea a few times per second.

const STEPS_PER_SECOND := 3.0
const CORNERS: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]
const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const LAND: Array[String] = ["X", "R", "V"]

var layout: BattleLayout:
	set(value):
		layout = value
		refresh()
var grid: SimGrid
var map: Array
## Rows of shore drawn below the map.
var shore_rows: int = 3
## Symbol of everything below the map.
var below: String = "V"
## Folder of its drawings: the "world" of the level.
var world: String = "tiles"
## Slabs of ice are drawn by IceView.
var has_slabs := false

var _step: int = -1
var _mountains: Array[Mountains] = []
var _land := Node2D.new()
## Tiles of the coast: [mask, position].
var _coast: Array[Array] = []
var _deep: Array[Array] = []


func _init() -> void:
	_land.draw.connect(_draw_land)
	add_child(_land)


func show_level(new_grid: SimGrid, new_map: Array) -> void:
	grid = new_grid
	map = new_map
	_mountains = Mountains.arrange(func(cell: Vector2i) -> bool: return _symbol(cell) == "X", Vector2i(grid.width, grid.height))
	refresh()


## To call when a raft changes the coast.
func refresh() -> void:
	if grid == null or layout == null:
		return
	_coast = _dual_tiles(_is_solid)
	_deep = _dual_tiles(func(cell: Vector2i) -> bool: return _symbol(cell) == SimGrid.DEEP)
	_land.queue_redraw()
	queue_redraw()


func advance(seconds: float) -> void:
	var step: int = floori(seconds * STEPS_PER_SECOND)
	if step != _step:
		_step = step
		queue_redraw()


## Symbol of a cell; outside the map the border repeats, below it is the shore.
func _symbol(cell: Vector2i) -> String:
	if cell.y >= grid.height:
		return below
	return map[maxi(cell.y, 0)][clampi(cell.x, 0, grid.width - 1)]


func _raft(cell: Vector2i) -> int:
	return grid.raft_at(cell) if not has_slabs else -1


func _is_solid(cell: Vector2i) -> bool:
	return LAND.has(_symbol(cell)) or _raft(cell) >= 0


func _draw() -> void:
	if grid == null or layout == null:
		return
	_draw_water()
	_draw_tiles(self, "deep", "mask", _deep)
	_draw_tiles(self, "coast", "step_%d" % posmod(_step, 4), _coast)


## Mountains rise over the cell behind them: grass and rafts come after them, so that no
## free cell is ever covered.
func _draw_land() -> void:
	if grid == null or layout == null:
		return
	# The rock goes on under the grass: no water between them.
	_draw_ground("scree", ["X", "R"])
	_draw_ground("shore", ["V"])
	for mountain: Mountains in _mountains:
		var sheet: SpriteSheet = SpriteSheet.find(world + "/" + mountain.sprite())
		if sheet != null:
			var variants: Dictionary = sheet.animations[sheet.pick(["variant"])]
			sheet.draw(_land, int(variants["from"]) + mountain.variant % int(variants["count"]), layout.to_canvas(mountain.center))
	_draw_ground("skerry", ["R"])
	_draw_meadows()
	_draw_rafts()


func _draw_ground(sprite: String, symbols: Array[String]) -> void:
	_draw_tiles(_land, sprite, "mask", _dual_tiles(func(cell: Vector2i) -> bool: return symbols.has(_symbol(cell))))


## Few cells of grass have a tuft or two stones, always the same ones.
func _draw_meadows() -> void:
	var sheet: SpriteSheet = SpriteSheet.find(world + "/meadow")
	if sheet == null:
		return
	for y: int in grid.height:
		for x: int in grid.width:
			var kind: int = (37 * x + 71 * y + 13 * x * y) % 19
			if map[y][x] == "R" and kind < int(sheet.animations["variant"]["count"]):
				sheet.draw(_land, kind, layout.to_canvas(Vector2(x, y) + Vector2.ONE * 0.5))


func _draw_water() -> void:
	draw_rect(Rect2(Vector2.ZERO, layout.size), Palette.WATER)
	var water: SpriteSheet = SpriteSheet.find(world + "/water")
	if water == null:
		return
	var animation: String = water.pick(["idle"])
	var frame: int = water.frame_at(animation, _step / STEPS_PER_SECOND + 0.01)
	var start: Vector2 = layout.field.posmodv(water.frame_size) - water.frame_size
	for y: int in ceili(layout.size.y / water.frame_size.y) + 1:
		for x: int in ceili(layout.size.x / water.frame_size.x) + 1:
			water.draw(self, frame, start + Vector2(x, y) * water.frame_size)


## Tiles of the dual grid that touch at least one cell of the kind.
func _dual_tiles(belongs: Callable) -> Array[Array]:
	var first := Vector2i((-layout.field / layout.cell).floor()) - Vector2i.ONE
	var last := Vector2i(((layout.size - layout.field) / layout.cell).ceil())
	last.y = mini(last.y, grid.height + shore_rows)
	var tiles: Array[Array] = []
	for y: int in range(first.y, last.y + 1):
		for x: int in range(first.x, last.x + 1):
			var mask: int = 0
			for i: int in CORNERS.size():
				if belongs.call(Vector2i(x, y) + CORNERS[i]):
					mask |= 1 << i
			if mask != 0:
				tiles.append([mask, layout.to_canvas(Vector2(x + 1, y + 1))])
	return tiles


func _draw_tiles(canvas: CanvasItem, sprite: String, animation: String, tiles: Array[Array]) -> void:
	var sheet: SpriteSheet = SpriteSheet.find(world + "/" + sprite)
	if sheet == null:
		return
	var from: int = int(sheet.animations[sheet.pick([animation])]["from"])
	for tile: Array in tiles:
		sheet.draw(canvas, from + tile[0], tile[1])


func _draw_rafts() -> void:
	var sheet: SpriteSheet = SpriteSheet.find(world + "/raft")
	for y: int in grid.height:
		for x: int in grid.width:
			var cell := Vector2i(x, y)
			var raft: int = _raft(cell)
			if raft >= 0:
				draw_raft_cell(_land, layout, sheet, cell, func(other: Vector2i) -> bool: return _raft(other) == raft)


## Shared with the placement preview.
static func draw_raft_cell(canvas: CanvasItem, where: BattleLayout, sheet: SpriteSheet, cell: Vector2i, same_piece: Callable, tint: Color = Color.WHITE) -> void:
	var mask: int = 0
	for i: int in SIDES.size():
		if same_piece.call(cell + SIDES[i]):
			mask |= 1 << i
	var center: Vector2 = where.to_canvas(Vector2(cell) + Vector2.ONE * 0.5)
	if sheet != null:
		sheet.draw(canvas, mask, center, false, 0.0, tint)
	else:
		canvas.draw_rect(Rect2(center - Vector2.ONE * 11.0, Vector2.ONE * 22.0), Palette.WOOD * tint)
