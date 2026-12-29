class_name BattleLayout
extends RefCounted
## Where things go on a canvas of any shape: always at least 216x384, with side
## bands on tablets and more shore on tall phones.

const CELL := 24.0
const WIDTH := 216.0
const FIELD_HEIGHT := SimGrid.HEIGHT * CELL
const PANEL_HEIGHT := 79.0
const SHORE_MIN := 17.0
const SHORE_MAX := 42.0

var size: Vector2
## Column of the game, centred on wide screens.
var left: float
## Top-left corner of cell (0, 0).
var field: Vector2
var shore: Rect2
var panel: Rect2
## First free line under the notch.
var top: float


## `safe_top` and `safe_bottom` are the parts covered by notch and system bars.
func _init(canvas: Vector2, safe_top: float = 0.0, safe_bottom: float = 0.0) -> void:
	size = canvas
	left = floorf((canvas.x - WIDTH) / 2.0)
	var spare: float = maxf(canvas.y - FIELD_HEIGHT - PANEL_HEIGHT - SHORE_MIN, 0.0)
	var bottom: float = minf(safe_bottom, spare)
	spare -= bottom
	top = minf(safe_top, spare)
	spare -= top
	var shore_extra: float = minf(spare, SHORE_MAX - SHORE_MIN)
	spare -= shore_extra
	var field_top: float = floorf(top + spare * 0.6)
	field = Vector2(left, field_top)
	shore = Rect2(left, field_top + FIELD_HEIGHT, WIDTH, SHORE_MIN + shore_extra)
	panel = Rect2(left, shore.end.y, WIDTH, canvas.y - shore.end.y)


## Canvas position of a point given in cells.
func to_canvas(pos: Vector2) -> Vector2:
	return field + pos * CELL


func cell_at(canvas_pos: Vector2) -> Vector2i:
	return Vector2i(((canvas_pos - field) / CELL).floor())


func in_field(canvas_pos: Vector2) -> bool:
	return Rect2(field, Vector2(WIDTH, FIELD_HEIGHT)).has_point(canvas_pos)
