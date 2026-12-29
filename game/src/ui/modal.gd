class_name Modal
extends Control
## Window over the battle, which waits while it is open. Subclasses fill `body`.

const WIDTH := 208.0
## A window can open while the player is touching the field: ignore that touch.
const GUARD_SECONDS := 0.35

var body := Panel.new()

var _battle: Battle
var _opened_at: float = 0.0
var _height: float = 0.0


func setup(battle: Battle) -> void:
	_battle = battle
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(Palette.INK, 0.55)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	add_child(body)
	hide()
	resized.connect(_center)


func open(height: float) -> void:
	_height = height
	UiKit.clear(body)
	_center()
	if not visible:
		_opened_at = _battle.real_clock
	show()


func _center() -> void:
	UiKit.place(body, Rect2(((size - Vector2(WIDTH, _height)) / 2.0).floor(), Vector2(WIDTH, _height)))


## Wraps the action of a button.
func guarded(action: Callable) -> Callable:
	return func() -> void:
		if _battle.real_clock - _opened_at >= GUARD_SECONDS:
			action.call()
