class_name TowerColumn
extends Button
## A tower type of the bottom panel: the figure standing on the plane and a row
## below it. The whole column can be touched.

## Place of the lock from the feet of the figure.
const LOCK := Vector2(13.0, -5.0)
## Place of the count from the price.
const OWNED_Y := 11.0

var type: String

var _figure: Icon
var _lock: Icon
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


## Shadow of the figure with a lock on it.
func lock() -> void:
	_figure.symbol = "ui/locked_" + type
	_lock = Icon.create(self, _figure.position + LOCK, "lock", "idle")


## One frame of the party that opens the lock. False when it is over.
func celebrate(seconds: float) -> bool:
	if _party == null:
		_party = Icon.create(self, _figure.position, "effects/unlock", "play")
		_lock.animation = "open"
	_lock.seconds = seconds
	_party.seconds = seconds
	if seconds < SpriteSheet.find("effects/unlock").duration("play"):
		return true
	_figure.symbol = "towers/" + type
	_lock.queue_free()
	_party.queue_free()
	return false


## Wave of the guardian that brings the tower.
func show_wave(row: Control, y: float, wave: int) -> void:
	UiKit.clear(row)
	Icon.create(row, Vector2(middle() - 6.0, y + 6.0), "wave")
	UiKit.title(row, Vector2(middle() + 4.0, y + 3.0), str(wave))


## Price and small runes, centred together under the figure. `owned`, below them,
## counts the towers against their limit.
func show_price(row: Control, y: float, cost: int, runes: Array, owned: String) -> void:
	UiKit.clear(row)
	var width: float = UiKit.text_width(str(cost), UiKit.SAGA)
	var x: float = maxf(0.0, floorf((size.x - width - runes.size() * 10.0) / 2.0))
	UiKit.title(row, Vector2(x, y), str(cost))
	for i: int in runes.size():
		Icon.create(row, Vector2(x + width + 5.0 + i * 10.0, y + 3.0), "runes_small/" + runes[i])
	UiKit.title(row, Vector2(middle(), y + OWNED_Y), owned, UiKit.CENTER).modulate = Palette.STONE_LIGHT
