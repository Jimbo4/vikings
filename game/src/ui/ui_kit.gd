class_name UiKit
extends RefCounted
## Theme and small helpers to build the interface. Sizes are in canvas units:
## 26 units are about 47 points on a 390 point wide phone.

const FONT_SIZE := 8
const SMALL := 7
const TOUCH := 27.0


static func theme() -> Theme:
	var result := Theme.new()
	result.default_font_size = FONT_SIZE
	result.set_color("font_color", "Label", Palette.SNOW)
	result.set_color("font_outline_color", "Label", Palette.INK)
	result.set_constant("outline_size", "Label", 2)
	result.set_constant("line_spacing", "Label", -1)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		result.set_color(state, "Button", Palette.SNOW)
	result.set_color("font_disabled_color", "Button", Palette.STONE_LIGHT)
	result.set_color("font_outline_color", "Button", Palette.INK)
	result.set_constant("outline_size", "Button", 2)
	_button(result, "Button", Palette.BLUE_DARK, Palette.BLUE_LIGHT)
	for variation: Array in [["GoldButton", Color("a85f45"), Palette.GOLD], ["CardButton", Palette.INK_SOFT, Palette.STONE], ["ChosenCard", Palette.INK_SOFT, Palette.GOLD]]:
		result.set_type_variation(variation[0], "Button")
		_button(result, variation[0], variation[1], variation[2])
	result.set_stylebox("panel", "Panel", box(Palette.INK, Palette.GOLD))
	return result


static func box(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	style.anti_aliasing = false
	return style


static func _button(result: Theme, type: String, fill: Color, border: Color) -> void:
	result.set_stylebox("normal", type, box(fill, border))
	result.set_stylebox("hover", type, box(fill.lightened(0.08), border))
	result.set_stylebox("pressed", type, box(fill.darkened(0.25), Palette.SNOW))
	result.set_stylebox("disabled", type, box(Palette.INK_SOFT, Palette.STONE))
	result.set_stylebox("focus", type, StyleBoxEmpty.new())


static func button(parent: Control, rect: Rect2, action: Callable, text: String = "", icon: String = "", variation: String = "") -> Button:
	var result := Button.new()
	result.theme_type_variation = variation
	result.text = text
	result.clip_text = true
	result.focus_mode = Control.FOCUS_NONE
	parent.add_child(result)
	place(result, rect)
	if action.is_valid():
		result.pressed.connect(action)
	if icon != "":
		Icon.create(result, Rect2(Vector2.ZERO, rect.size), icon)
	return result


## Dark square that holds a rune; returns the icon to fill.
static func slot(parent: Control, pos: Vector2) -> Icon:
	var back := ColorRect.new()
	back.color = Palette.INK
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(back)
	place(back, Rect2(pos + Vector2.ONE, Vector2(11.0, 11.0)))
	return Icon.create(back, Rect2(-1, -1, 13, 13), "")


static func label(parent: Control, rect: Rect2, text: String = "", align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, font_size: int = FONT_SIZE) -> Label:
	var result := Label.new()
	result.text = text
	result.horizontal_alignment = align
	result.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result.add_theme_font_size_override("font_size", font_size)
	parent.add_child(result)
	place(result, rect)
	return result


## Label for sentences: wraps from the top and never grows over what is below.
static func paragraph(parent: Control, rect: Rect2, text: String = "", align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var result: Label = label(parent, rect, text, align, SMALL)
	result.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result.clip_text = true
	place(result, rect)
	return result


static func place(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size


static func clear(parent: Node) -> void:
	for child: Node in parent.get_children():
		parent.remove_child(child)
		child.queue_free()
