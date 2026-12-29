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
var cells: Array[Vector2i] = []:
	set(value):
		if cells != value:
			cells = value
			queue_redraw()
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
		_draw_sprite(sheet)
		return
	draw_set_transform(size / 2.0)
	_draw_symbol()
	draw_set_transform(Vector2.ZERO)


## Never scaled (art/STYLE.md). A sprite larger than the icon is centred, keeps
## its top and loses the rest.
func _draw_sprite(sheet: SpriteSheet) -> void:
	var source: Rect2 = sheet.visible_region(sheet.frame_at(sheet.pick([animation]), 0.0))
	var shown: Vector2 = source.size.min(size.floor())
	source.position.x += floorf((source.size.x - shown.x) / 2.0)
	source.size = shown
	draw_texture_rect_region(sheet.texture, Rect2(((size - shown) / 2.0).floor(), shown), source, tint)


func _draw_symbol() -> void:
	match symbol:
		"coin":
			draw_circle(Vector2.ZERO, 4.0, Palette.INK)
			draw_circle(Vector2.ZERO, 3.0, Palette.GOLD)
			draw_circle(Vector2(-0.8, -0.8), 1.0, Palette.SNOW)
		"viking":
			draw_colored_polygon([Vector2(-5, -5), Vector2(-3, -1), Vector2(3, -1), Vector2(5, -5), Vector2(4, 1), Vector2(-4, 1)], Palette.STONE_LIGHT)
			draw_rect(Rect2(-3, 0, 6, 4), Color("f2b48c"))
		"wave":
			draw_polyline([Vector2(-6, 2), Vector2(-3, -2), Vector2(0, 2), Vector2(3, -2), Vector2(6, 2)], Palette.BLUE_LIGHT, 2.0)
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
		"towers/eagle_peak":
			Placeholders.peak(self, Vector2(0, 9), 1, tint)
		"enemies/sea_serpent":
			for i: int in 3:
				draw_circle(Vector2(-5 + i * 4, 2 - i * 2), 3.0 + i, Palette.INK)
				draw_circle(Vector2(-5 + i * 4, 2 - i * 2), 2.0 + i, Palette.GREEN)
		"enemies/hel_drake":
			draw_colored_polygon([Vector2(-8, -5), Vector2(8, -5), Vector2(0, 5)], Palette.INK)
			draw_circle(Vector2.ZERO, 4.0, Palette.RED)
		_:
			draw_circle(Vector2.ZERO, 4.0, Palette.STONE_LIGHT)
