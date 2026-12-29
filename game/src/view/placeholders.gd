class_name Placeholders
extends RefCounted
## Simple shapes for what ART has not drawn yet. Each one disappears by itself
## when its sprite arrives.


static func eagle(canvas: CanvasItem, pos: Vector2, flip: bool, seconds: float) -> void:
	var side: float = -1.0 if flip else 1.0
	var flap: float = 3.0 if fmod(seconds, 0.4) < 0.2 else -2.0
	for wing: float in [-1.0, 1.0]:
		var points: PackedVector2Array = [pos + Vector2(-2, 0), pos + Vector2(wing * 9.0, -flap - 2.0), pos + Vector2(2, 2)]
		canvas.draw_colored_polygon(points, Palette.WOOD)
	canvas.draw_circle(pos, 3.0, Palette.INK)
	canvas.draw_circle(pos, 2.0, Palette.WOOD)
	canvas.draw_rect(Rect2(pos + Vector2(2.0 * side - 1.0, -2.0), Vector2(3, 3)), Palette.SNOW)
	canvas.draw_rect(Rect2(pos + Vector2(4.0 * side - 0.5, -1.0), Vector2(1, 1)), Palette.GOLD)


static func peak(canvas: CanvasItem, pos: Vector2, grade: int, tint: Color) -> void:
	var height: float = 20.0 + 4.0 * grade
	canvas.draw_colored_polygon([pos + Vector2(-11, 3), pos + Vector2(0, 4.0 - height), pos + Vector2(11, 3)], Palette.INK * tint)
	canvas.draw_colored_polygon([pos + Vector2(-9, 2), pos + Vector2(0, 6.0 - height), pos + Vector2(9, 2)], Palette.STONE * tint)
	canvas.draw_colored_polygon([pos + Vector2(-3, 13.0 - height), pos + Vector2(0, 6.0 - height), pos + Vector2(3, 13.0 - height)], Palette.SNOW * tint)


static func blood(canvas: CanvasItem, pos: Vector2, seconds: float) -> void:
	for i: int in 2:
		var fall: float = fmod(seconds * 1.6 + i * 0.5, 1.0)
		canvas.draw_rect(Rect2(pos + Vector2(-5.0 + i * 8.0, -8.0 + fall * 10.0), Vector2(2, 3)), Palette.RED)


static func enemy(canvas: CanvasItem, type: String, part: String, pos: Vector2, seconds: float) -> void:
	var glow := Color("7dff8a")
	match [type, part]:
		["sea_serpent", "head"]:
			canvas.draw_circle(pos, 11.0, Palette.INK)
			canvas.draw_circle(pos, 10.0, Palette.GREEN)
			canvas.draw_rect(Rect2(pos + Vector2(-6, -3), Vector2(3, 4)), glow)
			canvas.draw_rect(Rect2(pos + Vector2(3, -3), Vector2(3, 4)), glow)
		["sea_serpent", _]:
			var radius: float = 9.0 if part == "body" else 6.0
			pos.y += sin(seconds * 4.0)
			canvas.draw_circle(pos, radius, Palette.INK)
			canvas.draw_circle(pos, radius - 1.0, Palette.GREEN)
			canvas.draw_circle(pos, radius - 5.0, Palette.GREEN_LIGHT)
		["hel_drake", _]:
			var flap: float = sin(seconds * 6.0) * 6.0
			for wing: float in [-1.0, 1.0]:
				canvas.draw_colored_polygon([pos + Vector2(0, -20), pos + Vector2(wing * 26.0, -24.0 - flap), pos + Vector2(wing * 16.0, -10)], Palette.INK_SOFT)
			canvas.draw_circle(pos + Vector2(0, -16), 10.0, Palette.INK)
			canvas.draw_circle(pos + Vector2(0, -16), 9.0, Palette.RED)
			canvas.draw_rect(Rect2(pos + Vector2(-5, -17), Vector2(3, 3)), glow)
			canvas.draw_rect(Rect2(pos + Vector2(2, -17), Vector2(3, 3)), glow)
			canvas.draw_circle(pos, 5.0, Palette.SHADOW)
		_:
			canvas.draw_circle(pos, 9.0, Palette.RED)
