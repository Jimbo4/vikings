class_name BattleLayout
extends RefCounted
## Where things go on a canvas of any shape: always at least 270x480, with side
## bands on tablets and more shore on tall phones.

const CELL := 24.0
const WIDTH := 270.0
const PANEL_HEIGHT := 97.0
const SHORE_MIN := 23.0
const SHORE_MAX := 54.0
## How much the top band covers the first row, which is always made of cliffs.
const HUD_OVERLAP := 12.0

var size: Vector2
## Column of the game, centred on wide screens.
var left: float
## Top-left corner of cell (0, 0).
var field: Vector2
## Size of the map in canvas units.
var field_size: Vector2
var shore: Rect2
var panel: Rect2
## First free line under the notch.
var top: float
var hud_top: float


## `map` is the size of the grid in cells. `safe_top` and
## `safe_bottom` are the parts covered by notch and system bars.
func _init(canvas: Vector2, map: Vector2i, safe_top: float = 0.0, safe_bottom: float = 0.0) -> void:
	size = canvas
	field_size = Vector2(map) * CELL
	left = floorf((canvas.x - WIDTH) / 2.0)
	var spare: float = maxf(canvas.y - field_size.y - PANEL_HEIGHT - SHORE_MIN, 0.0)
	var bottom: float = minf(safe_bottom, spare)
	spare -= bottom
	top = minf(safe_top, spare)
	spare -= top
	var shore_extra: float = minf(spare, SHORE_MAX - SHORE_MIN)
	spare -= shore_extra
	var field_top: float = floorf(top + spare * 0.57)
	field = Vector2(left + floorf((WIDTH - field_size.x) / 2.0), field_top)
	hud_top = maxf(top, field_top - HUD_OVERLAP)
	shore = Rect2(left, field_top + field_size.y, WIDTH, SHORE_MIN + shore_extra)
	panel = Rect2(left, shore.end.y, WIDTH, canvas.y - shore.end.y)


## Canvas position of a point given in cells.
func to_canvas(pos: Vector2) -> Vector2:
	return field + pos * CELL


func cell_at(canvas_pos: Vector2) -> Vector2i:
	return Vector2i(((canvas_pos - field) / CELL).floor())


func in_field(canvas_pos: Vector2) -> bool:
	return Rect2(field, field_size).has_point(canvas_pos)
