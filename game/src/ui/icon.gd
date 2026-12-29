class_name Icon
extends Control
## A sprite, or a drawn symbol while ART has no file for it. Names are sprite
## paths ("towers/lookout") or symbols ("coin", "pause"): the latter are replaced
## by "ui/<name>" as soon as it exists.

var symbol: String:
	set(value):
		if symbol != value:
			symbol = value
			queue_redraw()
## Animation of the sprite; empty for the first one.
var animation: String = ""
## Shapes for "raft": cells of the piece.
var cells: Array[Vector2i] = []
var tint := Color.WHITE:
	set(value):
		if tint != value:
			tint = value
			queue_redraw()


static func create(parent: Control, rect: Rect2, new_symbol: String, new_animation: String = "") -> Icon:
	var icon := Icon.new()
	icon.symbol = new_symbol
	icon.animation = new_animation
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(icon)
	UiKit.place(icon, rect)
	return icon


func _draw() -> void:
	if symbol == "":
		return
	var sheet: SpriteSheet = SpriteSheet.find(symbol if symbol.contains("/") else "ui/" + symbol)
	if sheet != null and cells.is_empty():
		var fit: float = minf(1.0, minf(size.x / sheet.frame_size.x, size.y / sheet.frame_size.y))
		var shown: Vector2 = sheet.frame_size * fit
		draw_texture_rect_region(sheet.texture, Rect2((size - shown) / 2.0, shown), sheet.region(sheet.frame_at(sheet.pick([animation]), 0.0)), tint)
		return
	draw_set_transform(size / 2.0)
	_draw_symbol()
	draw_set_transform(Vector2.ZERO)


func _draw_symbol() -> void:
	match symbol:
		"coin":
			draw_circle(Vector2.ZERO, 4.0, Palette.INK)
			draw_circle(Vector2.ZERO, 3.0, Palette.GOLD)
			draw_circle(Vector2(-0.8, -0.8), 1.0, Palette.SNOW)
		"viking":
			draw_colored_polygon([Vector2(-5, -5), Vector2(-3, -1), Vector2(3, -1), Vector2(5, -5), Vector2(4, 1), Vector2(-4, 1)], Palette.STONE_LIGHT)
			draw_rect(Rect2(-3, 0, 6, 4), Color("f2b48c"))
		"pause":
			draw_rect(Rect2(-5, -5, 4, 10), Palette.SNOW)
			draw_rect(Rect2(1, -5, 4, 10), Palette.SNOW)
		"play":
			draw_colored_polygon([Vector2(-4, -5.5), Vector2(5, 0), Vector2(-4, 5.5)], Palette.SNOW)
		"close":
			draw_line(Vector2(-5, -5), Vector2(5, 5), Palette.SNOW, 2.0)
			draw_line(Vector2(5, -5), Vector2(-5, 5), Palette.SNOW, 2.0)
		"confirm":
			draw_polyline([Vector2(-6, 0), Vector2(-2, 4), Vector2(6, -5)], Palette.SNOW, 3.0)
		"rotate":
			draw_arc(Vector2.ZERO, 5.0, -PI * 0.4, PI * 1.2, 12, Palette.SNOW, 2.0)
			draw_colored_polygon([Vector2(0, -8), Vector2(6, -4), Vector2(0, -1)], Palette.SNOW)
		"raft":
			var low := Vector2.INF
			var high := -Vector2.INF
			for cell: Vector2i in cells:
				low = low.min(cell)
				high = high.max(Vector2(cell) + Vector2.ONE)
			for cell: Vector2i in cells:
				var corner: Vector2 = (Vector2(cell) - (low + high) / 2.0) * 7.0
				draw_rect(Rect2(corner, Vector2.ONE * 7.0), Palette.INK)
				draw_rect(Rect2(corner + Vector2.ONE * 0.5, Vector2(6.0, 6.0)), Color("d08d50") * tint)
				draw_rect(Rect2(corner + Vector2(0.5, 3.0), Vector2(6.0, 1.0)), Palette.WOOD * tint)
		_:
			draw_circle(Vector2.ZERO, 4.0, Palette.STONE_LIGHT)
