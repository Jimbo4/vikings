class_name TowerColumn
extends Button
## A tower type of the bottom panel: the figure standing on the plane, with price and
## altitudes on its right. The whole column can be touched. Layout from
## art/scenes/panel.toml.

const FEET := Vector2(17, 34)
const PRICE := Vector2(33, 9)
const LAYERS := Vector2(36, 26)
## Between two rows of altitudes.
const BELOW := 10.0
## A price that changes: first by how much, then the new one that settles in its place.
const PRICE_SECONDS := 0.4
const DIFFERENCE_SECONDS := 0.16
const PRICE_HEIGHT := 4.0
const MYSTERY := Rect2(4, 4, 26, 31)
const WAVE := Vector2(40, 11)

var type: String

var _figure: Icon
var _cost: int
var _price: Label
var _difference: Label
## What hides a tower that nobody knows yet.
var _mystery: Panel
var _party: Icon


static func create(parent: Control, new_type: String, index: int, count: int, rect: Rect2) -> TowerColumn:
	var column := TowerColumn.new()
	column.type = new_type
	column.focus_mode = Control.FOCUS_NONE
	parent.add_child(column)
	var width: float = floorf(rect.size.x / count)
	UiKit.place(column, Rect2(rect.position.x + index * width, rect.position.y, width, rect.size.y))
	column._figure = Icon.create(column, FEET, "towers/" + new_type, "idle_1")
	return column


## Where the figure stands, on the canvas.
func feet() -> Vector2:
	return _figure.global_position


## While the tower is in the hand of the player.
func show_figure(is_there: bool) -> void:
	_figure.visible = is_there


## A tower still to be drawn from the sea: nobody knows which one.
func lock() -> void:
	_figure.symbol = ""
	_mystery = UiKit.panel(self, MYSTERY, Palette.STONE_DARK)
	var mark: Label = UiKit.title(_mystery, Vector2(13, 11), "?", UiKit.CENTER)
	mark.add_theme_font_override("font", UiKit.SAGA_PLAIN)
	mark.add_theme_font_size_override("font_size", 2 * UiKit.FONT_SIZE)
	mark.modulate = Palette.STONE_LIGHT


## One frame of the party that reveals the tower. False when it is over.
func celebrate(seconds: float) -> bool:
	if _party == null:
		_party = Icon.create(self, _figure.position, "effects/unlock", "play")
		_mystery.queue_free()
	_party.seconds = seconds
	if seconds < SpriteSheet.find("effects/unlock").duration("play"):
		return true
	_figure.symbol = "towers/" + type
	_party.queue_free()
	return false


## Wave from which the tower can be built.
func show_wave(row: Control, wave: int) -> void:
	UiKit.clear(row)
	Icon.create(row, WAVE, "wave")
	UiKit.title(row, WAVE + Vector2(0.0, 12.0), str(wave), UiKit.CENTER)


## `seconds` after the price was still `before`.
func move_price(before: int, seconds: float) -> void:
	var is_telling: bool = seconds < DIFFERENCE_SECONDS
	var left: float = clampf((PRICE_SECONDS - seconds) / (PRICE_SECONDS - DIFFERENCE_SECONDS), 0.0, 1.0)
	_price.text = str(before if is_telling else _cost)
	_price.modulate = Palette.SPARKS if not is_telling and left > 0.0 else Color.WHITE
	# A higher price comes down, a lower one comes up.
	_price.position.y = _difference.position.y - (0.0 if is_telling else roundf(PRICE_HEIGHT * left) * signi(_cost - before))
	_difference.text = "%+d" % (_cost - before) if is_telling else ""
	_difference.position.x = PRICE.x + UiKit.text_width(_price.text, UiKit.SAGA) + 2.0


func show_price(row: Control, cost: int, layers: Array) -> void:
	UiKit.clear(row)
	_cost = cost
	_price = UiKit.title(row, PRICE, str(cost))
	_difference = UiKit.title(row, PRICE)
	_difference.modulate = Palette.SPARKS
	# Three do not fit beside each other: the last one goes below.
	var sorted: Array = LayerMarks.SYMBOLS.keys().filter(layers.has)
	var deep: Array = sorted.slice(2)
	var first: Array = sorted.slice(0, 2)
	var up: float = BELOW / 2.0 if not deep.is_empty() else 0.0
	LayerMarks.create(row, LAYERS + Vector2((first.size() - 1) * LayerMarks.STEP / 2.0, -up), first)
	if not deep.is_empty():
		LayerMarks.create(row, LAYERS + Vector2(0.0, up), deep)
