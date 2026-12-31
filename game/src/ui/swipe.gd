class_name Swipe
extends RefCounted
## Tells a finger that slides, sideways or up and down, from one that touches. A swipe can start on a
## button, which is then released as usual: whoever answers it looks at `has_swiped`.

## A finger that moves more than this is not touching.
const START := 6.0
## Enough to turn to the next page.
const ENOUGH := 28.0

## How far the finger has gone, to the right or down when positive.
var moved: float = 0.0
var is_dragging := false
## The last touch was a swipe.
var has_swiped := false

var _axis: int
var _press_at := Vector2.INF


func _init(axis: int = Vector2.AXIS_X) -> void:
	_axis = axis


## To call from `_input`. True when a swipe ends.
func read(event: InputEvent) -> bool:
	if event is InputEventMouseMotion and _press_at != Vector2.INF and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		moved = event.position[_axis] - _press_at[_axis]
		if absf(moved) >= START:
			is_dragging = true
			has_swiped = true
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press_at = event.position
			moved = 0.0
			has_swiped = false
			return false
		var is_over: bool = is_dragging
		if is_over:
			moved = event.position[_axis] - _press_at[_axis]
		is_dragging = false
		_press_at = Vector2.INF
		return is_over
	return false


## 1 to go on, -1 to go back, 0 when the finger has not gone far enough.
func direction() -> int:
	return -int(signf(moved)) if absf(moved) >= ENOUGH else 0
