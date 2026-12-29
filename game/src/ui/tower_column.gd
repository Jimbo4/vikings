class_name TowerColumn
extends Button
## A tower type of the bottom panel: the figure standing on the plane and a row
## below it. The whole column can be touched.

var type: String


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
	Icon.create(self, Vector2(middle(), feet), "towers/" + type, "idle_1")


## Price and small runes, centred together under the figure.
func show_price(row: Control, y: float, cost: int, runes: Array) -> void:
	UiKit.clear(row)
	var width: float = UiKit.text_width(str(cost), UiKit.SAGA)
	var x: float = maxf(0.0, floorf((size.x - width - runes.size() * 10.0) / 2.0))
	UiKit.title(row, Vector2(x, y), str(cost))
	for i: int in runes.size():
		Icon.create(row, Vector2(x + width + 5.0 + i * 10.0, y + 3.0), "runes_small/" + runes[i])
