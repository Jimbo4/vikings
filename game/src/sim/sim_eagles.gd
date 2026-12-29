class_name SimEagles
extends RefCounted
## Eagles circle around their peak, dive on a prey and fly back.

const TURN := TAU / 3.0 / SimState.TICK_RATE
const CLIMB := 0.12


static func step(s: SimState, tower: Tower) -> void:
	while tower.eagles.size() < tower.profile.volley:
		var eagle := Eagle.new()
		eagle.id = s.new_id()
		tower.eagles.append(eagle)
		eagle.pos = _place(s, tower, tower.eagles.size() - 1)
	if tower.eagles.size() > tower.profile.volley:
		tower.eagles.resize(tower.profile.volley)
	for i: int in tower.eagles.size():
		_step_eagle(tower.eagles[i], _place(s, tower, i), tower.profile.speed)


## A peak attacks again only when all its eagles are back.
static func are_ready(tower: Tower) -> bool:
	return tower.eagles.size() == tower.profile.volley and tower.eagles.all(func(eagle: Eagle) -> bool: return eagle.is_ready())


## Point of the circle for each eagle, evenly spaced.
static func _place(s: SimState, tower: Tower, index: int) -> Vector2:
	var angle: float = (s.tick + tower.id * 7) * TURN + TAU * index / tower.profile.volley
	return tower.pos + Vector2.from_angle(angle) * tower.profile.orbit


static func _step_eagle(eagle: Eagle, place: Vector2, speed: float) -> void:
	if eagle.dive != null:
		eagle.pos = eagle.dive.pos
		eagle.altitude = 0.0
		if eagle.dive.ticks_left <= 0:
			eagle.dive = null
			eagle.returning = true
		return
	eagle.altitude = minf(eagle.altitude + CLIMB, 1.0)
	if eagle.returning:
		eagle.pos = eagle.pos.move_toward(place, speed)
		eagle.returning = eagle.pos.distance_to(place) > 0.01
	else:
		eagle.pos = place
