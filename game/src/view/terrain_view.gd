class_name TerrainView
extends Node2D
## Water, land, cliffs and rafts. Land uses the dual grid described in
## art/STYLE.md: tiles are half a cell off and look at the four cells around.

const STEPS_PER_SECOND := 3.0
const CORNERS: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]
const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const LAND: Dictionary = {"X": "tiles/scree", "R": "tiles/skerry", "V": "tiles/shore"}
const PLACEHOLDERS: Dictionary = {"X": Palette.STONE, "R": Palette.GREEN, "V": Color("edbd72")}

var layout: BattleLayout
var grid: SimGrid
var map: Array

var _step: int = -1


func show_level(new_grid: SimGrid, new_map: Array) -> void:
	grid = new_grid
	map = new_map
	queue_redraw()


func advance(seconds: float) -> void:
	var step: int = floori(seconds * STEPS_PER_SECOND)
	if step != _step:
		_step = step
		queue_redraw()


## Symbol of a cell; outside the map the border repeats, below it is the shore.
func _symbol(cell: Vector2i) -> String:
	if cell.y >= SimGrid.HEIGHT:
		return "V"
	return map[maxi(cell.y, 0)][clampi(cell.x, 0, SimGrid.WIDTH - 1)]


func _raft(cell: Vector2i) -> int:
	return grid.raft[SimGrid.index(cell)] if SimGrid.inside(cell) else -1


func _is_solid(cell: Vector2i) -> bool:
	return LAND.has(_symbol(cell)) or _raft(cell) >= 0


func _draw() -> void:
	if grid == null:
		return
	_draw_water()
	var first := Vector2i((-layout.field / BattleLayout.CELL).floor()) - Vector2i.ONE
	var last := Vector2i(((layout.size - layout.field) / BattleLayout.CELL).ceil())
	last.y = mini(last.y, SimGrid.HEIGHT + 2)
	_draw_dual("tiles/coast", "step_%d" % posmod(_step, 4), first, last, _is_solid, Palette.FOAM)
	for symbol: String in LAND:
		_draw_dual(LAND[symbol], "mask", first, last, func(cell: Vector2i) -> bool: return _symbol(cell) == symbol, PLACEHOLDERS[symbol])
	_draw_rafts()
	var cliff: SpriteSheet = SpriteSheet.find("tiles/cliff")
	if cliff == null:
		return
	for y: int in range(first.y, SimGrid.HEIGHT):
		for x: int in range(first.x, last.x + 1):
			if _symbol(Vector2i(x, y)) == "X":
				var animation: String = cliff.pick(["variant"])
				cliff.draw(self, cliff.frame_at(animation, 0.0, 0) + posmod(x * 5 + y * 3, int(cliff.animations[animation]["count"])),
						layout.to_canvas(Vector2(x, y) + Vector2.ONE * 0.5))


func _draw_water() -> void:
	draw_rect(Rect2(Vector2.ZERO, layout.size), Palette.WATER)
	var water: SpriteSheet = SpriteSheet.find("tiles/water")
	if water == null:
		return
	var animation: String = water.pick(["idle"])
	var frame: int = water.frame_at(animation, _step / STEPS_PER_SECOND + 0.01)
	var start: Vector2 = layout.field.posmodv(water.frame_size) - water.frame_size
	for y: int in ceili(layout.size.y / water.frame_size.y) + 1:
		for x: int in ceili(layout.size.x / water.frame_size.x) + 1:
			water.draw(self, frame, start + Vector2(x, y) * water.frame_size)


func _draw_dual(path: String, animation: String, first: Vector2i, last: Vector2i, belongs: Callable, placeholder: Color) -> void:
	var sheet: SpriteSheet = SpriteSheet.find(path)
	for y: int in range(first.y, last.y + 1):
		for x: int in range(first.x, last.x + 1):
			var mask: int = 0
			for i: int in CORNERS.size():
				if belongs.call(Vector2i(x, y) + CORNERS[i]):
					mask |= 1 << i
			if mask == 0:
				continue
			if sheet != null:
				sheet.draw(self, int(sheet.animations[sheet.pick([animation])]["from"]) + mask, layout.to_canvas(Vector2(x + 1, y + 1)))
			elif mask & 1 and path != "tiles/coast":
				draw_rect(Rect2(layout.to_canvas(Vector2(x, y)), Vector2.ONE * BattleLayout.CELL), placeholder)


func _draw_rafts() -> void:
	var sheet: SpriteSheet = SpriteSheet.find("tiles/raft")
	for y: int in SimGrid.HEIGHT:
		for x: int in SimGrid.WIDTH:
			var cell := Vector2i(x, y)
			var raft: int = _raft(cell)
			if raft >= 0:
				draw_raft_cell(self, layout, sheet, cell, func(other: Vector2i) -> bool: return _raft(other) == raft)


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
