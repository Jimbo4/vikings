class_name Placement
extends RefCounted
## A tower, a raft, a rune or a potion being dragged. The piece itself is wherever the finger holds it;
## `cell` is only where it would fall: the closest valid cell, or the one below it when
## none is near. It becomes a command only when it is dropped.

const SNAP_DISTANCE := 1.0
## Towers are taller than their cell.
const RUNE_SNAP := 1.3

var simulation: Simulation
## One of the four is set.
var tower_type: String = ""
var raft: int = -1
var rune: String = ""
var potion: String = ""
## The rune inside a potion, empty for most of them.
var bottled: String = ""
var rotation: int = 0
## Cells of the raft from its origin.
var shape: Array[Vector2i] = []

## Centre of the piece in cells, also outside the field.
var held_at := Vector2.ZERO
## Cell of the tower or origin of the raft; NO_CELL while it is over nothing.
var cell := SimGrid.NO_CELL
var error: String = ""
var cells: Array[Vector2i] = []
## Cells that prevent the raft.
var blocked: Array[Vector2i] = []


static func for_tower(new_simulation: Simulation, type: String) -> Placement:
	var placement := Placement.new()
	placement.simulation = new_simulation
	placement.tower_type = type
	return placement


static func for_raft(new_simulation: Simulation, index: int, turns: int = 0) -> Placement:
	var placement := Placement.new()
	placement.simulation = new_simulation
	placement.raft = index
	placement.rotation = turns
	placement.shape = SimCommands.raft_cells(new_simulation.state, index, Vector2i.ZERO, turns)
	return placement


static func for_rune(new_simulation: Simulation, id: String) -> Placement:
	var placement := Placement.new()
	placement.simulation = new_simulation
	placement.rune = id
	return placement


## The potion on sale.
static func for_potion(new_simulation: Simulation) -> Placement:
	var placement := Placement.new()
	placement.simulation = new_simulation
	placement.potion = new_simulation.state.potion["id"]
	placement.bottled = new_simulation.state.potion["rune"]
	return placement


## It comes from the bazaar, which changes.
func is_on_sale() -> bool:
	return is_raft() or is_potion()


## Centre of the raft from its origin, in cells.
func middle() -> Vector2:
	var sum := Vector2.ZERO
	for offset: Vector2i in shape:
		sum += SimGrid.center(offset)
	return sum / maxf(shape.size(), 1.0)


## Height of the piece below its centre, in cells, without its last row.
func drop_height() -> float:
	var lowest: float = 0.0
	for offset: Vector2i in shape:
		lowest = maxf(lowest, SimGrid.center(offset).y - middle().y)
	return lowest


## The same card of the panel. `other` can be null.
func is_same_piece(other: Placement) -> bool:
	return other != null and [tower_type, raft, rune, potion] == [other.tower_type, other.raft, other.rune, other.potion]


func is_raft() -> bool:
	return raft >= 0


func is_rune() -> bool:
	return rune != ""


func is_potion() -> bool:
	return potion != ""


## A tower that stands in the water: any cell may do, so none is marked.
func is_afloat() -> bool:
	return tower_type != "" and simulation.state.content.towers[tower_type]["in_water"]


## Why it cannot even be picked up; empty when it can.
func refusal() -> String:
	if is_rune():
		return "" if simulation.state.runes.has(rune) else "rune_not_owned"
	if is_potion() and simulation.state.potion.get("id") != potion:
		return "no_potion"
	if tower_type != "" and not simulation.state.unlocked.has(tower_type):
		return "tower_locked"
	return "" if simulation.state.gold >= cost() else "not_enough_gold"


func cost() -> int:
	if is_potion():
		return simulation.state.content.potions[potion]["cost"]
	return simulation.raft_cost(raft) if is_raft() else simulation.build_cost(tower_type)


func has_cell() -> bool:
	return cell != SimGrid.NO_CELL


func can_confirm() -> bool:
	return has_cell() and error == ""


func command() -> Dictionary:
	return command_at(cell)


func command_at(at: Vector2i) -> Dictionary:
	if is_rune():
		return {"type": "inscribe", "rune": rune, "cell": at}
	if is_potion():
		return {"type": "pour", "cell": at}
	if is_raft():
		return {"type": "place_raft", "raft": raft, "cell": at, "rotation": rotation}
	return {"type": "build", "tower": tower_type, "cell": at}


## Points at a position in cells, for example (4.5, 3.2).
func aim(pos: Vector2) -> void:
	if is_raft():
		_aim_raft(pos)
	elif is_rune() or is_potion():
		_aim_at_towers(pos)
	else:
		_aim_tower(pos)


## With a touch on the field instead of a drag: only what covers the very cell under the
## finger counts, so that a touch by mistake spends nothing. False when nothing fits there.
func land(pos: Vector2) -> bool:
	held_at = pos
	clear()
	var touched := Vector2i(pos.floor())
	if not is_raft():
		if _is_open_to(touched):
			cell = touched
			cells = [touched]
			held_at = SimGrid.center(touched)
			refresh()
		return has_cell()
	var best := SimGrid.NO_CELL
	for offset: Vector2i in shape:
		var origin: Vector2i = touched - offset
		if simulation.check(command_at(origin)) == "" and (best == SimGrid.NO_CELL or pos.distance_to(Vector2(origin) + middle()) < pos.distance_to(Vector2(best) + middle())):
			best = origin
	if best != SimGrid.NO_CELL:
		held_at = Vector2(best) + middle()
		_try_raft(best)
	return has_cell()


## Every cell where `land` finds a place.
func open_cells() -> Array[Vector2i]:
	var found: Dictionary[Vector2i, bool] = {}
	var grid: SimGrid = simulation.state.grid
	var margin: int = shape.size()
	for y: int in range(-margin, grid.height + margin):
		for x: int in range(-margin, grid.width + margin):
			var at := Vector2i(x, y)
			if not is_raft():
				if _is_open_to(at):
					found[at] = true
			elif simulation.check(command_at(at)) == "":
				for offset: Vector2i in shape:
					found[at + offset] = true
	return found.keys()


## A rune can also take the place of another.
func _is_open_to(at: Vector2i) -> bool:
	return simulation.check(command_at(at)) in (["", "no_free_slot"] if is_rune() else [""])


## False for a shape that is the same from every side.
func can_turn() -> bool:
	if not is_raft():
		return false
	return _from_corner(SimCommands.raft_cells(simulation.state, raft, Vector2i.ZERO, (rotation + 1) % 4)) != _from_corner(shape)


static func _from_corner(offsets: Array[Vector2i]) -> Array[Vector2i]:
	var corner: Vector2i = offsets.reduce(func(least: Vector2i, offset: Vector2i) -> Vector2i: return least.min(offset), offsets[0])
	var moved: Array[Vector2i] = []
	for offset: Vector2i in offsets:
		moved.append(offset - corner)
	moved.sort()
	return moved


## Away from the field: dropping it here costs nothing.
func clear() -> void:
	cell = SimGrid.NO_CELL
	cells = []
	blocked = []
	error = ""


## The check can change while waiting: gold arrives, a boat comes or goes.
func refresh() -> void:
	if not has_cell():
		return
	var now: String = simulation.check(command())
	if is_raft() and now != error:
		_try_raft(cell)
	error = now


func free_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if is_afloat():
		return result
	for y: int in simulation.state.grid.height:
		for x: int in simulation.state.grid.width:
			var candidate := Vector2i(x, y)
			if simulation.state.grid.is_buildable(candidate) and not simulation.state.tower_at.has(candidate):
				result.append(candidate)
	return result


## The closest tower; nothing happens anywhere else.
func _aim_at_towers(pos: Vector2) -> void:
	clear()
	var best_distance: float = RUNE_SNAP
	for tower: Tower in simulation.state.towers:
		var distance: float = tower.pos.distance_to(pos)
		if distance < best_distance:
			cell = tower.cell
			best_distance = distance
	refresh()


func _aim_tower(pos: Vector2) -> void:
	var best := SimGrid.NO_CELL
	var best_distance: float = SNAP_DISTANCE
	for candidate: Vector2i in _cells_around(pos) if is_afloat() else free_cells():
		var distance: float = SimGrid.center(candidate).distance_to(pos)
		if distance < best_distance:
			best = candidate
			best_distance = distance
	clear()
	if best == SimGrid.NO_CELL and simulation.state.grid.inside(Vector2i(pos.floor())):
		best = Vector2i(pos.floor())
	if best != SimGrid.NO_CELL:
		cell = best
		cells = [best]
		refresh()


## Those near a point where a tower in the water can stand.
func _cells_around(pos: Vector2) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for y: int in range(-1, 2):
		for x: int in range(-1, 2):
			var candidate: Vector2i = Vector2i(pos.floor()) + Vector2i(x, y)
			if SimGrid.center(candidate).distance_to(pos) < SNAP_DISTANCE and SimCommands.water_error(simulation.state, candidate) == "":
				result.append(candidate)
	return result


## Tries the pointed position first, then the closest ones around it.
func _aim_raft(pos: Vector2) -> void:
	var wanted: Vector2 = pos - middle()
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
	var preview: Dictionary = simulation.preview_raft(raft, origin, rotation, false)
	cell = origin
	error = preview["error"]
	cells = preview["cells"]
	blocked = preview["blocked"]
	return error == ""
