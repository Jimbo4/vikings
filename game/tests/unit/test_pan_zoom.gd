extends TestCase
## The view of Yggdrasil under one and two fingers (D-067).

const WINDOW := Rect2(0, 50, 270, 336)
const PICTURE := Vector2(270, 418)
const FRAME := 1.0 / 60.0


func _view(scale: float = 1.0) -> PanZoom:
	var view := PanZoom.new()
	view.picture = PICTURE
	view.window = WINDOW
	view.scale = scale
	return view


func _touch(view: PanZoom, finger: int, pos: Vector2, pressed: bool) -> void:
	# As Godot does: first the mouse that it makes up, then the finger.
	var mouse := InputEventMouseButton.new()
	mouse.device = InputEvent.DEVICE_ID_EMULATION
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = pressed
	mouse.position = pos
	view.read(mouse)
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = pos
	event.pressed = pressed
	view.read(event)


func _slide(view: PanZoom, finger: int, from: Vector2, to: Vector2, frames: int = 10) -> void:
	for i: int in frames:
		var event := InputEventScreenDrag.new()
		event.index = finger
		event.position = from.lerp(to, (i + 1.0) / frames)
		view.read(event)
		view.advance(FRAME)


func _wait(view: PanZoom, seconds: float) -> void:
	for i: int in ceili(seconds / FRAME):
		view.advance(FRAME)


func test_a_finger_drags_in_every_direction() -> void:
	for way: Vector2 in [Vector2(30, 0), Vector2(0, -40), Vector2(-25, 35)]:
		var view: PanZoom = _view()
		var from := Vector2(130, 200)
		_touch(view, 7, from, true)
		_slide(view, 7, from, from + way)
		check(view.offset.distance_to(way) < 1.0, "%s: under the finger, %s" % [way, view.offset])
		_slide(view, 7, from + way, from + way, 20)
		_touch(view, 7, from + way, false)
		_wait(view, 1.0)
		check(view.offset.distance_to(way) < 1.0 and view.has_moved, "%s: it stays, %s" % [way, view.offset])


func test_a_short_touch_moves_nothing() -> void:
	var view: PanZoom = _view()
	_touch(view, 0, Vector2(100, 100), true)
	_slide(view, 0, Vector2(100, 100), Vector2(103, 103))
	_touch(view, 0, Vector2(103, 103), false)
	equal([view.offset, view.has_moved], [Vector2.ZERO, false], "a finger is never still")


func test_a_throw_goes_on_and_stops_at_the_limit() -> void:
	var view: PanZoom = _view(2.0)
	_touch(view, 0, Vector2(130, 100), true)
	_slide(view, 0, Vector2(130, 100), Vector2(130, 160), 6)
	_touch(view, 0, Vector2(130, 160), false)
	var left_at: float = view.offset.y
	_wait(view, 2.0)
	check(view.offset.y > left_at + 10.0, "it goes on: %.0f, then %.0f" % [left_at, view.offset.y])
	for i: int in 8:
		_touch(view, 0, Vector2(130, 100), true)
		_slide(view, 0, Vector2(130, 100), Vector2(130, 300), 4)
		_touch(view, 0, Vector2(130, 300), false)
		_wait(view, 1.0)
	equal(view.offset.y, (PICTURE.y * 2.0 - WINDOW.size.y) / 2.0 + PanZoom.BEYOND, "48 beyond the edge")


func test_beyond_the_limit_it_resists_and_comes_back() -> void:
	var view: PanZoom = _view()
	_touch(view, 0, Vector2(60, 200), true)
	_slide(view, 0, Vector2(60, 200), Vector2(60 + 48 + 90, 200))
	check(absf(view.offset.x - (48.0 + 30.0)) < 1.0, "a third of the way: %s" % view.offset)
	_touch(view, 0, Vector2(198, 200), false)
	_wait(view, 0.5)
	equal(view.offset.x, 48.0, "back to the limit")


func test_two_fingers_enlarge_around_them() -> void:
	var view: PanZoom = _view()
	var middle := Vector2(80, 150)
	var point: Vector2 = (middle - view.to_screen(Vector2.ZERO)) / view.scale
	_touch(view, 0, middle - Vector2(30, 0), true)
	_touch(view, 1, middle + Vector2(30, 0), true)
	for i: int in 10:
		_slide(view, 0, middle - Vector2(30 + i * 1.7, 0), middle - Vector2(30 + (i + 1) * 1.7, 0), 1)
		_slide(view, 1, middle + Vector2(30 + i * 1.7, 0), middle + Vector2(30 + (i + 1) * 1.7, 0), 1)
	check(absf(view.scale - 47.0 / 30.0) < 0.01, "free under the fingers: %.2f" % view.scale)
	check(view.to_screen(point).distance_to(middle) < 1.5, "the point between them stays: %s" % view.to_screen(point))
	_touch(view, 1, middle + Vector2(47, 0), false)
	_slide(view, 0, middle - Vector2(47, 0), middle)
	_touch(view, 0, middle, false)
	_wait(view, 0.5)
	equal([view.scale, view.has_moved], [1.5, true], "then an even scale, and nothing is chosen")
	check(view.to_screen(point).distance_to(middle) < 1.5, "still there: %s" % view.to_screen(point))


func test_steps_and_limits() -> void:
	var view: PanZoom = _view(0.75)
	var seen: Array = []
	for i: int in 4:
		view.step(1, WINDOW.get_center())
		_wait(view, 0.3)
		seen.append(view.scale)
	for i: int in 4:
		view.step(-1, WINDOW.get_center())
		_wait(view, 0.3)
		seen.append(view.scale)
	equal(seen, [1.0, 1.5, 2.0, 2.0, 1.5, 1.0, 0.75, 0.75], "one step at a time")
	equal([view.can_step(-1), view.can_step(1)], [false, true], "nothing smaller")


func test_a_new_window_does_not_move_the_picture() -> void:
	var view: PanZoom = _view()
	var at: Vector2 = view.to_screen(Vector2.ZERO)
	view.window = Rect2(0, 50, 270, 300)
	equal(view.to_screen(Vector2.ZERO), at, "the panel has grown")
