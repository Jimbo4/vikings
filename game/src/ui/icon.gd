class_name Icon
extends Control
## A sprite of the interface, never scaled (art/STYLE.md). Names are sprite paths
## ("towers/spearman") or symbols of the "ui" folder ("coin").

var symbol: String:
	set(value):
		if symbol != value:
			symbol = value
			queue_redraw()
## Animation of the sprite; empty for the first one.
var animation: String = ""
## Another colour in place of its own ones.
var tint := Color.WHITE:
	set(value):
		tint = value
		queue_redraw()
## Seconds since the start of the animation.
var seconds: float = 0.0:
	set(value):
		seconds = value
		queue_redraw()


## `at` is where the pivot of the sprite goes.
static func create(parent: Control, at: Vector2, new_symbol: String, new_animation: String = "") -> Icon:
	var icon := Icon.new()
	icon.symbol = new_symbol
	icon.animation = new_animation
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(icon)
	icon.position = at
	return icon


func _draw() -> void:
	if symbol == "":
		return
	var path: String = symbol if symbol.contains("/") else "ui/" + symbol
	var sheet: SpriteSheet = SpriteSheet.find(path) if tint == Color.WHITE else SpriteSheet.find_grey(path)
	if sheet != null:
		sheet.draw(self, sheet.frame_at(sheet.pick([animation]), seconds), Vector2.ZERO, false, 0.0, tint)
