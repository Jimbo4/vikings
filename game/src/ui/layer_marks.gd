class_name LayerMarks
extends Control
## Small symbols of the altitudes that a tower reaches, or of the one of an enemy:
## flying, floating, submerged. Always in this order.

const SYMBOLS: Dictionary = {"flying": "layer_air", "floating": "layer_water", "submerged": "layer_deep"}
const STEP := 11.0

var layers: Array = []:
	set(value):
		if layers != value:
			layers = value
			queue_redraw()


## `at` is the middle of the row.
static func create(parent: Control, at: Vector2, new_layers: Array) -> LayerMarks:
	var marks := LayerMarks.new()
	marks.layers = new_layers
	marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(marks)
	marks.position = at
	return marks


func _draw() -> void:
	var x: float = -(layers.size() - 1) * STEP / 2.0
	for layer: String in SYMBOLS:
		if not layers.has(layer):
			continue
		var sheet: SpriteSheet = SpriteSheet.find("ui/" + SYMBOLS[layer])
		if sheet != null:
			sheet.draw(self, 0, Vector2(x, 0.0))
		else:
			_draw_plain(layer, Vector2(roundf(x), 0.0))
		x += STEP


## Until ART delivers the symbols: an arrow up, a wave, an arrow down under a wave.
func _draw_plain(layer: String, at: Vector2) -> void:
	var colour: Color = {"flying": Palette.SNOW, "floating": Palette.FOAM, "submerged": Palette.TIDE}[layer]
	if layer == "flying":
		draw_colored_polygon([at + Vector2(-4, 2), at + Vector2(0, -3), at + Vector2(4, 2)], colour)
		return
	var y: float = 0.0 if layer == "floating" else -3.0
	draw_polyline([at + Vector2(-4, y), at + Vector2(-2, y - 2), at + Vector2(0, y), at + Vector2(2, y - 2), at + Vector2(4, y)], colour, 2.0)
	if layer == "submerged":
		draw_colored_polygon([at + Vector2(-4, -1), at + Vector2(4, -1), at + Vector2(0, 4)], colour)
