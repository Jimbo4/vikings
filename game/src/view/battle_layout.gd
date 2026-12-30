class_name BattleLayout
extends RefCounted
## Where things go on a canvas of any shape: always at least 270x480, with side bands on
## tablets, and more shore, panel and cliffs on tall phones. Everything to read or touch
## is below the field. Measures from art/scenes/panel.toml and panel_compact.toml.

## Side of a cell on the canvas, and in the pixels of the sprites of the field. The field
## is drawn at its own pixels and shown at FIELD_SCALE: see `for_field`.
const CELL := 24.0
const FIELD_CELL := 32.0
const FIELD_SCALE := CELL / FIELD_CELL
const WIDTH := 270.0
const PANEL_HEIGHT := 94.0
const SHORE_MIN := 26.0
## What a screen of 585 units has more than one of 480: shore, space between the rows of
## the panel and below them.
const TALL := 105.0
const SHORE_GROWTH := 38.0
const GAP_GROWTH := 6.0
const BELOW_GROWTH := 25.0
## Height of the title band of the other screens, and the lowest it can start.
const BAND := 20.0
const BAND_TOP := 30.0

var size: Vector2
## Side of a cell in the units of this layout.
var cell: float = CELL
## Column of the game, centred on wide screens.
var left: float
## Top-left corner of cell (0, 0). Above it the cliffs go on, also under the notch.
var field: Vector2
## Size of the map in canvas units.
var field_size: Vector2
var shore: Rect2
var panel: Rect2
## Added between a row of the panel and the next one.
var gap: float
## Free space under the last row, for the system bar too.
var below: float
## First free line under the notch.
var top: float
## Height of the notch, also when the field goes under it.
var safe_top: float
## Where the title band starts, on the screens that have one.
var hud_top: float


## `map` is the size of the grid in cells. `notch` and
## `safe_bottom` are the parts covered by notch and system bars.
func _init(canvas: Vector2, map: Vector2i, notch: float = 0.0, safe_bottom: float = 0.0) -> void:
	size = canvas
	field_size = Vector2(map) * CELL
	left = floorf((canvas.x - WIDTH) / 2.0)
	var spare: float = maxf(canvas.y - field_size.y - PANEL_HEIGHT - SHORE_MIN, 0.0)
	var growth: float = clampf(spare / TALL, 0.0, 1.0)
	gap = roundf(GAP_GROWTH * growth)
	below = minf(maxf(roundf(BELOW_GROWTH * growth), safe_bottom), spare - 2.0 * gap)
	var shore_height: float = SHORE_MIN + minf(roundf(SHORE_GROWTH * growth), spare - 2.0 * gap - below)
	var panel_height: float = PANEL_HEIGHT + 2.0 * gap + below
	field = Vector2(left + floorf((WIDTH - field_size.x) / 2.0), floorf(canvas.y - panel_height - shore_height - field_size.y))
	safe_top = notch
	top = minf(safe_top, maxf(field.y, 0.0))
	hud_top = maxf(top, minf(field.y, BAND_TOP))
	shore = Rect2(left, field.y + field_size.y, WIDTH, shore_height)
	panel = Rect2(left, shore.end.y, WIDTH, canvas.y - shore.end.y)


## The same places in the pixels of the field, for the views that draw it.
func for_field() -> BattleLayout:
	var copy := BattleLayout.new(size, Vector2i((field_size / CELL).round()))
	copy.cell = FIELD_CELL
	copy.size = size / FIELD_SCALE
	copy.safe_top = safe_top / FIELD_SCALE
	copy.left = left / FIELD_SCALE
	copy.field = field / FIELD_SCALE
	copy.field_size = field_size / FIELD_SCALE
	copy.shore = Rect2(shore.position / FIELD_SCALE, shore.size / FIELD_SCALE)
	copy.panel = Rect2(panel.position / FIELD_SCALE, panel.size / FIELD_SCALE)
	return copy


## Position of a point given in cells.
func to_canvas(pos: Vector2) -> Vector2:
	return field + pos * cell


func cell_at(canvas_pos: Vector2) -> Vector2i:
	return Vector2i(((canvas_pos - field) / cell).floor())


func in_field(canvas_pos: Vector2) -> bool:
	return Rect2(field, field_size).has_point(canvas_pos)
