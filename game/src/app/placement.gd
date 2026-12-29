class_name Placement
extends RefCounted
## A tower or a raft being positioned. It snaps to the closest valid cell, shows
## the result and becomes a command only when confirmed.

const SNAP_DISTANCE := 1.6

var simulation: Simulation
## One of the two is set.
var tower_type: String = ""
var raft: int = -1
var rotation: int = 0

## Cell of the tower or origin of the raft; NO_CELL before the first touch.
var cell := SimGrid.NO_CELL
var error: String = ""
var cells: Array[Vector2i] = []
## Route after placing the raft.
var routes: Array[Array] = []

var _aimed_at: Vector2


static func for_tower(new_simulation: Simulation, type: String) -> Placement:
	var placement := Placement.new()
	placement.simulation = new_simulation
	placement.tower_type = type
	return placement


static func for_raft(new_simulation: Simulation, index: int) -> Placement:
	var placement := Placement.new()
	placement.simulation = new_simulation
	placement.raft = index
	return placement


func is_raft() -> bool:
	return raft >= 0


func has_cell() -> bool:
	return cell != SimGrid.NO_CELL


func can_confirm() -> bool:
	return has_cell() and error == ""


func command() -> Dictionary:
	if is_raft():
		return {"type": "place_raft", "raft": raft, "cell": cell, "rotation": rotation}
	return {"type": "build", "tower": tower_type, "cell": cell}


## Points at a position in cells, for example (4.5, 3.2).
func aim(pos: Vector2) -> void:
	_aimed_at = pos
	if is_raft():
		_aim_raft(pos)
	else:
		_aim_tower(pos)


func rotate() -> void:
	rotation = (rotation + 1) % 4
	if has_cell():
		_aim_raft(_aimed_at)


## The check can change while waiting, for example when gold arrives.
func refresh() -> void:
	if has_cell():
		error = simulation.check(command())


func free_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for y: int in SimGrid.HEIGHT:
		for x: int in SimGrid.WIDTH:
			var candidate := Vector2i(x, y)
			if simulation.state.grid.is_buildable(candidate) and not simulation.state.tower_at.has(candidate):
				result.append(candidate)
	return result


func _aim_tower(pos: Vector2) -> void:
	var best := SimGrid.NO_CELL
	var best_distance: float = SNAP_DISTANCE
	for candidate: Vector2i in free_cells():
		var distance: float = SimGrid.center(candidate).distance_to(pos)
		if distance < best_distance:
			best = candidate
			best_distance = distance
	if best != SimGrid.NO_CELL:
		cell = best
		cells = [best]
		refresh()


## Tries the pointed position first, then the closest ones around it.
func _aim_raft(pos: Vector2) -> void:
	var shape: Array[Vector2i] = SimCommands.raft_cells(simulation.state, raft, Vector2i.ZERO, rotation)
	var middle := Vector2.ZERO
	for offset: Vector2i in shape:
		middle += SimGrid.center(offset) / shape.size()
	var wanted: Vector2 = pos - middle
	var candidates: Array[Vector2i] = []
	for y: int in range(-1, 2):
		for x: int in range(-1, 2):
			candidates.append(Vector2i(wanted.round()) + Vector2i(x, y))
	candidates.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return wanted.distance_squared_to(a) < wanted.distance_squared_to(b))
	for candidate: Vector2i in candidates:
		if wanted.distance_to(candidate) <= SNAP_DISTANCE and _try_raft(candidate):
			return
	_try_raft(candidates[0])


func _try_raft(origin: Vector2i) -> bool:
	var preview: Dictionary = simulation.preview_raft(raft, origin, rotation)
	cell = origin
	error = preview["error"]
	cells = preview["cells"]
	routes = preview["routes"]
	return error == ""
