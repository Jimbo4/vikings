class_name PanZoom
extends RefCounted
## Moves and enlarges a picture behind a window, with one or two fingers, the mouse or its
## wheel. Everything is in the units of the screen: `offset` goes from the middle of the
## window to the middle of the picture.

## What the buttons and the wheel go through. Two fingers are free, then the scale goes to
## the closest multiple of SNAP, where pixels are more even.
const STEPS: Array[float] = [0.75, 1.0, 1.5, 2.0]
const SNAP := 0.25
const GLIDE_SECONDS := 0.2
## How far the edge of the picture can go into the window; farther it follows the finger
## with a third of its steps, and comes back.
const BEYOND := 48.0
const RESISTANCE := 3.0
## After a throw: share of the speed lost each second, as an exponent, and its limits.
const FRICTION := 6.0
const SLOWEST := 8.0
const FASTEST := 900.0
const MOUSE := -1

var scale: float = 1.0
var offset := Vector2.ZERO
## The picture stays where it is when the window changes.
var window := Rect2():
	set(value):
		if window.has_area():
			offset += window.get_center() - value.get_center()
			_glide_to += window.get_center() - value.get_center()
			_glide_from += window.get_center() - value.get_center()
		window = value
## At scale 1.
var picture: Vector2
## Buttons over the window: a finger that starts there moves nothing.
var covered := Rect2()
## The last touch was not only a touch: whoever answers it looks here.
var has_moved := false

## Finger -> where it is.
var _fingers: Dictionary[int, Vector2] = {}
var _pressed_at: Vector2
var _is_dragging := false
## After two fingers, the one that is left does nothing.
var _is_spent := false
## Where the fingers would take the picture without resistance.
var _pulled: Vector2
var _speed := Vector2.ZERO
var _seen_at: Vector2
## Seconds since the start of a glide, negative when there is none.
var _glide: float = -1.0
var _glide_from: Vector2
var _glide_to: Vector2
var _scale_from: float
var _scale_to: float


## To call from `_input`.
func read(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_press(event.index, event.position, event.pressed)
	elif event is InputEventScreenDrag:
		_move(event.index, event.position)
	# Every finger is a mouse too: once is enough.
	elif event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_move(MOUSE, event.position)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_press(MOUSE, event.position, event.pressed)
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and window.has_point(event.position) and _glide < 0.0:
			step(1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1, event.position)


func advance(delta: float) -> void:
	if _glide >= 0.0:
		_glide += delta
		var share: float = minf(_glide / GLIDE_SECONDS, 1.0)
		var eased: float = 1.0 - (1.0 - share) * (1.0 - share)
		# Together, so that the point under the fingers does not move.
		scale = lerpf(_scale_from, _scale_to, eased)
		offset = _glide_from.lerp(_glide_to, eased)
		if share >= 1.0:
			_glide = -1.0
	elif delta <= 0.0:
		return
	elif _is_dragging:
		_speed = _speed.lerp((offset - _seen_at) / delta, 0.5).limit_length(FASTEST)
		_seen_at = offset
	elif _speed != Vector2.ZERO:
		offset = _within(offset + _speed * delta, scale)
		_speed *= exp(-FRICTION * delta)
		if _speed.length() < SLOWEST:
			_speed = Vector2.ZERO


## The next step, larger or smaller, around a point of the screen.
func step(way: int, around: Vector2) -> void:
	var now: float = goal_scale()
	var next: float = now
	for candidate: float in STEPS:
		if way > 0 and candidate > now + 0.01:
			next = candidate
			break
		if way < 0 and candidate < now - 0.01:
			next = candidate
	_zoom_to(next, around)


func can_step(way: int) -> bool:
	return goal_scale() < STEPS[-1] - 0.01 if way > 0 else goal_scale() > STEPS[0] + 0.01


## Where the scale is, or is going.
func goal_scale() -> float:
	return _scale_to if _glide >= 0.0 else scale


func goal_offset() -> Vector2:
	return _glide_to if _glide >= 0.0 else offset


func glide(new_scale: float, new_offset: Vector2) -> void:
	_scale_from = scale
	_scale_to = new_scale
	_glide_from = offset
	_glide_to = _within(new_offset, new_scale)
	_glide = 0.0
	_speed = Vector2.ZERO


## Where a point of the picture is on the screen.
func to_screen(point: Vector2) -> Vector2:
	return window.get_center() + offset + (point - picture / 2.0) * scale


func _zoom_to(new_scale: float, around: Vector2) -> void:
	var at: Vector2 = around - window.get_center()
	glide(new_scale, at - (at - offset) * new_scale / scale)


func _press(finger: int, pos: Vector2, pressed: bool) -> void:
	if pressed:
		if not window.has_point(pos) or covered.has_point(pos) or _fingers.size() == 2:
			return
		if _fingers.is_empty():
			has_moved = false
			_is_spent = false
			_pressed_at = pos
			_speed = Vector2.ZERO
			if _glide >= 0.0:
				advance(GLIDE_SECONDS)
		else:
			has_moved = true
			_is_dragging = true
		_pulled = _free(offset)
		_seen_at = offset
		_fingers[finger] = pos
	elif _fingers.has(finger):
		if _fingers.size() == 2:
			_is_spent = true
			_is_dragging = false
			_zoom_to(clampf(snappedf(scale, SNAP), STEPS[0], STEPS[-1]), (_fingers.values()[0] + _fingers.values()[1]) / 2.0)
		_fingers.erase(finger)
		if _is_dragging:
			_is_dragging = false
			if not offset.is_equal_approx(_within(offset, scale)):
				glide(scale, offset)


func _move(finger: int, pos: Vector2) -> void:
	if not _fingers.has(finger) or _is_spent:
		return
	if _fingers.size() == 1:
		if not _is_dragging:
			if pos.distance_to(_pressed_at) < Swipe.START:
				return
			_is_dragging = true
			has_moved = true
		_pulled += pos - _fingers[finger]
		_fingers[finger] = pos
	else:
		var before: Array = _fingers.values()
		_fingers[finger] = pos
		var after: Array = _fingers.values()
		var old_scale: float = scale
		scale = clampf(scale * after[0].distance_to(after[1]) / maxf(before[0].distance_to(before[1]), 1.0), STEPS[0], STEPS[-1])
		var middle: Vector2 = window.get_center()
		_pulled = (after[0] + after[1]) / 2.0 - middle - ((before[0] + before[1]) / 2.0 - middle - _pulled) * scale / old_scale
	var limit: Vector2 = _limit(scale)
	for axis: int in 2:
		var over: float = maxf(absf(_pulled[axis]) - limit[axis], 0.0)
		offset[axis] = clampf(_pulled[axis], -limit[axis], limit[axis]) + signf(_pulled[axis]) * over / RESISTANCE


func _limit(at_scale: float) -> Vector2:
	return ((picture * at_scale - window.size) / 2.0).max(Vector2.ZERO) + Vector2.ONE * BEYOND


func _within(point: Vector2, at_scale: float) -> Vector2:
	return point.clamp(-_limit(at_scale), _limit(at_scale))


## The opposite of the resistance.
func _free(point: Vector2) -> Vector2:
	return _within(point, scale) + (point - _within(point, scale)) * RESISTANCE
