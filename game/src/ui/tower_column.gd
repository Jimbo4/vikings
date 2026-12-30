class_name TowerColumn
extends Button
## A tower type of the bottom panel: the figure standing on the plane and a row
## below it. The whole column can be touched.

## Place of the question mark from the feet of the figure.
const UNKNOWN := Vector2(0.0, -20.0)
## Place of the altitudes from the price.
const LAYERS_Y := 15.0

var type: String

var _figure: Icon
var _unknown: Label
var _party: Icon


static func create(parent: Control, new_type: String, index: int, count: int, top: float) -> TowerColumn:
	var column := TowerColumn.new()
	column.type = new_type
	column.focus_mode = Control.FOCUS_NONE
	parent.add_child(column)
	var rect: Rect2 = UiKit.column(index, count)
	rect.position.y = top
	UiKit.place(column, rect)
	return column


func middle() -> float:
	return floorf(size.x / 2.0)


func add_figure(feet: float) -> void:
	_figure = Icon.create(self, Vector2(middle(), feet), "towers/" + type, "idle_1")


## Where the figure stands, on the canvas.
func feet() -> Vector2:
	return _figure.global_position


## While the tower is in the hand of the player.
func show_figure(is_there: bool) -> void:
	_figure.visible = is_there


## A tower still to be drawn from the sea: nobody knows which one.
func lock() -> void:
	_figure.symbol = ""
	_unknown = UiKit.title(self, _figure.position + UNKNOWN, "?", UiKit.CENTER)


## One frame of the party that reveals the tower. False when it is over.
func celebrate(seconds: float) -> bool:
	if _party == null:
		_party = Icon.create(self, _figure.position, "effects/unlock", "play")
		_unknown.queue_free()
	_party.seconds = seconds
	if seconds < SpriteSheet.find("effects/unlock").duration("play"):
		return true
	_figure.symbol = "towers/" + type
	_party.queue_free()
	return false


## Wave from which the tower can be built.
func show_wave(row: Control, y: float, wave: int) -> void:
	UiKit.clear(row)
	Icon.create(row, Vector2(middle() - 6.0, y + 6.0), "wave")
	UiKit.title(row, Vector2(middle() + 4.0, y + 3.0), str(wave))


## Price under the figure and, below it, the altitudes that the tower reaches.
func show_price(row: Control, y: float, cost: int, layers: Array) -> void:
	UiKit.clear(row)
	UiKit.title(row, Vector2(middle(), y), str(cost), UiKit.CENTER)
	LayerMarks.create(row, Vector2(middle(), y + LAYERS_Y), layers)
