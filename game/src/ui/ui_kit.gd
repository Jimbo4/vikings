class_name UiKit
extends RefCounted
## Theme and small helpers to build the interface described in art/STYLE.md: one
## dark plane, no borders, gold only for the action that matters. Sizes are in
## canvas units: 33 units are 44 points on a 360 point wide phone (U-02).

## Titles and numbers, upper case only.
const SAGA: Font = preload("res://assets/fonts/saga_outline.fnt")
const SAGA_PLAIN: Font = preload("res://assets/fonts/saga.fnt")
## Sentences. The plain version is for white backgrounds.
const SKALD: Font = preload("res://assets/fonts/skald_outline.fnt")
const SKALD_PLAIN: Font = preload("res://assets/fonts/skald.fnt")
## The same sentences for who chooses large texts (U-05).
const SKALD_LARGE: Font = preload("res://assets/fonts/skald_large_outline.fnt")
const SKALD_LARGE_PLAIN: Font = preload("res://assets/fonts/skald_large.fnt")
const PLANE: Texture2D = preload("res://assets/ui/plane.png")
const PLANE_MARGIN := 3.0

## The fonts are drawn for this size or its multiples.
const FONT_SIZE := 12
const LARGE_SIZE := 16
## Rows of a line above the capitals.
const ABOVE_CAPITALS := 3.0
const TOUCH := 33.0
const HEART_STEP := 6.0
## Opacity of what cannot be used now.
const DIM := 0.35

const LEFT := HORIZONTAL_ALIGNMENT_LEFT
const CENTER := HORIZONTAL_ALIGNMENT_CENTER
const RIGHT := HORIZONTAL_ALIGNMENT_RIGHT

## Sentences are larger: a choice of the player (see Settings). Titles, numbers, buttons
## and tables stay as they are.
static var is_large := false

static var _flat: Shader


static func theme() -> Theme:
	var result := Theme.new()
	result.default_font = SKALD
	result.default_font_size = FONT_SIZE
	result.set_color("font_color", "Label", Palette.SNOW)
	result.set_constant("line_spacing", "Label", 0)
	result.set_stylebox("panel", "Panel", plane(Palette.INK_SOFT))
	_button(result, "Button", StyleBoxEmpty.new(), StyleBoxEmpty.new(), StyleBoxEmpty.new())
	_button(result, "PlaneButton", plane(Palette.INK_SOFT), plane(Palette.STONE), plane(Palette.INK_SOFT))
	_button(result, "SoftButton", plane(Palette.STONE_DARK), plane(Palette.STONE), plane(Palette.STONE_DARK))
	_button(result, "GoldButton", plane(Palette.GOLD), plane(Palette.FIRE), plane(Palette.STONE_DARK))
	return result


## `bleed` widens the plane beyond its rectangle, to hide the corners at the edges
## of the screen.
static func plane(tint: Color, bleed: float = 0.0) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = PLANE
	style.modulate_color = tint
	style.set_texture_margin_all(PLANE_MARGIN)
	style.set_expand_margin_all(bleed)
	return style


## A picture of the "ui" folder that keeps its edges at any size, as its margins say.
static func nine_patch(sprite: String) -> StyleBoxTexture:
	var margins: Array = SpriteSheet.read("ui/" + sprite)["margins"]
	var style := StyleBoxTexture.new()
	style.texture = load(SpriteSheet.FOLDER.path_join("ui/%s.png" % sprite))
	for side: int in margins.size():
		style.set_texture_margin(side, margins[side])
	style.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	style.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	return style


static func _button(result: Theme, type: String, normal: StyleBox, pressed: StyleBox, disabled: StyleBox) -> void:
	if type != "Button":
		result.set_type_variation(type, "Button")
	result.set_stylebox("normal", type, normal)
	result.set_stylebox("hover", type, normal)
	result.set_stylebox("pressed", type, pressed)
	result.set_stylebox("hover_pressed", type, pressed)
	result.set_stylebox("disabled", type, disabled)
	result.set_stylebox("focus", type, StyleBoxEmpty.new())


## Texts and symbols are dark on gold and white elsewhere.
static func on_gold(parts: Array[Control], is_gold: bool = true) -> void:
	for part: Control in parts:
		if part is Label:
			part.add_theme_font_override("font", SAGA_PLAIN if is_gold else SAGA)
			part.add_theme_color_override("font_color", Palette.INK if is_gold else Palette.SNOW)
		else:
			part.self_modulate = Palette.INK if is_gold else Color.WHITE


## A coin that `on_gold` can darken: its slot keeps the colour of the button.
static func coin_on_gold(parent: Control, at: Vector2) -> Icon:
	var coin: Icon = Icon.create(parent, at, "coin")
	var slot := ColorRect.new()
	slot.color = Palette.GOLD
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coin.add_child(slot)
	place(slot, Rect2(-1, -2, 2, 4))
	return coin


## Fills the shape of an icon with one colour.
static func silhouette(icon: Icon, tint: Color) -> void:
	if _flat == null:
		_flat = Shader.new()
		_flat.code = "shader_type canvas_item; uniform vec4 tint : source_color; void fragment() { COLOR = vec4(tint.rgb, texture(TEXTURE, UV).a); }"
	var flat := ShaderMaterial.new()
	flat.shader = _flat
	flat.set_shader_parameter("tint", tint)
	icon.material = flat


## Shows a button lower than the area that can be touched, and shorter by `below`. The styles come from our
## theme: the button may not be in the scene yet, and would answer with Godot's.
static func lower_top(target: Button, pixels: float, below: float = 0.0) -> void:
	var source: Theme = theme()
	var type: StringName = target.theme_type_variation if target.theme_type_variation != &"" else &"Button"
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var style: StyleBox = source.get_stylebox(state, type).duplicate()
		style.expand_margin_top = -pixels
		style.expand_margin_bottom = -below
		target.add_theme_stylebox_override(state, style)


## A touch area. What it shows is added as children: icons, texts, planes.
static func button(parent: Control, rect: Rect2, action: Callable, variation: String = "") -> Button:
	var result := Button.new()
	result.theme_type_variation = variation
	result.focus_mode = Control.FOCUS_NONE
	parent.add_child(result)
	place(result, rect)
	if action.is_valid():
		result.pressed.connect(action)
	return result


## The cross in the corner of every card of the bottom panel, on the line of a title at `y`.
static func close_button(parent: Control, action: Callable, y: float = 8.0) -> Button:
	var result: Button = button(parent, Rect2(BattleLayout.WIDTH - TOUCH, y - 8.0, TOUCH, TOUCH), action)
	result.name = "close"
	Icon.create(result, Vector2(17, 12), "close")
	return result


## One for each viking that an enemy takes away. `at` is the middle of the first.
static func hearts(parent: Control, at: Vector2, count: int) -> void:
	for i: int in count:
		Icon.create(parent, at + Vector2(i * HEART_STEP, 0.0), "heart")


static func panel(parent: Control, rect: Rect2, tint: Color, bleed: float = 0.0) -> Panel:
	var result := Panel.new()
	result.add_theme_stylebox_override("panel", plane(tint, bleed))
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(result)
	place(result, rect)
	return result


## One line of SAGA. `at` is the top of the capitals on the left, in the middle or
## on the right of the text, depending on the alignment.
static func title(parent: Control, at: Vector2, text: String = "", align: HorizontalAlignment = LEFT) -> Label:
	var result: Label = line(parent, at, text, align)
	result.add_theme_font_override("font", SAGA)
	result.uppercase = true
	return result


## One line of SKALD.
static func line(parent: Control, at: Vector2, text: String = "", align: HorizontalAlignment = LEFT) -> Label:
	const WIDTH := BattleLayout.WIDTH
	var shift: float = {LEFT: 0.0, CENTER: WIDTH / 2.0, RIGHT: WIDTH}[align]
	var result := Label.new()
	result.text = text
	result.horizontal_alignment = align
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(result)
	place(result, Rect2(at.x - shift, at.y - ABOVE_CAPITALS, WIDTH, FONT_SIZE))
	return result


## Sentences: they wrap from the top and never grow over what is below.
static func paragraph(parent: Control, rect: Rect2, text: String = "", align: HorizontalAlignment = LEFT) -> Label:
	var result: Label = line(parent, rect.position, text, align)
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result.clip_text = true
	set_words(result)
	place(result, Rect2(rect.position - Vector2(0.0, ABOVE_CAPITALS), rect.size))
	return result


## Gives a label the font of the sentences, as large as the player wants it.
static func set_words(label: Label, on_white: bool = false) -> void:
	label.add_theme_font_override("font", words(on_white))
	label.add_theme_font_size_override("font_size", row())


static func words(on_white: bool = false) -> Font:
	if is_large:
		return SKALD_LARGE_PLAIN if on_white else SKALD_LARGE
	return SKALD_PLAIN if on_white else SKALD


## Height of a line of a sentence, which is also the size of its font.
static func row() -> int:
	return LARGE_SIZE if is_large else FONT_SIZE


static func words_width(text: String) -> float:
	return words().get_string_size(text, LEFT, -1, row()).x


## A ship that comes as a boss has a name of its own, "enemy.<id>.boss".
static func enemy_name(type: String, is_boss: bool = false) -> String:
	var own: String = "enemy.%s.boss" % type
	var text: String = TranslationServer.translate(own)
	return text if is_boss and text != own else TranslationServer.translate("enemy.%s.name" % type)


static func text_width(text: String, font: Font = SKALD) -> float:
	return font.get_string_size(text, LEFT, -1, FONT_SIZE).x


## At most two decimals, with the separator of the language.
static func number(value: float) -> String:
	var text: String = String.num(value, 2).trim_suffix(".0")
	return text.replace(".", TranslationServer.translate("ui.decimal"))


## Lines of a paragraph.
static func line_count(text: String, width: float) -> int:
	return roundi(words().get_multiline_string_size(text, LEFT, width, row()).y / words().get_height(row()))


static func dim(control: Control, dimmed: bool) -> void:
	control.modulate.a = DIM if dimmed else 1.0


static func place(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size


static func clear(parent: Node) -> void:
	for child: Node in parent.get_children():
		parent.remove_child(child)
		child.queue_free()
