class_name PixelLayer
extends Node2D
## Views drawn at one pixel per unit of the field, then enlarged. Where a pixel of the
## field is not a whole number of pixels of the screen, a shader keeps them all of the
## same size and softens only the line between two of them.

const SHARP: Shader = preload("res://src/view/pixel_layer.gdshader")
## Pixels drawn beyond each side, for when the field shakes.
const MARGIN := 4

var _viewport := SubViewport.new()
var _picture := Sprite2D.new()


## A `still` layer is opaque, and drawn again only when one of its views is.
func _init(views: Array[Node2D], still: bool) -> void:
	_viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_viewport.gui_disable_input = true
	_viewport.disable_3d = true
	_viewport.transparent_bg = not still
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE if still else SubViewport.UPDATE_WHEN_VISIBLE
	for view: Node2D in views:
		_viewport.add_child(view)
		if still:
			_watch(view)
	add_child(_viewport)
	_picture.texture = _viewport.get_texture()
	_picture.centered = false
	_picture.offset = -Vector2.ONE * MARGIN
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_picture.material = ShaderMaterial.new()
	_picture.material.shader = SHARP
	add_child(_picture)


func _ready() -> void:
	_viewport.canvas_transform = Transform2D(0.0, Vector2.ONE * MARGIN)


func arrange(size: Vector2) -> void:
	_viewport.size = Vector2i(size.ceil()) + Vector2i.ONE * 2 * MARGIN
	if not _viewport.transparent_bg:
		_draw_again()


func _watch(view: Node2D) -> void:
	view.draw.connect(_draw_again)
	for part: Node in view.get_children():
		if part is Node2D:
			_watch(part)


func _draw_again() -> void:
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
